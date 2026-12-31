"""The launch panels, and the moon seal, tracery, hoop and moon that used to be drawn with circles: real shapes in Blender.
    blender -b --factory-startup -P tools/level_art/launcher.py -- WORK_DIR [quick] [gpu] [plate_06 pad_0 eye ...]
    py tools/level_art/launcher_paint.py WORK_DIR
Units are room pixels; x = the way it throws, z = up, y = away from the screen. z 0 is the floor she stands on.
Every pose is rendered twice: once with its lamps out, once with nothing but its lamps, so the game can dim and tint them."""
import bpy, sys, math, os
from mathutils import Vector
ARGS = sys.argv[sys.argv.index('--') + 1:]; OUT = ARGS[0]; QUICK = 'quick' in ARGS; ONLY = [a for a in ARGS[1:] if a not in ('quick', 'gpu')]
RES, TILT = 3, math.radians(22)
bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene; GPU = 'gpu' in ARGS
if GPU:
    prefs = bpy.context.preferences; c = prefs.addons['cycles'].preferences; c.compute_device_type = 'CUDA'; c.get_devices()
    for d in c.devices: d.use = d.type == 'CUDA'
    print('GPU', [(d.name, d.use) for d in c.devices])


def material(name, colour, rough, metal, grime=.35, scale=.09, glow=None):
    m = bpy.data.materials.new(name); m.use_nodes = True; n, l = m.node_tree.nodes, m.node_tree.links; b = n['Principled BSDF']
    b.inputs['Roughness'].default_value = rough; b.inputs['Metallic'].default_value = metal
    geo = n.new('ShaderNodeNewGeometry'); tc = n.new('ShaderNodeTexCoord')
    noise = n.new('ShaderNodeTexNoise'); noise.inputs['Scale'].default_value = scale; noise.inputs['Detail'].default_value = 7; noise.inputs['Roughness'].default_value = .68
    l.new(tc.outputs['Object'], noise.inputs['Vector'])
    ramp = n.new('ShaderNodeValToRGB'); ramp.color_ramp.elements[0].position = .34; ramp.color_ramp.elements[1].position = .66
    dark = [c * (1 - grime) for c in colour]; ramp.color_ramp.elements[0].color = (dark[0], dark[1], dark[2] * 1.05, 1); ramp.color_ramp.elements[1].color = (*colour, 1)
    l.new(noise.outputs['Fac'], ramp.inputs['Fac'])
    edge = n.new('ShaderNodeValToRGB'); edge.color_ramp.elements[0].position = .50; edge.color_ramp.elements[1].position = .60    # rubbed bright where hands and stones have been
    l.new(geo.outputs['Pointiness'], edge.inputs['Fac']); mix = n.new('ShaderNodeMixRGB'); mix.inputs['Color2'].default_value = (*[min(1, c * 1.5 + .10) for c in colour], 1)
    l.new(edge.outputs['Color'], mix.inputs['Fac']); l.new(ramp.outputs['Color'], mix.inputs['Color1']); l.new(mix.outputs['Color'], b.inputs['Base Color'])
    if glow: b.inputs['Emission Color'].default_value = (1, 1, 1, 1); b.inputs['Emission Strength'].default_value = 0; m['glow'] = glow
    return m


BONE = material("bone", (.50, .43, .50), .38, .0, .42, .07)
IRON = material('iron', (.095, .08, .125), .42, .75, .4, .12)
STEEL = material('steel', (.50, .47, .56), .24, .95, .3, .1)
BRASS = material('brass', (.44, .28, .17), .34, .9, .45, .14)
STONE = material('stone', (.30, .25, .35), .85, 0, .5, .05)
MOON = material('moon', (.62, .57, .68), .8, 0, .62, .075)
VOID = material('void', (.018, .014, .028), .8, 0)
LAMP = material('lamp', (.17, .11, .25), .25, 0, .1, .1, 7.0)


def finish(o, m, bevel=0., segments=3, parent=None):
    o.data.materials.clear(); o.data.materials.append(m)
    if bevel: b = o.modifiers.new('b', 'BEVEL'); b.width = bevel; b.segments = segments; b.limit_method = 'ANGLE'
    for p in o.data.polygons: p.use_smooth = True
    s = o.modifiers.new('n', 'WEIGHTED_NORMAL'); s.keep_sharp = True
    if parent: o.parent = parent
    return o


def box(at, size, m, bevel=1., parent=None, turn=(0, 0, 0)):
    bpy.ops.mesh.primitive_cube_add(size=1, location=at, rotation=turn); o = bpy.context.object; o.scale = size
    bpy.ops.object.transform_apply(location=False, rotation=False); return finish(o, m, bevel, parent=parent)


def prism(outline, y0, y1, m, bevel=1., parent=None, at=(0, 0, 0)):          # an x-z outline, given depth
    n = len(outline); v = [(x, y, z) for y in (y0, y1) for x, z in outline]
    f = [tuple(range(n)), tuple(range(2 * n - 1, n - 1, -1))] + [(i, i + n, (i + 1) % n + n, (i + 1) % n) for i in range(n)]
    me = bpy.data.meshes.new('p'); me.from_pydata(v, [], f); me.validate(); o = bpy.data.objects.new('p', me); bpy.context.collection.objects.link(o)
    bpy.context.view_layer.objects.active = o; bpy.ops.object.mode_set(mode='EDIT'); bpy.ops.mesh.select_all(action='SELECT'); bpy.ops.mesh.normals_make_consistent(inside=False); bpy.ops.object.mode_set(mode='OBJECT')
    o.location = at; return finish(o, m, bevel, parent=parent)


def tube(a, b, r, m, sides=28, bevel=.5, parent=None):
    a, b = Vector(a), Vector(b); d = b - a
    bpy.ops.mesh.primitive_cylinder_add(vertices=sides, radius=r, depth=d.length, location=(a + b) / 2, rotation=d.to_track_quat('Z', 'Y').to_euler())
    return finish(bpy.context.object, m, bevel, 2, parent)


def wire(points, r, m, parent=None):
    c = bpy.data.curves.new('w', 'CURVE'); c.dimensions = '3D'; c.bevel_depth = r; c.bevel_resolution = 4; c.resolution_u = 10; s = c.splines.new('NURBS'); s.points.add(len(points) - 1); s.use_endpoint_u = True; s.order_u = 4
    for p, q in zip(s.points, points): p.co = (*q, 1)
    o = bpy.data.objects.new('w', c); bpy.context.collection.objects.link(o); c.materials.append(m)
    if parent: o.parent = parent
    return o


def coil(a, b, r, turns, thick, m):
    a, b = Vector(a), Vector(b); d = b - a; q = d.to_track_quat('Z', 'Y'); n = int(turns * 14)
    return wire([tuple(a + q @ Vector((r * math.cos(math.tau * turns * i / n), r * math.sin(math.tau * turns * i / n), d.length * i / n))) for i in range(n + 1)], thick, m)


def chevron(x, y, z, s, m, upright, parent=None):                          # an arrowhead, lying down or on a wall
    shape = [(-s, s), (-s * .25, s), (s * .55, 0), (-s * .25, -s), (-s, -s), (-s * .2, 0)]
    if upright: return prism([(x + a, z + b) for a, b in shape], y - .6, y + .6, m, .2, parent)
    n = 6; v = [(x + a, y + b, z + h) for h in (-.4, .4) for a, b in shape]; me = bpy.data.meshes.new('c')
    me.from_pydata(v, [], [(5, 4, 3, 2, 1, 0), (6, 7, 8, 9, 10, 11)] + [(i, (i + 1) % n, (i + 1) % n + n, i + n) for i in range(n)]); o = bpy.data.objects.new('c', me); bpy.context.collection.objects.link(o); return finish(o, m, 0, parent=parent)


def shell(w, d, top, bottom, lamp=True, arrows=True):                         # the sunken tray both machines share
    h = top - bottom; mid = (top + bottom) / 2; x = w / 2; y = d / 2
    box((0, 0, bottom + 2), (w - 8, d - 4, 4), VOID, .5)
    box((0, y - 2.5, mid), (w - 6, 5, h), IRON, 1.2)
    box((0, -y + 2.5, mid - 1), (w - 10, 5, h - 2), IRON, 1.2)
    for s in (-1, 1):                                                       # bone enamel shoulders with a cut corner
        c = 7; outline = [(s * (x - 15), top), (s * (x - c * .6), top), (s * x, top - c), (s * x, bottom + 5), (s * (x - 4), bottom), (s * (x - 11), bottom), (s * (x - 15), bottom + 5)]
        prism(outline, -y - 1.5, y, BONE, 1.3)
        for z in (top - 6.5, bottom + 6): tube((s * (x - 7.2), -y - 2.3, z), (s * (x - 7.2), -y, z), 1.7, STEEL, 16, .4)
    box((0, -y + .2, top - 1.4), (w - 30, 3, 2.8), STEEL, .7)
    if lamp: box((0, -y - .5, top - 4.9), (w - 40, 1.6, 2.2), LAMP, .5)
    box((0, -y - .2, bottom + 5.4), (w - 38, 1.4, 7), VOID, .8)
    if arrows:
        for i in range(-2, 3): chevron(i * 11., -y - 1.2, bottom + 5.4, 2.7, LAMP, True)
    else:
        for i in range(-3, 4): box((i * 8., -y - 1.0, bottom + 5.4), (4.4, 1, 1.8), LAMP, .4)


def slab(length, depth, thick, x0, parent=None, z=0.):                         # enamel plate: dark carrier under a bone shell, lamps let into it
    cx = x0 + length / 2
    box((cx, 0, z - thick + 1.4), (length - 5, depth - 5, 2.8), IRON, .8, parent)
    for s in (-1, 1): box((cx + s * length * .335, 0, z - thick * .36), (length * .33 - 1.2, depth, thick * .72), BONE, 1.5, parent)
    for s in (-1, 1): box((cx, s * (depth / 2 - 6.5), z - thick * .36), (length * .34 - .6, 13, thick * .72), BONE, 1.5, parent)
    box((cx, 0, z - thick * .5), (length * .34, depth - 24, thick * .5), IRON, .6, parent)
    return cx


def launcher(angle, lift):
    """angle: how far the plate has swung up (degrees); lift: how proud it sits of the floor."""
    shell(128, 58, -1, -21)
    hinge = Vector((50, 0, lift - 3)); arm = bpy.data.objects.new('plate', None); bpy.context.collection.objects.link(arm); arm.location = hinge; arm.rotation_euler = (0, math.radians(angle), 0)
    cx = slab(108, 50, 6.5, -106, arm, 3.)
    for i in (-1, 0, 1): chevron(cx + i * 11., 0, 1.9, 5.2, LAMP, False, arm)
    for s in (-1, 1): box((cx, s * 25.2, .6), (74, .9, 1.3), LAMP, .3, arm)
    for y in (-17, 17): box((-54, y, -4.2), (92, 4.5, 3.4), IRON, .8, arm)                      # ribs that carry the throw
    tube((50, -26, lift - 3), (50, 26, lift - 3), 2.8, STEEL)
    for y in (-27, 27): tube((50, y - 1.4, lift - 3), (50, y + 1.4, lift - 3), 4.0, BRASS)
    turn = lambda p: hinge + Vector((p[0] * math.cos(math.radians(angle)) + p[2] * math.sin(math.radians(angle)), p[1], -p[0] * math.sin(math.radians(angle)) + p[2] * math.cos(math.radians(angle))))
    for y in (-15, 15):                                                        # two rams: fat barrel, bright rod
        foot, head = Vector((6, y, -17)), turn((-72, 0, -5)); head.y = y; d = (head - foot); u = d.normalized(); barrel = min(34., d.length * .74)
        tube(foot, foot + u * barrel, 5.0, IRON); tube(foot + u * barrel * .10, foot + u * barrel * .22, 5.7, BRASS); tube(foot + u * (barrel - 4), foot + u * barrel, 5.9, STEEL)
        tube(foot + u * barrel * .5, foot + u * barrel * .62, 5.35, LAMP); tube(foot + u * (barrel - 2), head, 2.5, STEEL); tube(head - Vector((0, 3.4, 0)), head + Vector((0, 3.4, 0)), 3.7, BRASS)
        tube(foot - Vector((0, 4, 0)), foot + Vector((0, 4, 0)), 4.4, STEEL)
    foot, head = Vector((-30, 0, -17)), turn((-84, 0, -5)); coil(foot, head, 5.6, 6.5, 1.25, STEEL); tube(foot, foot + Vector((0, 0, 2)), 7.5, BRASS)
    a, b = turn((-40, -9, -4)), turn((-58, 9, -4))                                # hoses, slack enough to follow
    wire([(26, -8, -17), (12, -13, -16 + angle * .10), (a + Vector((12, -5, -9)))[:], a[:]], 1.5, VOID); wire([(20, 9, -17), (-4, 12, -16 + angle * .16), (b + Vector((14, 4, -11)))[:], b[:]], 1.3, BRASS)


def weight_pad(lift):
    shell(100, 58, -1, -21, True, False)
    box((0, 0, lift - 4.4), (78, 44, 5), IRON, 1.2); cx = slab(76, 46, 6, -38, None, lift)
    box((0, 0, lift - 1.2), (17, 17, 1.4), LAMP, 2.5); box((0, 0, lift - .7), (10, 10, 1.4), IRON, 1.6)
    for s in (-1, 1): coil((s * 24, -14, -17), (s * 24, -14, lift - 7), 4.5, 4, 1.2, STEEL)
    for z, r in ((-10, 2.7), (-18, 1.9)): tube((48, -18, z), (74, -18, z), r, IRON if r > 2 else BRASS)            # the line that carries the shove across
    for x in (53, 62): tube((x, -18, -10), (x + 2, -18, -10), 3.5, STEEL)
    tube((55.5, -18, -10), (61.5, -18, -10), 3.0, LAMP)


def eye():                                                                       # watches for moonlight above the crate
    wire([(-44, 26, -12), (-56, 26, 12), (-52, 22, 46), (-30, 14, 70), (-13, 6, 67)], 2.7, IRON); wire([(-46, 22, -12), (-59, 22, 12), (-55, 19, 47), (-31, 11, 73.5), (-13, 5, 70)], 1.1, BRASS)
    tube((-44, 26, -16), (-46, 26, -6), 5.2, BONE); tube((-55.6, 25.5, 16), (-55.4, 25.2, 22), 4.4, STEEL); tube((-43.2, 18.3, 59.3), (-39.2, 17.0, 63), 4.2, STEEL)
    z = 66
    bpy.ops.mesh.primitive_uv_sphere_add(segments=48, ring_count=24, radius=13.5, location=(0, 4, z)); o = finish(bpy.context.object, BONE); o.scale = (1, .85, 1)
    for r, y0, y1, m in ((10.6, -9.6, -4, IRON), (11.6, -8.2, -5, STEEL), (7.4, -10.8, -6, LAMP), (3.2, -11.6, -6, VOID)): tube((0, y0, z), (0, y1, z), r, m, 48, .5)
    box((0, 1, z + 13), (15, 13, 3.4), IRON, 1.); box((0, 1, z - 13), (15, 13, 3.4), IRON, 1.)
    tube((-16, 4, z), (-11, 4, z), 5, STEEL)


def ring(r, thick, m, at=(0, 0, 0), flat=1.):                                # upright, facing the screen
    bpy.ops.mesh.primitive_torus_add(major_radius=r, minor_radius=thick, major_segments=128, minor_segments=16, location=at, rotation=(math.pi / 2, 0, 0)); o = bpy.context.object; o.scale = (1, 1, flat); return finish(o, m)


def disc(r, y0, y1, m, at=(0, 0), sides=96, bevel=.6): return tube((at[0], y0, at[1]), (at[0], y1, at[1]), r, m, sides, bevel)


def seal():                                                                      # a medallion with the crescent let into it
    disc(26, -1, 4, IRON); ring(26, 2.6, BRASS); ring(20.5, .9, STEEL, (0, -1.2, 0)); ring(23.2, .5, VOID, (0, -1.2, 0))
    for i in range(8):
        a = i * math.tau / 8; c, s = math.cos(a), math.sin(a); far = 36 if i % 2 == 0 else 32.5; w = 2.7 if i % 2 == 0 else 1.9
        prism([(c * 27 - s * w, s * 27 + c * w), (c * far, s * far), (c * 27 + s * w, s * 27 - c * w)], -1.6, 2, BRASS, .7); disc(1.5, -3.6, -1, STEEL, (c * 26, s * 26), 16, .3)
    n = 26; r, q, o = 14.5, 12.4, 6.6; cut = (r * r - q * q + o * o) / (2 * o); high = math.sqrt(r * r - cut * cut); a, b = math.atan2(high, cut), math.atan2(high, cut - o)
    moon = [(r * math.cos(a + (math.tau - 2 * a) * i / n), r * math.sin(a + (math.tau - 2 * a) * i / n)) for i in range(n + 1)] + [(o + q * math.cos(math.tau - b - (math.tau - 2 * b) * i / n), q * math.sin(math.tau - b - (math.tau - 2 * b) * i / n)) for i in range(1, n)]
    prism([(x - 1.5, z) for x, z in moon], -3.0, 0, LAMP, .5)
    for i, (x, z) in enumerate(((8, 6), (11.5, -2), (6, -8))): disc(1.1, -2.2, 0, LAMP, (x, z), 12, .2)


def tracery():                                                                   # a rose window without its glass
    ring(94, 5, STONE); ring(86.5, 2.2, STONE, (0, -2, 0)); ring(99, 1.6, STONE, (0, -2, 0)); ring(15, 3.4, STONE); ring(20, 1.3, STONE, (0, -2, 0))
    for i in range(8):
        a = i * math.tau / 8; c, s = math.cos(a), math.sin(a); ring(21.5, 2.5, STONE, (c * 57, 0, s * 57)); ring(17.2, 1.0, STONE, (c * 57, -2, s * 57)); disc(3.4, -5, 2, BRASS, (c * 90, s * 90), 24)
        tube((c * 17, 0, s * 17), (c * 36, 0, s * 36), 2.4, STONE); b = a + math.tau / 16; c, s = math.cos(b), math.sin(b); tube((c * 17, 0, s * 17), (c * 91, 0, s * 91), 1.9, STONE); ring(6.4, 1.5, STONE, (c * 78, -1, s * 78))
        for k in range(4): q = a + k * math.tau / 4 + math.tau / 8; tube((math.cos(a) * 57 + 17 * math.cos(q), -1, math.sin(a) * 57 + 17 * math.sin(q)), (math.cos(a) * 57 + 8.5 * math.cos(q), -1, math.sin(a) * 57 + 8.5 * math.sin(q)), 1.5, STONE)


def hoop():
    ring(47, 1.5, STEEL, flat=1.4)
    for i in range(24): a = i * math.tau / 24; disc(1.5 if i % 6 else 2.6, -3, 1, BRASS, (47 * math.cos(a), 47 * math.sin(a)), 16, .3)


def moon():
    bpy.ops.mesh.primitive_uv_sphere_add(segments=96, ring_count=48, radius=30); o = finish(bpy.context.object, MOON); t = bpy.data.textures.new('t', 'VORONOI'); t.noise_scale = 11
    d = o.modifiers.new('d', 'DISPLACE'); d.texture = t; d.strength = 2.2; d.mid_level = .5


def candle():
    wax = [(0, 9.2), (3, 8.6), (24, 8.2), (52, 7.8), (60, 7.9), (63, 7.2), (64, 5.6), (62, 3)]; n = 40; v = [(r * (1 + .05 * math.sin(3 * a + z * .1)) * math.cos(a), r * (1 + .05 * math.sin(3 * a + z * .1)) * math.sin(a), z) for z, r in wax for a in (i * math.tau / n for i in range(n))]
    f = [(j * n + i, j * n + (i + 1) % n, (j + 1) * n + (i + 1) % n, (j + 1) * n + i) for j in range(len(wax) - 1) for i in range(n)]; me = bpy.data.meshes.new('wax'); me.from_pydata(v, [], f + [tuple((len(wax) - 1) * n + i for i in range(n))]); o = bpy.data.objects.new('wax', me); bpy.context.collection.objects.link(o); finish(o, BONE)
    for a, top, end in ((-1.9, 61, 30), (-1.2, 62, 44), (-2.6, 60, 40), (-.6, 60, 24)): x, y = 8.1 * math.cos(a), 8.1 * math.sin(a); wire([(x * .8, y * .8, top + 2), (x, y, top - 2), (x * 1.03, y * 1.03, (top + end) / 2), (x * 1.05, y * 1.05, end)], 1.3, BONE)
    tube((0, 0, 60), (0, 0, 69), .8, VOID, 10, .2); tube((0, 0, -5), (0, 0, 1), 13, BRASS, 40, 1.4); tube((0, 0, -1), (0, 0, 5), 10.4, BRASS, 40, 1)


def rig(area):
    x0, x1, up, down = area; cam = bpy.data.cameras.new('c'); cam.type = 'ORTHO'; w, h = x1 - x0, up + down; cam.ortho_scale = max(w, h); cam.clip_end = 5000
    o = bpy.data.objects.new('c', cam); bpy.context.collection.objects.link(o); scene.camera = o
    right, upv, back = Vector((1, 0, 0)), Vector((0, math.sin(TILT), math.cos(TILT))), Vector((0, -math.cos(TILT), math.sin(TILT)))
    o.location = right * (x0 + x1) / 2 + upv * (up - down) / 2 + back * 900; o.rotation_euler = (math.pi / 2 - TILT, 0, 0)
    scene.render.resolution_x, scene.render.resolution_y = round(w * RES), round(h * RES)
    lights = []
    for at, size, power, colour in (((-170, -240, 260), 130, 1.25e6, (.80, .80, 1)), ((210, -60, 150), 70, 5.5e5, (1, .66, .74)), ((-60, 260, 210), 90, 1.1e6, (.68, .62, 1)), ((0, -330, -30), 220, 1.6e5, (.62, .52, .85))):
        d = bpy.data.lights.new('l', 'AREA'); d.size = size; d.energy = power; d.color = colour; q = bpy.data.objects.new('l', d); bpy.context.collection.objects.link(q); q.location = at; q.rotation_euler = (-Vector(at)).to_track_quat('-Z', 'Y').to_euler(); lights.append(q)
    return lights


def shoot(name, area, build, tilt=22, res=3):
    global TILT, RES
    TILT, RES = math.radians(tilt), res
    for o in list(bpy.data.objects): bpy.data.objects.remove(o)
    if ONLY and name not in ONLY: return
    build(); lights = rig(area)
    scene.world = scene.world or bpy.data.worlds.new('w'); scene.world.use_nodes = True; sky = scene.world.node_tree.nodes['Background'].inputs
    emit = LAMP.node_tree.nodes['Principled BSDF'].inputs['Emission Strength']
    r = scene.render; r.engine = 'CYCLES'; scene.cycles.device = 'GPU' if GPU else 'CPU'; scene.cycles.samples = 12 if QUICK else 160 if GPU else 40; scene.cycles.use_denoising = not GPU; r.film_transparent = True; scene.view_settings.view_transform = 'Standard'; r.image_settings.color_mode = 'RGBA'; r.threads_mode = 'FIXED'; r.threads = max(2, (os.cpu_count() or 4) // 2)
    for pas in ('base', 'glow') if name[:3] in ('pla', 'pad', 'eye', 'sea') else ('base',):
        lit = pas == 'glow'; emit.default_value = LAMP['glow'] if lit else 0; sky['Color'].default_value = (.23, .20, .34, 1); sky['Strength'].default_value = 0 if lit else .55
        for q in lights: q.hide_render = lit
        r.filepath = f'{OUT}/{name}_{pas}.png'; bpy.ops.render.render(write_still=True)


PLATE = (-72, 72, 91, 33)                                                     # left, right, above, below the floor line
POSES = [(0, .5), (0, 3.)] + [(42 * i / 12, 3.) for i in range(1, 13)]           # pressed, ready, then the swing
if __name__ == '__main__':
    for i, (angle, lift) in enumerate(POSES):
        if not QUICK or i in (1, 6, 13): shoot(f'plate_{i:02d}', PLATE, lambda: launcher(angle, lift))
    for i, lift in enumerate((4., -1.)): shoot(f'pad_{i}', (-54, 78, 16, 33), lambda: weight_pad(lift))
    shoot('eye', (-66, 20, 92, 14), eye)
    shoot('seal', (-40, 40, 40, 40), seal, 0, 4)
    shoot('tracery', (-102, 102, 102, 102), tracery, 0, 4)
    shoot('hoop', (-52, 52, 52, 52), hoop, 0, 6)
    shoot('moon', (-34, 34, 34, 34), moon, 0, 3)
    shoot('candle', (-16, 16, 70, 8), candle, 10, 3)
