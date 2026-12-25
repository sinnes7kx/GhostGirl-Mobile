import os
import numpy as np
from scipy import ndimage as nd
from skimage.measure import marching_cubes
S=os.environ['GG_WORK'].rstrip('/')+'/'; v=np.load(S+'whole.npz')['v']; zz=np.array([.27,.30,.34,.38,.42,.46,.50,.54,.57,.59,.61,.63,.655])
yf,yb=[],[]
for z in zz: q=v[(abs(v[:,2]-z)<.006)&(abs(v[:,0])<.05)]; q=q[(q[:,1]>-.16)&(q[:,1]<.13)]; yf.append(q[:,1].min()); yb.append(q[:,1].max())
print(np.round(yf,3),np.round(yb,3))
w=np.array([.088,.088,.093,.101,.110,.118,.124,.124,.108,.078,.066,.062,.060]); yf=np.array(yf); yb=np.array(yb); yf[-3:]=[-.050,-.044,-.044]; yb[-3:]=[.085,.078,.076]; yf[8:10]=np.minimum(yf[8:10],[-.076,-.066])
yf[:8]=[-.090,-.093,-.099,-.106,-.113,-.117,-.112,-.090]; yb[:4]=[.060,.058,.062,.072]; yf[1:4]=np.minimum(yf[1:4],np.interp(zz[1:4],[.30,.46],[yf[0]-.006,yf[5]]))           # the cloth hangs from the chest to the sash instead of clinging
H=.0016; lo=np.array([-.31,-.20,.255]); hi=np.array([.31,.17,.665]); n=((hi-lo)/H).astype(int); X=np.stack(np.meshgrid(*[lo[i]+(np.arange(n[i])+.5)*H for i in range(3)],indexing='ij'),-1); x,y,z=np.moveaxis(X,-1,0)
fz=np.linspace(.25,.67,200); g=lambda a:nd.gaussian_filter1d(np.interp(fz,zz,a),11,mode='nearest'); I=lambda a:np.interp(z,fz,g(a)); W=I(w)+.006; c=I((yf+yb)/2); D=I((yb-yf)/2)+.006
an=np.arctan2(x,-(y-c)); gather=(.0018*np.sin(an*19+1.7*np.sin(an*3)+.6)+.0010*np.sin(an*43+1))*np.clip((z-.30)/.05,0,1)*np.clip((.53-z)/.10,0,1)+.0035*np.sin(an*34+2*np.sin(an*5))*(np.exp(-((z-.285)/.045)**2)+.8*np.exp(-((z-.60)/.03)**2))
k=((np.abs(x)/W)**2.25+(np.abs(y-c)/D)**2.25)**(1/2.25); f=(k-1)*np.minimum(W,D)*.95-gather
def u(a,b,r): h=np.clip(.5+.5*(b-a)/r,0,1); return b*(1-h)+a*h-r*h*(1-h)
ax=np.abs(x); P=np.stack([ax,y,z],-1); a=np.array([.118,.012,.548]); b=np.array([.160,.026,.405]); ab=b-a; t=((P-a)@ab)/(ab@ab); r=np.linalg.norm(P-a-np.clip(t,0,1)[...,None]*ab,axis=-1); ph=np.arctan2(y-a[1]-t*ab[1],(ax-a[0]-t*ab[0])); R=np.interp(t,[0,.35,1],[.050,.045,.049])+.0035*np.clip(t,0,1)**2*np.sin(ph*9)
sl=np.maximum(r-R,(t-1)*np.linalg.norm(ab)); f=u(f,sl,.035); hole=np.maximum(r-(R-.004),-(t-.45)*.17); f=np.maximum(f,-hole)
f=np.maximum(f,.262-z); cutz=.608+.30*(y-.02); f=np.maximum(f,z-cutz); inn=((k-1)*np.minimum(W,D)*.95+.006); f=np.maximum(f,-np.maximum(inn,.50-z)); f=nd.gaussian_filter(f,.9)
V,F,_,_=marching_cubes(f.astype(np.float32),0,spacing=(H,)*3); V=V+lo+H/2; F=F[:,::-1]
q=np.stack([np.abs(V[:,0]),V[:,1],V[:,2]],1); t=((q-a)@ab)/(ab@ab); rr=np.linalg.norm(q-a-t[:,None]*ab,axis=1); s=np.zeros(len(V)); s[(t>.90)&(rr<.075)&(q[:,2]<.44)&(q[:,0]>.10)]=1; s[V[:,2]>.608+.30*(V[:,1]-.02)-.011]=1; np.savez(S+'top.npz',v=V,f=F,s=s,wd=np.array([np.interp(.285,fz,g(w)),np.interp(.285,fz,g((yf+yb)/2)),np.interp(.285,fz,g((yb-yf)/2))])); print(len(V))
