"""Dress patterns. Each is cut to the same rig, so any one fits every pose."""
import math
import os
import numpy as np
from scipy.ndimage import gaussian_filter, map_coordinates
from scipy.spatial import ConvexHull
from rig import TORSO, FWD, UP, LAT, grid_faces, limb, smooth, tube, unit

N = 336
C = lambda h: np.array([(int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)])


def skirt(rig, J, p, M, legs, length, flare, color, pleats=13, depth=.055, start=.225, trim=None, trim_rows=5, scallop=0., points=0., grow=0., rows=44, hemwave=1., gather=.0020, tatter=None):
    """Cloth marched ring by ring: constant length, carried by the legs, lagging the body."""
    R = J['Rp']; a = np.linspace(0, 2 * np.pi, N, endpoint=False)
    top = np.array([0, 0, start]); w0, d0, y0 = [np.interp(start, TORSO[:, 0], TORSO[:, i]) for i in (1, 2, 3)]
    dirs = np.stack([np.sin(a), -np.cos(a)], 1); r = 1 / np.sqrt((dirs[:, 0] / (w0 + .012 + grow)) ** 2 + (dirs[:, 1] / (d0 + .012 + grow)) ** 2)
    r0 = r.copy(); depthv = np.zeros(N); body = lambda q: J['body'](q)
    dense = lambda q: np.stack([np.interp(np.linspace(0, len(q) - 1, len(q) * 8), np.arange(len(q)), c) for c in np.atleast_2d(q.T)], -1)
    pts, rad = np.concatenate([dense(l[0]) for l in legs]), np.concatenate([dense(l[1])[:, 0] for l in legs])
    loc = (pts - body(top)) @ R; lx, ly, lz = loc[:, 0], loc[:, 1] - y0, -loc[:, 2]
    along = np.outer(dirs[:, 0], lx) + np.outer(dirs[:, 1], ly); off = np.abs(np.outer(dirs[:, 1], lx) - np.outer(dirs[:, 0], ly))
    reach = np.where((off < rad + .02) & (along > -.02), along + np.sqrt(np.maximum((rad + .026) ** 2 - np.minimum(off, rad + .02) ** 2, 0)), 0)
    ds = length / rows; out = [np.stack([dirs[:, 0] * r, y0 + dirs[:, 1] * r, start - depthv], 1)]; ph = p['t'] * 2 * np.pi
    hips = np.stack([np.interp(start - np.linspace(0, .34, 40), TORSO[:, 0], TORSO[:, i]) for i in (1, 2)], 1)
    for k in range(1, rows + 1):
        s = k / rows; back = dirs[:, 1]
        blow = p['skirt'] * back * s ** 1.3 * .20
        want = r0 + flare * (.80 * s + .20 * s ** 2.2) + blow + p['puff'] * .16 * s
        q = np.interp(depthv, np.linspace(0, .34, 40), hips[:, 0]), np.interp(depthv, np.linspace(0, .34, 40), hips[:, 1])
        hip = np.where(depthv < .33, 1 / np.sqrt((dirs[:, 0] / (q[0] + .018)) ** 2 + (dirs[:, 1] / (q[1] + .018)) ** 2), 0)
        ahead = lz[None, :] - depthv[:, None]; near = np.where(ahead > -.05, reach - .50 * np.maximum(ahead, 0), 0).max(1)      # ease out before the knee, never a ledge
        near = np.minimum(near, r0 + .92 * k * ds)
        near = np.maximum.reduce([np.roll(near, i) * (1 - .001 * i * i) for i in range(-18, 19)])
        near = np.convolve(np.r_[near[-12:], near, near[:12]], np.ones(25) / 25, 'valid')
        goal = np.maximum.reduce([want, hip + grow, np.where(near > 0, near + grow * 1.4, 0)])
        dr = np.clip(goal - r, -.55 * ds, .93 * ds); r = r + dr
        depthv = depthv + np.sqrt(ds * ds - dr * dr) * (1 - np.clip(p['puff'], 0, 1) * .10 * s)
        # The model's own folds, drifting a little with the cloth, plus fine gathers at the waist.
        turn = p['skirt'] * 5 * s + 1.5 * np.sin(ph - s * 2); at = np.arange(N) + turn; row = rig.fold[min(63, int(s * 63))]
        fold = depth / .05 * np.interp(at % N, np.arange(N + 1), np.r_[row, row[0]]) + gather * np.sin(a * pleats * 3) * np.exp(-s * 5)
        fold = np.maximum(fold, np.where(near > 0, near + .012 + grow - r, -1))
        drop = depthv - rig.hem[(np.arange(N) + int(turn[0] if np.ndim(turn) else turn)) % N] * s ** 2 * hemwave + (points * s ** 2 * np.abs(np.sin(a * 3.5)) if points else 0)
        if scallop and k == rows:
            drop = drop + scallop * np.abs(np.sin(a * N / 16))
        if tatter is not None: drop = drop + tatter * smooth((s - .62) / .38)
        sway = np.sin(ph - s * 2.6) * .018 * s * (1 + abs(p['skirt']))
        out.append(np.stack([dirs[:, 0] * (r + fold), y0 + dirs[:, 1] * (r + fold) + sway, start - drop], 1))
    g = np.stack(out); col = np.tile(np.asarray(color(a, np.linspace(0, 1, rows + 1)) if callable(color) else np.tile(color, (rows + 1, N, 1))), 1).reshape(rows + 1, N, 3).copy()
    lit = np.array([rig.fold[min(63, int(k / rows * 63))] for k in range(rows + 1)]); lit = np.stack([np.interp((np.arange(N) + p['skirt'] * 5 * k / rows + 1.5 * np.sin(ph - k / rows * 2)) % N, np.arange(N + 1), np.r_[q, q[0]]) for k, q in enumerate(lit)])
    lit = np.clip(.90 + lit * 9, .50, 1.14)[:, :, None]; tone = lit ** np.array([1.25, 1.15, .75])       # valleys fall into blue shade
    if trim is not None:
        col[-trim_rows:] = trim; col[-trim_rows - 1] = np.asarray(trim) * .62
        col[-2:, ::8] = np.asarray(trim) * .7
    col *= tone
    M.add(body(g.reshape(-1, 3)), grid_faces(rows + 1, N), col.reshape(-1, 3))
    inner = g.copy(); mid = np.array([0, y0, 0]); inner[:, :, :2] = mid[:2] + (inner[:, :, :2] - mid[:2]) * .975
    M.add(body(inner.reshape(-1, 3)), [q[::-1] for q in grid_faces(rows + 1, N)], col.reshape(-1, 3) * .42)
    return g


def bodice(J, M, color, collar, belt, buttons=None, high=False, lace=True, plain=False):
    """Hangs straight from the shoulders to a sash, with a lace collar or, if plain, a simple high neck."""
    n = 224; a = np.linspace(0, 2 * np.pi, n, endpoint=False); end = .545 if high else .510 if plain else .500; zs = np.linspace(.195, end, 90)
    side = np.angle(np.exp(1j * a)); rows, col = [], []
    def ring(z, grow, sink=1.):
        zz = z - (0 if high else .006 * sink) * np.maximum(0, np.cos(a)) ** 1.5 * smooth((z - .36) / (end - .36))
        w, d, y = [np.interp(zz, TORSO[:, 0], TORSO[:, k]) for k in (1, 2, 3)]
        top, low = [[np.interp(q, TORSO[:, 0], TORSO[:, k]) for k in (1, 2, 3)] for q in (.42, .236)]; t = np.clip((zz - .236) / (.42 - .236), 0, 1); on = (zz > .236) & (zz < .42); ease = .010 * np.sin(np.pi * t)
        w, d, y = [np.where(on, np.maximum(q, lo + (hi - lo) * t + e), q) for q, lo, hi, e in zip((w, d), low[:2], top[:2], (ease, ease))] + [np.where(on, low[2] + (top[2] - low[2]) * t, y)]       # loose cloth: no body contour
        return np.stack([(w + grow) * np.sin(a), y - (d + grow) * np.cos(a), np.broadcast_to(zz, n)], 1)
    for z in zs:
        t = (z - .232) / (end - .232); sash = z < .236
        if plain:                                            # a few easy folds rising from the sash
            drape = np.sin(a * 9 + 1.3 * np.sin(a * 2) + 2.2 * t) * np.exp(-3.2 * max(t, 0)) + .35 * np.sin(a * 5 - 4 * t + 1) * np.sin(np.pi * np.clip(t, 0, 1))
        soft = np.sin(a * 44 + .5 * np.sin(a * 5)) * (smooth((t - .45) / .5) * .9 + .55 * smooth((.22 - t) / .22)) * (not sash)
        if plain: soft = 1.5 * drape * (not sash)
        seam = .62 + .30 * smooth(t); cut = np.exp(-((np.abs(side) - seam) / .035) ** 2) + np.exp(-((np.abs(side) - 1.62) / .04) ** 2); cut = cut * (0 if plain else 1)
        rows.append(ring(z, .009 + .0013 * soft - .0022 * cut * (not sash) + .004 * sash))
        shade = (1 + .13 * soft) * (1 - .30 * cut) * (1 - .22 * smooth((np.abs(side) - .7) / .9)) * (.86 + .16 * smooth(t))
        if sash: shade = .92 + .08 * np.sin(z * 900) + 0 * a
        c = belt if sash else collar if high and z > end - .034 else color(side, z) if callable(color) else color
        c = np.asarray(c); c = c[None] if c.ndim == 1 else c
        col.append(c * shade[:, None] ** np.array([1.2, 1.12, .8]))
    M.add(J['body'](np.concatenate(rows)), grid_faces(len(zs), n), np.concatenate(col))
    if lace and not high:
        rows, col = [], []
        for t in np.linspace(0, 1, 7):                       # a narrow ruffle lying over the neckline
            q = ring(end - .034 * t, .010 + .010 * t + .0035 * t * np.sin(a * 30)); q[:, 2] -= .006 * t * np.abs(np.sin(a * 15)); rows.append(q)
            col.append(np.asarray(collar)[None] * (.92 + .12 * t * np.sin(a * 30))[:, None])
        M.add(J['body'](np.concatenate(rows)), grid_faces(7, n), np.concatenate(col))
    if buttons is not None:
        for z in np.linspace(.27, .43, 5):
            w, d, y = [np.interp(z, TORSO[:, 0], TORSO[:, i]) for i in (1, 2, 3)]; ball(M, J['body'](np.array([0, y - d - .012, z])), .0065, buttons)

    return lambda z, th, grow=.016: J['body'](ring(z, grow)[int(round(th / (2 * np.pi) * n)) % n])


def ball(M, c, r, color, n=8):
    th = np.linspace(0, np.pi, n); a = np.linspace(0, 2 * np.pi, n * 2, endpoint=False)
    v = [c + r * np.array([math.sin(t) * math.cos(b), math.sin(t) * math.sin(b), math.cos(t)]) for t in th for b in a]
    M.add(v, grid_faces(n, n * 2), color)


def sleeves(J, M, color, cuff, reach=.36, puff=.030, frill=.018, long=False, plain=False):
    n = 48; a = np.linspace(0, 2 * np.pi, n, endpoint=False)
    for k in 'RL':
        sh, el, wr, _ = J['arm' + k]; pts, t = limb(sh, el, wr, .07, 60); total = 1. if long else reach
        m = t <= total * (.96 if long else 1); P = pts[m]; s = t[m] / total; tan = np.gradient(P, axis=0); side = unit(np.cross(tan[0], [.3, .2, .93])); rows = []; col = []
        chest = J['body'](np.array([0, .005, .44])); cap = np.array([.62, .42, .24, .10]); P = np.concatenate([P[0] + np.outer(cap, chest + [0, 0, 0] - P[0]) * [1, 1, .55], P]); tan = np.gradient(P, axis=0); s = np.r_[0, 0, 0, 0, s]
        for i in range(len(P)):
            T = unit(tan[i]); side = unit(side - T * side.dot(T)); b = np.cross(T, side)
            arm = np.interp(s[i] * total, [0, .45, .6, 1], [.038, .033, .032, .0235]); f = max(0, (s[i] - .80) / .20)
            r = arm + .008 + (puff * math.sin(min(1, s[i] / .82) * math.pi) ** .8 if not long else puff * math.exp(-((s[i] - .16) / .13) ** 2)) + frill * f
            if plain: r = arm + .009 + .9 * frill * smooth((s[i] - .15) / .85) + .0012 * np.sin(a * 3 + 5 * s[i]); rows.append(P[i] + np.outer(np.cos(a) * (r if i > 3 else [.030, .040, .044, .046][i]), side) + np.outer(np.sin(a) * (r if i > 3 else [.030, .040, .044, .046][i]), b)); col.append(np.tile(np.asarray(cuff) * (.8 if i == len(P) - 1 else 1), (n, 1)) if s[i] > .90 or not callable(color) else color(a)); continue
            r = r * (1 + (.05 + .13 * f) * np.sin(a * 9)) if i > 3 else np.full(n, [.022, .038, .046, .049][i])
            rows.append(P[i] + np.outer(np.cos(a) * r, side) + np.outer(np.sin(a) * r, b)); col.append(np.tile(cuff, (n, 1)) if s[i] > .84 else color(a) if callable(color) else np.tile(color, (n, 1)))
        M.add(np.concatenate(rows), grid_faces(len(P), n), np.concatenate(col))


def rose(M, c, out, size, color):
    u = unit(np.cross(out, [.1, .2, 1.])); w = np.cross(out, u)
    for k, (r, count, up) in enumerate(((1., 5, 0), (.68, 4, .28), (.36, 3, .5))):
        for i in range(count):
            a0 = i * 2 * math.pi / count + k * .6; g = []
            for y in np.linspace(0, 1, 4):
                for x in np.linspace(-1, 1, 5):
                    a = a0 + x * 3.6 / count; g.append(c + size * ((math.cos(a) * u + math.sin(a) * w) * r * (.2 + .8 * y) + out * (up + .35 * y * y)))
            M.add(g, grid_faces(4, 5, False), np.asarray(color) * (.62 + .22 * k))


def capelet(J, M, color, edge, drop=.17, spread=.105, points=0.):
    n = 96; a = np.linspace(0, 2 * np.pi, n, endpoint=False); rows = []; col = []
    for s in np.linspace(0, 1, 14):
        w = .052 + spread * math.sin(min(1, s * 1.15) * math.pi / 2); d = .050 + spread * .56 * math.sin(min(1, s * 1.1) * math.pi / 2)
        rip = 1 + .05 * s * np.sin(a * 11); z = .515 - drop * s ** 1.5 - points * s * s * np.abs(np.sin(a * 2.5))
        rows.append(np.stack([w * rip * np.sin(a), .004 - d * rip * np.cos(a), np.broadcast_to(z, n)], 1)); col.append(np.tile(edge if s > .86 else color, (n, 1)))
    M.add(J['body'](np.concatenate(rows)), grid_faces(14, n), np.concatenate(col))


def ivory(rig, J, p, M, pal, legs):
    """The model's own dress: one flowing skirt, a gathered waist, open short sleeves."""
    a, c = C('c9cce6'), C('b6b9d8')
    skirt(rig, J, p, M, legs, .635, .20, a, depth=.080, gather=.0006)
    bodice(J, M, a, a, c, lace=False, plain=True); sleeves(J, M, a, a, reach=.29, plain=True)


def mourning(rig, J, p, M, pal, legs):
    a, b = C('6d687a'), C('aaa4b6')
    skirt(rig, J, p, M, legs, 0.81, 0.172, a, pleats=16, depth=.035, trim=b, scallop=.014, trim_rows=3, rows=48)
    bodice(J, M, a, b, C('3c3748'), high=True, buttons=C('d8d2e0')); sleeves(J, M, a, b, long=True, puff=.024, frill=.014)


def moth(rig, J, p, M, pal, legs):
    a, b = C('c9bdd8'), C('8f7fa8')
    skirt(rig, J, p, M, legs, 0.60, 0.215, a, pleats=7, depth=.05, trim=b, points=.13); skirt(rig, J, p, M, legs, 0.45, 0.198, a * 1.08, pleats=7, trim=b, points=.10, grow=.014, trim_rows=3)
    bodice(J, M, a, b, b, lace=False); sleeves(J, M, a, b, reach=.30, puff=.012); capelet(J, M, a * 1.1, b, points=.05)


def glass(rig, J, p, M, pal, legs):
    tones = np.array([C(h) for h in ('5a6fb0', '8a5a9c', 'b0607c', '4f8a98', 'c39a5c')]); lead = C('1f1a2a')
    def panes(a, s):
        # Tall lancets with a small rosette light above each one.
        u = a / (2 * np.pi) * 14; x = u % 1 - .5; k = u.astype(int); out = np.zeros((len(s), len(a), 3))
        for i, t in enumerate(s):
            arch = .34 + .30 * np.abs(x) ** 1.5; low = t > arch
            out[i] = np.where(low[:, None], tones[k % 5] * (.55 + .35 * t), tones[(k + 2) % 5] * .42)
            out[i][(np.abs(x) > .43) | (np.abs(t - arch) < .016) | (abs(t - .74) < .010)] = lead
        return out
    skirt(rig, J, p, M, legs, 0.63, 0.206, panes, pleats=14, depth=.03, trim=lead, trim_rows=2)
    bodice(J, M, C('3b3350'), C('c39a5c'), C('c39a5c')); sleeves(J, M, C('5b4d7a'), C('c39a5c'))


def moonlace(rig, J, p, M, pal, legs):
    a, b = C('b9cbe6'), C('eef6ff')
    for L, g, fl in ((.65, 0, .205), (.47, .012, .185), (.29, .024, .165)):
        skirt(rig, J, p, M, legs, L, fl, a * (1.12 - L * .4), pleats=17, depth=.04, trim=b, scallop=.022, trim_rows=4, grow=g, rows=int(L * 66))
    bodice(J, M, a, b, C('8aa0c8'), buttons=b); sleeves(J, M, a, b, reach=.42, puff=.034)


def rosemourning(rig, J, p, M, pal, legs):
    a, b, r = C('4a3040'), C('9a6478'), C('d0708c')
    g = skirt(rig, J, p, M, legs, 0.71, 0.206, a, pleats=12, depth=.05, trim=b, scallop=.022, rows=44)
    bodice(J, M, a, b, C('241722'), high=True); sleeves(J, M, a, b, reach=.40, puff=.036)
    for i in range(0, N, 42):
        q = J['body'](g[-9, i]); rose(M, q, unit(q - J['body'](np.array([0, 0, .1 - .5 * .7]))), .036, r)
    for x in (-.05, 0, .05):
        rose(M, J['body'](np.array([x - .02, -.082, .222])), unit(np.array([x * 5 - .5, -1, .1])), .026, r)



# ---- drafts after the owner's puppeteer model (needs GG_PARTS and GG_BUNCHES, see puppeteer.py)
def bow(M, c, out, size, color):
    """Two loops, two tails and a knot."""
    out = unit(out); x = unit(np.cross(UP, out)); y = np.cross(out, x)
    for sgn in (-1, 1):
        for wide, drop, reach in ((.42, .10, 1.), (.17, -1.15, .55)):
            g = []
            for t in np.linspace(0, 1, 7):
                mid = c + size * (x * sgn * reach * t + y * (drop * t ** 1.2) + out * (.10 + .30 * math.sin(math.pi * t) * (wide > .3)))
                for e in (-1, 0, 1): g.append(mid + size * (y if wide > .3 else x) * e * wide * (.30 + .70 * t) + out * size * .06 * (e == 0))
            f = grid_faces(7, 3, False); M.add(g, f, np.asarray(color) * (1 if wide > .3 else .78)); M.add(np.array(g) - out * .002, [q[::-1] for q in f], np.asarray(color) * .5)
    ball(M, c + out * size * .2, size * .20, np.asarray(color) * .8)


def hosiery(J, M, one, two, boot, lace):
    """Full striped stockings and flat, soft ankle boots."""
    for L in J['shell']:
        fine = np.linspace(0, len(L['pts']) - 1, len(L['pts']) * 5); at = np.arange(len(L['pts'])); I = lambda q: np.stack([np.interp(fine, at, c) for c in q.T], 1)
        P, Sh, A, O, h = I(L['pts']), I(L['shape']), I(L['ahead']), I(L['out']), np.interp(fine, at, L['up']); q = np.linspace(0, 2 * np.pi, Sh.shape[1], endpoint=False); s = L['side']
        top = .185; inside = h < top; Sh = Sh + .004 + np.where(inside, .007 + .004 * np.exp(-((h - top) / .012) ** 2), 0)[:, None]
        V = P[:, None] + Sh[:, :, None] * (np.cos(q)[None, :, None] * A[:, None] + np.sin(q)[None, :, None] * O[:, None])
        c = np.where(((h / .046).astype(int) % 2 == 0)[:, None], one, two); c[inside] = boot; c[inside & (h > top - .014)] = np.asarray(boot) * 1.9; f = grid_faces(len(P), len(q))
        M.add(V.reshape(-1, 3), f if s < 0 else [z[::-1] for z in f], np.repeat(c, len(q), 0))
        v, F = L['foot'], np.asarray(L['faces']); key = np.unique(np.round(v / 1e-5).astype(np.int64), axis=0, return_inverse=True)[1].ravel()
        n = np.zeros((key.max() + 1, 3)); fn = np.cross(v[F[:, 1]] - v[F[:, 0]], v[F[:, 2]] - v[F[:, 0]])
        for i in range(3): np.add.at(n, key[F[:, i]], fn)
        n = n[key]; n /= np.linalg.norm(n, axis=1)[:, None] + 1e-12; M.add(v + n * .0105, F, boot)
        toe = v[np.linalg.norm(v - v[(v - v.mean(0)) @ unit(v[v[:, 2].argmin()] - v[v[:, 2].argmax()]) == ((v - v.mean(0)) @ unit(v[v[:, 2].argmin()] - v[v[:, 2].argmax()])).max()][0], axis=1) < .105]      # a rounded cap over the toes
        ball8 = np.array([[math.sin(t) * math.cos(q), math.sin(t) * math.sin(q), math.cos(t)] for t in np.linspace(0, np.pi, 6) for q in np.linspace(0, 2 * np.pi, 10, endpoint=False)]) * .0125
        cloud = (toe[:, None] + ball8[None]).reshape(-1, 3); H = ConvexHull(cloud); used, idx = np.unique(H.simplices, return_inverse=True); T = idx.reshape(-1, 3); W = cloud[used]; mid = W.mean(0)
        flip = np.einsum('ij,ij->i', np.cross(W[T[:, 1]] - W[T[:, 0]], W[T[:, 2]] - W[T[:, 0]]), W[T[:, 0]] - mid) < 0; T[flip] = T[flip][:, ::-1]; M.add(W, T, boot)
        for z in (.085, .112, .139, .166):                     # laces up the front
            i = int(np.argmin(np.abs(h - z)))
            for sg in (-1, 1):
                a, b = [P[i + d] + A[i + d] * (Sh[i + d, 0] + .001) + O[i + d] * sg * e * .017 for d, e in ((0, 1), (-6, -1))]; tube(M, np.linspace(a, b, 4), np.full(4, .0024), lace, 6)


_bunch = None
def bunches(J, M, p, ribbon_a, ribbon_b, shade, light):
    """The puppeteer's two hair bunches, silvered, with their ribbons recoloured."""
    global _bunch
    if _bunch is None: _bunch = dict(np.load(os.environ['GG_BUNCHES']))
    v, f, c = _bunch['v'] - [0, -.015, .045], _bunch['f'], _bunch['c']; f = f[(v[f][:, :, 2].min(1) > .578) | (np.abs(v[f][:, :, 0]).min(1) > .175)]; lum = c.mean(1); sat = c.max(1) - c.min(1); red = (sat > .16) & (c[:, 0] > c[:, 2]); pale = (lum > .42) & ~red
    k = np.clip((lum - .05) / .30, 0, 1)[:, None] ** .8; col = np.asarray(shade) * (1 - k) + np.asarray(light) * k; bright = np.clip(lum / .35, .5, 1.5)[:, None]; col = np.where(red[:, None], np.asarray(ribbon_a) * bright, np.where(pale[:, None], np.asarray(ribbon_b) * np.clip(lum / .6, .7, 1.2)[:, None], col))
    d = np.clip((.80 - v[:, 2]) / .22, 0, 1); ph = p['t'] * 2 * np.pi; w = J['headf'](v); w = w - FWD * (d ** 1.3 * (p['wind'] * .16 + .012 * np.sin(ph - d * 3)))[:, None] + UP * (d * (p['lift'] * .06 + max(0, p['wind']) ** 1.4 * .05))[:, None]
    M.add(w, f, col)


# ---- the puppeteer's real skirt, bound to Ghost Girl's rig
_real = None
def real():
    global _real
    if _real is not None: return _real
    d = dict(np.load(os.environ['GG_PARTS'])); R = {}; top, hem = .280, .355
    v, f, c = d['skirt_v'], d['skirt_f'], d['skirt_c']; dep = top - v[:, 2]; ang = np.arctan2(v[:, 0], -v[:, 1] / .64) % (2 * np.pi); rad = np.hypot(v[:, 0], v[:, 1] / .64)
    nd, na = 36, 48; di, ai = np.clip((dep / hem * nd).astype(int), 0, nd - 1), (ang / (2 * np.pi) * na).astype(int) % na; env = np.zeros((nd, na)); body = dep < hem; np.maximum.at(env, (di[body], ai[body]), rad[body])
    env = gaussian_filter(env, (1.2, 1.2), mode=('nearest', 'wrap')); prof = env.mean(1); arc = np.r_[0, np.cumsum(np.hypot(np.diff(prof), hem / nd))]; arc /= arc[-1]
    s = np.where(dep < hem, np.interp(dep, (np.arange(nd) + .5) * hem / nd, arc), 1 + (dep - hem) / .46); off = rad - env[di, ai]; off = np.where(dep < hem, off, rad - env[-1, ai])
    f = f[(off[f].min(1) > -.075) & (np.ptp(s[f], axis=1) < .2)]; R['skirt'] = (s, ang, np.clip(off, -.05, .05), f, c)
    _real = R; return R


def tinted(c, red, teal, dark, pale):
    """Keep the painted light and wear, swap the dyes."""
    lum = c.mean(1); w = np.clip((c[:, 0] - np.maximum(c[:, 1], c[:, 2])) / .14, 0, 1)[:, None]; t = np.clip((np.minimum(c[:, 1], c[:, 2]) - c[:, 0]) / .07, 0, 1)[:, None]
    g = np.clip(lum / .72, 0, 1)[:, None]; grey = dark * (1 - g) + pale * g; return grey * (1 - w) * (1 - t) + red * w * np.clip(lum / .26, .35, 1.7)[:, None] + teal * t * (1 - w) * np.clip(lum / .30, .35, 1.7)[:, None]


class Void:
    def add(self, *a): pass


def puppeteer(red, teal, dark, pale, bow_color, boot, hair, buns=True):
    red, teal, dark, pale, knot, boot = map(C, (red, teal, dark, pale, bow_color, boot))
    def make(rig, J, p, M, pal, legs):
        R = real(); dye = lambda c: tinted(c, red, teal, dark, pale)
        hosiery(J, M, red, dark * 1.2, boot, pale)
        g = skirt(rig, J, p, Void(), legs, .585, .235, dark, depth=.018, grow=.010, rows=50, gather=0., hemwave=.3); y0 = np.interp(.225, TORSO[:, 0], TORSO[:, 3])
        s, ang, off, f, c = R['skirt']; at = lambda sv: np.stack([map_coordinates(np.concatenate([g[:, :, k], g[:, :1, k]], 1), [np.clip(sv, 0, 1) * 50, ang / (2 * np.pi) * N], order=1) for k in range(3)], 1)
        q = at(s); d = np.stack([np.sin(ang), -np.cos(ang), np.full(len(ang), .45)], 1); q = J['body'](q + d * (off * .9)[:, None]); past = np.maximum(0, s - 1)[:, None] * .46; ph = p['t'] * 2 * np.pi
        q = q - UP * past * (1 - .4 * min(1, abs(p['skirt']))) - FWD * past * (p['skirt'] * .9 + .10 * np.sin(ph - past * 14 + ang[:, None] * 3)); M.add(q, f, dye(c))
        for q, r in legs: tube(M, q[:22], r[:22] + .013, dark, 24)                # opaque shorts, so nothing shows when the skirt lifts
        sleeves(J, M, lambda q: np.where((np.sin(q * 7) > 0)[:, None], red, dark * 1.4), knot, reach=.42, frill=.006, plain=True)
        side = lambda a, z: np.where((np.abs(a) < .34)[:, None], dark * 1.3, np.where((np.sin(np.abs(a) * 9 + .6) > 0)[:, None], red, teal)); at = bodice(J, M, side, pale, knot, high=True)
        for z in np.linspace(.262, .43, 6):
            for sg in (-1, 1): tube(M, np.linspace(at(z, sg * .27), at(z + .030, -sg * .27), 5), np.full(5, .0028), pale, 6)
        bow(M, at(.500, 0., .020), J['Rc'] @ np.array([0, -1., .1]), .040, knot)
        if buns: bunches(J, M, p, knot, pale, *map(C, hair))
    return make


silver = ('6f76a0', 'dfe2f4')
patch = puppeteer('8c3547', '3b6a76', '23202e', 'd8d4e4', 'a03448', '25212c', silver)
moonlit = puppeteer('9a86c4', '8ea6d2', '4a4d74', 'eeedfb', '7f6fae', '4b4c70', silver)
midnight = puppeteer('6a2444', '3a3358', '191622', 'a99cb8', '8a2c50', '1d1924', silver, buns=False)


DRESSES = {'draft_patchwork': patch, 'draft_moonlit': moonlit, 'draft_midnight': midnight, 'ivory': ivory, 'dress_mourning': mourning, 'dress_moth_wing': moth, 'dress_stained_glass': glass, 'dress_moonlace': moonlace, 'dress_rose_mourning': rosemourning}
