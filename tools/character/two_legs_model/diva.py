from anim import *
from scipy.ndimage import gaussian_filter1d as gf, maximum_filter1d as mf
IX={b:i for i,b in enumerate(names)};PI=[IX[par[b]] if par[b] else -1 for b in names]
ch=lambda b:b[:4]=='Hair' or b[:5]=='Skirt'
def RV(ax,deg): return Ro.from_rotvec(np.radians(np.asarray(deg,float))[...,None]*nrm(ax)).as_matrix()
def bfk(L):
    G=np.empty_like(L)
    for i in range(len(names)): G[:,i]=L[:,i] if PI[i]<0 else G[:,PI[i]]@L[:,i]
    return G
def dense(m,D,t):
    Ln=local(m.Mn);L=np.tile(np.stack([Ln[b] for b in names]),(len(t),1,1,1))
    for b,c in D.items():
        tt,q=c['rotation'];q=np.stack([np.interp(t,tt,q[:,a]) for a in range(4)],1);L[:,IX[b],:3,:3]=Ro.from_quat(q).as_matrix()
        if 'translation' in c: tt,p=c['translation'];L[:,IX[b],:3,3]=np.stack([np.interp(t,tt,p[:,a]) for a in range(3)],1)
    return L
def sparse(L,t):
    D={}
    for b in names:
        q=Ro.from_matrix(L[:,IX[b],:3,:3]).as_quat();s=np.where((q[1:]*q[:-1]).sum(1)<0,-1,1);q[1:]*=np.cumprod(s)[:,None];D[b]={'rotation':(t,q)}
        if b=='Hips' or ch(b): D[b]['translation']=(t,L[:,IX[b],:3,3])
        for k,(tt,v) in D[b].items():
            if abs(v-v[0]).max()<2e-5: D[b][k]=(tt[[0,-1]],v[[0,-1]])
    return D
def segd(p1,d1,p2,d2):
    r=p1-p2;a=(d1*d1).sum(-1);e=(d2*d2).sum(-1);b=(d1*d2).sum(-1);c=(d1*r).sum(-1);f=(d2*r).sum(-1);den=np.maximum(a*e-b*b,1e-9)
    s=np.clip((b*f-c*e)/den,0,1);u=np.clip((b*s+f)/e,0,1);s=np.clip((b*u-c)/a,0,1);return np.linalg.norm(r+d1*s[...,None]-d2*u[...,None],axis=-1)
def drape(m,L,loop,full=.108):
    """swing the skirt bones outwards just enough to stay outside the legs"""
    Ln=np.stack([local(m.Mn)[b] for b in names]);neutral=Ln[None].copy();G0=np.stack([m.Mn[b] for b in names])
    for s,g in(('Left',1),('Right',-1)): # neutral = legs straight down
        i=IX[s+'UpperLeg'];d=rmin(G0[i][:3,1],[0,-1,0]);neutral[0,i,:3,:3]=G0[IX['Hips']][:3,:3].T@d@G0[i][:3,:3]
    C=np.arange(-96,133,6.)
    def segs(G):
        q=[]
        for s in('Left','Right'):
            a,b,c=(G[:,IX[s+x],:3,3] for x in('UpperLeg','LowerLeg','Foot'));q+=[(a,b-a),(b,c-b)]
        return q
    def clear(G,pts,o,lim=None): # pts (F,C,K,3) , o (F,3)
        d=9.
        for a,v in segs(G): d=np.minimum(d,segd(pts,np.broadcast_to(o[:,None,None]*.45,pts.shape),a[:,None,None],v[:,None,None]))
        return d
    LB=[0,.6,.9,1.];NB=[.4,.35,.25,.2]
    def run(L,req):
        G=bfk(L);F=len(L);H=G[:,IX['Hips'],:3,:3];acc_=np.zeros((F,12));out=np.zeros((12,4,2))
        for l in range(4):
            al=np.zeros((F,12));pre=[]
            for k in range(12):
                i=IX[f'Skirt{k+1:02d}_{l+1}'];th=k*np.pi/6;o=H@np.array([np.sin(th),0,np.cos(th)]);ax=np.cross(-H[:,:,1],o)
                Gi=G[:,PI[i]]@L[:,i];p=Gi[:,:3,3];y=Gi[:,:3,1];ln=np.linalg.norm(L[:,i+1,:3,3],axis=1) if l<3 else np.linalg.norm(L[:,i,:3,3],axis=1)
                R=Ro.from_rotvec((np.radians(C)[None,:,None]*ax[:,None]).reshape(-1,3)).as_matrix().reshape(F,len(C),3,3)
                v=np.einsum('fcij,fj->fci',R,y)*ln[:,None,None];pts=p[:,None,None]+v[:,:,None]*np.array([.5,1.])[:,None];d=clear(G,pts,o)
                if req is None: out[k,l]=d[0,np.argmin(abs(C))];continue
                ok=(d>=np.minimum(.055 if k in(0,6) else full,req[k,l]-.004)).all(-1)&(C[None]>=-LB[l]*acc_[:,k][:,None]-1e-6)
                a=np.where(ok.any(1),C[ok.argmax(1)],C[d.min(-1).argmax(1)])
                a=np.where(ok.any(1)&(a<0),a,np.maximum(a,-LB[l]*acc_[:,k]));al[:,k]=a
            if req is not None:
                hard=al.copy();al=np.maximum(al,NB[l]*np.maximum(np.roll(al,1,1),np.roll(al,-1,1)));al=.7*al+.15*(np.roll(al,1,1)+np.roll(al,-1,1))
                al=np.maximum(al,.9*hard);md='wrap' if loop else 'nearest'
                if F>8: al=gf(mf(al,5,axis=0,mode=md),2.5,axis=0,mode=md)
                acc_+=al
                for k in range(12):
                    i=IX[f'Skirt{k+1:02d}_{l+1}'];th=k*np.pi/6;o=H@np.array([np.sin(th),0,np.cos(th)]);ax=np.cross(-H[:,:,1],o)
                    R=Ro.from_rotvec(np.radians(al[:,k])[:,None]*ax).as_matrix();gp=G[:,PI[i],:3,:3];L[:,i,:3,:3]=gp.transpose(0,2,1)@R@gp@L[:,i,:3,:3]
                    G[:,i]=G[:,PI[i]]@L[:,i]
        return out if req is None else acc_
    req=run(neutral,None);L=L.copy();a=run(L,req);return L,a
def setG(L,G,i,R): # set global rotation, refresh children lazily by full fk
    L[:,i,:3,:3]=G[:,PI[i],:3,:3].transpose(0,2,1)@R
def align(M,d): # turn matrices M so their Y axis points to d with least twist
    a=M[:,:,1];d=d/np.linalg.norm(d,axis=1)[:,None];v=np.cross(a,d);c=(a*d).sum(1)[:,None,None];K=np.zeros_like(M);K[:,0,1]=-v[:,2];K[:,0,2]=v[:,1];K[:,1,0]=v[:,2];K[:,1,2]=-v[:,0];K[:,2,0]=-v[:,1];K[:,2,1]=v[:,0]
    return (np.eye(3)+K+K@K/(1+c))@M
def ik(L,up,lo,end,tgt,pole,Rend=None):
    """two-bone reach; bends towards pole"""
    G=bfk(L);iu,il,ie=IX[up],IX[lo],IX[end];a=G[:,iu,:3,3];l1=np.linalg.norm(L[0,il,:3,3]);l2=np.linalg.norm(L[0,ie,:3,3])
    v=tgt-a;d=np.linalg.norm(v,axis=1);dd=np.minimum(d,(l1+l2)*.9995);n=v/d[:,None];p=np.broadcast_to(pole,v.shape);p=p-(p*n).sum(1)[:,None]*n;p/=np.linalg.norm(p,axis=1)[:,None]
    x=(l1*l1-l2*l2+dd*dd)/(2*dd);h=np.sqrt(np.maximum(l1*l1-x*x,0));k=a+n*x[:,None]+p*h[:,None];e=a+n*dd[:,None]
    setG(L,G,iu,align(G[:,iu,:3,:3],k-a));G=bfk(L);setG(L,G,il,align(G[:,il,:3,:3],e-k));G=bfk(L)
    if Rend is not None: setG(L,G,ie,Rend)
    return (d-(l1+l2)).max()
def hang(m,L,loop,t,amt=.8,lag=.12,sway=1.):
    """hair and skirt hang towards gravity and trail a little behind the body"""
    G=bfk(L);n=len(t);dt=t[1]-t[0];sh=int(round(lag/dt))
    for root,pre,am in(('Head','Hair',amt),('Hips','Skirt',amt*.6)):
        R=G[:,IX[root],:3,:3];rv=Ro.from_matrix(R).as_rotvec()
        for l in range(4):
            k=sh*(l+1);r=np.roll(rv[:-1],k,0) if loop else rv[np.maximum(np.arange(n)-k,0)]
            if loop: r=np.vstack([r,r[:1]])
            f=am*min(1,.45+.25*l);T_=Ro.from_rotvec(r*(1-f)*sway).as_matrix() # wanted world turn at this level
            for c in range(1,15 if pre=='Hair' else 13):
                i=IX[f'{pre}{c:02d}_{l+1}'];Gi=T_@m.Mn[names[i]][:3,:3];L[:,i,:3,:3]=G[:,PI[i],:3,:3].transpose(0,2,1)@Gi;G[:,i]=G[:,PI[i]]@L[:,i]
    return L
X,Y_,Z_=np.eye(3)
def diva_lower(m,L,t,T_,w=1):
    """weight on her right leg, right hip popped, left toe pointed"""
    n=len(t);ph=2*np.pi*t/T_;sw=np.sin(ph);h=IX['Hips'];G=bfk(L);fl=G[:,IX['LeftFoot'],:3,:3].copy();fr=G[:,IX['RightFoot'],:3,:3].copy();ar=G[:,IX['RightFoot'],:3,3].copy();al=G[:,IX['LeftFoot'],:3,3].copy()
    L[:,h,:3,3]=np.stack([-.034-.007*sw,L[:,h,1,3]*0+m.stand-.012-.002*np.cos(2*ph),0*sw+.004*np.cos(ph)],1)
    L[:,h,:3,:3]=RV(Z_,-6.5-1.8*sw)@RV(Y_,7+1.5*np.cos(ph))
    ankle=m.ank;a=np.tile([-.050,ankle,-.010],(n,1));ik(L,'RightUpperLeg','RightLowerLeg','RightFoot',a,np.array([-.12,0,1.]),RV(Y_,np.full(n,-14.))@m.flat['Right'])
    b=np.tile([.048,ankle+.043,.045],(n,1));ik(L,'LeftUpperLeg','LeftLowerLeg','LeftFoot',b,np.array([-.10,0,1.]),RV(Y_,np.full(n,12.))@RV(X,np.full(n,27.))@m.flat['Left'])
    G=bfk(L);setG(L,G,IX['LeftToes'],RV(Y_,np.full(n,12.))@m.toe['Left']);setG(L,G,IX['RightToes'],RV(Y_,np.full(n,-14.))@m.toe['Right']);return L
def hipHand(m,L):
    G=bfk(L);H=G[:,IX['Hips']];tg=(H[:,:3,:3]@(T(m.hand)-m.Mn['Hips'][:3,3]))+H[:,:3,3]
    Rh=H[:,:3,:3]@(rot(Y_,18)@rot(X,-62)@rot(Z_,14)@m.Mn['RightHand'][:3,:3])
    ik(L,'RightUpperArm','RightLowerArm','RightHand',tg,np.array([-1.,-.1,-.75]),Rh);return L
def idle(m,A):
    T_=5.;t=np.linspace(0,T_,151);n=len(t);ph=2*np.pi*t/T_;L=dense(m,A['idle-loop'],np.zeros(n));L=diva_lower(m,L,t,T_)
    S=IX['Spine'];Hd=IX['Head'];br=np.sin(2*ph)
    L[:,S,:3,:3]=RV(Y_,-9-1.5*np.cos(ph-.5))@RV(Z_,11+2.4*np.sin(ph-.35))@RV(X,-3-1.1*br)
    toss=np.exp(-((t-3.3)/.45)**2)
    L[:,Hd,:3,:3]=RV(Y_,8+4*np.sin(ph-.9)-7*toss)@RV(Z_,-9-2.5*np.sin(ph-.7)+4*toss)@RV(X,-6+1.2*br-4*toss)
    hipHand(m,L);G=bfk(L)
    sw=np.sin(ph-.8);d=np.stack([.33+.03*sw,np.full(n,-.94),np.full(n,.02)],1);setG(L,G,IX['LeftUpperArm'],align(np.tile(m.Mn['LeftUpperArm'][:3,:3],(n,1,1)),d));G=bfk(L)
    d=np.stack([.50+.04*sw,np.full(n,-.80),.32+.02*br],1);setG(L,G,IX['LeftLowerArm'],align(np.tile(m.Mn['LeftLowerArm'][:3,:3],(n,1,1)),d));G=bfk(L)
    setG(L,G,IX['LeftHand'],RV(Y_,-25+0*t)@RV(Z_,58+5*np.sin(ph-1.3))@m.Mn['LeftHand'][:3,:3])
    for b,a in(('Fingers',-12),('FingerTips',-10)): L[:,IX['Left'+b],:3,:3]=local(m.Mn)['Left'+b][:3,:3]@RV(m.fax,a+0*t)
    return hang(m,L,True,t),t
def nails(m,A,Li):
    old=A['nails'];To=old['Hips']['rotation'][0][-1];T_=7.6;t=np.linspace(0,T_,229);n=len(t);O=dense(m,old,t*To/T_);L=np.tile(Li[:1],(n,1,1,1));L=diva_lower(m,L,t,T_)
    u=np.clip(np.minimum(t/.95,(T_-t)/.95),0,1);u=u*u*(3-2*u)
    for b in names:
        i=IX[b]
        if b in('Spine','Head'):
            D=O[:,i,:3,:3]@O[0,i,:3,:3].T;L[:,i,:3,:3]=Ro.from_rotvec(Ro.from_matrix(D).as_rotvec()*(1. if b=='Head' else .8)).as_matrix()@L[:,i,:3,:3]
        elif b[:4]=='Left' and b[4:] in('Shoulder','UpperArm','LowerArm','Hand','Fingers','FingerTips'):
            a=Ro.from_matrix(L[:,i,:3,:3]);r=(a.inv()*Ro.from_matrix(O[:,i,:3,:3])).as_rotvec();L[:,i,:3,:3]=(a*Ro.from_rotvec(r*u[:,None])).as_matrix()
    hipHand(m,L);return hang(m,L,False,t),t
def walk(m,A):
    old=A['walk-loop'];t=old['Hips']['rotation'][0];L=dense(m,old,t);G=bfk(L);n=len(t);an={s:G[:,IX[s+'Foot'],:3,3].copy() for s in('Left','Right')};R={s:G[:,IX[s+'Foot'],:3,:3].copy() for s in an}
    lift=(an['Left'][:,1]-an['Right'][:,1])[:-1];z=(an['Left'][:,2]-an['Right'][:,2])[:-1];ph=2*np.pi*t/t[-1];w=np.exp(-1j*ph[:-1])
    f=lambda s,q=0:np.real(np.exp(1j*(ph-q))*(s*w).sum()/abs((s*w).sum())) # +-1 wave in step with the signal
    up,fw=f(lift),f(z);h=IX['Hips'];H0=L[:,h,:3,3].copy();H0[:,0]=-.020*up;H0[:,1]+=.008;L[:,h,:3,3]=H0
    L[:,h,:3,:3]=RV(Y_,-9*fw)@RV(Z_,-6.5*up)@RV(X,0*t)
    for s,g in(('Left',1),('Right',-1)):
        a=an[s].copy();a[:,0]=a[:,0]*.42;ik(L,s+'UpperLeg',s+'LowerLeg',s+'Foot',a,np.array([g*.03,0,1.]),R[s])
    L[:,IX['Spine'],:3,:3]=RV(Y_,18*fw)@RV(Z_,8.5*up)@RV(X,-3+1.0*np.cos(2*ph))
    L[:,IX['Head'],:3,:3]=RV(Y_,-9*fw)@RV(Z_,-3.5*f(lift,.5))@RV(X,-5+1.0*np.cos(2*ph-.6))
    G=bfk(L)
    for s,g in(('Left',1),('Right',-1)):
        q=-g*fw;q2=-g*f(z,.45);d=np.stack([g*(.30+0*t),-.93+0*t,.30*q-.10],1);setG(L,G,IX[s+'UpperArm'],align(np.tile(m.Mn[s+'UpperArm'][:3,:3],(n,1,1)),d));G=bfk(L)
        d=np.stack([g*(.46-.08*q2),-.74+0*t,.42*q2+.28],1);setG(L,G,IX[s+'LowerArm'],align(np.tile(m.Mn[s+'LowerArm'][:3,:3],(n,1,1)),d));G=bfk(L)
        setG(L,G,IX[s+'Hand'],RV(Y_,-g*20+0*t)@RV(Z_,g*(55+8*f(z,1.)))@m.Mn[s+'Hand'][:3,:3]);G=bfk(L)
        for b in('Fingers','FingerTips'): L[:,IX[s+b],:3,:3]=local(m.Mn)[s+b][:3,:3]
    L0=dense(m,old,t)
    for b in names: # keep the hair and skirt swing of the old walk
        if ch(b): L[:,IX[b]]=L0[:,IX[b]]
    return L,t
def prep(m):
    Lo=local(m.Mo);S=local(m.Mn);S={b:S[b].copy() for b in names}
    for b in names:
        if not ch(b): S[b][:3,:3]=Lo[b][:3,:3]
    G=fk(S);V=skin(m,G);low=V[np.unique(m.F)][:,1].min();m.stand=S['Hips'][1,3]-low+Y0;m.ank=G['LeftFoot'][1,3]-low+Y0
    m.flat={s:G[s+'Foot'][:3,:3] for s in('Left','Right')};m.toe={s:G[s+'Toes'][:3,:3] for s in('Left','Right')};m.fax=[1,0,0];m.hand=(-.168,.20,-.030)
def everything(m,only=None):
    prep(m);A=retarget(m);out={};acc_={}
    Li,ti=idle(m,A)
    for k in A:
        if only and k not in only: continue
        if k=='idle-loop': L,t=Li.copy(),ti
        elif k=='nails': L,t=nails(m,A,Li)
        elif k=='walk-loop': L,t=walk(m,A)
        else:
            t=max((c['rotation'][0] for c in A[k].values()),key=len);L=dense(m,A[k],t)
        L,a=drape(m,L,k.endswith('loop'));out[k]=(L,t)
    return out
