"""Hand-painted anime shading: soft-edged two-tone light, coloured shadows, moonlit rim, ink line."""
import bpy


class Graph:
    """Just enough sugar to write node maths as expressions."""
    def __init__(self, name):
        self.m = bpy.data.materials.new(name); self.m.use_nodes = True; self.t = self.m.node_tree; self.t.nodes.clear()

    def node(self, kind, *inputs, out=0, **props):
        n = self.t.nodes.new('ShaderNode' + kind)
        for k, v in props.items(): setattr(n, k, v)
        for i, v in enumerate(inputs):
            if v is None: continue
            if isinstance(v, bpy.types.NodeSocket): self.t.links.new(v, n.inputs[i])
            else: n.inputs[i].default_value = v
        return n.outputs[out]

    def math(self, op, a, b=0., c=0.): return self.node('Math', a, b, c, operation=op)
    def add(self, a, b): return self.math('ADD', a, b)
    def mul(self, a, b): return self.math('MULTIPLY', a, b)
    def step(self, x, lo, hi): return self.node('MapRange', x, lo, hi, 0., 1., interpolation_type='SMOOTHSTEP')
    def dot(self, a, b): return self.node('VectorMath', a, tuple(b), operation='DOT_PRODUCT', out='Value')
    def mix(self, t, a, b, blend='MIX'): return self.node('MixRGB', t, a, b, blend_type=blend)


def rgb(c): return (*[float(x) for x in c], 1.)


def painted(name, key, rim, shade, deep, base=None, image=None, normal=None, tint=None, shine=None, edge=(.02, .20), blush=None):
    """key/rim: directions towards the lights. shade/deep: colours the shadows are multiplied by."""
    g = Graph(name)
    if image: src = g.node('TexImage', None, image=image)
    else: src = g.node('VertexColor', layer_name='c')
    seen = g.step(g.node('RGBToBW', src), .045, .16) if blush is not None else None      # the hollow sockets
    if tint: src = g.mix(g.mul(g.step(g.node('RGBToBW', src), .10, .35), tint[1]), src, rgb(tint[0]))     # never the eyes
    n = g.node('NewGeometry', out='Normal')
    if normal: n = g.node('NormalMap', normal[1], g.node('TexImage', None, image=normal[0]))
    lit = g.step(g.dot(n, key), *edge)
    ao = g.node('AmbientOcclusion', None, .11, samples=16, out='AO'); near = g.step(ao, .22, .80)
    lit = g.mul(lit, near)
    if shine:                                                     # hair: strands, moonlit tips and the ring of light
        rest = g.node('Attribute', attribute_name='rest', out='Vector')
        fine = g.node('TexNoise', g.node('VectorMath', rest, (70., 70., 2.2), operation='MULTIPLY'), None, 1.0, 2.)
        wide = g.node('TexNoise', g.node('VectorMath', rest, (24., 24., 1.2), operation='MULTIPLY'), None, 1.0, 1.)
        z = g.node('SeparateXYZ', rest, out='Z')
        src = g.mix(g.step(z, .52, .20), src, rgb(shine[1]))
        src = g.mix(g.mul(g.step(fine, .52, .66), .30), src, rgb(shine[2]))
        lit = g.mul(lit, g.add(.55, g.mul(g.step(wide, .36, .52), .45)))
        at = g.add(z, g.mul(g.add(wide, -.5), .10)); at = g.add(at, g.mul(g.add(fine, -.5), .022))
        ring = g.mul(g.step(at, shine[3] - .030, shine[3] - .012), g.step(at, shine[3] + .030, shine[3] + .010))
        ring = g.mul(ring, g.step(g.dot(n, key), -.05, .35))
    dark = g.mix(g.step(ao, .12, .55), src, src); dark = g.mix(1., src, g.mix(near, rgb(deep), rgb(shade)), 'MULTIPLY')
    col = g.mix(lit, dark, src)
    warm = g.mul(g.step(g.dot(n, key), edge[1] + .55, edge[1]), .34); col = g.mix(g.mul(warm, lit), col, g.mix(1., src, rgb(shade), 'MULTIPLY'))     # a soft half-tone before the terminator
    if shine: col = g.mix(ring, col, rgb(shine[0]))
    if blush is not None:
        uv = g.node('Attribute', attribute_name='blush', out='Fac'); col = g.mix(g.mul(g.mul(uv, .60), g.step(g.node('RGBToBW', src), .10, .35)), col, rgb(blush))
    facing = g.node('LayerWeight', .5, out='Facing')
    glow = g.mul(g.step(facing, .62, .86), g.step(g.dot(n, rim), .05, .45))
    col = g.mix(g.mul(glow, .75), col, (.62, .72, 1., 1.), 'SCREEN')
    if seen: col = g.mix(seen, (.0004, .0002, .0008, 1.), col)
    g.t.links.new(g.node('Emission', col, 1.), g.node_out())
    return g.m


def _out(self):
    n = self.t.nodes.new('ShaderNodeOutputMaterial'); return n.inputs[0]


Graph.node_out = _out


def ink(name, color):
    """For an outward-grown shell: only its far side shows, as a line around the shape."""
    g = Graph(name); back = g.node('NewGeometry', out='Backfacing')
    g.t.links.new(g.node('MixShader', back, g.node('BsdfTransparent'), g.node('Emission', rgb(color), 1.)), g.node_out())
    return g.m
