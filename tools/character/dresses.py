"""Dress patterns. Each is cut to the same rig, so any one fits every pose."""
import math
import numpy as np
from rig import TORSO, FWD, UP, LAT, grid_faces, limb, smooth, unit

N = 336
C = lambda h: np.array([(int(h[i:i + 2], 16) / 255) ** 2.2 for i in (0, 2, 4)])


def skirt(rig, J, p, M, legs, length, flare, color, pleats=13, depth=.055, start=.225, trim=None, trim_rows=5, scallop=0., points=0., grow=0., rows=44, hemwave=1., gather=.0020):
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
        c = belt if sash else collar if high and z > end - .034 else color
        col.append(np.asarray(c)[None] * shade[:, None] ** np.array([1.2, 1.12, .8]))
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
            if plain: r = arm + .009 + .016 * smooth((s[i] - .15) / .85) + .0012 * np.sin(a * 3 + 5 * s[i]); rows.append(P[i] + np.outer(np.cos(a) * (r if i > 3 else [.030, .040, .044, .046][i]), side) + np.outer(np.sin(a) * (r if i > 3 else [.030, .040, .044, .046][i]), b)); col.append(np.tile(np.asarray(color) * (.8 if i == len(P) - 1 else 1), (n, 1))); continue
            r = r * (1 + (.05 + .13 * f) * np.sin(a * 9)) if i > 3 else np.full(n, [.022, .038, .046, .049][i])
            rows.append(P[i] + np.outer(np.cos(a) * r, side) + np.outer(np.sin(a) * r, b)); col.append(np.tile(cuff if s[i] > .84 else color, (n, 1)))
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


DRESSES = {'ivory': ivory, 'dress_mourning': mourning, 'dress_moth_wing': moth, 'dress_stained_glass': glass, 'dress_moonlace': moonlace, 'dress_rose_mourning': rosemourning}
