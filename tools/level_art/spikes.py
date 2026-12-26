"""The wrought-iron spikes of the Weighed Door's pit, as real iron: python3 tools/level_art/spikes.py OUT_DIR
Two rows: spikes_back.png (further away, lost in the dark) and spikes_front.png (close to the screen)."""
import bpy, sys, math, random
from mathutils import Vector
OUT = sys.argv[1]; PX = 100                                      # one unit is 100 px of the room


def mat(name, color, rough, metal=1., bump=.0):
    m = bpy.data.materials.new(name); m.use_nodes = True; n = m.node_tree.nodes; b = n['Principled BSDF']; b.inputs['Base Color'].default_value = (*color, 1); b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    if bump:
        t = n.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value = 26; t.inputs['Detail'].default_value = 6; k = n.new('ShaderNodeBump'); k.inputs['Strength'].default_value = bump; k.inputs['Distance'].default_value = .02; l = m.node_tree.links; l.new(t.outputs['Fac'], k.inputs['Height']); l.new(k.outputs['Normal'], b.inputs['Normal'])
    return m


def lathe(profile, sides, m, at, lean, turn=0., smooth=False):
    v, f = [], []
    for z, r in profile:
        for i in range(sides): a = turn + i * math.tau / sides; v.append((r * math.cos(a), r * math.sin(a), z))
    for j in range(len(profile) - 1):
        for i in range(sides): a, b = j * sides + i, j * sides + (i + 1) % sides; f.append((a, b, b + sides, a + sides))
    f.append(tuple(range((len(profile) - 1) * sides, len(profile) * sides))); me = bpy.data.meshes.new('s'); me.from_pydata(v, [], f); me.update(); o = bpy.data.objects.new('s', me); bpy.context.collection.objects.link(o); o.location = at; o.rotation_euler = lean; me.materials.append(m)
    for p in me.polygons: p.use_smooth = smooth
    if not smooth: q = o.modifiers.new('b', 'BEVEL'); q.width = .006; q.segments = 2
    return o


def curl(at, side, size, m):                                     # a thorny tendril of the same iron
    c = bpy.data.curves.new('c', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = .016; c.bevel_resolution = 3; s = c.splines.new('NURBS'); pts = [(side * size * (u * .9 + .0) - side * size * .45 * max(0, u - .55) * 3 * math.sin(u * 4), -.02, size * (1.25 * math.sin(u * 2.3))) for u in [i / 11 for i in range(12)]]; s.points.add(11); s.use_endpoint_u = True
    for p, q in zip(s.points, pts): p.co = (*q, 1); p.radius = 1.1 - .7 * pts.index(q) / 11
    o = bpy.data.objects.new('c', c); bpy.context.collection.objects.link(o); o.location = at; c.materials.append(m)


def row(name, count, tall, thick, seed, iron_color, glow, res):
    bpy.ops.wm.read_factory_settings(use_empty=True); random.seed(seed); sc = bpy.context.scene; iron = mat('iron', iron_color, .42, 1., .5); gold = mat('gold', (.86, .47, .36), .26, 1., .15); W = 3.2
    for i in range(count):
        x = -W / 2 + (i + .5) * W / count + random.uniform(-.03, .03); k = (1., .80)[i % 2] * random.uniform(.94, 1.05); h = tall * k; r = thick * (.94 + .12 * random.random()); at = (x, random.uniform(-.06, .06), 0); lean = (random.uniform(-.03, .03), random.uniform(-.05, .05), 0); t = random.uniform(.35, .75)
        lathe([(-.5, r * .62), (h * .42, r * .52), (h * .44, r * .50)], 4, iron, at, lean, t); lathe([(h * .52, r * .42), (h * .575, r * 1.02), (h * .64, r * .86), (h, .004)], 4, iron, at, lean, t)
        lathe([(h * .425 + d, r * q) for d, q in ((0, .5), (.012, .82), (.03, .92), (.048, .82), (.055, .62), (.07, .66), (.085, .56), (.10, .46))], 32, gold, at, lean, 0, True); lathe([(-.02 + d, r * q) for d, q in ((0, .7), (.02, 1.), (.05, 1.02), (.07, .72))], 32, gold, at, lean, 0, True)
        if i % 2 == 0: curl((x, at[1] - .03, h * .1), 1, .16, iron); curl((x, at[1] - .03, h * .1), -1, .16, iron)
    bpy.ops.mesh.primitive_cube_add(size=1, location=(0, .02, -.06)); b = bpy.context.object; b.scale = (W, .16, .07); b.data.materials.append(iron); q = b.modifiers.new('b', 'BEVEL'); q.width = .015; q.segments = 3
    def area(at, size, power, color, to=(0, 0, .4)):
        l = bpy.data.lights.new('l', 'AREA'); l.size = size; l.energy = power; l.color = color; o = bpy.data.objects.new('l', l); bpy.context.collection.objects.link(o); o.location = at; o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat('-Z', 'Y').to_euler()
    area((-2.6, -2.2, 3.2), 1.6, 150 * glow, (.78, .72, 1.)); area((2.8, -1.2, 1.2), 1.4, 46 * glow, (1., .55, .62)); area((0, 2.4, 2.4), 2.6, 130 * glow, (.62, .50, 1.)); area((0, -3, .3), 3., 22 * glow, (.55, .45, .8))
    w = bpy.data.worlds.new('w'); sc.world = w; w.use_nodes = True; w.node_tree.nodes['Background'].inputs[0].default_value = (.10, .075, .17, 1); w.node_tree.nodes['Background'].inputs[1].default_value = .8 * glow
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); bpy.context.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'; H = tall * 1.12 + .14; cam.data.ortho_scale = W; e = math.radians(8); mid = (H / 2 - .12); cam.location = (0, -6 * math.cos(e), mid + 6 * math.sin(e)); cam.rotation_euler = (math.pi / 2 - e, 0, 0)
    r = sc.render; r.engine = 'CYCLES'; sc.cycles.samples = 96; sc.cycles.use_denoising = False; r.threads_mode = 'FIXED'; r.threads = 2; r.film_transparent = True; r.resolution_x = round(W * PX * res); r.resolution_y = round(H * PX * res); sc.view_settings.view_transform = 'Standard'; r.image_settings.color_mode = 'RGBA'; r.filepath = f'{OUT}/{name}.png'; bpy.ops.render.render(write_still=True); print(name, r.resolution_x / res, r.resolution_y / res)


row('spikes_back', 9, .62, .085, 3, (.055, .045, .085), .55, 3); row('spikes_front', 6, 1.05, .135, 8, (.075, .06, .11), 1., 3)
