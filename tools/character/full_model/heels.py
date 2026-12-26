"""heels.py make                 heeled shoes and opaque stockings on her own foot: GG_WORK/shoe.npz
heels.py show STYLE OUT.png   a studio picture of the pair (ivory, rose, patch or glass)
heels.py wear GIRL.glb STYLE OUT.glb   her finished, dressed figure standing in them
heels.py look OUT.glb OUT.png [YAW] [feet]   a studio picture of that, whole or of the shoes

The foot is the one from feet.py with its heel raised: everything behind the ball of the foot
turns up by TILT, the leg stays upright. Units and axes are those of feet.py: toes to -y, floor at 0."""
import os, sys, math
import numpy as np
from scipy import ndimage as nd
from skimage.measure import marching_cubes
S = os.environ['GG_WORK'].rstrip('/') + '/'
hx = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255; sm = lambda t: (lambda t: t * t * (3 - 2 * t))(np.clip(t, 0, 1))
H = .0010; LO = np.array([-.062, -.165, -.012]); HI = np.array([.062, .085, .235]); TILT = .40; BALL = -.066; TOP = .205
C_, S_ = math.cos(TILT), math.sin(TILT)
STYLES = dict(
    ivory=dict(upper='ece4ea', edge='d9a595', sole='c9b7c6', sock='d9d6ea', rib=.05, bow='d9a595', pearl=True),
    rose=dict(upper='1b1722', edge='6d1b33', sole='17131d', sock='3b3547', rib=.10, bow=None, rose='7d1f38'),
    patch=dict(upper='6f2b40', edge='262235', sole='262235', sock='d9d5e8', rib=.0, stripe='3a3352', bow='3d7080', pearl=False),
    glass=dict(upper='eceefa', edge='c9cbd8', sole='dfe3f6', sock='cfd2ee', rib=.03, bow='e9ecfb', pearl=True, cloth='glass', metal='c9cbd8'))


def up(p):                                                       # raise a point of the flat foot onto the heel
    x, y, z = p; d = y - BALL
    return (x, y, z) if d <= 0 else (x, BALL + d * C_ - z * S_ * sm(d / .03), d * S_ + z * (1 - (1 - C_) * sm(d / .03)))


def make():
    n = ((HI - LO) / H).astype(int); X = np.stack(np.meshgrid(*[(LO[i] + (np.arange(n[i]) + .5) * H).astype(np.float32) for i in range(3)], indexing='ij'), -1); x, y, z = X[..., 0], X[..., 1], X[..., 2]
    def cap(a, b, ra, rb):
        a, b = np.array(a, np.float32), np.array(b, np.float32); P = X - a; ab = b - a; t = np.clip((P @ ab) / (ab @ ab), 0, 1); return np.linalg.norm(P - t[..., None] * ab, axis=-1) - (ra + (rb - ra) * t)
    def u(a, b, r): h = np.clip(.5 + .5 * (b - a) / r, 0, 1); return b * (1 - h) + a * h - r * h * (1 - h)
    an = np.array(up((0, .030, .080))); leg = lambda dx, dy, dz: tuple(an + [dx, dy, dz])
    f = cap(an, leg(0, -.004, .19), .0205, .036); f = u(f, cap(up((0, .050, .026)), up((0, .040, .050)), .0225, .0185), .026); f = u(f, cap(up((0, .020, .066)), up((.005, -.058, .0235)), .0215, .0165), .030)
    f = u(f, cap(up((-.005, .035, .020)), up((-.0165, -.060, .0150)), .0195, .0150), .022); f = u(f, cap((.0165, -.072, .0165), (-.020, -.060, .0135), .0160, .0128), .018)
    f = u(f, cap(leg(.0165, -.005, .002), leg(.0165, -.005, .003), .0066, .0066), .014); f = u(f, cap(leg(-.0165, .002, -.006), leg(-.0165, .002, -.005), .0066, .0066), .014); f = u(f, cap(up((0, .052, .055)), leg(0, .014, .07), .0075, .012), .024)
    for a, b, ra, rb in (((.0150, -.080, .0155), (.0080, -.118, .0115), .0135, .0108), ((-.0160, -.070, .0140), (-.0060, -.112, .0105), .0125, .0100)): f = u(f, cap(a, b, ra, rb), .012)
    f = nd.gaussian_filter(np.maximum(f, .0015 - z - 9 * (y > BALL)), 1.)
    base = np.maximum(0, (y - BALL)) * math.tan(TILT); base = nd.gaussian_filter1d(base, 9, axis=1)              # height of the insole
    top = base + np.interp(y, [-.093, -.084, -.076, -.066, -.050, -.025, .0, .022, .045], [.12, .050, .034, .0255, .0205, .0190, .0225, .031, .042]).astype(np.float32); top = nd.gaussian_filter1d(top, 4, axis=1)
    last = u(f, cap((.002, -.100, .0125), (.001, -.1335, .0098), .0135, .0078), .016)                              # an almond toe in front of her own
    def cut(name, g):
        g = nd.gaussian_filter(g, .7); v, t, _, _ = marching_cubes(np.pad(g, 1, constant_values=1.).astype(np.float32), 0, spacing=(H,) * 3); out[name + '_v'] = (v + LO - H / 2).astype(np.float32); out[name + '_f'] = t[:, ::-1].astype(np.int32); print(name, len(v), flush=True)
    out = {}; cut('sock', np.maximum(f - .0006, z - TOP))
    shoe = np.maximum(np.maximum(last - .0036, z - top), base - z); cut('upper', shoe); cut('edge', np.maximum(np.maximum(last - .0046, np.abs(z - top + .0004) - .0010), base - z))
    foot2 = np.empty(x.shape[:2], np.float32); k = np.clip(((base[:, :, 0] + .010 - LO[2]) / H).astype(int), 0, n[2] - 1); i, j = np.indices(k.shape); foot2 = nd.gaussian_filter((last - .0036)[i, j, k], 1.5)
    waist = 1 - .22 * np.exp(-((y - (-.022)) / .022) ** 2); cut('sole', np.maximum(foot2[..., None] + .0045 * (1 - waist) / .22 - .0002, np.abs(z - base + .0006) - .0017))
    h = np.clip(z / .040, 0, 1.6); r = np.interp(h, [0, .10, .35, .65, 1., 1.6], [.0078, .0072, .0064, .0092, .0172, .0225]); hy = up((0, .046, 0))[1] - .006 + .0045 * np.interp(h, [0, .35, 1.], [-.3, -.6, .6]); heel = np.hypot(x, (y - hy) * .96) - r
    heel = np.maximum(np.maximum(heel, z - base + .001), -.0022 - z); cut('heel', nd.gaussian_filter(heel, 1.0)); cut('tip', np.maximum(np.maximum(np.hypot(x, (y - hy) * .96) - r - .0004, z - .0012), -.0042 - z))
    a, b = np.array([-.050, .086]), np.array([-.006, .042]); d = (b - a) / np.linalg.norm(b - a); q = (y - a[0]) * -d[1] + (z - a[1]) * d[0]; band = np.abs(q) - .0042
    cut('strap', np.maximum(np.maximum(np.maximum(f - .0030, band), top - .004 - z), y - .012))
    np.savez(S + 'shoe.npz', **out, ankle=an)


# ---- small sewn-on things, as meshes on a point of the shoe
def grid(P, close=False):
    n, m = P.shape[:2]; i, j = np.meshgrid(np.arange(n - 1), np.arange(m if close else m - 1), indexing='ij'); g = lambda a, b: (a * m + b % m).ravel(); return P.reshape(-1, 3), np.r_[np.c_[g(i, j), g(i + 1, j), g(i, j + 1)], np.c_[g(i, j + 1), g(i + 1, j), g(i + 1, j + 1)]]


def ball(r, at, sq=(1, 1, 1)):
    a, b = np.meshgrid(np.linspace(0, np.pi, 24), np.linspace(0, 2 * np.pi, 40, endpoint=False), indexing='ij'); return grid(np.stack([np.sin(a) * np.cos(b), np.sin(a) * np.sin(b), np.cos(a)], -1) * r * np.array(sq) + at, True)


def bow(k=1.):
    """x across, z along the ribbon's width, -y away from the shoe."""
    out = []; t = np.linspace(0, 2 * np.pi, 60); w = np.linspace(-1, 1, 15)
    for s in (-1, 1):
        L = (1 - np.cos(t)) / 2; T, W = np.meshgrid(np.arange(60), w, indexing='ij'); l = L[T]; wide = .0022 + .0050 * sm(l * 1.1); fold = .0007 * np.cos(W * 7) * (1 - l)
        out.append(grid(np.stack([s * .0145 * l, -.0022 - .0036 * np.sin(t[T]) * sm(l * 3) - fold - .0012 * l, W * wide + .0018 * l], -1) * k))
        q = np.linspace(0, 1, 30); T, W = np.meshgrid(q, w, indexing='ij'); notch = .0032 * (1 - np.abs(W)) * sm((T - .8) / .2); out.append(grid(np.stack([s * (.0015 + .0085 * T) + W * (.0014 + .0026 * T), -.0012 - .0012 * np.sin(T * 7), -.0165 * T + notch - .001], -1) * k))
    out.append(ball(.0030 * k, (0, -.0030 * k, 0), (.95, .8, 1.15))); return out


def rose(k=1.):
    out = []; rng = np.random.default_rng(3)
    for ring, (n, r, tall, open_) in enumerate(((3, .0016, .0062, .10), (4, .0032, .0060, .35), (5, .0050, .0052, .75), (6, .0068, .0040, 1.15))):
        for i in range(n):
            a0 = 2 * np.pi * (i + .37 * ring) / n + rng.uniform(-.1, .1); half = 2 * np.pi / n * .72; U, V = np.meshgrid(np.linspace(-1, 1, 21), np.linspace(0, 1, 15), indexing='ij'); a = a0 + U * half
            edge = 1 - .32 * np.abs(U) ** 2.4; R = r * (.35 + .65 * V ** .6) + open_ * .0036 * V ** 3 + .0006 * U * V; up_ = tall * V * edge - open_ * .0014 * V ** 4 + .0003 * np.sin(U * 5 + i) * V; out.append(grid(np.stack([R * np.cos(a), -up_, R * np.sin(a)], -1) * k))
    return out


def leaf(s, k=1.):
    U, V = np.meshgrid(np.linspace(0, 1, 24), np.linspace(-1, 1, 11), indexing='ij'); w = .0042 * np.sin(np.pi * U ** .8); return grid(np.stack([s * (.004 + .013 * U), -.0008 - .0010 * np.sin(np.pi * U) + .0012 * np.abs(V), V * w - .003 * U], -1) * k)


def buckle(k=1.):
    t = np.linspace(0, 2 * np.pi, 80, endpoint=False); e = np.sign(np.cos(t)) * np.abs(np.cos(t)) ** .5 * .0052, np.sign(np.sin(t)) * np.abs(np.sin(t)) ** .5 * .0062; b = np.linspace(0, 2 * np.pi, 12, endpoint=False); c = np.stack([e[0], 0 * t, e[1]], -1); o = c / np.linalg.norm(c, axis=1)[:, None]
    P = c[:, None] + .0009 * (np.cos(b)[None, :, None] * o[:, None] + np.sin(b)[None, :, None] * np.array([0, 1, 0])); return grid(np.concatenate([P, P[:1]]) * k, True)


def surface(d, part, at, along):
    """The point of a part furthest out along a direction near `at`, and a frame there (columns: right, inward, up)."""
    v = d[part + '_v'].astype(float); m = np.linalg.norm((v - at) - np.outer((v - at) @ along, along), axis=1) < .003; p = v[m][np.argmax(v[m] @ along)]; o = -np.asarray(along, float); r = np.cross(o, [0, 0, 1.]); r /= np.linalg.norm(r); return p, np.stack([r, o, np.cross(r, o)], 1)


def pieces(style):
    """Everything on one right foot: (name, vertices, faces, colours, kind)."""
    d = np.load(S + 'shoe.npz'); q = STYLES[style]; out = []; cloth = q.get('cloth', 'patent' if style == 'rose' else 'satin'); metal = hx(q.get('metal', 'd9a595'))
    def add(name, v, f, c, kind): c = np.asarray(c, float); out.append((name, np.asarray(v, float), f, np.tile(c, (len(v), 1)) if c.ndim == 1 else c, kind))
    v = d['sock_v']; add('sock', v, d['sock_f'], sock(style, v[:, 0], v[:, 1] - d['ankle'][1], v[:, 2]), 'knit')
    v = d['upper_v']; c = np.tile(hx(q['upper']), (len(v), 1))
    if style == 'patch':                                         # sewn from two cloths with a pale running stitch
        s = v[:, 1] + .35 * np.abs(v[:, 0]) + .096; toe = sm(-s / .0012); c = c * (1 - toe[:, None]) + hx('3d7080') * .9 * toe[:, None]; st = np.exp(-((np.abs(s) - .0028) / .0007) ** 2) * (np.sin((v[:, 0] + v[:, 2]) * 1500) > -.2) * (s > 0); c = c * (1 - st[:, None]) + hx('d9d5e8') * st[:, None]
    e = near_edge(d, v); st = np.exp(-((e - .0040) / .00055) ** 2) * (np.sin((v[:, 1] + v[:, 2]) * 2 * np.pi / .0032) > -.25); c = c * (1 - .55 * st[:, None]) + hx(q['edge']) * .55 * st[:, None]; c = c * (1 - .16 * np.exp(-e / .0025))[:, None] * (1 - .14 * sm((.012 - v[:, 2]) / .012))[:, None]
    add('upper', v, d['upper_f'], c, cloth); add('edge', d['edge_v'], d['edge_f'], hx(q['edge']), 'gold' if style in ('ivory', 'glass') else 'satin')
    add('sole', d['sole_v'], d['sole_f'], hx(q['sole']), 'glass' if cloth == 'glass' else 'satin'); add('heel', d['heel_v'], d['heel_f'], hx(q['upper']) if style != 'patch' else hx('262235'), cloth); add('tip', d['tip_v'], d['tip_f'], metal, 'gold'); add('strap', d['strap_v'], d['strap_f'], hx(q['edge'] if style != 'ivory' else q['upper']), cloth)
    def put(things, p, R, c, kind, name):
        for i, (v, f) in enumerate(things): add(f'{name}{i}', p + np.asarray(v) @ R.T, f, c, kind)
    p, R = surface(d, 'upper', np.array([.001, -.083, .030]), np.array([0, -.55, .835]))
    if q.get('bow'): put(bow(1.15), p, R, hx(q['bow']), 'glass' if cloth == 'glass' else 'satin', 'bow')
    if q.get('pearl'): put([ball(.0030, (0, -.0058, 0))], p, R, hx('f4eef2'), 'pearl', 'pearl')
    if q.get('rose'): put(rose(1.15), p, R, hx(q['rose']), 'petal', 'rose'); put([leaf(-1, 1.1), leaf(1, 1.1)], p, R, hx('2b2a36'), 'satin', 'leaf')
    a = np.array([-1, -.15, .10]); a /= np.linalg.norm(a); p, R = surface(d, 'strap', np.array([0, -.020, .057]), a); tilt = -.80; Q = np.array([[math.cos(tilt), 0, math.sin(tilt)], [0, 1, 0], [-math.sin(tilt), 0, math.cos(tilt)]])
    put([buckle(.95)], p, R @ Q, metal, 'gold', 'buckle'); return out


def near_edge(d, v):
    from scipy.spatial import cKDTree; return cKDTree(d['edge_v']).query(v, workers=2)[0]


def sock(style, x, y, z):
    """Opaque all the way: fine ribs that run up the leg, or broad stripes for the patchwork dress."""
    q = STYLES[style]; c = np.tile(hx(q['sock']), (len(x), 1)); a = np.arctan2(x, -y); r = q['rib'] * np.cos(a * 58); c = c * (1 + r)[:, None]
    if q.get('stripe'): w = sm((np.sin(z * 2 * np.pi / .062) + .10) / .16); c = c * (1 - w[:, None]) + hx(q['stripe']) * w[:, None]
    return np.clip(c, 0, 1)


def dress_up(o, kind):
    n = o.data.materials[0].node_tree; b = n.nodes['Principled BSDF']; s = lambda **k: [b.inputs[a.replace('_', ' ')].__setattr__('default_value', v) for a, v in k.items()]
    def grain(scale, strength, depth, stretch=(1, 1, 1)):        # threads and tiny creases, so nothing looks moulded
        q = n.nodes.new('ShaderNodeTexCoord'); m = n.nodes.new('ShaderNodeMapping'); m.inputs['Scale'].default_value = stretch; t = n.nodes.new('ShaderNodeTexNoise'); t.inputs['Scale'].default_value = scale; t.inputs['Detail'].default_value = 5; k = n.nodes.new('ShaderNodeBump'); k.inputs['Strength'].default_value = strength; k.inputs['Distance'].default_value = depth
        n.links.new(q.outputs['Object'], m.inputs['Vector']); n.links.new(m.outputs['Vector'], t.inputs['Vector']); n.links.new(t.outputs['Fac'], k.inputs['Height']); n.links.new(k.outputs['Normal'], b.inputs['Normal'])
    if kind == 'satin': s(Roughness=.50, Sheen_Weight=.55, Sheen_Roughness=.35, Anisotropic=.5); grain(420, .45, .0009, (1, .22, 1))
    if kind == 'patent': s(Roughness=.36, Coat_Weight=.22, Coat_Roughness=.16); grain(230, .30, .0008)
    if kind == 'glass':                                          # cut crystal: small facets, each with its own glint
        s(Roughness=.13, Transmission_Weight=.72, IOR=1.5, Coat_Weight=.5, Coat_Roughness=.06); q = n.nodes.new('ShaderNodeTexCoord'); w = n.nodes.new('ShaderNodeTexVoronoi'); w.inputs['Scale'].default_value = 210; k = n.nodes.new('ShaderNodeBump'); k.inputs['Strength'].default_value = .55; k.inputs['Distance'].default_value = .0022
        n.links.new(q.outputs['Object'], w.inputs['Vector']); n.links.new(w.outputs['Distance'], k.inputs['Height']); n.links.new(k.outputs['Normal'], b.inputs['Normal'])
    if kind == 'gold': s(Metallic=1., Roughness=.33); grain(160, .25, .0006)
    if kind == 'pearl': s(Roughness=.16, Coat_Weight=.6, Sheen_Weight=.3)
    if kind == 'petal': s(Roughness=.66, Sheen_Weight=.6); grain(300, .5, .0008)
    if kind == 'knit':
        s(Roughness=.88, Sheen_Weight=.45); grain(650, .55, .0010)


def place(parts, at, turn, mirror):
    import scene; c, s = math.cos(turn), math.sin(turn)
    for name, v, f, col, kind in parts:
        v = v * [-1 if mirror else 1, 1, 1]; v = np.c_[v[:, 0] * c - v[:, 1] * s, v[:, 0] * s + v[:, 1] * c, v[:, 2]] + at; o = scene.mesh(name, v, f[:, ::-1] if mirror else f, np.clip(col, 0, 1)); dress_up(o, kind)
        if name.startswith(('bow', 'rose', 'leaf')): m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = .0005


def show(style, path):
    import scene, bpy; from mathutils import Vector
    sc = scene.start(); parts = pieces(style)
    for l in [o for o in bpy.data.objects if o.type == 'LIGHT']: bpy.data.objects.remove(l)
    place(parts, (-.058, .015, .0042), math.radians(62), False); place(parts, (.078, -.012, .0042), math.radians(28), True)
    def area(at, size, power, color):
        l = bpy.data.lights.new('l', 'AREA'); l.size = size; l.energy = power; l.color = color; o = bpy.data.objects.new('l', l); sc.collection.objects.link(o); o.location = at; o.rotation_euler = (Vector((0, 0, .06)) - Vector(at)).to_track_quat('-Z', 'Y').to_euler()
    area((-.5, -.7, .8), .45, 6.5, (1, .96, .95)); area((.8, -.2, .4), .3, 3.2, (.78, .70, 1)); area((.1, .8, .6), .5, 6., (.70, .62, 1)); w = sc.world.node_tree.nodes['Background'].inputs; w[0].default_value = (.30, .25, .46, 1); w[1].default_value = .55
    bpy.ops.mesh.primitive_plane_add(size=6); g = bpy.context.object; m = bpy.data.materials.new('g'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (.060, .040, .105, 1); b.inputs['Roughness'].default_value = .42; g.data.materials.append(m)
    sc.render.film_transparent = False; sc.cycles.samples = int(os.environ.get('GG_SAMPLES', 48)); sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get('GG_THREADS', 4)); scene.shot(path, (.008, 0, .083), .345, 0, 1300, 1064, pitch=.34)


def on_foot(v, foot):
    """Where the foot of feet.py lies on hers: mirror, x, y, turn, height."""
    from scipy.spatial import cKDTree; from scipy.optimize import least_squares
    t = cKDTree(v); low = v[v[:, 2] < .05].mean(0); best = None; foot = foot[foot[:, 2] < .085][::7]
    for m in (1, -1):
        P = foot * [m, 1, 1]
        for a in np.radians([-45, 0, 45]):
            X = lambda p: np.c_[P[:, 0] * np.cos(p[2]) - P[:, 1] * np.sin(p[2]) + p[0], P[:, 0] * np.sin(p[2]) + P[:, 1] * np.cos(p[2]) + p[1], P[:, 2] + p[3]]
            r = least_squares(lambda p: t.query(X(p))[0], [*(low - P.mean(0))[:2], a, 0], loss='soft_l1', f_scale=.004); d = np.sqrt((t.query(X(r.x))[0] ** 2).mean())
            if best is None or d < best[0]: best = d, m, r.x
    print('foot fits to', round(best[0], 4), flush=True); assert best[0] < .006; return best[1], best[2]


def wear(glb, style, path):
    import scene, bpy; from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components; from scipy.spatial import cKDTree
    scene.start(); bpy.ops.import_scene.gltf(filepath=glb); d = np.load(S + 'shoe.npz'); own = np.load(S + 'foot.npz')['v']; STAND = .0042; HEM = .62
    for o in [o for o in bpy.data.objects if o.type in ('LIGHT', 'CAMERA')]: bpy.data.objects.remove(o)
    b = bpy.data.objects['Body']; v = np.array([b.matrix_world @ q.co for q in b.data.vertices]); f = np.array([list(p.vertices) for p in b.data.polygons]); col = np.array([q.color for q in b.data.color_attributes[0].data])[:, :3]
    _, first, iv = np.unique(v.round(5), axis=0, return_index=True, return_inverse=True); f = iv.ravel()[f]; v = v[first]; col = col[first]; f = f[(f[:, 0] != f[:, 1]) & (f[:, 1] != f[:, 2]) & (f[:, 0] != f[:, 2])]
    l = connected_components(coo_matrix((np.ones(len(f) * 2), (np.r_[f[:, 0], f[:, 1]], np.r_[f[:, 1], f[:, 2]])), shape=(len(v),) * 2), False)[1]
    feet = [i for i in np.unique(l) if (l == i).sum() > 2000 and v[l == i][:, 2].min() < .02 and v[l == i][:, 2].max() < .2]; assert len(feet) == 2
    lift = d['ankle'][2] + STAND - .080; keep = f[~np.isin(l[f[:, 0]], feet)]; v = v + [0, 0, lift]; leg = (v[keep][:, :, 2] < HEM + .02).all(1)
    def fine(v, f):                                              # each triangle into four, for the ribs
        e = np.sort(np.r_[f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]], 1); u, i = np.unique(e, axis=0, return_inverse=True); i = i.ravel().reshape(3, -1) + len(v); a, b_, c = f.T; return np.r_[v, v[u].mean(1)], np.r_[np.c_[a, i[0], i[2]], np.c_[i[0], b_, i[1]], np.c_[i[2], i[1], c], np.c_[i[0], i[1], i[2]]]
    use, g = np.unique(keep[leg], return_inverse=True); lv, lf = v[use], g.reshape(-1, 3)
    for _ in range(2): lv, lf = fine(lv, lf)
    n = np.zeros_like(lv); q = np.cross(lv[lf[:, 1]] - lv[lf[:, 0]], lv[lf[:, 2]] - lv[lf[:, 0]])
    for k in range(3): np.add.at(n, lf[:, k], q)
    lv = lv + n / np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None] * .0012; rim = cKDTree(lv[edge_of(lf)]).query(lv)[0]; lv = lv - n / np.maximum(np.linalg.norm(n, axis=1), 1e-9)[:, None] * (.0022 * (1 - sm(rim / .022)))[:, None]; shade = np.zeros((len(lv), 3)); above = np.full(len(lv), 9.); put = []; spot = {i: v[l == i][v[l == i][:, 2] > v[l == i][:, 2].max() - .02][:, :2].mean(0) for i in feet}
    for i in feet:
        m, (x, y, a, _) = on_foot(v[l == i] - [0, 0, lift], own); R = np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]]); ank = np.array([0, .030, .080]) * [m, 1, 1] @ R.T + [x, y, 0]; at = ank - d['ankle'] * [m, 1, 1] @ R.T; at[2] = STAND
        mine = np.linalg.norm(lv[:, :2] - spot[i], axis=1) <= np.min([np.linalg.norm(lv[:, :2] - s, axis=1) for s in spot.values()], 0)
        p = (lv[mine] - at) @ R * [m, 1, 1]; z = p[:, 2]; above[mine] = z - d['ankle'][2]; bins = np.linspace(z.min(), z.max(), 40); mid = lambda s: np.array([(p[np.abs(z - h) < .012, s].min() + p[np.abs(z - h) < .012, s].max()) / 2 for h in bins]); cx, cy = mid(0), mid(1); shade[mine] = sock(style, p[:, 0] - np.interp(z, bins, cx), p[:, 1] - np.interp(z, bins, cy), z)
        skin = cKDTree(p); top = d['ankle'][2] + .058; parts = pieces(style)
        for name, w, g, c, kind in parts:
            if name == 'sock':                                   # flows into her own shin
                k = sm((w[:, 2] - d['ankle'][2] - .012) / .034)[:, None]; dist, j = skin.query(np.c_[w[:, :2], np.maximum(w[:, 2], d['ankle'][2] + .030)], k=12); near = (p[j] / (dist + 1e-4)[..., None]).sum(1) / (1 / (dist + 1e-4)).sum(1)[:, None]; near[:, :2] -= (near[:, :2] - np.c_[np.interp(near[:, 2], bins, cx), np.interp(near[:, 2], bins, cy)]) * .03 * sm((w[:, 2] - d['ankle'][2] - .046) / .010)[:, None]; w = w * (1 - k) + np.c_[near[:, :2], w[:, 2]] * k; g = g[(w[g][:, :, 2] < top).all(1)]; c = sock(style, w[:, 0] - np.interp(w[:, 2], bins, cx) * k[:, 0], w[:, 1] - d['ankle'][1] * (1 - k[:, 0]) - np.interp(w[:, 2], bins, cy) * k[:, 0], w[:, 2])
            put.append((f'{name}_{"R" if m > 0 else "L"}', (w * [m, 1, 1]) @ R.T + at, g[:, ::-1] if m < 0 else g, c, kind))
    for o in list(bpy.data.objects):
        if o.name in ('Dress', 'Hair', 'Head'): o.location.z += lift
    bpy.data.objects.remove(b); use, g = np.unique(keep[~leg], return_inverse=True); scene.mesh('Body', v[use], g.reshape(-1, 3), np.clip(col[use], 0, 1) ** (1 / 2.2)); put.append(('Stockings', lv, lf[(above[lf] > .048).all(1)], shade, 'knit'))
    for name, w, g, c, kind in put: o = scene.mesh(name, w, g, np.clip(c, 0, 1)); o['kind'] = kind
    for m in bpy.data.materials:                                 # the inside glow of scene.mesh would light her up in other programs
        for l in list(m.node_tree.links):
            if l.to_socket.name.startswith('Emission'): m.node_tree.links.remove(l)
        m.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 0
    bpy.ops.export_scene.gltf(filepath=path, export_extras=True, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_yup=True)


def edge_of(f):
    e = np.sort(np.r_[f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]], 1); u, c = np.unique(e, axis=0, return_counts=True); return np.unique(u[c == 1])


def look(glb, path, yaw=20, part='all'):
    import scene, bpy
    sc = scene.start(); bpy.ops.import_scene.gltf(filepath=glb)
    for o in [o for o in bpy.data.objects if o.type == 'MESH']:
        n = o.data.materials[0].node_tree; b = n.nodes['Principled BSDF']; q = n.nodes.new('ShaderNodeVertexColor'); q.layer_name = o.data.color_attributes[0].name; n.links.new(q.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .62
        if o.get('kind'): dress_up(o, o['kind'])
        if o.name.startswith(('bow', 'rose', 'leaf')): m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = .0005
    yaw = float(yaw); scene.lights(math.radians(yaw)); studio(sc, yaw); sc.cycles.samples = int(os.environ.get('GG_SAMPLES', 32)); sc.render.threads_mode = 'FIXED'; sc.render.threads = int(os.environ.get('GG_THREADS', 2))
    if part == 'feet': scene.shot(path, (-.01, 0, .15), .44, yaw, 1000, 800, pitch=.28)
    else: scene.shot(path, (.03, 0, .82), 1.86, yaw, 800, 1200, pitch=.08)


def studio(sc, yaw):
    import bpy
    bpy.ops.mesh.primitive_plane_add(size=30); g = bpy.context.object; m = bpy.data.materials.new('g'); m.use_nodes = True; b = m.node_tree.nodes['Principled BSDF']; b.inputs['Base Color'].default_value = (.060, .040, .105, 1); b.inputs['Roughness'].default_value = .42; g.data.materials.append(m); sc.render.film_transparent = False; a = math.radians(yaw)
    bpy.ops.mesh.primitive_plane_add(size=30, location=(-2.6 * math.sin(a), 2.6 * math.cos(a), 0), rotation=(math.pi / 2, 0, a)); bpy.context.object.data.materials.append(m)


if __name__ == '__main__':
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); a = sys.argv[2:]
    dict(make=make, show=show, wear=wear, look=look)[sys.argv[1]](*a)
