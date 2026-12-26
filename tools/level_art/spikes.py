"""The wrought-iron spikes of the Weighed Door's pit: python3 tools/level_art/spikes.py OUT_DIR
Real shapes first (Blender as a module, bpy), then painted over: the shades are mapped onto the hall painting's
own stone and iron colours and broken into brush strokes. Two rows, 4 pixels to one of the room:
spikes_back.png (against the wall, lost in the mist) and spikes_front.png (close to the screen)."""
import bpy, sys, math, random, os
import numpy as np, cv2
from mathutils import Vector, noise
OUT = sys.argv[1]; PX = 100; RES = 4                            # one unit is 100 px of the room
# From the painting: night in the cracks, iron, moonlit stone, the last pink edge.
IRON = [(0, (14, 11, 22)), (.22, (31, 26, 44)), (.45, (62, 53, 82)), (.66, (109, 96, 134)), (.84, (172, 152, 184)), (1, (236, 214, 226))]
STONE = [(0, (15, 12, 24)), (.25, (38, 33, 54)), (.5, (75, 65, 95)), (.72, (122, 105, 138)), (.9, (178, 153, 172)), (1, (222, 196, 200))]


def obj(name, v, f, m, smooth=False):
    me = bpy.data.meshes.new(name); me.from_pydata(v, [], f); me.update(); o = bpy.data.objects.new(name, me); bpy.context.collection.objects.link(o); me.materials.append(m)
    for p in me.polygons: p.use_smooth = smooth
    return o


def lathe(profile, sides, m, at, lean, turn=0., flat=1., twist=0., smooth=False):
    v, f = [], []
    for z, r in profile:
        for i in range(sides): a = turn + twist * z + i * math.tau / sides; v.append((r * math.cos(a), flat * r * math.sin(a), z))
    for j in range(len(profile) - 1):
        for i in range(sides): a, b = j * sides + i, j * sides + (i + 1) % sides; f.append((a, b, b + sides, a + sides))
    o = obj('s', v, f, m, smooth); o.location = at; o.rotation_euler = lean; return o


def rod(points, thick, m, at, lean):
    c = bpy.data.curves.new('c', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = thick; c.bevel_resolution = 3; s = c.splines.new('POLY'); s.points.add(len(points) - 1)
    for i, (p, q) in enumerate(zip(s.points, points)): p.co = (*q, 1); p.radius = 1.15 - .8 * i / len(points)
    o = bpy.data.objects.new('c', c); bpy.context.collection.objects.link(o); o.location = at; o.rotation_euler = lean; c.materials.append(m)


def spear(x, y, h, r, m, turn, scroll):
    lean = (random.uniform(-.05, .05), random.uniform(-.055, .055), 0); at = (x, y, 0); neck = h * .56
    lathe([(-.4 + (neck + .4) * i / 60, r * .40) for i in range(61)], 4, m, at, lean, turn, 1, 9 / h)                       # twisted bar
    k = random.uniform(.92, 1.1); blade = [(0, .30), (.04, .42), (.10, .86), (.17, 1.0), (.26, .90), (.40, .60), (.58, .36), (.78, .17), (1, .012)]
    lathe([(neck + (h - neck) * t, r * 1.12 * k * w) for t, w in blade], 4, m, at, lean, random.uniform(-.25, .25), .55)                              # leaf-shaped head with a ridge
    for z, w in ((neck - .005, .74), (h * .20, .66)): lathe([(z + r * d, r * w * q) for d, q in ((-.36, .5), (-.26, .95), (-.10, .72), (.02, 1.), (.16, .72), (.26, .9), (.36, .5))], 16, m, at, lean, 0, 1, 0, True)
    if scroll:
        for side in (-1, 1):                                    # a scroll like the lantern's bracket
            p = []
            for i in range(34):
                u = i / 33; a = -math.pi / 2 + u * 4.9; q = r * 1.25 * (1 - .72 * u); p.append((side * (r * 1.0 + q * math.cos(a)), -.02, h * .36 + q * math.sin(a)))
            rod([(side * r * .3, -.02, h * .20), (side * r * .5, -.02, h * .22)] + p, r * .15, m, at, lean)


def rubble(x, y, z, s, m, seed):
    bpy.ops.mesh.primitive_cube_add(size=1); o = bpy.context.object; o.data.materials.append(m)
    o.scale = (s * random.uniform(.9, 1.6), s, s * random.uniform(.55, .85)); o.location = (x, y, z); o.rotation_euler = (random.uniform(-.25, .25), random.uniform(-.3, .3), random.uniform(-.6, .6)); bpy.ops.object.transform_apply(location=False, rotation=False)
    b = o.modifiers.new('b', 'BEVEL'); b.width = s * .13; b.segments = 2; q = o.modifiers.new('q', 'SUBSURF'); q.subdivision_type = 'SIMPLE'; q.levels = q.render_levels = 3
    t = bpy.data.textures.new('t%d' % seed, 'CLOUDS'); t.noise_scale = s * .55; d = o.modifiers.new('d', 'DISPLACE'); d.texture = t; d.strength = s * .30; d.texture_coords = 'GLOBAL'


def shot(name, w, h, engine_samples):
    sc = bpy.context.scene; r = sc.render; r.engine = 'CYCLES'; sc.cycles.samples = engine_samples; sc.cycles.use_denoising = False; r.film_transparent = True
    r.resolution_x = round(w * PX * RES); r.resolution_y = round(h * PX * RES); sc.view_settings.view_transform = 'Standard'; r.image_settings.color_mode = 'RGBA'; r.filepath = OUT + '/' + name; bpy.ops.render.render(write_still=True)
    return cv2.imread(r.filepath, cv2.IMREAD_UNCHANGED).astype(np.float32) / 255


def strokes(img, alpha, length, seed):                           # smear along the form, the way a flat brush would
    rng = np.random.default_rng(seed); g = cv2.GaussianBlur(img, (0, 0), 3.); gx = cv2.Sobel(g, cv2.CV_32F, 1, 0); gy = cv2.Sobel(g, cv2.CV_32F, 0, 1)
    j = [cv2.GaussianBlur(q, (0, 0), 6.) for q in (gx * gx, gy * gy, gx * gy)]; th = .5 * np.arctan2(2 * j[2], j[0] - j[1]) + np.pi / 2
    hh, ww = img.shape; Y, X = np.mgrid[0:hh, 0:ww].astype(np.float32); grain = cv2.GaussianBlur(rng.standard_normal((hh, ww)).astype(np.float32), (0, 0), 1.3); grain /= grain.std()
    a, n, t = np.zeros_like(img), np.zeros_like(img), np.zeros_like(img)
    for d in range(-length, length + 1):
        mx, my = X + d * np.cos(th).astype(np.float32), Y + d * np.sin(th).astype(np.float32); c = cv2.remap(alpha, mx, my, cv2.INTER_LINEAR) + 1e-4
        a += cv2.remap(img, mx, my, cv2.INTER_LINEAR) * c; t += c; n += cv2.remap(grain, mx, my, cv2.INTER_LINEAR)
    return a / t, n / n.std()


def ramp(v, table):
    x = [p for p, _ in table]; return np.stack([np.interp(v, x, [c[i] for _, c in table]) for i in range(3)], -1)


def paint(raw, mask, fade, seed, bright):
    alpha = raw[..., 3]; v = raw[..., :3].mean(-1) / np.maximum(alpha, .02); v = np.clip(v, 0, 1)
    v, grain = strokes(v.astype(np.float32), alpha, 7, seed); big = cv2.GaussianBlur(np.random.default_rng(seed + 1).standard_normal(v.shape).astype(np.float32), (0, 0), 9.); big /= big.std()
    v = v * (1 + .07 * grain + .06 * big)
    lo, hi = np.percentile(v[alpha > .6], (3, 98.5)); v = np.clip((v - lo) / (hi - lo), 0, 1) ** .95
    edge = np.clip(alpha - cv2.warpAffine(alpha, np.float32([[1, 0, 3], [0, 1, 4]]), alpha.shape[::-1]), 0, 1)                         # moonlit side of every outline, broken by the brush
    v = np.clip(v + .42 * edge * np.clip(.75 + .35 * grain, 0, 1), 0, 1) * bright
    m = cv2.GaussianBlur(mask, (0, 0), 1.)[..., None]; c = ramp(v, IRON) * (1 - m) + ramp(v, STONE) * m
    h = v.shape[0]; y = np.linspace(0, 1, h)[:, None]; mist = np.clip((y - fade[0]) / (fade[1] - fade[0]), 0, 1); mist = mist * mist * (3 - 2 * mist) * np.clip(1 + .16 * big, .6, 1.3)
    c = c * (1 - .75 * mist[..., None]) + np.array((74, 66, 108)) * .75 * mist[..., None]; a = alpha * (1 - np.clip(mist, 0, 1) * fade[2])
    solid = (alpha > .5).astype(np.uint8); far, idx = cv2.distanceTransformWithLabels(1 - solid, cv2.DIST_L2, 5, labelType=cv2.DIST_LABEL_PIXEL)
    keep = np.zeros((idx.max() + 1, 3)); keep[idx[solid > 0]] = c[solid > 0]; c = np.where((solid > 0)[..., None], c, keep[idx])               # colour runs on under the soft edge
    return np.dstack([np.clip(c, 0, 255)[..., ::-1], np.clip(a, 0, 1) * 255]).astype(np.uint8)


def row(name, w, h, spears, stones, seed, fade, bright, samples):
    bpy.ops.wm.read_factory_settings(use_empty=True); random.seed(seed); sc = bpy.context.scene
    def mat(n, c):
        m = bpy.data.materials.new(n); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (c, c, c, 1); b.inputs['Roughness'].default_value = .5; return m
    iron, stone = mat('iron', .30), mat('stone', .42)
    for x, y, t, r, s in spears: spear(x, y, t * random.uniform(.95, 1.05), r, iron, random.uniform(.3, .9), s)
    for i, (x, y, z, s) in enumerate(stones): rubble(x, y, z, s, stone, i)
    def area(at, size, power, to=(0, 0, .4)):
        l = bpy.data.lights.new('l', 'AREA'); l.size = size; l.energy = power; o = bpy.data.objects.new('l', l); bpy.context.collection.objects.link(o); o.location = at; o.rotation_euler = (Vector(to) - Vector(at)).to_track_quat('-Z', 'Y').to_euler()
    area((-2.8, -1.6, 3.4), .8, 260); area((2.6, -.6, 1.6), .6, 40); area((.5, 2.6, 3.), 1.6, 160)
    world = bpy.data.worlds.new('w'); sc.world = world; world.use_nodes = True; world.node_tree.nodes['Background'].inputs[0].default_value = (.05, .05, .05, 1)
    cam = bpy.data.objects.new('cam', bpy.data.cameras.new('cam')); bpy.context.collection.objects.link(cam); sc.camera = cam; cam.data.type = 'ORTHO'; cam.data.ortho_scale = max(w, h); e = math.radians(7); cam.location = (0, -6 * math.cos(e), h / 2 - .06 + 6 * math.sin(e)); cam.rotation_euler = (math.pi / 2 - e, 0, 0)
    raw = shot('raw.png', w, h, samples)
    for m, c in ((iron, 0), (stone, 1)):                         # which pixel is stone
        n = m.node_tree; k = n.nodes.new('ShaderNodeEmission'); k.inputs[0].default_value = (c, c, c, 1); n.links.new(k.outputs[0], n.nodes['Material Output'].inputs[0])
    mask = shot('raw.png', w, h, 4)[..., :3].mean(-1); os.remove(OUT + '/raw.png')
    out = paint(raw, mask, fade, seed, bright); cv2.imwrite(f'{OUT}/{name}.png', out); print(name, out.shape)


R = random.Random(5)
back = [(-1.30 + 2.60 * i / 10 + R.uniform(-.05, .05), R.uniform(-.05, .1), (.66, .48, .57)[i % 3] * R.uniform(.92, 1.08), .046, i % 4 == 1) for i in range(11)]
row('spikes_back', 2.9, .80, back, [(-1.35 + 2.7 * i / 13 + R.uniform(-.06, .06), R.uniform(-.1, .1), R.uniform(-.03, .03), R.uniform(.08, .15)) for i in range(14)], 3, (.55, 1.0, .9), .62, 48)
front = [(x, R.uniform(-.1, .1), t, .078, s) for x, t, s in ((-1.27, 1.02, 0), (-.93, 1.26, 1), (-.55, .92, 0), (-.20, 1.16, 0), (.17, 1.32, 1), (.52, .96, 0), (.86, 1.20, 0), (1.22, 1.04, 1))]
row('spikes_front', 2.9, 1.5, front, [(-1.12 + 2.24 * i / 12 + R.uniform(-.05, .05), R.uniform(-.25, .1), R.uniform(-.02, .05), R.uniform(.14, .25)) for i in range(13)], 8, (.80, 1.12, .45), .95, 48)
