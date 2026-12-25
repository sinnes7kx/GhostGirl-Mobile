"""segment.py MODEL.glb OUT.npz: split the fused model into body, hair and face. Then run folds.py OUT.npz."""
import sys
import bpy,numpy as np,os,math
from scipy.sparse import coo_matrix,diags
from scipy.sparse.linalg import spsolve
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=sys.argv[1])
o=[x for x in bpy.data.objects if x.type=='MESH'][0]; me=o.data; me.transform(o.matrix_world)
v=np.array([p.co[:] for p in me.vertices]); f=np.array([p.vertices[:] for p in me.polygons])
uvl=np.zeros(len(me.loops)*2); me.uv_layers[0].data.foreach_get('uv',uvl); uvl=uvl.reshape(-1,3,2)*[15.980216979980469,15.99585247039795]+[0.000244,-14.99609661]     # the file's KHR_texture_transform
_,inv=np.unique(np.round(v/1e-5).astype(np.int64),axis=0,return_inverse=True); inv=inv.ravel()
n=np.cross(v[f[:,1]]-v[f[:,0]],v[f[:,2]]-v[f[:,0]]); n/=np.linalg.norm(n,axis=1)[:,None]+1e-12; c=v[f].mean(1)
F=inv[f]; ed={}
for i,t in enumerate(F):
    for a,b in((0,1),(1,2),(2,0)): ed.setdefault((min(t[a],t[b]),max(t[a],t[b])),[]).append(i)
I=[];J=[];W=[]
for (a,b),t in ed.items():
    for x in range(len(t)):
        for y in range(x+1,len(t)):
            p,q=t[x],t[y]; conc=np.dot(n[q]-n[p],c[q]-c[p])<0; ang=1-np.dot(n[p],n[q])
            w=math.exp(-ang*(60 if conc else 6)) ; I+=[p,q];J+=[q,p];W+=[w+1e-5]*2
N=len(f); A=coo_matrix((W,(I,J)),(N,N)).tocsr(); L=diags(np.asarray(A.sum(1)).ravel())-A
x,y,z=c.T; ax=abs(x)
hair=(z>.86)|((y>.13)&(z>.32))|((ax>.215)&(z>.36))|((ax>.10)&(z>.68))|((ax>.075)&(ax<.115)&(y<-.045)&(z>.57)&(z<.7))
face=(ax<.055)&(y<-.05)&(z>.67)&(z<.82)
body=((ax<.055)&(y<0)&(z<.60))|((ax<.028)&(y<.06)&(z<.645))|((z<.22))|((ax>.13)&(z<.33)&(y<.06))|((ax>.12)&(ax<.17)&(y<.035)&(y>-.02)&(z>.36)&(z<.58))|((ax<.09)&(y<.03)&(z<.38))
sd=np.full(N,-1); sd[body]=0; sd[hair]=1; sd[face]=2
fr=sd<0; P=[]
for k in range(3): P.append(spsolve(L[fr][:,fr].tocsc(),-L[fr][:,~fr]@(sd[~fr]==k).astype(float)))
lab=sd.copy(); lab[fr]=np.argmax(P,0)
print(np.bincount(lab)); np.savez(sys.argv[2],v=v,f=f,uv=uvl,lab=lab)
