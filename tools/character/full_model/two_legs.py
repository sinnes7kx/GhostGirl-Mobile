import os
import bpy,bmesh,numpy as np,sys,math
from mathutils import Matrix,Vector
from scipy.ndimage import gaussian_filter
S=os.environ['GG_WORK'].rstrip('/')+'/'; bpy.ops.wm.read_factory_settings(use_empty=True); bpy.ops.import_scene.gltf(filepath=os.environ['GG_GLB'])
o=[o for o in bpy.data.objects if o.type=='MESH'][0]; W=o.matrix_world.copy(); me=o.data; me.transform(W); o.parent=None; o.matrix_world=Matrix(); mat=me.materials[0]
LO,HI=-.70,-.16; Z=[-.72,-.68,-.64,-.6,-.56,-.52,-.48,-.44,-.4,-.36,-.32,-.28,-.24,-.2,-.16]
FR=[(.01,-.03),(.01,-.02),(0,-.02),(0,-.015),(-.01,-.015),(-.015,-.015),(-.015,-.015),(-.02,-.03),(-.03,-.045),(-.02,-.05),(-.03,-.05),(-.03,-.05),(-.045,-.045),(-.05,-.01),(-.06,0)]
MI=[(0,.08),(.01,.08),(.025,.08),(.035,.085),(.035,.085),(.035,.085),(.05,.07),(.055,.06),(.055,.04),(.055,.025),(.055,.02),(.06,.02),(.06,.02),(.08,.01),(.08,.01)]
BK=[(.03,.17),(.01,.165),(0,.165),(0,.16),(-.01,.155),(-.015,.145),(-.02,.14),(-.02,.125),(-.02,.11),(-.025,.085),(-.03,.08),(-.03,.07),(-.05,.05),(-.05,.03),(-.06,.0)]
C=lambda T,z: np.array([np.interp(z,Z,[p[i] for p in T]) for i in (0,1)])
# texture sampler
node=[n for n in mat.node_tree.nodes if n.type=='TEX_IMAGE' and any(l.to_socket.name=='Base Color' for l in n.outputs[0].links)]; node=node[0] if node else [n for n in mat.node_tree.nodes if n.type=='TEX_IMAGE'][0]; im=node.image; iw,ih=im.size; px=np.empty(iw*ih*im.channels,np.float32); im.pixels.foreach_get(px); px=px.reshape(ih,iw,-1)
mp=[n for n in mat.node_tree.nodes if n.type=='MAPPING']; sc=np.array(mp[0].inputs['Scale'].default_value[:2]) if mp else np.ones(2); of=np.array(mp[0].inputs['Location'].default_value[:2]) if mp else np.zeros(2); print('map',sc,of,im.name,(iw,ih))
bm=bmesh.new(); bm.from_mesh(me); bmesh.ops.remove_doubles(bm,verts=bm.verts,dist=1e-5); uvl=bm.loops.layers.uv.active
bm.faces.ensure_lookup_table(); T=np.array([[l.vert.co[:] for l in f.loops] for f in bm.faces]); U=np.array([[l[uvl].uv[:] for l in f.loops] for f in bm.faces]); N=64; M=68; zs=np.linspace(LO,HI,M); ang=np.linspace(-np.pi,np.pi,N,endpoint=False)
lofts=[]
R=np.full((2,M,N),np.nan); K=np.full((2,M,N,3),np.nan)
for a,z in enumerate(zs):
    d=T[:,:,2]-z-1.3e-7; k=(d.min(1)<0)&(d.max(1)>0); P=[]; Q=[]
    for t,u,e in zip(T[k],U[k],d[k]):
        s=[(t[i]+(t[j]-t[i])*(e[i]/(e[i]-e[j])),u[i]+(u[j]-u[i])*(e[i]/(e[i]-e[j]))) for i,j in ((0,1),(1,2),(2,0)) if e[i]*e[j]<0]
        for w in np.linspace(0,1,9): P.append((s[0][0]*(1-w)+s[1][0]*w)[:2]); Q.append(s[0][1]*(1-w)+s[1][1]*w)
    P,Q=np.array(P),np.array(Q); cs=[C(FR,z),C(MI,z),C(BK,z)]; D=np.stack([np.linalg.norm(P-c,axis=1) for c in cs],1); near=D.argmin(1)
    if z>-.215: near=np.where(D[:,0]<=D[:,1],0,1); D=D
    qq=Q*sc+of; col=px[np.clip((qq[:,1]%1*ih).astype(int),0,ih-1),np.clip((qq[:,0]%1*iw).astype(int),0,iw-1),:3]
    for g in (0,1):
        m=(near==g)&(D[:,g]<.135); p=P[m]-cs[g]; r=np.hypot(*p.T); th=np.arctan2(p[:,1],p[:,0])
        for b in range(N):
            w=np.abs(np.angle(np.exp(1j*(th-ang[b]))))<.055
            if w.any(): R[g,a,b]=np.median(r[w]); K[g,a,b]=np.median(col[m][w],0)
        # samples pulled in toward a neighbour's crease are not real leg surface
        med=np.nanmedian(R[g,a]); toward=[np.arctan2(*(cs[h]-cs[g])[::-1]) for h in range(3) if h!=g and np.linalg.norm(cs[h]-cs[g])<med*2.15 and not (z>-.215)]
        for t0 in toward: R[g,a,np.abs(np.angle(np.exp(1j*(ang-t0))))<.85]=np.nan
for g in (0,1):
    for a in range(M):
        ok=~np.isnan(R[g,a]); n=np.r_[ang[ok]-2*np.pi,ang[ok],ang[ok]+2*np.pi]; R[g,a]=np.interp(ang,n,np.tile(R[g,a][ok],3)); K[g,a]=np.stack([np.interp(ang,n,np.tile(K[g,a][ok,c],3)) if ok.any() else 0 for c in range(3)],1)
    s=gaussian_filter(R[g],(2.2,2.2),mode=('nearest','wrap')); w=np.clip((zs-LO)/.05,0,1)[:,None]; R[g]=R[g]*(1-w)+s*w; K[g]=gaussian_filter(K[g],(2,2,0),mode=('nearest','wrap','nearest'))
print('coverage ok',np.isfinite(R).all(),R.min().round(3),R.max().round(3))
# cut the band out, and the rear foot
for z in (LO,HI): bmesh.ops.bisect_plane(bm,geom=bm.verts[:]+bm.edges[:]+bm.faces[:],plane_co=(0,0,z),plane_no=(0,0,1),dist=1e-7)
def island(seed,test):
    S0={seed}; st=[seed]
    while st:
        f=st.pop()
        for e in f.edges:
            for h in e.link_faces:
                if h not in S0 and test(h): S0.add(h); st.append(h)
    return S0
cen=lambda f:f.calc_center_median(); mid=lambda f: LO<cen(f).z<HI; low=lambda f: cen(f).z<LO
bm.faces.ensure_lookup_table(); s1=[f for f in bm.faces if mid(f) and abs(cen(f).z+.5)<.05][0]; rm=island(s1,mid); s2=max((f for f in bm.faces if low(f)),key=lambda f:cen(f).y); rm|=island(s2,low); print('removed',len(rm),'of',len(bm.faces)); bmesh.ops.delete(bm,geom=list(rm),context='FACES')
# weld the new legs on: exact ring of the ankle below, open under the skirt above
g2=bpy.data.images.new('legs',N*8,M*4); 
tex=np.ones((M*4,N*8,4),np.float32)
for g in (0,1):
    KK=np.c_['1',K[g],K[g][:,:1]]; ii=np.linspace(0,M-1,M*4); jj=np.linspace(0,N,N*4); from scipy.ndimage import map_coordinates
    G=np.meshgrid(ii,jj,indexing='ij'); tex[:,g*N*4:(g+1)*N*4,:3]=np.stack([map_coordinates(KK[...,c],G,order=1) for c in range(3)],-1)
g2.pixels.foreach_set(tex.ravel()); g2.pack(); m2=bpy.data.materials.new('Legs'); m2.use_nodes=True; t=m2.node_tree.nodes.new('ShaderNodeTexImage'); t.image=g2; b2=m2.node_tree.nodes['Principled BSDF']; m2.node_tree.links.new(t.outputs[0],b2.inputs['Base Color']); b1=[n for n in mat.node_tree.nodes if n.type=='BSDF_PRINCIPLED'][0]
for k in ('Roughness','Metallic'): b2.inputs[k].default_value=b1.inputs[k].default_value if not b1.inputs[k].links else (.9 if k=='Roughness' else 0)
me.materials.append(m2)
for g,TT in enumerate((FR,MI)):
    vs=[[bm.verts.new((C(TT,z)[0]+R[g,a,b]*math.cos(ang[b]),C(TT,z)[1]+R[g,a,b]*math.sin(ang[b]),z)) for b in range(N)] for a,z in enumerate(zs)]
    for a in range(M-1):
        for b in range(N):
            f=bm.faces.new((vs[a][b],vs[a][(b+1)%N],vs[a+1][(b+1)%N],vs[a+1][b])); f.material_index=len(me.materials)-1; f.smooth=True
            for l,(i,j) in zip(f.loops,((a,b),(a,b+1),(a+1,b+1),(a+1,b))): l[uvl].uv=((g*.5+(.02+.96*j/N)*.5),(.02+.96*i/(M-1)))
for f in bm.faces: f.smooth=True
bm.to_mesh(me); bm.free(); me.update()
if me.has_custom_normals:
    bpy.context.view_layer.objects.active=o; bpy.ops.mesh.customdata_custom_splitnormals_clear()
for x in [x for x in bpy.data.objects if x.type=='EMPTY']: bpy.data.objects.remove(x)
o.name='ghost_girl_two_legs'; bpy.ops.export_scene.gltf(filepath=S+'ghost_girl_two_legs.glb',export_format='GLB')
