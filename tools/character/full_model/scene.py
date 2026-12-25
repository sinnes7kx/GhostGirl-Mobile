import numpy as np, bpy, math
from mathutils import Vector
def mesh(name,v,f,c,smooth=True):
    me=bpy.data.meshes.new(name); me.vertices.add(len(v)); me.vertices.foreach_set('co',np.asarray(v,np.float32).ravel()); me.loops.add(f.size); me.loops.foreach_set('vertex_index',np.asarray(f,np.int32).ravel()); me.polygons.add(len(f)); me.polygons.foreach_set('loop_start',np.arange(0,f.size,3,dtype=np.int32)); me.update(calc_edges=True)
    me.polygons.foreach_set('use_smooth',np.full(len(f),smooth)); a=me.color_attributes.new('c','FLOAT_COLOR','POINT'); a.data.foreach_set('color',np.c_[np.asarray(c)**2.2,np.ones(len(c))].astype(np.float32).ravel())
    o=bpy.data.objects.new(name,me); bpy.context.scene.collection.objects.link(o); m=bpy.data.materials.new('m'); m.use_nodes=True; n=m.node_tree.nodes; q=n.new('ShaderNodeVertexColor'); q.name='Color Attribute'; q.layer_name='c'; b=n['Principled BSDF']; m.node_tree.links.new(q.outputs[0],b.inputs['Base Color']); b.inputs['Roughness'].default_value=.62; ge=n.new('ShaderNodeNewGeometry'); mu=n.new('ShaderNodeMath'); mu.operation='MULTIPLY'; mu.inputs[1].default_value=.20; m.node_tree.links.new(ge.outputs['Backfacing'],mu.inputs[0]); m.node_tree.links.new(mu.outputs[0],b.inputs['Emission Strength']); m.node_tree.links.new(q.outputs[0],b.inputs['Emission Color']); me.materials.append(m); return o
def start():
    bpy.ops.wm.read_factory_settings(use_empty=True); s=bpy.context.scene; s.render.engine='CYCLES'; s.cycles.samples=12; s.cycles.use_denoising=True; s.view_settings.view_transform='Standard'; s.render.film_transparent=True; s.render.use_persistent_data=True
    w=bpy.data.worlds.new('w'); s.world=w; w.use_nodes=True; w.node_tree.nodes['Background'].inputs[0].default_value=(.62,.66,.85,1); w.node_tree.nodes['Background'].inputs[1].default_value=.5
    for e,d,c in ((2.0,(-.5,-1,.9),(1,.97,.95)),(1.1,(.9,.7,.6),(.7,.78,1))): l=bpy.data.objects.new('l',bpy.data.lights.new('l','SUN')); l.data.energy=e; l.data.angle=.3; l.data.color=c; l.rotation_euler=Vector(d).to_track_quat('Z','Y').to_euler(); s.collection.objects.link(l)
    c=bpy.data.objects.new('c',bpy.data.cameras.new('c')); s.collection.objects.link(c); s.camera=c; c.data.type='ORTHO'; return s
def lights(a):                                                # they stay with the camera when it goes around her
    import mathutils
    for l in bpy.data.objects:
        if l.type=='LIGHT': l['q']=l.get('q') or list(l.rotation_euler.to_quaternion()); l.rotation_mode='QUATERNION'; l.rotation_quaternion=mathutils.Quaternion((0,0,1),a)@mathutils.Quaternion(l['q'])


def shot(path,at,scale,yaw,w,h,pitch=.05,near=None):          # near: only what lies in front of this point
    s=bpy.context.scene; a=math.radians(yaw); D=Vector((math.sin(a),-math.cos(a),pitch)); c=s.camera; c.location=Vector(at)+D*4; c.rotation_euler=(-D).to_track_quat('-Z','Y').to_euler(); c.data.ortho_scale=scale; c.data.clip_end=100 if near is None else (Vector(at)+D*4-Vector(near)).dot(D.normalized()); s.render.resolution_x=w; s.render.resolution_y=h; s.render.filepath=path; bpy.ops.render.render(write_still=True)
