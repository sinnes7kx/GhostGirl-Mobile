"""animate.py CLIP OUT_DIR [WIDTH HEIGHT SAMPLES YAW PART/OF]   renders one clip, frame by frame.

Bends the finished character over motion.py's skeleton and lets hair and skirt
swing under their own weight. Needs lite.npz from lite.py in GG_WORK."""
import os, sys
import numpy as np
from scipy.ndimage import gaussian_filter1d
from scipy.spatial.transform import Rotation as Rot
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import motion as M, acting
from motion import sm
W = os.environ['GG_WORK'].rstrip('/') + '/'
D = dict(np.load(W + 'lite.npz')); OUTFIT = os.environ.get('GG_OUTFIT', '')          # another dress, see outfits.py
if OUTFIT: D.update(np.load(W + f'outfit_{OUTFIT}.npz'))
if os.environ.get('GG_HAIR'): D.update(np.load(W + f'hair_{os.environ["GG_HAIR"]}.npz'))
SUB = 1 / 240


def rot(rv, w, p):                     # rotate each point by its own share of a rotation: joints keep their volume
    a = np.linalg.norm(rv)
    if a < 1e-9: return p
    k = rv / a; t = (a * w)[:, None]; return p * np.cos(t) + np.cross(k, p) * np.sin(t) + k * (p @ k)[:, None] * (1 - np.cos(t))


def limb(v, joints, weights, root):
    h, H, R, js = root
    for (J, rv), w in zip(js, weights): v = J + rot(rv, w, v - J)
    return h + R.apply(v - H)


def longer(v, sg, k):
    if k < 1e-4: return v
    J, E, W = (M.side(q, sg) for q in (M.SHOULDER, M.ELBOW, M.WRIST)); t = lambda a, b: np.clip((v - a) @ (b - a) / ((b - a) @ (b - a)), 0, 1)[:, None]; return v + k * (t(J, E) * (E - J) + t(E, W) * (W - E))


def along(v, a, b, at, soft):          # 0 before joint `at` on the line a..b, 1 after
    d = (b - a) / np.linalg.norm(b - a); return sm(((v - at) @ d) / soft + .5)


def follow(v, f, sg):
    """How much of a sleeve belongs to the arm, measured along the cloth from the cuff: all of it, up to the armpit."""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import dijkstra
    u, ix = np.unique(np.round(v, 5), axis=0, return_inverse=True); g = ix.ravel()[f]; e = np.sort(np.concatenate([g[:, [0, 1]], g[:, [1, 2]], g[:, [2, 0]]]), 1); e = e[e[:, 0] != e[:, 1]]; e, n = np.unique(e, axis=0, return_counts=True)
    rim = np.flatnonzero((u[:, 0] * sg > .113) & (u[:, 2] < .402)); L = np.linalg.norm(u[e[:, 0]] - u[e[:, 1]], axis=1); G = coo_matrix((L, (e[:, 0], e[:, 1])), shape=(len(u),) * 2)
    q = dijkstra(G, directed=False, indices=rim, min_only=True); w = (1 - sm((q - .03) / .055)) * sm((u[:, 0] * sg - .104) / .030)
    N = G + G.T; N.data[:] = 1; n = np.asarray(N.sum(1)).ravel()
    for _ in range(24): w = .5 * w + .5 * (N @ w) / n                                   # no seam between what follows and what stays
    return w[ix.ravel()]


class Cloth:
    """A sheet of points hung from a bone, that also carries a detailed mesh."""
    def __init__(s, rest, pin, bone, ks, drag, up, ring, vm=None, hem=None):
        s.X = rest; s.n, s.m = rest.shape[:2]; s.pin = pin; s.bone = bone; s.ks = ks[:, None, None]; s.drag = drag[:, None, None]; s.up = up[:, None, None]; s.ring = ring; s.hem = hem; s.p = None
        s.ld = np.linalg.norm(rest[1:] - rest[:-1], axis=-1); s.lr = np.linalg.norm(np.roll(rest, -1, 1) - rest, axis=-1); s.ls = np.linalg.norm(rest[2:] - rest[:-2], axis=-1); s.re = None
        s.F0 = s.frames(rest); s.stiff = (.08, .12) if ring > .5 else (.03, .006); c = rest - rest.mean(1, keepdims=True); s.out = c[-1] * [1, 1, 0]

    def frames(s, p):
        d = np.gradient(p, axis=0); d /= np.linalg.norm(d, axis=-1, keepdims=True) + 1e-9; r = np.roll(p, -1, 1) - np.roll(p, 1, 1)
        if s.ring < .5: r = s.r_ref(p) if hasattr(s, 'r_ref') else r
        r = r - d * (r * d).sum(-1, keepdims=True); r /= np.linalg.norm(r, axis=-1, keepdims=True) + 1e-9; return np.stack([r, d, np.cross(r, d)], -1)

    def target(s, o):
        J, R = o[s.bone]; J0 = dict(pelvis=M.PELVIS, head=M.NECK)[s.bone]; q = s.X.reshape(-1, 3); rigid = (J + R.apply(q - J0)).reshape(s.X.shape); hang = rigid[s.pin - 1][None] + s.X - s.X[s.pin - 1][None]
        k = s.up; return rigid * (1 - k) + hang * k, rigid

    def push(s, p, caps, first):
        for i, (a, b, r) in enumerate(caps):
            d = b - a; t = np.clip(((p - a) @ d) / (d @ d), 0, 1); c = a + t[..., None] * d; q = p - c; l = np.linalg.norm(q, axis=-1)
            e = np.minimum(r + .014, first[i]); k = l < e; p[k] = (c + q / (l[..., None] + 1e-9) * e[..., None])[k]

    def wrap(s, p, o):
        """Keep the skirt outside both thighs and knees, measured along each fold's own outward direction,
        so a leg can lift the cloth but never pass through it."""
        R = o['pelvis'][1]; n = R.apply(s.out); n[:, 2] = 0; n /= np.linalg.norm(n, axis=1)[:, None]; reach = np.full(p.shape[:2], -9.)
        for i, (a, b, r) in enumerate(o['caps'][:4]):
            for t in np.linspace(.28, 1, 8) if i % 2 == 0 else np.linspace(0, .30, 4):
                c = a + (b - a) * t; dz = (p[..., 2] - c[2]) / (r + .05); h = np.sqrt(np.clip(1 - dz * dz, 0, 1)); reach = np.maximum(reach, np.where(np.abs(dz) < 1, c @ n.T + (r + .004 + .018 * sm((p[:1, :, 2].mean() - p[..., 2] - .10) / .20)) * h, -9.))
        gap = reach - np.einsum('ijk,jk->ij', p, n); gap[:s.pin] = 0; p += np.maximum(0, gap)[..., None] * n[None]

    def rest_gap(s, caps):
        out = []
        for a, b, r in caps:
            d = b - a; t = np.clip(((s.X - a) @ d) / (d @ d), 0, 1); out.append(np.linalg.norm(s.X - a - t[..., None] * d, axis=-1))
        return out

    def air(s, o):
        """Head wind. In the hair it also travels down the strands as a ripple, twice per stride."""
        if s.ring > .5: return np.array([.35 * o.get('cross', 0.), o['wind'], -.15 * o['vz']])
        q = np.linspace(0, 1, s.n)[:, None]; c = np.arange(s.m)[None] * M.TAU / s.m; g = o['wind'] * q
        lift = np.sin(2 * o['beat'] - 4.2 * q + .8 * np.sin(c * 2)); sway = np.sin(o['beat'] - 3.4 * q + .6 * np.cos(c * 3))
        return np.stack([.42 * g * sway + o.get('cross', 0.) * q, o['wind'] * (1 + .30 * q * lift), .62 * np.abs(g) * lift + .10 * np.abs(g) - o['vz'] * q], -1)

    def step(s, o, dt):
        tg, rigid = s.target(o)
        if s.p is None: s.p = tg.copy(); s.q = tg.copy()
        v = (s.p - s.q) / dt; wind = s.air(o); acc = s.ks * (tg - s.p) + s.drag * (wind - v) + np.array([0, (.32 if s.ring > .5 else .085) * o['push'], 0])
        calm = 0. if s.ring > .5 else float(sm(1 - (abs(o['wind']) + abs(o['vz'])) / 1.7))              # out of the wind, hair falls and settles
        if calm: acc = acc + calm * (26 * (tg - s.p) - 5.5 * v); acc[..., 2] -= calm * 7 * np.clip((s.p[..., 2] - tg[..., 2]) / .12, 0, 1)
        s.q = s.p; p = s.p + v * dt + acc * dt * dt
        for it in range(6):
            for i in (0, 1):
                a, b = p[i:-1:2], p[i + 1::2]; k = min(len(a), len(b)); d = b[:k] - a[:k]; l = np.linalg.norm(d, axis=-1); e = ((l - s.ld[i::2][:k]) / (l + 1e-9) * .5)[..., None] * d; a[:k] += e; b[:k] -= e
            p[:s.pin] = rigid[:s.pin]
            if s.ring < .5 or o['act']:                            # a strand may curve but never fold back on itself
                for k in (2, 4):
                    d = p[k:] - p[:-k]; l = np.linalg.norm(d, axis=-1); far = np.linalg.norm(s.X[k:] - s.X[:-k], axis=-1) * (.96 if k == 2 else .88); e = (np.clip(far - l, 0, None) / (l + 1e-9) * .5)[..., None] * d; q = np.zeros_like(p); q[k:] += e; q[:-k] -= e; p += q * .5
                p[:s.pin] = rigid[:s.pin]
            if s.ring < .5: p[..., 2] = np.minimum(p[..., 2], rigid[s.pin - 1, :, 2] + .02 + (-.06 + .20 * min(1, max(0, -o['vz']) / 3)) * np.linspace(0, 1, s.n)[:, None])     # never flips over her head
            if s.ring > 0:
                for i in (0, 1):
                    a, b = p[:, i::2], np.roll(p, -1, 1)[:, i::2]; d = b - a; l = np.linalg.norm(d, axis=-1); e = ((l - s.lr[:, i::2]) / (l + 1e-9) * .5 * s.ring)[..., None] * d; p[:, i::2] += e; j = (np.arange(i, s.m, 2) + 1) % s.m; p[:, j] -= e
            if s.hem is not None: top = p[:s.pin].mean((0, 1))[2]; p[..., 2] = np.minimum(p[..., 2], top - s.hem * (1 + .30 * min(1, abs(o['vz']) / 2)))     # the skirt always stays down
            e = p - rigid; g = np.zeros_like(e); g[1:-1] = (e[2:] + e[:-2]) / 2 - e[1:-1]; g[-1] = (2 * e[-2] - e[-3] - e[-1]) * .5; p += s.stiff[0] * g; e = p - rigid; p += s.stiff[1] * ((np.roll(e, 1, 1) + np.roll(e, -1, 1)) / 2 - e)     # bend resistance: folds stay broad
            (s.wrap(p, o) if s.ring > .5 else s.push(p, o['caps'][8:], s.gap[8:])); p[:s.pin] = rigid[:s.pin]
        s.p = p

    def bind(s, v, r, c):              # r,c = fractional row/column of each vertex on the sheet
        r = np.clip(r, 0, s.n - 1.001); i = r.astype(int); fr = r - i; c = c % s.m; j = c.astype(int); fc = c - j; s.B = []
        for di, dj, w in ((0, 0, (1 - fr) * (1 - fc)), (1, 0, fr * (1 - fc)), (0, 1, (1 - fr) * fc), (1, 1, fr * fc)):
            a, b = i + di, (j + dj) % s.m; s.B.append((a, b, w[:, None], np.einsum('nji,nj->ni', s.F0[a, b], v - s.X[a, b])))

    def carry(s, p):
        F = s.frames(p); return sum(w * (p[a, b] + np.einsum('nij,nj->ni', F[a, b], q)) for a, b, w, q in s.B)


class Tiers:
    """Loose layers over the skirt: carried by it, always a little outside it."""
    def __init__(s, cloth, v, r, c, free):
        keep = cloth.B; cloth.bind(v, r, c); s.B = cloth.B; cloth.B = keep; s.cloth = cloth; s.free = free
        s.B = [(a, b, w, np.c_[q[:, :2], q[:, 2]]) for a, b, w, q in s.B]

    def carry(s, p):
        F = s.cloth.frames(p); return sum(w * (p[a, b] + np.einsum('nij,nj->ni', F[a, b], q)) for a, b, w, q in s.B)


class Lids:
    """Eyelids that sink along the shape of her eyes, with a dark edge and short lashes that show once she lowers them, and a little blush."""
    def __init__(s, d):
        from scipy.interpolate import LinearNDInterpolator
        v = d['face_v'].astype(float); c = d['face_c'].astype(float); lum = c.max(1); dark = lum < .30; s.skin = np.median(c[~dark], 0); near = (v[:, 1] < -.02); s.surf = LinearNDInterpolator(v[near][:, [0, 2]], v[near][:, 1]); s.eyes = []
        for sg in (-1, 1):
            e = v[dark & (v[:, 0] * sg > .012)]; x0, x1 = np.percentile(e[:, 0], (1.5, 98.5)); x = np.linspace(x0, x1, 17); w = (x[1] - x[0]) * 1.2
            top, low = (np.array([np.percentile(e[np.abs(e[:, 0] - q) < w, 2], p) for q in x]) for p in (97, 5)); S = lambda q: gaussian_filter1d(q, 1.2, mode='nearest')
            zone = near & (v[:, 0] > x0 - .012) & (v[:, 0] < x1 + .012) & (v[:, 2] > low.min() - .008) & (v[:, 2] < top.max() + .008) & (lum < s.skin.max() * .93); s.eyes.append((sg, x, S(top), S(low), zone))
        blush = sum(np.exp(-((v[:, 0] - sg * .060) / .019) ** 2 - ((v[:, 2] - .708) / .0105) ** 2) for sg in (-1, 1)) * near * (lum > .5); s.v = v; s.c = c * (1 - .19 * blush[:, None]) + np.array([.97, .50, .62]) * .19 * blush[:, None]

    def shape(s, blink):
        b = min(1., blink * 1.2); c = s.c.copy(); V, F, n = [], [], 0; k = float(sm(b / .45))
        for sg, x, top, low, zone in s.eyes:
            z = top * (1 - b) + (low + .004) * b; z = z + .002 * (1 - b)
            if b > .02: m = zone & (s.v[:, 2] > np.interp(s.v[:, 0], x, z)); c[m] = s.skin * np.array([.95, .95, .98])
            y = s.surf(x, z); y = np.where(np.isnan(y), np.nanmean(y), y) - .0012; L = np.c_[x, y, z]; out = np.clip((x * sg - np.min(x * sg)) / np.ptp(x), 0, 1)
            lines = [(L[1:-1], (.0010 + .0013 * k) * np.sin(np.linspace(.5, np.pi - .35, 15) if sg > 0 else np.linspace(.35, np.pi - .5, 15)))]
            for i in range(3, 16, 2) if sg > 0 else range(13, 0, -2):                                                                   # lashes, longer towards the outer corner
                if out[i] > .86: continue                                                                                                 # those would stick out of her hair
                u = np.linspace(0, 1, 7); l = (.004 + .013 * k) * (.60 + .40 * np.sin(np.pi * min(1, out[i] / .8) * .5 + .0)); d = np.array([sg * (.15 + .55 * out[i]), -.75, .55 - .95 * k]); d /= np.linalg.norm(d)
                lines.append((L[i] + np.outer(u * l, d) + np.outer(u ** 2 * l * .45, [sg * .2, 0, 1.]), .0011 * (1 - u) ** .7 + .0002))
            for P, w in lines:
                t = np.gradient(P, axis=0); t /= np.linalg.norm(t, axis=1)[:, None]; a = np.cross(t, [0, 1, 0]); a /= np.linalg.norm(a, axis=1)[:, None] + 1e-9; e = np.cross(t, a); q = np.arange(6) / 6 * M.TAU
                V.append((P[:, None] + w[:, None, None] * (np.cos(q)[None, :, None] * a[:, None] + np.sin(q)[None, :, None] * e[:, None])).reshape(-1, 3)); i, j = np.meshgrid(np.arange(len(P) - 1), np.arange(6), indexing='ij'); h = lambda g, r: (g * 6 + r % 6).ravel() + n
                F.append(np.r_[np.c_[h(i, j), h(i, j + 1), h(i + 1, j)], np.c_[h(i, j + 1), h(i + 1, j + 1), h(i + 1, j)]]); n += len(P) * 6
        V = np.concatenate(V); return c, (M.fit(V), np.concatenate(F), np.full((len(V), 3), .05))


class Girl:
    def __init__(s):
        d = D; s.G = M.fit(d['skirt'].reshape(-1, 3)).reshape(d['skirt'].shape); h = np.linspace(0, 1, len(s.G))[:, None, None] ** 2.2 * .55; from_ring = s.G - gaussian_filter1d(s.G, 45, axis=1, mode='wrap'); s.G = s.G + from_ring * h     # deeper rolling waves towards the hem
        R, C = s.G.shape[:2]; rows = np.linspace(0, R - 1, 17).round().astype(int); X = s.G[rows][:, ::6].astype(float); q = np.linspace(0, 1, 17)
        s.skirt = Cloth(X, 1, 'pelvis', 260 * (1 - q) ** 2 + 52, .7 + 1.2 * q, .35 + .45 * q, 1., hem=np.maximum(0, .42 * M.LEG * q - .02)[:, None])
        s.skirt.bind(s.G.reshape(-1, 3), np.repeat(np.interp(np.arange(R), rows, np.arange(17)), C), np.tile(np.arange(C) / 6, R))
        if 'tier_v' in d:                                    # more layers hung on the same moving skirt
            tv = M.fit(d['tier_v'].astype(float)); g = s.G; mid = g.mean(1); row = np.interp(-tv[:, 2], -mid[:, 2], np.arange(R)); q = tv - np.stack([np.interp(row, np.arange(R), mid[:, k]) for k in range(3)], 1); an = np.arctan2(q[:, 0], -q[:, 1])
            own = np.arctan2(g[..., 0] - mid[:, None, 0], -(g[..., 1] - mid[:, None, 1])); i = row.round().astype(int); col = np.empty(len(tv))
            for k in np.unique(i): m = i == k; e = np.angle(np.exp(1j * (own[k][None] - an[m][:, None]))); col[m] = np.abs(e).argmin(1)
            s.tiers = Tiers(s.skirt, tv, np.interp(row, rows, np.arange(17)), col / 6, sm(row / 14))
        # hair: a curtain of strands around her head
        hv = M.fit(d['hair_v']); s.hv = hv; zt, zb, n, m = .74, float(M.fit_z(.235)), 15, 28; ang = lambda v: np.arctan2(v[:, 0], v[:, 1] - .03); a = ang(hv); z = np.linspace(zt, zb, n); H = np.zeros((n, m, 3))
        for j in range(m):
            t = -np.pi + M.TAU * j / m; near = np.abs(np.angle(np.exp(1j * (a - t)))) < .20; rad = [np.nan] * n
            for i in range(n):
                k = near & (np.abs(hv[:, 2] - z[i]) < .03)
                if k.sum() > 6: rad[i] = np.median(np.hypot(hv[k, 0], hv[k, 1] - .03))
            rad = np.array(rad); ok = ~np.isnan(rad); rad = np.interp(np.arange(n), np.flatnonzero(ok), rad[ok]) if ok.any() else np.full(n, .13); rad = np.convolve(np.r_[rad[0], rad, rad[-1]], [.25, .5, .25], 'valid'); H[:, j] = np.c_[rad * np.sin(t), .03 + rad * np.cos(t), z]
        q = np.linspace(0, 1, n); s.hair = Cloth(H, 2, 'head', 160 * (1 - q) ** 2.4 + 4, .8 + 3.6 * q, .25 + .7 * q, .08); s.hair.r_ref = lambda p: np.broadcast_to(np.array([1., 0, 0]), p.shape); s.hair.F0 = s.hair.frames(H)
        s.hair.bind(hv, (zt - hv[:, 2]) / (zt - zb) * (n - 1), (a + np.pi) / M.TAU * m); s.hw = sm((.775 - hv[:, 2]) / .07)[:, None]
        if 'tail_v' in d:                                    # ribbons and tails tied into it: they mostly keep to her head
            s.tv = tv = M.fit(d['tail_v'].astype(float)); keep = s.hair.B; s.hair.bind(tv, (zt - tv[:, 2]) / (zt - zb) * (n - 1) + 2, (ang(tv) + np.pi) / M.TAU * m); s.tail = s.hair.B; s.hair.B = keep; s.tw = (.45 * sm((float(M.fit_z(.86)) - tv[:, 2]) / .26) + .05)[:, None]
        rest = M.solve(dict(pos=np.zeros(3), pelvis=M.rx(0), spine=M.rx(0), head=M.rx(0), feet=[M.foot_rest(-1), M.foot_rest(1)], arms=[dict(swing=0, out=0, turn=0, flex=0, wrist=0)] * 2, wind=0))
        for c in (s.skirt, s.hair): c.gap = c.rest_gap(rest['caps'])
        s.parts = {}; s.lids = Lids(d)
        for i, sg in enumerate((-1, 1)):
            S = 'RL'[i]; hip, kn, an, sh, el, wr = (M.side(M.RAW[k], sg) for k in ('hip', 'knee', 'ankle', 'shoulder', 'elbow', 'wrist'))
            v = d['leg_v']; f = d['leg_f']; keep = (v[f][:, :, 0] * sg > 0).all(1); u = np.unique(f[keep]); ix = np.zeros(len(v), int); ix[u] = np.arange(len(u)); legs = [(v[u], ix[f[keep]], d['leg_c'][u])] + [(d[n + S + '_v'], d[n + S + '_f'], d[n + S + '_c']) for n in ('shin', 'foot')]
            off = np.cumsum([0] + [len(g[0]) for g in legs]); v = np.concatenate([g[0] for g in legs]).astype(float); f = np.concatenate([g[1] + o for g, o in zip(legs, off)]); c = np.concatenate([g[2] for g in legs])
            toe = sm((-.062 - v[:, 1]) / .03 + .5) * (v[:, 2] < -.80); ank = sm((-.775 - v[:, 2] + .10 * 0) / .075 + .5); knee = sm((-.33 - v[:, 2]) / .13 + .5); s.parts['leg' + S] = (M.fit(v, [hip, kn, an]), f, c, [toe, ank, knee])
            v = d['arm' + S + '_v'].astype(float); tip, k1, k2 = (M.side(np.array(q), sg) for q in ((.285, -.035, -.035), (.262, -.035, .036), (.270, -.035, .004))); s.parts['arm' + S] = (M.fit(v, [sh, el, wr]), d['arm' + S + '_f'], d['arm' + S + '_c'], [along(v, wr, tip, k2, .016), along(v, wr, tip, k1, .020), along(v, el, wr, wr, .05), along(v, sh + (el - sh) * .5, wr, el, .10)])
        v = d['top_v'].astype(float); s.tz = sm((v[:, 2] - .27) / .18); s.sl = [np.clip(sm((v[:, 0] * sg - .085 - .02 * sm((v[:, 2] - .47) / .08)) / .085), 0, 1) for sg in (-1, 1)]
        s.cuff = [np.maximum(w, follow(v, d['top_f'], sg)) for w, sg in zip(s.sl, (-1, 1))]
        s.fv = {k: M.fit(d[k + '_v']) for k in ('top', 'belt', 'neck', 'face')}
        v = d['neck_v']; s.nz = sm((v[:, 2] - .585) / .09)

    def step(s, o, dt=SUB): s.skirt.step(o, dt); s.hair.step(o, dt)

    def state(s): return s.skirt.p.copy(), s.hair.p.copy()

    def shape(s, o, st):
        d = D; out = {}; J, R = o['pelvis']; pel = lambda v: J + R.apply(v - M.PELVIS)
        for S, i in (('R', 0), ('L', 1)):
            for n, k in (('leg', 'legs'), ('arm', 'arms')): v, f, c, w = s.parts[n + S]; v = v if n == 'leg' else longer(v, (-1, 1)[i], o['long'][i]); out[n + S] = (limb(v, None, w, o[k][i]), f, c)
        v = s.fv['top']
        for i in (0, 1):                                    # sleeves follow the arms
            _, Js, Ru, _ = o['arms'][i]; rel = (o['chest'][1].inv() * Ru).as_rotvec(); up, lift = o['raised'][i]
            sl = s.sl[i] + (s.cuff[i] - s.sl[i]) * up
            if up > 0:                                       # and the cuff then hugs the arm instead of gaping
                a = M.side(M.ELBOW, (-1, 1)[i]) - Js; a = a / np.linalg.norm(a); t = (v - Js) @ a; ax = Js + t[:, None] * a; q = v - ax; r = np.linalg.norm(q, axis=1) + 1e-9; w = sl * up * sm(t / .06); v = v + q * (w * (np.minimum(r, .047 + .25 * np.maximum(0, r - .047)) / r - 1))[:, None] + a * (.022 * w)[:, None]
            v = Js + rot(rel, sl, v - Js) + lift * sl[:, None]
        v = M.WAIST + rot(o['spine'], s.tz, v - M.WAIST); out['top'] = (pel(v), d['top_f'], d['top_c']); out['belt'] = (pel(s.fv['belt']), d['belt_f'], d['belt_c'])
        v = s.fv['neck']; v = M.NECK + rot(o['neck'], s.nz, v - M.NECK); cj, cr = o['chest']; out['neck'] = (cj + cr.apply(v - M.WAIST), d['neck_f'], d['neck_c'])
        nj, hr = o['head']; hd = lambda v: nj + hr.apply(v - M.NECK); c, (lv, lf, lc) = s.lids.shape(o['blink'])
        out['face'] = (hd(s.fv['face']), d['face_f'], c); out['lash'] = (hd(lv), lf, lc)
        sk, hp = st; v = s.hair.carry(hp); out['hair'] = (v * s.hw + hd(s.hv.astype(float)) * (1 - s.hw), d['hair_f'], d['hair_c'])
        if 'tail_v' in d: keep = s.hair.B; s.hair.B = s.tail; q = s.hair.carry(hp); s.hair.B = keep; out['tail'] = (q * s.tw + hd(s.tv) * (1 - s.tw), d['tail_f'], d['tail_c'])
        G = s.skirt.carry(sk).reshape(s.G.shape); n, m = G.shape[:2]; i, j = np.meshgrid(np.arange(n - 1), np.arange(m), indexing='ij'); a = (i * m + j).ravel(); b = (i * m + (j + 1) % m).ravel(); out['skirt'] = (G.reshape(-1, 3), np.r_[np.c_[a, a + m, b], np.c_[b, a + m, b + m]], d['skirtc'].reshape(-1, 3))
        if hasattr(s, 'tiers'): out['tier'] = (s.tiers.carry(sk), d['tier_f'], d['tier_c'])
        E = G[-1]; t = np.roll(E, -1, 0) - np.roll(E, 1, 0); t /= np.linalg.norm(t, axis=1)[:, None]; dn = E - G[-4]; dn -= t * (dn * t).sum(1)[:, None]; dn /= np.linalg.norm(dn, axis=1)[:, None]; sd = np.cross(t, dn); u = np.linspace(0, M.TAU, 10, endpoint=False)[:, None, None]; T = E + .0052 * (np.cos(u) * dn + np.sin(u) * sd)
        i, j = np.meshgrid(np.arange(10), np.arange(m), indexing='ij'); g = lambda a, b: ((a % 10) * m + b % m).ravel(); out['hem'] = (T.reshape(-1, 3), np.r_[np.c_[g(i, j), g(i, j + 1), g(i + 1, j)], np.c_[g(i, j + 1), g(i + 1, j + 1), g(i + 1, j)]], np.tile(d['hemc'], (10 * m, 1)))
        return out


def view(o, yaw):
    """Turning on the chain: rather than spinning all her cloth, the camera goes around the chain."""
    t = o.get('turn', 0.); a = yaw * (1 - t); C = acting.CHAIN * [1, 1, 0]; at = C + M.rz(np.radians(a - yaw)).apply(np.array([0, .06, 0]) - C); return a, (at[0], at[1], M.FLOOR + .90), np.array([np.cos(np.radians(a)), np.sin(np.radians(a)), 0]), at


def anchors(o, R, at0=(0, .06, 0)):
    """Where things attach, as (right, up) from her feet in the picture, with the lean of back and head in radians."""
    flat = lambda q: [float((q - at0) @ R), float(q[2] - M.FLOOR)]; lean = lambda r: float(np.arctan2(r.apply([0, 0, 1]) @ R, r.apply([0, 0, 1])[2]))
    (cj, cr), (hj, hr) = o['chest'], o['head']; at = lambda q: cj + cr.apply(M.fit(np.array(q)) - M.WAIST)
    g = [(flat(q), float(np.arctan2(a[2], a @ R)) + o['cant'], c) for (q, a), c in zip(o['grip'], o['curl'])]
    return dict(hands=[flat(q) for q in o['hands']], grip=g, neck=flat(hj), head=flat(hj + hr.apply(np.array([.003, .02, .95]) - M.NECK)), back=flat(at([0, .10, .50])), back_lean=lean(cr), head_lean=lean(hr))


CLIPS = dict(dash=(M.dash, M.DASH_TIME, round(M.DASH_TIME * 60)), run=(M.run, M.RUN_TIME, 32), walk=(M.walk, M.WALK_TIME, 52), idle=(M.idle, M.IDLE_TIME, 64))


CLIPS.update({k: (c, c.T, round(c.T * (24 if k == 'idle' or k == 'carry_idle' else 60))) for k, c in acting.CLIPS.items()}, carry=(acting.carry, M.RUN_TIME, 32))
ONCE = {'dash'} | {k for k, c in acting.CLIPS.items() if not c.loop}


def once(name, fps=60):
    fn, T, n = CLIPS[name]; n = n * fps // 60; g = Girl(); P = []; st = []; k = 240 // fps; o = M.solve(fn(0))
    for i in range(360): g.step(o)
    for i in range(n):
        for j in range(k): o = M.solve(fn((i + (j + 1) / k) / fps)); g.step(o)
        P.append(o); st.append(g.state())
    print(name, n, 'frames, max leg reach %.3f' % max(max(o['stretch']) for o in P), flush=True); return g, P, st


def loop(name):
    if name in ONCE: return once(name)
    """Poses and settled cloth for every frame of a loop, closed without a seam."""
    fn, T, n = CLIPS[name]; k = max(1, round(T / n / SUB)); N = n * k; dt = T / N; P = [M.solve(fn(i * dt)) for i in range(N)]; g = Girl(); laps = 6 if T < 2 else 3; keep = [[], []]
    for i in range(laps * N):
        g.step(P[i % N], dt)
        if i >= (laps - 2) * N and i % k == k - 1: keep[i // N - laps + 2].append(g.state())
    a, b = keep; gap = max(np.abs(a[-1][q] - b[-1][q]).max() for q in (0, 1)); st = []
    for i in range(n): w = sm((i + 1) / n); st.append(tuple(b[i][q] * (1 - w) + a[i][q] * w for q in (0, 1)))
    print(name, 'loop gap %.4f' % gap, 'max leg reach %.3f' % max(max(o['stretch']) for o in P), flush=True); return g, [P[(i + 1) * k - 1] for i in range(n)], st


if __name__ == '__main__':
    name, out = sys.argv[1:3]; w, h, smp, yaw = [int(x) for x in (sys.argv[3:7] + ['600', '720', '16', '-55'][len(sys.argv[3:7]):])]; part = sys.argv[7] if len(sys.argv) > 7 else '0/1'; a, b = map(int, part.split('/')); only = [int(x) for x in sys.argv[8].split(',')] if len(sys.argv) > 8 else None
    g, P, st = loop(name); os.makedirs(out, exist_ok=True); import bpy, scene
    sc = scene.start(); sc.cycles.samples = smp; sc.render.threads_mode = 'FIXED'; sc.render.threads = max(1, os.cpu_count() // b); ob = None
    T = CLIPS[name][1]; times = [(i + 1) / len(P) * T for i in range(len(P))]; key = {'pickup': .56, 'throw': .29}.get(name); grab = P[int(np.argmin([abs(t - key) for t in times]))]['hands'] if key else None
    if a == 0:
        import json; R = np.array([np.cos(np.radians(yaw)), np.sin(np.radians(yaw)), 0]); json.dump([anchors(o, *view(o, yaw)[2:]) for o in P], open(f'{out}/points.json', 'w'))
    for i in (only or range(len(P)))[a::b]:
        for o in list(bpy.data.objects):
            if o.type == 'MESH': me = o.data; bpy.data.objects.remove(o); bpy.data.meshes.remove(me)
        for n, (v, f, c) in g.shape(P[i], st[i]).items(): scene.mesh(n, v, f, c)
        if os.environ.get('GG_PROPS'):
            c = acting.crate(name, times[i], P[i], grab)
            if c is not None: scene.mesh('crate', *acting.crate_mesh(c), smooth=False)
        cam, at = view(P[i], yaw)[:2]; scene.lights(np.radians(cam - yaw))
        scene.shot(f'{out}/{i:03d}.png', at, 2.05, cam, w, h)
        hold = getattr(CLIPS[name][0], 'prop', None) in ('hook', 'rope')
        if hold: scene.shot(f'{out}/front/{i:03d}.png', at, 2.05, cam, w, h, near=P[i]['grip'][1][0])          # goes over whatever hook she holds
