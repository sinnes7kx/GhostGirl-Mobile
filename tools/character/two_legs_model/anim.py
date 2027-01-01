from rig import *
import pickle
from scipy.spatial.transform import Rotation as Ro
def old_anims():
    j,bn=load(OLD);N=j['nodes'];out={}
    for a in j['animations']:
        d={}
        for c in a['channels']:
            nm=N[c['target']['node']]['name'];s=a['samplers'][c['sampler']]
            if nm in par and c['target']['path']!='scale': d.setdefault(nm,{})[c['target']['path']]=(acc(j,bn,s['input']).astype(float),acc(j,bn,s['output']).astype(float))
        out[a['name']]=d
    return out
def retarget(m):
    Lo=local(m.Mo);Ln=local(m.Mn);ch=lambda b:b[:4]=='Hair' or b[:5]=='Skirt'
    # standing height: old standing pose on the new bones
    S={b:(Ln[b].copy()) for b in names}
    for b in names:
        S[b][:3,:3]=(Ln[b][:3,:3] if ch(b) else Lo[b][:3,:3])
    V=skin(m,fk(S));foot=m.mat==1;low=V[np.unique(m.F)][:,1].min();stand=S['Hips'][1,3]-low+Y0
    leglen=lambda L:sum(np.linalg.norm(L['Left'+b][:3,3]) for b in('LowerLeg','Foot'));r=leglen(Ln)/leglen(Lo);print('leg ratio',r,'hip height',stand,'old',Lo['Hips'][1,3])
    out={}
    for k,d in old_anims().items():
        D={}
        for b in names:
            t,q=d[b]['rotation'];Q=Ro.from_quat(q)
            if ch(b): Q=Q*Ro.from_matrix(Lo[b][:3,:3].T@Ln[b][:3,:3])
            q=Q.as_quat();s=np.where((q[1:]*q[:-1]).sum(1)<0,-1,1);q[1:]*=np.cumprod(s)[:,None]
            if abs(q-q[0]).max()<1e-5: t=t[[0,-1]];q=q[[0,-1]]
            D[b]={'rotation':(t,q)}
            if b=='Hips' or ch(b):
                t,p=d[b]['translation'];to=Lo[b][:3,3];tn=Ln[b][:3,3]
                if b=='Hips': p=np.c_[p[:,0]*r,stand+(p[:,1]-to[1])*r,p[:,2]*r]
                elif b.endswith('_1'): p=tn+(p-to)
                else: p=tn*(np.linalg.norm(p,axis=1)/np.linalg.norm(to))[:,None]
                if abs(p-p[0]).max()<1e-5: t=t[[0,-1]];p=p[[0,-1]]
                D[b]['translation']=(t,p)
        out[k]=D
    return out
def frame(m,D,t):
    L=local(m.Mn)
    for b,c in D.items():
        tt,q=c['rotation'];i=np.clip(np.searchsorted(tt,t)-1,0,len(tt)-2);f=np.clip((t-tt[i])/(tt[i+1]-tt[i]),0,1);v=q[i]*(1-f)+q[i+1]*f
        L[b][:3,:3]=Ro.from_quat(v).as_matrix()
        if 'translation' in c: tt,p=c['translation'];L[b][:3,3]=[np.interp(t,tt,p[:,a]) for a in range(3)]
    return fk(L)
def getm():
    m=M();m.__dict__.update(pickle.load(open('m.pkl','rb')));return m
