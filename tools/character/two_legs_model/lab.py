from lib import *
import scipy.sparse as sp
from scipy.sparse.linalg import splu
m=model();L=np.load('comp.npy');C=np.load('vcol.npy')
_,first,inv=np.unique(np.round(m.P,5),axis=0,return_index=True,return_inverse=True);inv=inv.ravel()
n=len(first);P=m.P[first];nv=np.zeros(n);col=np.zeros((n,3));np.add.at(col,inv,C);np.add.at(nv,inv,1);col/=nv[:,None]
f=inv[m.F];comp=L[first];bodyc=np.bincount(L).argmax();b=comp==bodyc
fn=np.cross(P[f[:,1]]-P[f[:,0]],P[f[:,2]]-P[f[:,0]]);fn/=np.linalg.norm(fn,axis=1)[:,None]+1e-15
E=np.vstack([f[:,[0,1]],f[:,[1,2]],f[:,[2,0]]]);fi=np.tile(np.arange(len(f)),3);op=np.r_[f[:,2],f[:,0],f[:,1]]
S=np.sort(E,1);o=np.lexsort((S[:,1],S[:,0]));S=S[o];fi=fi[o];op=op[o]
same=(S[1:]==S[:-1]).all(1);i=np.where(same)[0]
ed=S[i];conc=((P[op[i+1]]-P[ed[:,0]])*fn[fi[i]]).sum(1);ang=np.arccos(np.clip((fn[fi[i]]*fn[fi[i+1]]).sum(1),-1,1))*(conc>1e-6)
d=col[:,2]-col[:,0];dc=abs(d[ed[:,0]]-d[ed[:,1]])
ln=np.linalg.norm(P[ed[:,0]]-P[ed[:,1]],axis=1)+.002
w=np.exp(-(ang/.6)**2)*np.exp(-(dc/8)**2)/ln*.01+1e-5
A=sp.coo_matrix((w,(ed[:,0],ed[:,1])),(n,n));A=(A+A.T).tocsr()
x,y,z=P.T
def axis(s):
    K=np.array([[.115,.52,-.045],[.137,.40,-.05],[.146,.32,-.06],[.177,.24,-.047],[.21,.16,-.028],[.25,.08,-.005],[.275,.03,0],[.30,-.05,.01]])
    K[:,0]*=s;return K
def dist(P,K):
    best=np.full(len(P),9.)
    for a,c in zip(K[:-1],K[1:]):
        t=np.clip(((P-a)@(c-a))/((c-a)@(c-a)),0,1);best=np.minimum(best,np.linalg.norm(P-a-t[:,None]*(c-a),axis=1))
    return best
N=['hair','head','torso','armL','armR'];seed=np.full(n,-1)
def S_(k,c): seed[c&b&(seed<0)]=k
dl=dist(P,axis(1));dr=dist(P,axis(-1))
S_(0,(y>.2)&(y<.3)&(abs(x)<.13)&(z<np.interp(y,[.2,.24,.3],[-.128,-.099,-.092])))
from scipy.sparse.csgraph import connected_components as CC
lowi=np.where(b&(y<.235)&(seed!=0))[0];_,lc=CC(A[lowi][:,lowi],False)
for c in range(lc.max()+1):
    q=lowi[lc==c];k=2 if P[q,1].min()<-.15 else (0 if len(q)<120 else (3 if P[q,0].mean()>0 else 4));seed[q]=k;print('low',len(q),N[k],P[q].mean(0).round(2))
S_(2,(y>.41)&(y<.53)&(z>.03)&(abs(x)<.085))
S_(0,(y>.5)&(y<.6)&(z>np.interp(y,[.5,.57],[.088,.048]))&(abs(x)>.06)&(abs(x)<.135))
S_(2,(y>.43)&(y<.565)&(z>-.065)&(z<.02)&(abs(x)<.165))
S_(2,(y>.43)&(y<.56)&(z>-.085)&(z<0)&(abs(x)<.12))
S_(2,(y>.43)&(y<.55)&(z>0)&(z<np.interp(y,[.44,.5,.55],[.06,.05,.02]))&(abs(x)<.10))
S_(2,(y<.24)&(y>-.1)&(dl>.055)&(dr>.055)&(abs(x)<.2))
for k_,d_ in((3,dl),(4,dr)): S_(k_,(y<.41)&(y>.27)&(d_<.045)&(d<31));S_(k_,(y<=.27)&(y>.1)&(d_<.034))
S_(3,(y<.2)&(dl<.07)&(x>.235)&(y>-.06));S_(4,(y<.2)&(dr<.07)&(x<-.235)&(y>-.06))
S_(1,(y>.6)&(y<.665)&(np.hypot(x,z+.055)<.048));S_(1,(y>.66)&(y<.86)&(z>.02)&(d<26)&(abs(x)<.085))
S_(0,(y>.88)|((y>.585)&(y<.66)&((abs(x)>.07)|(z<-.115)))|((y>.42)&(z<-.15))|((y>.3)&(y<=.42)&(z<-.115))|((abs(x)>.215)&(y>.27)))
S_(2,(y<-.09));S_(2,(y<.5)&(y>.26)&(z>.0)&(abs(x)<.12)&(z<.1)&(y<.42));S_(2,(y>.26)&(y<.42)&(abs(x)<.085)&(z>-.045))
S_(2,(y>.44)&(y<.54)&(abs(x)<.07)&(z>.0));S_(2,(y>.24)&(y<.5)&(z>.09)&(abs(x)<.06))
ib=np.where(b)[0];s=seed[ib];Ab=A[ib][:,ib];Lp=sp.diags(np.asarray(Ab.sum(1)).ravel())-Ab
u=s<0;R=np.eye(5)[s[~u]];Y=np.zeros((len(ib),5));Y[~u]=R;Y[u]=splu(Lp[u][:,u].tocsc()).solve(-(Lp[u][:,~u]@R))
lab=np.full(n,-1);lab[ib]=Y.argmax(1)
print({k:(lab==i).sum() for i,k in enumerate(N)},'seeded',(~u).mean())
np.savez('lab.npz',lab=lab,Y=Y,ib=ib,inv=inv,first=first,comp=comp)
