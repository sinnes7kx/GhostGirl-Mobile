import os
import bpy,bmesh,numpy as np
from mathutils import Matrix
S=os.environ['GG_WORK'].rstrip('/')+'/'; L=np.load(os.environ['GG_SEG'])['lab']; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.environ['GG_GLB'])
o=[o for o in bpy.data.objects if o.type=='MESH'][0]; W=o.matrix_world.copy(); me=o.data; me.transform(W); o.parent=None; o.matrix_world=Matrix(); im=[i for i in bpy.data.images if i.size[0]][0]; w,h=im.size; px=np.empty(w*h*im.channels,np.float32); im.pixels.foreach_get(px); px=px.reshape(h,w,-1)[...,:3]
m=np.array([p.center[:] for p in me.polygons]); x,y,z=m.T; ax=abs(x); xb=np.interp(z,[-.12,-.05,0,.1,.2,.3,.47],[.235,.235,.222,.186,.150,.122,.118])
sx=np.interp(z,[.10,.15,.20,.24,.30,.35,.47],[-.232,-.205,-.185,-.172,-.160,-.150,-.145]); sy=np.interp(z,[.12,.2,.3,.47],[.022,.040,.060,.062]); SETS=dict(hair=(L==1,3),face=((L==2),4),neck=((L==0)&(ax<.075)&(z>.545)&(z<.72),3),arm=((L==0)&(ax>xb)&(z>-.14)&(z<.475)&(y>-.09+0*z)&(y>np.interp(z,[0,.2,.3],[-.13,-.06,.0]))&(x<0)&((z<.13)|(np.hypot(x-sx,y-sy)<.056)),3))
out={}
for n,(k,lv) in SETS.items():
    bm=bmesh.new(); bm.from_mesh(me); bm.faces.ensure_lookup_table(); bmesh.ops.delete(bm,geom=[bm.faces[i] for i in np.flatnonzero(~k)],context='FACES'); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=2e-5)
    if n=='arm':      # keep the two arms, drop scraps of skirt
        seen=set(); isl=[]
        for f in bm.faces:
            if f in seen: continue
            st=[f]; seen.add(f); q=[]
            while st:
                a=st.pop(); q.append(a)
                for e in a.edges:
                    for b in e.link_faces:
                        if b not in seen: seen.add(b); st.append(b)
            isl.append(q)
        isl.sort(key=len,reverse=True); print('islands',[(len(q),[round(c,2) for c in q[0].calc_center_median()]) for q in isl[:8]]); bmesh.ops.delete(bm,geom=[f for q in isl[1:] for f in q],context='FACES')
    q=bpy.data.meshes.new(n); bm.to_mesh(q); b=bpy.data.objects.new(n,q); bpy.context.scene.collection.objects.link(b); s=b.modifiers.new('s','SUBSURF'); s.levels=lv; s.boundary_smooth='PRESERVE_CORNERS'; b.modifiers.new('t','TRIANGULATE'); r=b.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    V=np.empty(len(r.vertices)*3,np.float32); r.vertices.foreach_get('co',V); V=V.reshape(-1,3); F=np.empty(len(r.loops),np.int32); r.loops.foreach_get('vertex_index',F); U=np.empty(len(r.loops)*2,np.float32); r.uv_layers[0].data.foreach_get('uv',U); U=U.reshape(-1,2)*[15.98021698,15.99585247]+[.000244,-14.9960966]
    u,t=(U[:,0]%1)*w-.5,(U[:,1]%1)*h-.5; i,j=np.floor(u).astype(int),np.floor(t).astype(int); a,c=(u-i)[:,None],(t-j)[:,None]; g=lambda i,j: px[np.clip(j,0,h-1),np.clip(i,0,w-1)]; col=(g(i,j)*(1-a)+g(i+1,j)*a)*(1-c)+(g(i,j+1)*(1-a)+g(i+1,j+1)*a)*c
    cnt=np.bincount(F,minlength=len(V))[:,None]; C=np.stack([np.bincount(F,col[:,k],len(V)) for k in range(3)],1)/cnt; out[n+'_v'],out[n+'_f'],out[n+'_c']=V,F.reshape(-1,3),C; print(n,len(V),V.min(0).round(3),V.max(0).round(3),np.percentile(C.mean(1),[5,50,95]).round(2),np.median(C,0).round(2),im.colorspace_settings.name)
np.savez(S+'oldgirl.npz',**out)
