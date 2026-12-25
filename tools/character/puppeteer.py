"""puppeteer.py MODEL.glb OUTDIR/: cut the skirt (parts.npz, GG_PARTS) and the hair bunches
(bunches.npz, GG_BUNCHES) out of the puppeteer model, without its body, puppets or strings."""
import json, struct, sys
import bpy
import numpy as np
MODEL, OUT = sys.argv[1], sys.argv[2].rstrip("/") + "/"

f,out=MODEL,OUT
bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=f)
o=[x for x in bpy.data.objects if x.type=='MESH'][0]; me=o.data; me.transform(o.matrix_world); n=len(me.vertices); print('mats',len(me.materials),[a.name for a in me.uv_layers])
v=np.empty(n*3,np.float32); me.vertices.foreach_get('co',v); v=v.reshape(-1,3)
F=np.empty(len(me.loops),np.int32); me.loops.foreach_get('vertex_index',F); F=F.reshape(-1,3)
uv=np.empty(len(me.loops)*2,np.float32); me.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,3,2)
c=v[F].mean(1); k=(c[:,2]>.60)&(abs(c[:,0])>.085)&(abs(c[:,0])<.30)
np.savez(OUT+'tails.npz',v=v,F=F[k],uv=uv[k]); print(k.sum())
im=bpy.data.images['Image_0']; px=np.empty(im.size[0]*im.size[1]*4,np.float32); im.pixels.foreach_get(px); np.save(OUT+'tex.npy',(px.reshape(im.size[1],im.size[0],4)[::2,::2,:3]*255).astype(np.uint8))


f=open(MODEL,'rb'); f.read(12); n,_=struct.unpack('<II',f.read(8)); j=json.loads(f.read(n)); t=j['materials'][0]['pbrMetallicRoughness']['baseColorTexture']; print(t)
e=t.get('extensions',{}).get('KHR_texture_transform',{}); sc=e.get('scale',[1,1]); of=e.get('offset',[0,0])
d=np.load(OUT+'tails.npz'); v,F,uv=d['v'],d['F'],d['uv']; k=np.abs(v[F].mean(1)[:,0])<.252; F,uv=F[k],uv[k]
T=np.load(OUT+'tex.npy'); H=T.shape[0]; U=uv[...,0]*sc[0]+of[0]; V=(1-uv[...,1])*sc[1]+of[1]; print('uv',U.min(),U.max(),V.min(),V.max())
col=T[np.clip(((1-V)*H).astype(int),0,H-1),np.clip((U*H).astype(int),0,H-1)]/255.
ids,inv=np.unique(np.round(v[F].reshape(-1,3)/2e-5).astype(np.int64),axis=0,return_inverse=True); inv=inv.ravel(); w=np.bincount(inv); P=np.stack([np.bincount(inv,v[F].reshape(-1,3)[:,i])/w for i in range(3)],1); C=np.stack([np.bincount(inv,col.reshape(-1,3)[:,i])/w for i in range(3)],1); q=inv.reshape(-1,3)
bpy.ops.wm.read_factory_settings(use_empty=True); me=bpy.data.meshes.new('t'); me.from_pydata(P.tolist(),[],q.tolist()); a=me.color_attributes.new('c','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.c_[C,np.ones(len(C))].astype(np.float32).ravel())
o=bpy.data.objects.new('t',me); bpy.context.scene.collection.objects.link(o); m=o.modifiers.new('d','DECIMATE'); m.ratio=.07; m.use_collapse_triangulate=True
r=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); V2=np.array([x.co[:] for x in r.vertices]); F2=np.array([x.vertices[:] for x in r.polygons]); c=np.empty(len(V2)*4,np.float32); r.color_attributes['c'].data.foreach_get('color',c)
np.savez(OUT+'bunches.npz',v=V2,f=F2,c=c.reshape(-1,4)[:,:3]); print(len(V2),len(F2),V2.min(0),V2.max(0))

from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components

bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=MODEL)
o=[x for x in bpy.data.objects if x.type=='MESH'][0]; me=o.data; me.transform(o.matrix_world); n=len(me.vertices)
v=np.empty(n*3,np.float32); me.vertices.foreach_get('co',v); v=v.reshape(-1,3); F=np.empty(len(me.loops),np.int32); me.loops.foreach_get('vertex_index',F); F=F.reshape(-1,3)
uv=np.empty(len(me.loops)*2,np.float32); me.uv_layers[0].data.foreach_get('uv',uv); uv=uv.reshape(-1,3,2)
q=np.round(v/2e-5).astype(np.int64); h=(q[:,0]+100000)*(1<<40)+(q[:,1]+100000)*(1<<20)+q[:,2]+100000
_,inv=np.unique(h,return_inverse=True); inv=inv.ravel(); W=inv[F]; m=inv.max()+1
P=np.zeros((m,3)); P[inv]=v
T=np.load(OUT+'tex.npy'); H=T.shape[0]; U=uv[...,0]*15.9958525+.000244; V=(1-uv[...,1])*15.9880428+.000732; col=T[np.clip(((1-V)*H).astype(int),0,H-1),np.clip((U*H).astype(int),0,H-1)]
C=np.zeros((m,3),np.uint8); C[W.ravel()]=col.reshape(-1,3)
g=coo_matrix((np.ones(len(W)*2,np.int8),(np.r_[W[:,0],W[:,1]],np.r_[W[:,1],W[:,2]])),(m,m)); k,l=connected_components(g,False)
np.savez(OUT+'whole.npz',v=P.astype(np.float32),f=W.astype(np.int32),c=C,l=l)
s=np.bincount(l); print('verts',m,'components',k)
for i in np.argsort(-s)[:40]: p=P[l==i]; print(i,s[i],p.min(0).round(2),p.max(0).round(2))


from scipy.sparse import coo_matrix
from scipy.sparse.csgraph import connected_components
d=np.load(OUT+'whole.npz'); v,f,c=d['v'],d['f'],d['c']/255.; m=v[f].mean(1); x,y,z=m.T; ax=np.abs(x); fc=c[f].mean(1); lum=fc.mean(1)
skin=(fc[:,0]>.55)&(fc[:,0]-fc[:,2]>.04)&(fc[:,0]-fc[:,2]<.30)&(fc[:,1]>.45)&(fc.max(1)-fc.min(1)<.33)&(fc[:,0]>fc[:,1])&(fc[:,1]>=fc[:,2]*.97)
half=np.interp(z,[-.5,-.078,.048,.22,.285],[.37,.37,.345,.205,.105])+.004
masks={'skirt':(z<.285)&(z>-.52)&(ax<half)&~((z<-.10)&(ax<.158)&(y<.12)&(y>-.115)),
 'stock':(z<-.13)&(z>-.675)&(ax<.158)&(np.abs(y)<.13),
 'sleeveL':(z>.345)&(z<.62)&(x>.098)&(x<.262)&~skin,'sleeveR':(z>.345)&(z<.62)&(x<-.098)&(x>-.262)&~skin}
def keep(k,least=.08):
    F=f[k]; ids,q=np.unique(F,return_inverse=True); q=q.reshape(-1,3); n=len(ids); _,l=connected_components(coo_matrix((np.ones(2*len(q),np.int8),(np.r_[q[:,0],q[:,1]],np.r_[q[:,1],q[:,2]])),(n,n)),False); s=np.bincount(l[q[:,0]]); good=s>=least*s.max(); print('  comps',np.sort(s)[::-1][:6]); q=q[good[l[q[:,0]]]]; u,i=np.unique(q,return_inverse=True); return v[ids[u]],i.reshape(-1,3),c[ids[u]]
out={}; bpy.ops.wm.read_factory_settings(use_empty=True)
for name,k in masks.items():
    V,F,C=keep(k,.3 if name!='stock' else .5); me=bpy.data.meshes.new(name); me.from_pydata(V.tolist(),[],F.tolist()); a=me.color_attributes.new('c','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.c_[C,np.ones(len(C))].astype(np.float32).ravel())
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); mo=o.modifiers.new('d','DECIMATE'); mo.ratio=min(1,{'skirt':90000,'stock':26000}.get(name,16000)/len(F))
    r=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); n=len(r.vertices); V2=np.empty(n*3,np.float32); r.vertices.foreach_get('co',V2); V2=V2.reshape(-1,3); F2=np.empty(len(r.polygons)*3,np.int32); r.polygons.foreach_get('vertices',F2); C2=np.empty(n*4,np.float32); r.color_attributes['c'].data.foreach_get('color',C2)
    out[name+'_v'],out[name+'_f'],out[name+'_c']=V2,F2.reshape(-1,3),C2.reshape(-1,4)[:,:3]; print(name,len(F),'->',len(F2)//3,V2.min(0).round(3),V2.max(0).round(3),flush=True)
np.savez(OUT+'parts.npz',**out)
