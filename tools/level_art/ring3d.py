"""The hook ring and its chain in real 3D, polished silver: python3 tools/level_art/ring3d.py OUT_DIR [ring|chain]
Shape and colour follow the cleaned painting (art/weighed_door/painted_ring). ring_turn.png holds the ring at 24
angles over half a turn, 6 across; it looks the same from behind, so the half turn repeats. ring.png is the front."""
import bpy, sys, math, os
import numpy as np
from mathutils import Vector
from PIL import Image
OUT = sys.argv[1]; WHAT = sys.argv[2] if len(sys.argv) > 2 else 'all'; TURNS, ACROSS = 24, 6; TMP = OUT + '/ring3d_tmp'; os.makedirs(TMP, exist_ok=True)


def fresh(w, h, res):                                            # one unit is 100 px of the painting
    bpy.ops.wm.read_factory_settings(use_empty=True); sc = bpy.context.scene; m = bpy.data.materials.new('metal'); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; b = n['Principled BSDF']; b.inputs['Base Color'].default_value = (.70, .72, .80, 1); b.inputs['Metallic'].default_value = 1; b.inputs['Roughness'].default_value = .20
    # Old silver: dark where links rub shoulders and polish never reaches, worn bright on the outside, never mirror smooth.
    def node(kind, **v):
        q = n.new(kind)
        for key, value in v.items(): q.inputs[key].default_value = value
        return q
    spot = node('ShaderNodeTexNoise', Scale=7, Detail=8, Roughness=.62); fine = node('ShaderNodeTexNoise', Scale=60, Detail=4); ao = node('ShaderNodeAmbientOcclusion', Distance=.14); ao.samples = 8
    tarnish = n.new('ShaderNodeMath'); tarnish.operation = 'MULTIPLY'; l.new(ao.outputs['AO'], tarnish.inputs[0]); wear = n.new('ShaderNodeMapRange'); wear.inputs['From Min'].default_value = .34; wear.inputs['From Max'].default_value = .62; wear.inputs['To Min'].default_value = .55; l.new(spot.outputs['Fac'], wear.inputs['Value']); l.new(wear.outputs['Result'], tarnish.inputs[1])
    tone = n.new('ShaderNodeValToRGB'); e = tone.color_ramp.elements; e[0].position = .28; e[0].color = (.035, .03, .05, 1); e[1].position = .95; e[1].color = (.50, .51, .57, 1); k = e.new(.62); k.color = (.21, .20, .26, 1); l.new(tarnish.outputs[0], tone.inputs['Fac']); l.new(tone.outputs['Color'], b.inputs['Base Color'])
    rough = n.new('ShaderNodeMapRange'); rough.inputs['To Min'].default_value = .52; rough.inputs['To Max'].default_value = .30; l.new(tarnish.outputs[0], rough.inputs['Value']); l.new(rough.outputs['Result'], b.inputs['Roughness'])
    k = node('ShaderNodeBump', Strength=.28, Distance=.012); l.new(fine.outputs['Fac'], k.inputs['Height']); l.new(k.outputs['Normal'], b.inputs['Normal'])
    w0 = bpy.data.worlds.new('w'); sc.world = w0; w0.use_nodes = True; n, l = w0.node_tree.nodes, w0.node_tree.links; g = n.new('ShaderNodeTexGradient'); q = n.new('ShaderNodeTexCoord'); mp = n.new('ShaderNodeMapping'); mp.inputs['Rotation'].default_value = (0, math.radians(90), 0); r = n.new('ShaderNodeValToRGB'); mp.inputs['Location'].default_value = (.5, 0, 0); mp.inputs['Scale'].default_value = (.5, .5, .5)
    l.new(q.outputs['Generated'], mp.inputs['Vector']); l.new(mp.outputs['Vector'], g.inputs['Vector']); l.new(g.outputs['Fac'], r.inputs['Fac']); l.new(r.outputs['Color'], n['Background'].inputs['Color']); e = r.color_ramp.elements; e[0].position = .30; e[0].color = (.045, .03, .07, 1); e[1].position = .85; e[1].color = (.50, .46, .62, 1)
    def area(at, sx, sy, power, color):
        d = bpy.data.lights.new('l', 'AREA'); d.shape = 'RECTANGLE'; d.size = sx; d.size_y = sy; d.energy = power; d.color = color; o = bpy.data.objects.new('l', d); bpy.context.collection.objects.link(o); o.location = at; o.rotation_euler = (-Vector(at)).to_track_quat('-Z', 'Y').to_euler()
    area((-3.2, -4.2, 4.2), 2.6, 1.6, 520, (1, .98, 1)); area((4.2, -2.6, .6), .8, 3.2, 120, (.78, .74, 1)); area((-4, -2, -2.5), 1.2, 1.2, 60, (.86, .72, .92)); area((0, 3, 3.5), 4, 1, 160, (.8, .75, 1))
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); bpy.context.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = max(w, h) / 100; cam.location = (0, -8, 0); cam.rotation_euler = (math.pi / 2, 0, 0)
    r = sc.render; r.engine = 'CYCLES'; sc.cycles.samples = 64; sc.cycles.use_denoising = False; sc.cycles.max_bounces = 5; r.threads_mode = 'FIXED'; r.threads = 2; r.film_transparent = True; r.resolution_x = round(w * res); r.resolution_y = round(h * res); r.use_persistent_data = True; sc.view_settings.view_transform = 'Standard'; r.image_settings.color_mode = 'RGBA'; return sc, m


def tube(points, r, m, closed=False, parent=None):
    c = bpy.data.curves.new('c', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 8; s = c.splines.new('POLY'); s.points.add(len(points) - 1); s.use_cyclic_u = closed; s.use_smooth = True
    for p, q in zip(s.points, points): p.co = (*q, 1)
    c.use_fill_caps = True; o = bpy.data.objects.new('c', c); bpy.context.collection.objects.link(o); c.materials.append(m); o.parent = parent; return o


def shot(sc, name): sc.render.filepath = f'{TMP}/{name}.png'; bpy.ops.render.render(write_still=True); return np.asarray(Image.open(sc.render.filepath)).astype(np.float32) / 255


def small(a, k): p = np.dstack([a[..., :3] * a[..., 3:], a[..., 3:]]); h, w = p.shape[0] // k, p.shape[1] // k; p = p[:h * k, :w * k].reshape(h, k, w, k, 4).mean((1, 3)); return np.dstack([p[..., :3] / np.maximum(p[..., 3:], 1e-4), p[..., 3]])


def save(a, name): Image.fromarray((np.clip(a, 0, 1) * 255 + .5).astype('uint8')).save(f'{OUT}/{name}', optimize=True); print(name, a.shape[1], a.shape[0], flush=True)


def ring():
    sc, m = fresh(272, 284, .62 * 2); hub = bpy.data.objects.new('hub', None); bpy.context.collection.objects.link(hub); cz = -.10; R, r = 1.0, .20; ang = [i * math.tau / 160 for i in range(160)]
    tube([(R * math.cos(a), 0, cz + R * math.sin(a)) for a in ang], r, m, True, hub)
    for off, rad, wide in ((0, .245, .10), (-.17, .262, .035), (.17, .262, .035)):              # the collar round the top of the ring
        a0 = math.pi / 2 - off; tube([(R * math.cos(a0 + d), 0, cz + R * math.sin(a0 + d)) for d in np.linspace(-wide, wide, 9)], rad, m, False, hub)
    bail = [(.205 * math.cos(a), 0, cz + R + .17 + (.24 * math.sin(a) if a <= math.pi else 0)) for a in np.linspace(0, math.pi, 24)]; tube([(.235, 0, cz + R + .05)] + bail + [(-.235, 0, cz + R + .05)], .052, m, False, hub)
    cells = []
    for i in range(TURNS): hub.rotation_euler = (0, 0, i * math.pi / TURNS); cells.append(small(shot(sc, f'r{i}'), 2))
    h, w = cells[0].shape[:2]; at = np.zeros((h * (TURNS // ACROSS), w * ACROSS, 4), np.float32)
    for i, c in enumerate(cells): y, x = i // ACROSS * h, i % ACROSS * w; at[y:y + h, x:x + w] = c
    save(at, 'ring_turn.png'); save(cells[0], 'ring.png')


def chain(links=6):
    W, H = 80, 368; sc, m = fresh(W, H, 4); P = H / 100 / links
    def link(z, turn, half, bend, r):
        c, s = math.cos(turn), math.sin(turn); pts = []
        for a in np.linspace(0, math.tau, 48, endpoint=False): x = bend * math.cos(a); q = bend * math.sin(a) + (half if math.sin(a) >= 0 else -half); pts.append((x * c, x * s, z + q))
        tube(pts, r, m, True)
    lean = [3, -4, 5, -2, 2, -5]                                 # no two hang quite alike, yet the picture repeats
    for i in range(-2, links + 2): z = H / 200 - (i + .5) * P; q = lean[i % links]; link(z, math.radians(20 + 2 * q), .150, .118, .034); link(z + P / 2, math.radians(76 + 2 * q), .150, .118, .034)
    save(small(shot(sc, 'chain'), 4), 'chain.png')


if WHAT != 'ring': chain()
if WHAT != 'chain': ring()
