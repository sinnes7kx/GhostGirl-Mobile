import os
import bpy,numpy as np
S=os.environ['GG_WORK'].rstrip('/')+'/'; h=np.load(S+'oldhair.npz'); v,f=h['v'],h['f']; u,i=np.unique(np.round(v/2e-5).astype(np.int64),axis=0,return_inverse=True); V=u*2e-5; F=i.ravel()[f]; F=F[(F[:,0]!=F[:,1])&(F[:,1]!=F[:,2])&(F[:,0]!=F[:,2])]
V=np.c_[V[:,0]*1.05,(V[:,1]-.045)*1.10+.038,.929-(.863-V[:,2])*1.06]
bpy.ops.wm.read_factory_settings(use_empty=True); m=bpy.data.meshes.new('h'); m.from_pydata(V.tolist(),[],F.tolist()); m.validate(); o=bpy.data.objects.new('h',m); bpy.context.scene.collection.objects.link(o); q=o.modifiers.new('s','SUBSURF'); q.levels=2; t=o.modifiers.new('t','TRIANGULATE'); r=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
a=np.empty(len(r.vertices)*3,np.float32); r.vertices.foreach_get('co',a); b=np.empty(len(r.polygons)*3,np.int32); r.polygons.foreach_get('vertices',b); np.savez(S+'hair2.npz',v=a.reshape(-1,3),f=b.reshape(-1,3)); print(len(a)//3)
