"""export_glb.py OUT.glb [CLIP FRAME]   writes the finished character, standing still, with named parts."""
import sys
import numpy as np
import animate as A, scene, bpy
out = sys.argv[1]; clip = sys.argv[2] if len(sys.argv) > 2 else 'idle'; i = int(sys.argv[3]) if len(sys.argv) > 3 else 0
g, P, st = A.loop(clip); scene.start(); S = g.shape(P[i], st[i])
for o in list(bpy.data.objects): bpy.data.objects.remove(o)
for name, keys in dict(Hair=['hair'], Dress=['top', 'belt', 'skirt', 'hem'], Head=['face', 'lash'], Body=['neck', 'legR', 'legL', 'armR', 'armL']).items():
    V, F, C, n = [], [], [], 0
    for k in keys: v, f, c = S[k]; V.append(v); F.append(f + n); C.append(c); n += len(v)
    V, F, C = map(np.concatenate, (V, F, C)); V = V - [0, 0, A.M.FLOOR]; me = bpy.data.meshes.new(name); me.from_pydata(V.tolist(), [], F.tolist()); me.shade_smooth()
    lin = np.where(C <= .04045, C / 12.92, ((np.clip(C, 0, 1) + .055) / 1.055) ** 2.4); a = me.color_attributes.new('Color', 'FLOAT_COLOR', 'POINT'); a.data.foreach_set('color', np.c_[lin, np.ones(len(lin))].astype('f').ravel())
    m = bpy.data.materials.new(name); m.use_nodes = True; m.use_backface_culling = False; t = m.node_tree; b = t.nodes['Principled BSDF']; q = t.nodes.new('ShaderNodeVertexColor'); q.layer_name = 'Color'; t.links.new(q.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .7
    me.materials.append(m); o = bpy.data.objects.new(name, me); bpy.context.scene.collection.objects.link(o)
bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_vertex_color='MATERIAL')
