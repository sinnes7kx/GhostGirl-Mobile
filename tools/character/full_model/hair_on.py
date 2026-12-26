"""hair_on.py prep GIRL.glb RIGGED.glb     her head, and her body with its bones, into GG_WORK/hair (once)
hair_on.py render STYLE SHEET PART/OF [CELLS]   a hairstyle of hairdo.py in every cell of a sheet
hair_on.py pack STYLE SHEET...           art/player/girl/hair/STYLE/SHEET_hair.png, drawn instead of her long hair

The poses are solved again from motion.py and acting.py at the times written in player/ghost_girl_sheets.gd, and `render`
stops when her head is not where that file says. Loose hair hangs on its own strands and swings; her body only hides
what is behind it."""
import sys, os, json, math
from types import SimpleNamespace as NS
import numpy as np
W0 = os.environ.setdefault('GG_WORK', '/tmp').rstrip('/') + '/hair/'; os.makedirs(W0, exist_ok=True)
if not os.path.exists(W0 + 'lite.npz'): np.savez(W0 + 'lite.npz')          # animate.py wants her mesh; only its cloth and clips are used here
os.environ['GG_WORK'] = W0; HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import animate as A, motion as M, rig, hairdo as H
from motion import sm
ROOT = os.path.abspath(HERE + '/../../..'); ART = ROOT + '/art/player/girl/hair/'; UP = np.array([0, 0, M.FLOOR]); W, HH, X0, Y0, PX, SS, WORLD = 200, 256, 76, 250, 144, 2, 62
CLIP = dict(hook_idle='idle', idle_nails='nails', hook_walk='run', stroll='walk', hook_jump='jump', land_tidy='jump', object_rest='carry_idle', hook_swing='swing', hook_use='hook', hook_air='airhook', hook_release='release', spell_cast='spell', object_throw='throw', object_carry='carry', object_pickup='pickup')
START = dict(hook_jump=.13, land_tidy=1.2, spell_cast=.30, object_pickup=.20)
rig.SKIRT = rig.HAIR = (0, (0,)); STILL = NS(F0=None, frames=lambda p: None, m=1, X=None); GIRL = NS(skirt=STILL, hair=STILL)      # only the bones of her body


def sheets(): t = open(ROOT + '/player/ghost_girl_sheets.gd').read(); t = t[t.index('const CLIPS := ') + 15:]; return json.loads(t[:t.rindex('}') + 1])


# ---------------------------------------------------------------------------- her body, only to hide hair behind it
def prep(glb, rigged):
    import scene, bpy
    from scipy.spatial import cKDTree
    def tris(o): o.data.calc_loop_triangles(); return np.array([t.vertices[:] for t in o.data.loop_triangles])
    P = lambda o: np.array([o.matrix_world @ v.co for v in o.data.vertices])
    scene.start(); bpy.ops.import_scene.gltf(filepath=glb); q = bpy.data.objects['Head']; a = P(q); af = tris(q); H.clear(q); head, hf = P(q), tris(q); gone = cKDTree(head).query(a)[0] > 1e-6; af = af[gone[af].all(1)]
    scene.start(); bpy.ops.import_scene.gltf(filepath=rigged); b = P(bpy.data.objects['Head']); T = cKDTree(b); R = np.eye(3); t = b.mean(0) - a.mean(0)
    for i in range(80):                                          # the same head in another pose: how it was turned
        x = a @ R.T + t; d, j = T.query(x); k = d <= np.quantile(d, .9); x, y = a[k], b[j[k]]; u, _, v = np.linalg.svd((x - x.mean(0)).T @ (y - y.mean(0))); R = v.T @ np.diag([1, 1, np.linalg.det(v.T @ u.T)]) @ u.T; t = y.mean(0) - R @ x.mean(0)
    assert np.quantile(d, .9) < 1e-4, 'not the same head'
    names = [b.name for b in bpy.data.objects['GhostGirl'].data.bones]; own = [n for n in names if n[:4] not in ('Skir', 'Hair')]; to = [own.index(n if n in own else 'Hips' if n[0] == 'S' else 'Head') for n in names]; V, F, K, n = [], [], [], 0
    for part in ('Body', 'Dress'):
        o = bpy.data.objects[part]; v = P(o); f = tris(o); w = np.zeros((len(v), len(own)), 'f4'); g = {q.index: to[names.index(q.name)] for q in o.vertex_groups}
        for i, q in enumerate(o.data.vertices):
            for e in q.groups: w[i, g[e.group]] += e.weight
        V.append(v + UP); F.append(f + n); K.append(w / w.sum(1, keepdims=True)); n += len(v)
    np.savez(W0 + 'body.npz', v=np.concatenate(V), f=np.concatenate(F), w=np.concatenate(K), bones=own, head=head @ R.T + t + UP, hf=hf, strands=a, sf=af, R=R, t=t + UP); print('head fits within', np.quantile(d, .9))


def body(o, B):
    w = B['w']; names = list(B['bones']); v = B['v'].copy()
    for i, S in enumerate(('Right', 'Left')):
        k = w[:, [names.index(S + n) for n in ('UpperArm', 'LowerArm', 'Hand', 'Fingers', 'FingerTips')]].sum(1)[:, None]; v += (A.longer(v, (-1, 1)[i], o['long'][i]) - v) * k
    T = rig.world(o, (None, None), GIRL); m = np.array([T[n] for n in names]); x = np.c_[v, np.ones(len(v))]; out = np.zeros_like(v)
    for i in range(len(names)): k = w[:, i] > 0; out[k] += w[k, i:i + 1] * (x[k] @ m[i, :3].T)
    return out


# ---------------------------------------------------------------------------- hair on strands
class Hair:
    """A hairstyle at rest, and what its loose parts hang on."""
    def __init__(s, style, B):
        fn = getattr(H, style); lock = H.lock
        H.lock = lambda *a, **k: thin(lock, *a, **k)
        try: parts = fn(); fixed = dict(bun=lambda: len(H.swept(H.way(180, .80))), braid=lambda: len(H.swept(H.way(148, -.50), parted=True))).get(style, lambda: 1)()
        finally: H.lock = lock
        turn = lambda v: v @ B['R'].T + B['t']; s.parts = [(turn(np.asarray(v, float)), f, c) for v, f, c in parts]; s.parts.append(own_strands(B)); parts = parts + [(None, None, s.parts[-1][2])]; n = np.cumsum([0] + [len(p[0]) for p in s.parts]); s.v = np.concatenate([p[0] for p in s.parts]); s.f = np.concatenate([p[1] + k for p, k in zip(s.parts, n)]); s.c = np.clip(np.concatenate([p[2] for p in parts]), 0, 1) ** 1.35 * [.99, .98, .945]; s.hang = []          # as deep as her long hair in the game
        at = lambda i, j: np.arange(n[i], n[j]); rest = M.solve(dict(pos=np.zeros(3), pelvis=M.rx(0), spine=M.rx(0), head=M.rx(0), feet=[M.foot_rest(-1), M.foot_rest(1)], arms=[dict(swing=0, out=0, turn=0, flex=0, wrist=0)] * 2, wind=0)); q = lambda k: np.linspace(0, 1, k)
        if style in ('bun', 'braid'):                            # each soft piece at her face on its own strand
            for i in range(fixed, fixed + 4): s.strand(at(i, i + 1), middle(s.parts[i][0], 18), 9, lambda q: 170 * (1 - q) ** 2 + 80, lambda q: .3 + .7 * q); s.hang[-1][0].air = lambda o, c=s.hang[-1][0]: A.Cloth.air(c, o) * [.3, 1, .3]
        if style == 'braid':
            k = fixed + 4; path = np.mean([middle(s.parts[i][0], 18) if len(s.parts[i][0]) == len(s.parts[k][0]) else None for i in range(k, k + 3)], 0); d = path[-1] - path[-4]; d /= np.linalg.norm(d); s.strand(at(k, len(parts) - 1), np.r_[path, path[-1:] + d * np.linspace(.01, .09, 9)[:, None]], 17, lambda q: 150 * (1 - q) ** 2.4 + 12, lambda q: .5 + 1.1 * q); c = s.hang[-1][0]; c.stiff = (.30, 0.); c.air = lambda o: A.Cloth.air(c, o) * [.30, 1, .45]          # a plait is heavy and bends as one
        if style in ('curls', 'bob'): s.curtain(at(1, len(parts) - 1), 13 if style == 'curls' else 9, *((lambda q: 160 * (1 - q) ** 2.4 + 10, lambda q: .6 + 1.7 * q) if style == 'curls' else (lambda q: 190 * (1 - q) ** 1.6 + 55, lambda q: .5 + 1.1 * q)))
        for h in s.hang: h[0].gap = h[0].rest_gap(rest['caps'])

    def cloth(s, X, ks, drag, ring):
        q = np.linspace(0, 1, len(X)); c = A.Cloth(X, 2, 'head', ks(q), drag(q), .25 + .7 * q, ring); c.r_ref = lambda p: np.broadcast_to(np.array([1., 0, 0]), p.shape); c.F0 = c.frames(X); return c

    def strand(s, ix, path, n, ks, drag):
        P = H.spline(path, 400); X = P[np.linspace(0, 399, n).round().astype(int)][:, None]; c = s.cloth(X, ks, drag, 0.); from scipy.spatial import cKDTree; r = cKDTree(P).query(s.v[ix])[1] / 399 * (n - 1); c.bind(s.v[ix], r, np.zeros(len(ix))); s.hang.append((c, ix, np.ones((len(ix), 1))))

    def curtain(s, ix, n, ks, drag):
        v = s.v[ix]; zt, zb, m = .74, v[:, 2].min(), 28; a = np.arctan2(v[:, 0], v[:, 1] - .03); z = np.linspace(zt, zb, n); X = np.zeros((n, m, 3)); r = np.hypot(v[:, 0], v[:, 1] - .03)
        for j in range(m):
            t = -np.pi + M.TAU * j / m; near = np.abs(np.angle(np.exp(1j * (a - t)))) < .24; rad = np.array([np.median(r[k]) if (k := near & (np.abs(v[:, 2] - q) < .03)).sum() > 6 else np.nan for q in z]); ok = ~np.isnan(rad); rad = np.interp(np.arange(n), np.flatnonzero(ok), rad[ok]) if ok.any() else np.full(n, .13); rad = np.convolve(np.r_[rad[0], rad, rad[-1]], [.25, .5, .25], 'valid'); X[:, j] = np.c_[rad * np.sin(t), .03 + rad * np.cos(t), z]
        c = s.cloth(X, ks, drag, .08); c.bind(v, (zt - v[:, 2]) / (zt - zb) * (n - 1), (a + np.pi) / M.TAU * m); s.hang.append((c, ix, sm((.72 - v[:, 2]) / .09)[:, None]))

    def step(s, o): [c.step(o, A.SUB) for c, _, _ in s.hang]
    def state(s): return [c.p.copy() for c, _, _ in s.hang]

    def shape(s, o, st):
        J, R = o['head']; rigid = J + R.apply(s.v - M.NECK); out = rigid.copy()
        for (c, ix, w), p in zip(s.hang, st): out[ix] = c.carry(p) * w + rigid[ix] * (1 - w)
        return out


def own_strands(B):
    """The few strands of her long hair that belong to her head: they are painted on her body sheets, so they stay hair."""
    u, f = np.unique(B['sf'], return_inverse=True); v = B['strands'][u]; f = f.reshape(-1, 3); q = v @ B['R'].T + B['t']; c = B['R'] @ H.C + B['t']; o = H.unit(q - c); g = .5 + .5 * np.sin(np.arctan2(q[:, 0] - c[0], c[1] - q[:, 1]) * 40); return q + o * .0015, f, H.MID * (.88 + .16 * g[:, None])


def thin(lock, P, width, thick, out, seed=0, n=60, m=26, *a, **k): return lock(P, width, thick, out, seed, max(18, int(n * .6)), 18, *a, **k)      # light enough for hundreds of small pictures


def middle(v, m): return v[:len(v) // m * m].reshape(-1, m, 3).mean(1)


# ---------------------------------------------------------------------------- the cells
def act(name, clip, h):
    """The pose and the settled hair at every cell of an animation."""
    c = CLIP.get(name, name); fn, T, k = A.CLIPS[c]; times = np.array(clip['time']) + START.get(name, 0); dt = A.SUB
    if clip['loop']:
        n = clip['count']; k = max(1, round(T / n / dt)); N = n * k; dt = T / N; P = [M.solve(fn(i * dt)) for i in range(N)]; laps = 6 if T < 2 else 3; keep = [[], []]
        for i in range(laps * N):
            h.step(P[i % N])
            if i >= (laps - 2) * N and i % k == k - 1: keep[i // N - laps + 2].append(h.state())
        a, b = keep; return [P[(i + 1) * k - 1] for i in range(n)], [[y * (1 - w) + x * w for x, y in zip(a[i], b[i])] for i in range(n) for w in (float(sm((i + 1) / n)),)]
    o = M.solve(fn(0)); P, st = [], []; want = {}
    for i in range(300): h.step(o)
    for j, t in enumerate(times): want.setdefault(round((t + 1 / 60) * 240), []).append(j)
    for i in range(1, max(want) + 1):
        o = M.solve(fn(i * dt)); h.step(o)
        for _ in want.get(i, ()): P.append(o); st.append(h.state())
    return P, st


def off(P, clip):
    """How far her head is from where the game expects it, in game pixels."""
    q = np.array([A.anchors(o, *A.view(o, -55)[2:])['head'] for o in P]) * [WORLD, -WORLD]; return np.linalg.norm(q - np.array(clip['head']).reshape(-1, 3)[:, :2], axis=1)


def render(style, sheet, part='0/1', cells=None):
    import scene, bpy
    i0, n = map(int, part.split('/')); B = dict(np.load(W0 + 'body.npz')); out = W0 + f'cells_{style}/'; os.makedirs(out, exist_ok=True); s = scene.start(); s.render.threads_mode = 'FIXED'; s.render.threads = int(os.environ.get('GG_THREADS', max(1, os.cpu_count() // n))); s.cycles.samples = 8; s.cycles.max_bounces = 3; s.render.use_border = True; pick = None if cells is None else {int(q) for q in cells.split(',')}
    up = B['f'][(B['v'][B['f']][:, :, 2] > -.35).any(1)]
    for name, clip in sheets().items():
        mine = [j for j in range(clip['count']) if (clip['start'] + j) % n == i0 and (pick is None or clip['start'] + j in pick)]
        if clip['sheet'] != sheet or not mine: continue
        h = Hair(style, B); P, st = act(name, clip, h); miss = off(P, clip); print(name, 'head off by', miss.max().round(3), flush=True); assert miss.max() < .15 or os.environ.get('GG_ANYWAY'), (name, miss.round(2))
        for j in mine:
            for q in list(bpy.data.objects):
                if q.type == 'MESH': me = q.data; bpy.data.objects.remove(q); bpy.data.meshes.remove(me)
            o = P[j]; J, R = o['head']; v = h.shape(o, st[j]); scene.mesh('hair', v, h.f, h.c); b = scene.mesh('body', body(o, B), up, np.ones((len(B['v']), 3)) * .85); k = scene.mesh('head', J + R.apply(B['head'] - M.NECK), B['hf'], np.ones((len(B['head']), 3)) * .85); b.is_holdout = k.is_holdout = True
            cam, at, X, _ = A.view(o, -55); at = (at[0] + X[0] * (W / 2 - X0) / PX, at[1] + X[1] * (W / 2 - X0) / PX, M.FLOOR + (Y0 - HH / 2) / PX); scene.lights(np.radians(cam + 55)); r = np.array([math.cos(math.radians(cam)), math.sin(math.radians(cam)), 0]); q = v - at; d = np.array([math.sin(math.radians(cam)), -math.cos(math.radians(cam)), 0]); x = q @ r * PX / W + .5; z = (q[:, 2] - .05 * (q @ d)) * PX / HH + .5
            s.render.border_min_x, s.render.border_max_x, s.render.border_min_y, s.render.border_max_y = (float(np.clip(e, 0, 1)) for e in (x.min() - .02, x.max() + .02, z.min() - .02, z.max() + .02)); scene.shot(out + f'{sheet}_{clip["start"] + j:02d}.png', at, HH / PX, cam, W * SS, HH * SS)


def pack(style, *names):
    from PIL import Image
    os.makedirs(ART + style, exist_ok=True); C = sheets()
    for name in names:
        big = np.zeros((HH * 8, W * 8, 4))
        for j in range(sum(c['count'] for c in C.values() if c['sheet'] == name)):
            a = np.asarray(Image.open(W0 + f'cells_{style}/{name}_{j:02d}.png').convert('RGBA')).astype(float) / 255; a[..., :3] *= a[..., 3:]; y, x = j // 8 * HH, j % 8 * W; big[y:y + HH, x:x + W] = a.reshape(HH, SS, W, SS, 4).mean((1, 3))
        big[..., :3] = np.where(big[..., 3:] > 1e-4, big[..., :3] / np.maximum(big[..., 3:], 1e-4), 0); Image.fromarray((big.clip(0, 1) * 255 + .5).astype('uint8')).save(ART + f'{style}/{name}_hair.png', optimize=True); print('packed', style, name)


if __name__ == '__main__': dict(prep=prep, render=render, pack=pack)[sys.argv[1]](*sys.argv[2:])
