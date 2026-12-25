# lighter copies of the parts, for animation frames
import bpy,numpy as np,os
W=os.environ['GG_WORK'].rstrip('/')+'/'; d=np.load(W+'girl.npz'); N=['face','neck','hair','belt','top','skirt','hem','leg','shinR','footR','shinL','footL','armR','armL']; T=dict(face=30000,neck=4000,hair=110000,belt=1500,top=36000,leg=16000,shinR=4000,footR=16000,shinL=4000,footL=16000,armR=14000,armL=14000); out=dict(skirt=d['skirt'][::4,::4],skirtc=d['c5'].reshape(d['skirt'].shape)[::4,::4],hemc=d['c6'][0]); bpy.ops.wm.read_factory_settings(use_empty=True)
for i,n in enumerate(N):
    v,f,c=d[f'v{i}'],d[f'f{i}'],d[f'c{i}']; print(n,len(f),v.min(0).round(3),v.max(0).round(3))
    if n not in T: continue
    m=bpy.data.meshes.new(n); m.vertices.add(len(v)); m.vertices.foreach_set('co',v.ravel()); m.loops.add(f.size); m.loops.foreach_set('vertex_index',f.ravel()); m.polygons.add(len(f)); m.polygons.foreach_set('loop_start',np.arange(0,f.size,3,dtype=np.int32)); m.update(calc_edges=True); a=m.color_attributes.new('c','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.c_[c,np.ones(len(c))].astype(np.float32).ravel())
    o=bpy.data.objects.new(n,m); bpy.context.scene.collection.objects.link(o); q=o.modifiers.new('d','DECIMATE'); q.ratio=min(1,T[n]/len(f)); q.use_collapse_triangulate=True; r=o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh(); k=len(r.vertices); V=np.empty(k*3,np.float32); r.vertices.foreach_get('co',V); F=np.empty(len(r.polygons)*3,np.int32); r.polygons.foreach_get('vertices',F); C=np.empty(k*4,np.float32); r.color_attributes['c'].data.foreach_get('color',C); out[n+'_v'],out[n+'_f'],out[n+'_c']=V.reshape(-1,3),F.reshape(-1,3),C.reshape(-1,4)[:,:3]
np.savez(W+'lite.npz',**out)
