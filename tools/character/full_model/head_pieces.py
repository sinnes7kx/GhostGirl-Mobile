"""head_pieces.py game [ID...]             headpieces for the game: art/parlour/world and icons
head_pieces.py wear GIRL.glb ID OUT.png [YAW]   one of them on her finished figure

Built on the same head as hairdo.py. The game picture is taken as her sprite sheets are, with the far side hidden by her
head and the crown of her head exactly in the middle, SPAN units wide (62 game pixels to a unit)."""
import sys, os, math
import numpy as np
os.environ.setdefault('GG_WORK', '/tmp'); import heels as H; from hairdo import C, R, way, on, unit, spline, sm
SPAN = .60; ART = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../../..') + '/art/parlour/'; hx = H.hx
ROSEGOLD, SILVER, PEARL, WINE, INK, LILAC = map(hx, ('dba08f', 'c3c3d2', 'f3edf4', '7d1f38', '2b2835', 'c5bdea'))


def tube(P, r, n=90, m=14, closed=False, flat=1.):
    P = np.asarray(P, float); P = spline(np.r_[P, P[:1]] if closed else P, n); r = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, len(np.atleast_1d(r))), np.atleast_1d(r)) if np.ndim(r) else np.full(n, r); T = unit(np.gradient(P, axis=0)); N = unit(P - C); N = unit(N - (N * T).sum(1)[:, None] * T); B = np.cross(T, N); a = np.linspace(0, 2 * np.pi, m, endpoint=False)
    V = P[:, None] + r[:, None, None] * (np.cos(a)[None, :, None] * N[:, None] * flat + np.sin(a)[None, :, None] * B[:, None]); v, f = H.grid(V, True); k = len(v); e = np.arange(m); return np.r_[v, P[:1], P[-1:]], np.r_[f, np.c_[np.full(m, k), e, (e + 1) % m], np.c_[np.full(m, k + 1), (n - 1) * m + (e + 1) % m, (n - 1) * m + e]]


def frame(at, up=(0, 0, 1)):
    """Right, inward and up on her head at a point; the small things of heels.py are made for that."""
    o = -unit((at - C) / R ** 2); r = unit(np.cross(o, up)); return np.stack([r, o, np.cross(r, o)], 1)


def put(things, at, F, color, kind, k=1.): return [(at + (np.asarray(v) * k) @ F.T, f, color, kind) for v, f in things]


def gem(at, r, color=PEARL, kind='pearl', sq=(1, 1, 1)): v, f = H.ball(r, (0, 0, 0), sq); return [(v + at, f, color, kind)]


def tiara():
    """Rose-gold scrollwork rising to a crescent moon with a pearl."""
    base = lambda az, up=0.: C + way(az, .60 + .12 * math.cos(math.radians(az))) * 1.075 + np.array([0, -.10, 1]) * up; out = [(*tube([base(a) for a in np.linspace(-98, 98, 25)], [.0016, .0034, .0036, .0034, .0016], 160), ROSEGOLD, 'gold'), (*tube([base(a, .0085) for a in np.linspace(-84, 84, 25)], [.0008, .0018, .0018, .0018, .0008], 160), ROSEGOLD, 'gold')]
    for a in np.linspace(-78, 78, 27): out += gem(base(a, .0043) * 1. + unit(base(a) - C) * .0030, .0024)
    for a in (-66, -44, -22, 22, 44, 66):                          # pairs of scrolls that lean on each other, higher towards the middle
        h = .020 + .024 * math.cos(math.radians(a * 1.25)); s = 1 if a > 0 else -1
        for q in (-1, 1): out.append((*tube([base(a + q * 10, .009), base(a + q * 9, .009 + h * .45), base(a + q * 3.2, .009 + h * .80), base(a + q * .4, .009 + h), ], [.0017, .0021, .0017, .0012]), ROSEGOLD, 'gold')); t = np.linspace(0, 1, 26); out.append((*tube([base(a + q * (9 - 5.2 * k) + q * 2.6 * math.cos(k * 7) * (1 - k), .009 + h * .30 + .0075 * math.sin(k * 7) * (1 - k)) for k in t], [.0015, .0009]), ROSEGOLD, 'gold'))
        out += gem(base(a, .0125 + h), .0040); out += gem(base(a, .009 + h * .45), .0036, LILAC, 'glass', (1, 1, 1.5))
    m = base(0, .046); F = frame(base(0)); t = np.linspace(-2.45, 2.45, 41); out.append((*tube([m + F @ np.array([.0205 * math.sin(k), -.002, -.0205 * math.cos(k)]) for k in t], [.0006, .0044, .0062, .0044, .0006], 120), ROSEGOLD, 'gold')); out += gem(m + F @ np.array([0, -.003, .004]), .0078); out += gem(m + F @ np.array([0, -.003, .033]), .0030)
    for q in (-1, 1): out.append((*tube([base(q * 3, .009), base(q * 6, .018), base(q * 4, .028)], [.0020, .0016]), ROSEGOLD, 'gold'))
    return out


def star(at, F, r, color=PEARL, kind='gold'):
    """A small four-pointed star with a ridge."""
    a = np.arange(8) * np.pi / 4; q = np.where(np.arange(8) % 2 == 0, r, r * .26); q[[0, 4]] *= .72; ring = np.c_[q * np.sin(a + np.pi / 2), 0 * a, q * np.cos(a + np.pi / 2)]; v = np.r_[ring, [[0, -r * .20, 0], [0, r * .20, 0]]]; e = np.arange(8); f = np.r_[np.c_[np.full(8, 8), e, (e + 1) % 8], np.c_[np.full(8, 9), (e + 1) % 8, e]]; w = v[f].reshape(-1, 3); return [(at + w @ F.T, np.arange(len(w)).reshape(-1, 3), color, kind)]


def halo():
    """A thin crescent of moon behind her head, with stars strung in its opening."""
    c = C + [0, .115, .058]; F = np.stack([[math.cos(math.radians(-32)), math.sin(math.radians(-32)), 0], [-math.sin(math.radians(-32)), math.cos(math.radians(-32)), 0], [0, 0, 1.]], 1); P = lambda a, r, d=0.: c + F @ np.array([r * math.sin(a), d, r * math.cos(a)]); out = []; t = np.linspace(.62, 2 * np.pi - .62, 81) + .30
    out.append((*tube([P(a, .150 - .010 * math.sin((a - t[0]) / (t[-1] - t[0]) * np.pi)) for a in t], np.r_[.0008, .0065, .0110, .0128, .0110, .0065, .0008], 260, 20, flat=1.), hx('dfe0f2'), 'moon')); out.append((*tube([P(a, .1705, .002) for a in t[6:-6]], [.0006, .0015, .0015, .0006], 200), ROSEGOLD, 'gold'))
    for i, a in enumerate(np.linspace(-.46, .46, 5) + .30): r = (.0095, .0125, .0185, .0125, .0095)[i]; out += star(P(a, .150 + .010 * math.cos((a - .3) * 3)), F, r, hx('f1e6ee'), 'gold')
    out.append((*tube([P(a, .150 + .010 * math.cos((a - .3) * 3), .001) for a in np.linspace(-.60, .60, 15) + .30], .0007, 80, 8), ROSEGOLD, 'gold'))
    for a in np.linspace(t[12], t[-13], 11): out.append((*tube([P(a, .1715), P(a, .186 + .006 * math.sin(a * 5))], [.0014, .0004], 12, 8), ROSEGOLD, 'gold')); out += gem(P(a, .1715), .0026)
    return out


def horns():
    """Two small ridged horns that curl back, dark at the foot and silver at the tips."""
    out = []
    for s in (-1, 1):
        a = C + way(s * 48, .74) * .985; o = unit((a - C) / R ** 2); t = np.linspace(0, 1, 12); side = np.array([s, 0, 0]); back = np.array([0, 1, 0]); P = np.array([a + o * .070 * math.sin(k * 1.75) + side * (.034 * math.sin(k * 2.4)) + back * (.052 * k ** 1.6) + np.array([0, 0, .040]) * k ** 2.2 for k in t]); n = 150; k = np.linspace(0, 1, n); r = .0150 * (1 - k ** 1.35) ** .95 * (1 + .075 * np.sin(k * 62 - .6 * np.sin(k * 9)) * (1 - k)) + .0005; v, f = tube(P, r, n, 26)
        z = np.r_[np.repeat(k, 26), 0, 1][:, None]; c = hx('3a3346') * (1 - sm(z * 1.15)) + SILVER * sm(z * 1.15); g = np.r_[np.repeat(np.sin(k * 62 - .6 * np.sin(k * 9)), 26), 0, 0][:, None]; out.append((v, f, np.clip(c * (1 + .16 * g), 0, 1), 'horn')); F = frame(a)
        ring = lambda h, w: [(*tube([P[0] + o * h + (math.cos(q) * F[:, 0] + math.sin(q) * F[:, 2]) * w for q in np.linspace(0, 2 * np.pi, 20, endpoint=False)], .0017, 60, 10, True), ROSEGOLD, 'gold')]; out += ring(.010, .0178) + ring(.015, .0172); out += gem(P[0] + o * .0125 + unit(np.array([s * .3, -1, .2])) * .0182, .0032)
    return out


def comb():
    """Black and wine roses with leaves and falling pearls, worn over one ear."""
    out = []; at = lambda az, z, up=0.: C + way(az, z) * (1.06 + up)
    for az, z, k, color in ((-62, .40, 2.7, WINE), (-86, .34, 2.1, INK), (-42, .62, 2.0, hx('4d1a33')), (-78, .62, 1.6, hx('a14a62')), (-104, .10, 1.45, WINE)): p = at(az, z); out += put(H.rose(1.), p, frame(p), color, 'petal', k)
    for az, z, s in ((-50, .22, -1), (-96, .52, 1), (-30, .50, -1), (-112, .28, 1), (-66, .74, -1)): p = at(az, z, -.01); out += put([H.leaf(s, 1.), H.leaf(-s, .8)], p, frame(p), hx('33463f'), 'satin', 2.0)
    for j, (az, n) in enumerate(((-72, 9), (-82, 12), (-92, 8))):
        p = at(az, .10, .02); chain = [p + np.array([-.002 * i, 0, -.0095 * i]) + unit(way(az, 0)) * .002 * i ** .5 for i in range(n)]; out.append((*tube(chain, .0007, 40, 8), SILVER, 'gold'))
        for i, q in enumerate(chain): out += gem(q, .0026 + .0016 * (i == n - 1))
    return out


def ribbon():
    """A big soft satin bow at the back of her crown."""
    p = C + way(158, .80) * 1.04; F = np.stack([[.93, -.36, 0], [.35, .90, -.26], [.09, .24, .966]], 1); return put(H.bow(1.), p, F, hx('b9a6d8'), 'satin', 7.2) + gem(p + F @ np.array([0, -.026, 0]), .0085, ROSEGOLD, 'gold') + gem(p + F @ np.array([0, -.034, 0]), .0046)


PIECES = dict(tiara_moon_pearl=tiara, halo_crescent_stars=halo, horns_silver_imp=horns, comb_black_rose=comb, bow_moon_satin=ribbon)


def build(name):
    import scene
    for i, (v, f, c, kind) in enumerate(PIECES[name]()):
        c = np.asarray(c, float); o = scene.mesh(f'{name}{i}', v, f, np.tile(c, (len(v), 1)) if c.ndim == 1 else c, kind != 'gold' or len(v) > 24); b = o.data.materials[0].node_tree.nodes['Principled BSDF']
        if kind == 'moon': b.inputs['Roughness'].default_value = .38; b.inputs['Coat_Weight'.replace('_', ' ')].default_value = .4; b.inputs['Emission Strength'].default_value = .22; [o.data.materials[0].node_tree.links.remove(l) for l in list(o.data.materials[0].node_tree.links) if l.to_socket.name == 'Emission Strength']
        elif kind == 'horn': b.inputs['Roughness'].default_value = .42
        else: H.dress_up(o, kind)
        if kind in ('petal', 'satin'): m = o.modifiers.new('s', 'SOLIDIFY'); m.thickness = .0006


def game(*names):
    import scene, bpy; from PIL import Image
    for name in names or PIECES:
        s = scene.start(); s.cycles.samples = 40; s.render.threads_mode = 'FIXED'; s.render.threads = int(os.environ.get('GG_THREADS', 2)); build(name); v, f = H.ball(1., (0, 0, 0)); head = scene.mesh('head', v * R * 1.005 + C, f, np.ones((len(v), 3))); head.is_holdout = True; head.hide_render = name.startswith('halo_');      # a halo is drawn behind her
        crown = C + [0, 0, R[2]]
        scene.shot(ART + f'world/{name}.png', tuple(crown), SPAN, -55, 512, 512); head.hide_render = True; scene.lights(math.radians(-25)); pts = np.concatenate([q[0] for q in PIECES[name]()]); a = math.radians(-22); u = np.c_[pts @ [math.cos(a), math.sin(a), 0], pts[:, 2]]; lo, hi = u.min(0), u.max(0); mid = (lo + hi) / 2; scene.shot(ART + f'icons/{name}.png', (mid[0] * math.cos(a), mid[0] * math.sin(a), mid[1]), (hi - lo).max() * 1.12, -22, 512, 512); card(ART + f'icons/{name}.png'); print(name, flush=True)


def card(path):
    """An icon is the painted card of the Moon Circlet with this piece in its place."""
    from PIL import Image; from scipy.ndimage import gaussian_filter
    a = np.asarray(Image.open(path).convert('RGBA').resize((330, 330), Image.LANCZOS)).astype(float) / 255; bg = np.asarray(Image.open(ART + 'icons/halo_moon.png').convert('RGB')).astype(float) / 255; y, x = np.mgrid[:512, :512] / 511.; hole = np.zeros((512, 512)); hole[120:400, 60:452] = 1; hole = gaussian_filter(hole, 9)[..., None]; edge = [bg[108:116, 90:420].mean((0, 1)), bg[404:412, 90:420].mean((0, 1))]; k = np.clip((y - .22) / .57, 0, 1)[..., None]; light = np.exp(-((x - .5) ** 2 + (y - .5) ** 2) * 9)[..., None] * .10
    bg = bg * (1 - hole) + (edge[0] * (1 - k) + edge[1] * k) * hole + light * hx('9c86c8'); s = np.s_[91:421, 91:421]; bg[s] = a[..., :3] * a[..., 3:] + bg[s] * (1 - a[..., 3:]); Image.fromarray((bg.clip(0, 1) * 255 + .5).astype('uint8')).save(path, optimize=True)


def wear(glb, name, path, yaw=25):
    import scene, bpy
    s = scene.start(); bpy.ops.import_scene.gltf(filepath=glb); s.cycles.samples = int(os.environ.get('GG_SAMPLES', 16)); s.render.threads_mode = 'FIXED'; s.render.threads = int(os.environ.get('GG_THREADS', 2)); yaw = float(yaw); scene.lights(math.radians(yaw) * .6)
    for o in bpy.data.objects:
        if o.type == 'MESH': n = o.data.materials[0].node_tree; b = n.nodes['Principled BSDF']; q = n.nodes.new('ShaderNodeVertexColor'); q.layer_name = o.data.color_attributes[0].name; n.links.new(q.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .46 if o.name == 'Hair' else .62
    build(name); scene.shot(path, (.047, .02, 1.435), .62, yaw, 640, 640)


if __name__ == '__main__': dict(game=game, wear=wear)[sys.argv[1]](*sys.argv[2:])
