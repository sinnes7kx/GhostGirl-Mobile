"""draw.py SHEET [CELLS]: cuts every cell into body, dress, hair and front"""
from where import ROOT,MODELS
import sys,os,json,pickle,time,numpy as np
from PIL import Image
from embreex import rtcore_scene as rs
from embreex.mesh_construction import TriangleMesh
from scipy.ndimage import gaussian_filter,binary_dilation
from anim import getm,names,nrm
from cls import classify
W,H,X0,YY,PX,SS=200,256,76,250,144,2;Y0=.0014999317936599255
src=open(ROOT+'/tools/character/full_model/sheets.py').read()
ns=dict(np=np,gaussian_filter=gaussian_filter,binary_dilation=binary_dilation,H=H,W=W,SS=SS,os=os,Image=Image);exec(src[src.index('def pre(a)'):src.index('def layers(path)')]+src[src.index('def compose('):src.index('def cells(name)')],ns)
m=getm();lab=m.lab0[m.inv];F=m.F;L3=lab[F];nh=(L3==0).sum(1);hairT=nh>1;BI=np.stack([np.linalg.inv(m.Mn[b]) for b in names])
LIN=[(t/255.)**2.2 for t in m.tex]
TONE=json.load(open('tone.json')) if os.path.exists('tone.json') else [[1,1,1]]*3
def rz(a,v): c,s=np.cos(a),np.sin(a);return np.array([c*v[0]-s*v[1],s*v[0]+c*v[1],v[2]])
def cell(G,pt,seed):
    rng=np.random.default_rng(seed);M=(G@BI)[:,:3];ph=np.c_[m.Pn,np.ones(len(m.Pn))];P=np.zeros((len(ph),3));N=np.zeros_like(P)
    for k in range(4): A=M[m.J4[:,k]];w=m.W4[:,k:k+1];P+=w*np.einsum('ijk,ik->ij',A,ph);N+=w*np.einsum('ijk,ik->ij',A[:,:,:3],m.N)
    a=pt['yaw'];at=pt['at'];D=nrm([np.sin(a),.05,np.cos(a)]);R=np.array([np.cos(a),0,-np.sin(a)]);U=np.cross(D,R)
    R2=R*(W/2-X0)/PX;C=np.array([at[0],(YY-H/2)/PX+Y0,-at[1]])+R2
    w,h=W*SS,H*SS;u,v=np.meshgrid((np.arange(w)+.5-w/2)/PX/SS,(h/2-np.arange(h)-.5)/PX/SS);O=(C+D*4+u.reshape(-1,1)*R+v.reshape(-1,1)*U)
    lo=(P-C)@R,(P-C)@U;keep=(u.ravel()>lo[0].min()-.01)&(u.ravel()<lo[0].max()+.01)&(v.ravel()>lo[1].min()-.01)&(v.ravel()<lo[1].max()+.01);ray=np.flatnonzero(keep);O=O[ray].astype('f4');DD=np.broadcast_to(-D,O.shape).astype('f4')
    full=rs.EmbreeScene();TriangleMesh(full,P[F].astype('f4'));nohair=rs.EmbreeScene();nf=np.flatnonzero(~hairT);TriangleMesh(nohair,P[F[nf]].astype('f4'))
    def hit(sc,ids,o,idx):
        r=sc.run(o,DD[:len(o)] if len(o)==len(DD) else np.broadcast_to(-D,o.shape).astype('f4'),output=1);q=r['primID']>=0;t=r['primID'][q];t=t if ids is None else ids[t];b=np.stack([1-r['u'][q]-r['v'][q],r['u'][q],r['v'][q]],1);return idx[q],t,b,r['tfar'][q]
    def kind(t,b):
        f=F[t];p=(m.Pn[f]*b[...,None]).sum(1);l=L3[t];lb=np.where(hairT[t],0,np.take_along_axis(l,b.argmax(1)[:,None],1)[:,0]);lb=np.where((~hairT[t])&(lb==0),2,lb);return classify(lb,m.stump[f].any(1),m.mat[t]==1,p)
    sun=[(2.0,nrm([-.5,-1,.9]),(1,.97,.95)),(1.1,nrm([.9,.7,.6]),(.7,.78,1))];amb=np.array([.62,.66,.85])*.5
    def smooth(ix,n,z,v):
        I=np.full(h*w,-1);I[ix]=np.arange(len(ix));I=I.reshape(h,w);y,x=np.divmod(ix,w);num=v.copy();den=np.ones(len(ix))
        for dy in range(-4,5,2):
            for dx in range(-4,5,2):
                if dx==0 and dy==0 or dx*dx+dy*dy>18: continue
                j=I[np.clip(y+dy,0,h-1),np.clip(x+dx,0,w-1)];g=j>=0;j=np.where(g,j,0);wt=g*np.exp(-((n-n[j])**2).sum(1)/.06)*(abs(z-z[j])<.03);num+=wt[:,None]*v[j];den+=wt
        return num/den[:,None]
    def shade(t,b,k,ix,around=full):
        f=F[t];p=(P[f]*b[...,None]).sum(1);n=(N[f]*b[...,None]).sum(1);n/=np.linalg.norm(n,axis=1)[:,None]+1e-9;tri=P[f];g=np.cross(tri[:,1]-tri[:,0],tri[:,2]-tri[:,0]);g/=np.linalg.norm(g,axis=1)[:,None]+1e-12
        s=np.sign(g@D+1e-9)[:,None];g=g*s;n=n*np.sign((n*g).sum(1)+1e-9)[:,None];o=(p+g*.0025).astype('f4');c=np.zeros((len(t),3));uv=(m.UV[f]*b[...,None]).sum(1);al=np.zeros((len(t),3))
        for i,T in enumerate(LIN): q=m.mat[t]==i;th,tw=T.shape[:2];al[q]=T[(uv[q,1]%1*th).astype(int)%th,(uv[q,0]%1*tw).astype(int)%tw]
        al=al*np.array(TONE)[k];al=np.where((k==1)[:,None],np.minimum(al,[.84,.82,.93]),al)
        V=[];S_=[]
        for e,d,col in sun:
            d=rz(a+np.radians(55),d);d=np.array([d[0],d[2],-d[1]]);j=nrm3(d+rng.normal(size=p.shape)*.11);cs=np.clip((n*d).sum(1),0,1);q=np.flatnonzero((cs>0)&((g@d)>0));sh=np.zeros(len(t));sh[q]=around.run(o[q],j[q].astype('f4'),output=0)<0;V.append(sh);S_.append((e/np.pi*cs)[:,None]*np.array(col))
        ao=np.zeros(len(t))
        for _ in range(3): j=nrm3(n+nrm3(rng.normal(size=p.shape))*.999);j=j+g*np.maximum(0,-2*(j*g).sum(1))[:,None];ao+=around.run(o,j.astype('f4'),output=0)<0
        V=smooth(ix,n,p@D,np.stack(V+[ao/3],1));c=S_[0]*V[:,:1]+S_[1]*V[:,1:2];ao=V[:,2];return al*(c+amb*(ao+(1-ao)*.30)[:,None])
    ia,ta,ba,za=hit(full,None,O,ray);ka=kind(ta,ba);io,to,bo,_=hit(nohair,nf,O,ray);ko=kind(to,bo)
    sel=ka!=2;cA=shade(ta,ba,ka,ia);buf=lambda:np.zeros((h*w,4))
    al=buf();al[ia]=np.c_[srgb(cA),np.ones(len(ia))];look=np.full(h*w,-1);look[ia]=ta;same=look[io]==to
    cO=np.zeros((len(io),3));cO[same]=al[io[same],:3];cO[~same]=srgb(shade(to[~same],bo[~same],ko[~same],io[~same],nohair))      # what her hair hides is lit without it, for other hairstyles
    bd=buf();bd[io]=np.c_[cO,np.ones(len(io))];md=buf();md[io[ko==1],3]=1;mh=buf();mh[ia[ka==2],3]=1
    # body alone: look past the dress, twice at most
    b_=buf();q=ko!=1;b_[io[q]]=bd[io[q]];idx=io[~q];
    o2=O[np.searchsorted(ray,idx)]
    for _ in range(4):
        if not len(idx): break
        r=nohair.run(o2,np.broadcast_to(-D,o2.shape).astype('f4'),output=1);g_=r['primID']>=0;o3=o2[g_]-D*(r['tfar'][g_][:,None]+1e-4);t=nf[r['primID'][g_]];bb=np.stack([1-r['u'][g_]-r['v'][g_],r['u'][g_],r['v'][g_]],1);ix=idx[g_];k=kind(t,bb);z=k==0
        if z.any(): b_[ix[z]]=np.c_[srgb(shade(t[z],bb[z],k[z],ix[z])),np.ones(z.sum())]
        idx=ix[~z];o2=o3[~z].astype('f4')
    fr=buf();gz=4-(pt['gripz']-C)@D;fr[ia[za<gz],3]=1
    pic=dict(b=b_,bd=bd,all=al,md=md,mh=mh,front=fr);rd=lambda t:ns['half'](pic[t].reshape(h,w,4))
    return ns['compose'](rd,pt['grip'][2]>.3)
def nrm3(v): return v/(np.linalg.norm(v,axis=1)[:,None]+1e-9)
def srgb(c): c=np.clip(c,0,1);return np.where(c<.0031308,c*12.92,1.055*c**(1/2.4)-.055)
def save(name,only=None,out='out'):
    import re
    clips=json.load(open('clips.json'));big={k:np.zeros((H*8,W*8,4)) for k in('body','dress','hair')};front=np.zeros((H*4,W*4));worst=0;n=0
    for base,c in clips.items():
        if c['sheet']!=name: continue
        d=pickle.load(open(f'cells/{base}.pkl','rb'))['cells']
        for i,(G,pt,bl) in enumerate(d):
            j=c['start']+i
            if only is not None and j not in only: continue
            L,e,_=cell(G,pt,7);worst=max(worst,e);y,x=j//8,j%8;n+=1;front[y*H//2:(y+1)*H//2,x*W//2:(x+1)*W//2]=L['front']
            for k in big: big[k][y*H:(y+1)*H,x*W:(x+1)*W]=L[k]
    os.makedirs(out,exist_ok=True)
    for k in big: Image.fromarray(ns['straight'](big[k])).save(f'{out}/{name}_{k}.png',optimize=True)
    if front.max()>.1: Image.fromarray((front.clip(0,1)*255+.5).astype('uint8')).save(f'{out}/{name}_front.png',optimize=True)
    print(name,n,'cells, layer error',round(worst,4),flush=True)
if __name__=='__main__':
    t=time.time();save(sys.argv[1],[int(x) for x in sys.argv[2].split(',')] if len(sys.argv)>2 else None,'test' if len(sys.argv)>2 else 'out');print(round(time.time()-t,1),'s')
