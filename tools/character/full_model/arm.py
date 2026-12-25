import os
import numpy as np, time, sys
from scipy import ndimage as nd
from skimage.measure import marching_cubes
S=os.environ['GG_WORK'].rstrip('/')+'/'; d=np.load(S+'whole.npz'); V,F=d['v'].astype(float),d['f']; H=.0015
unit=lambda a: a/np.linalg.norm(a)
def capsule(X,a,b,ra,rb):
    ab=b-a; t=np.clip(((X-a)@ab)/(ab@ab),0,1); return np.linalg.norm(X-a-t[...,None]*ab,axis=-1)-(ra+(rb-ra)*t)
def rot(a,b):
    k=np.cross(a,b); c=a@b; K=np.array([[0,-k[2],k[1]],[k[2],0,-k[0]],[-k[1],k[0],0]]); return np.eye(3)+K+K@K/(1+c)
def arm(sg,sh,el,wr,tip,new):
    sh,el,wr,tip=map(np.array,(sh,el,wr,tip)); lo=np.minimum.reduce([sh,el,wr,tip])-.09; hi=np.maximum.reduce([sh,el,wr,tip])+.09; n=np.ceil((hi-lo)/H).astype(int); T=V[F]; k=((T.mean(1)>lo-.004)&(T.mean(1)<hi+.004)).all(1); T=T[k]
    w=np.zeros(n,bool); m=6; g=[(i/m,j/m) for i in range(m+1) for j in range(m+1-i)]
    for a,b in g:
        p=T[:,0]*(1-a-b)+T[:,1]*a+T[:,2]*b; i=np.floor((p-lo)/H).astype(int); i=i[((i>=0)&(i<n)).all(1)]; w[tuple(i.T)]=1
    w=nd.binary_dilation(w); air=~w; seed=np.zeros(n,bool); seed[(0 if sg<0 else -1)]=1; out=nd.binary_propagation(seed&air,mask=air); solid=nd.binary_erosion(~out)
    X=np.stack(np.meshgrid(*[lo[i]+(np.arange(n[i])+.5)*H for i in range(3)],indexing='ij'),-1)
    inn=capsule(X,sh,el,.047,.043)<0; fore=(capsule(X,el,wr,.044,.030)<0); hc=(wr+tip)/2; hand=(np.linalg.norm(X-hc-[0,0,.0],axis=-1)<np.linalg.norm(tip-wr)*.5+.062)&(((X-wr)@unit(tip-wr))>-.006)
    ball=lambda r:(lambda q:(q**2).sum(-1)<=r*r)(np.stack(np.meshgrid(*[np.arange(-int(r),int(r)+1)]*3,indexing='ij'),-1))
    dist=nd.distance_transform_edt(solid); core=dist>OPEN/H; keep=nd.distance_transform_edt(~core)<=OPEN/H+.3; low=solid&(fore|(hand&keep)); l,_=nd.label(low); sz=np.bincount(l.ravel()); sz[0]=0; low=l==sz.argmax(); up=solid&inn
    sd=lambda s:(nd.distance_transform_edt(~s)-nd.distance_transform_edt(s))*H
    A,B=sd(up),sd(low); d0=unit(wr-el); d1=unit(np.array(new,float)); R=rot(d0,d1); tw=TW*sg; k=d1; K=np.array([[0,-k[2],k[1]],[k[2],0,-k[0]],[-k[1],k[0],0]]); R=(np.eye(3)+np.sin(tw)*K+(1-np.cos(tw))*K@K)@R
    L=np.linalg.norm(tip-el)+.02; e2=el+d1*L; lo2=np.minimum.reduce([sh,el,e2])-.13; hi2=np.maximum.reduce([sh,el,e2])+.13; n2=np.ceil((hi2-lo2)/H).astype(int); Y=np.stack(np.meshgrid(*[lo2[i]+(np.arange(n2[i])+.5)*H for i in range(3)],indexing='ij'),-1)
    s=lambda f,P: nd.map_coordinates(f,[(P[...,i]-lo[i])/H-.5 for i in range(3)],order=1,mode='constant',cval=.2)
    a=capsule(Y,sh*.45+el*.55,el,.034,.032); b=s(B,(Y-el)@R+el); c=capsule(Y,el+unit(sh-el)*.035,el+d1*.055,.031,.029); r=.018
    def smin(p,q): h=np.clip(.5+.5*(q-p)/r,0,1); return q*(1-h)+p*h-r*h*(1-h)
    near=np.linalg.norm(Y-el,axis=-1)<.12; u=np.minimum(a,b); u[near]=smin(smin(a[near],b[near]),c[near]); soft=nd.gaussian_filter(u,3.6); fine=nd.gaussian_filter(u,1.1); m=1/(1+np.exp((((Y-el)@d1)/np.linalg.norm(wr-el)-1.04)/.025)); u=fine*(1-m)+soft*m
    vv,ff,_,_=marching_cubes(u.astype(np.float32),0,spacing=(H,)*3); return vv+lo2+H/2,ff[:,::-1]
OPEN=.0052; TW=float(sys.argv[2]) if len(sys.argv)>2 else 0.
P={'R':(-1,(-.165,-.005,.53),(-.2625,-.04,.330),(-.345,-.118,.55),(-.385,-.135,.67),(-.30,-.22,-1)),'L':(1,(.165,-.005,.55),(.297,-.03,.405),(.348,-.108,.65),(.362,-.150,.775),(.22,-.22,-1))}
k=sys.argv[1]; v,f=arm(*P[k]); np.savez(S+f'arm{k}.npz',v=v,f=f); print(k,len(v),v.min(0).round(3),v.max(0).round(3))
