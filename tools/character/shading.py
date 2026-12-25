"""Soft moonlit 3D shading that keeps the model's own silver colours."""
import bpy


def soft(name, image=None, normal=None, rim=.22, rough=.55, hollow=False):
    m = bpy.data.materials.new(name); m.use_nodes = True; t = m.node_tree; b = t.nodes['Principled BSDF']; b.inputs['Roughness'].default_value = rough; b.inputs['Specular IOR Level'].default_value = .35
    if image:
        n = t.nodes.new('ShaderNodeTexImage'); n.image = image
    else:
        n = t.nodes.new('ShaderNodeVertexColor'); n.layer_name = 'c'
    src = n.outputs[0]
    if normal:                                                    # the model's fine strands
        q = t.nodes.new('ShaderNodeTexImage'); q.image = normal; k = t.nodes.new('ShaderNodeNormalMap'); k.inputs[0].default_value = 1.
        t.links.new(q.outputs[0], k.inputs[1]); t.links.new(k.outputs[0], b.inputs['Normal'])
    lw = t.nodes.new('ShaderNodeLayerWeight'); lw.inputs[0].default_value = .30; pw = t.nodes.new('ShaderNodeMath'); pw.operation = 'MULTIPLY'; pw.inputs[1].default_value = rim
    t.links.new(lw.outputs['Facing'], pw.inputs[0]); t.links.new(src, b.inputs['Base Color']); t.links.new(src, b.inputs['Emission Color']); t.links.new(pw.outputs[0], b.inputs['Emission Strength'])
    if hollow:                                                    # empty sockets take no light at all
        bw = t.nodes.new('ShaderNodeRGBToBW'); r = t.nodes.new('ShaderNodeMapRange'); r.inputs[1].default_value = .045; r.inputs[2].default_value = .16
        void = t.nodes.new('ShaderNodeEmission'); void.inputs[0].default_value = (0, 0, 0, 1); mix = t.nodes.new('ShaderNodeMixShader'); end = t.nodes['Material Output']
        t.links.new(src, bw.inputs[0]); t.links.new(bw.outputs[0], r.inputs[0]); t.links.new(r.outputs[0], mix.inputs[0]); t.links.new(void.outputs[0], mix.inputs[1]); t.links.new(b.outputs[0], mix.inputs[2]); t.links.new(mix.outputs[0], end.inputs[0])
    return m
