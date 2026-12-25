"""Poseable Ghost Girl built from the owner's GLB.

Kept from the model: face, hair, hands and one foot (mirrored). Rebuilt as
poseable parts: torso, arms, two legs and every dress. Units are model units;
she faces -Y, +Z is up, her right hand (-X) is nearest the camera.
"""
import math
import numpy as np
from scipy.interpolate import PchipInterpolator

THIGH, SHIN, UPPER, FORE = .47, .44, .245, .205
ANKLE_UP = .152          # ankle above ground while on her toes
HEAD_SCALE = 1.0
FWD = np.array([0., -1., 0.]); UP = np.array([0., 0., 1.]); LAT = np.array([1., 0., 0.])


def rx(a):
    """Pitch forward by a radians (up tips towards -Y)."""
    c, s = math.cos(a), math.sin(a)
    return np.array([[1, 0, 0], [0, c, -s], [0, s, c]])


def rz(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, -s, 0], [s, c, 0], [0, 0, 1]])


def ry(a):
    c, s = math.cos(a), math.sin(a)
    return np.array([[c, 0, s], [0, 1, 0], [-s, 0, c]])


def smooth(t):
    t = np.clip(t, 0, 1)
    return t * t * (3 - 2 * t)


def unit(v):
    return v / (np.linalg.norm(v) + 1e-12)


class Mesh:
    def __init__(self):
        self.v, self.f, self.c, self.n = [], [], [], 0

    def add(self, v, f, color):
        v = np.asarray(v, float).reshape(-1, 3)
        color = np.asarray(color, float)
        if color.ndim == 1:
            color = np.tile(color, (len(v), 1))
        self.v.append(v); self.c.append(color)
        self.f += [tuple(int(i) + self.n for i in q) for q in f]
        self.n += len(v)

    def arrays(self):
        return np.concatenate(self.v), self.f, np.concatenate(self.c)


def grid_faces(rows, cols, wrap=True):
    out = []
    for r in range(rows - 1):
        for c in range(cols if wrap else cols - 1):
            d = (c + 1) % cols
            out.append((r * cols + c, r * cols + d, (r + 1) * cols + d, (r + 1) * cols + c))
    return out


def tube(mesh, pts, radii, color, n=16, cap=True):
    pts = np.asarray(pts, float); k = len(pts)
    tan = np.gradient(pts, axis=0); tan /= np.linalg.norm(tan, axis=1)[:, None] + 1e-12
    side = unit(np.cross(tan[0], [.31, .2, .93]))
    a = np.linspace(0, 2 * np.pi, n, endpoint=False); rows = []
    for i in range(k):
        side = unit(side - tan[i] * side.dot(tan[i])); b = np.cross(tan[i], side)
        rows.append(pts[i] + radii[i] * (np.outer(np.cos(a), side) + np.outer(np.sin(a), b)))
    v = np.concatenate(rows); f = grid_faces(k, n)
    if cap:
        f += [tuple(range(n))[::-1], tuple((k - 1) * n + j for j in range(n))]
    mesh.add(v, f, color)


def limb(a, b, c, bend=.11, n=48):
    """Two bones with a rounded joint."""
    la, lb = np.linalg.norm(b - a), np.linalg.norm(c - b)
    p, q = b + (a - b) * min(.45, bend / la), b + (c - b) * min(.45, bend / lb)
    m = n // 3
    one = [a + (p - a) * t for t in np.linspace(0, 1, m, endpoint=False)]
    two = [(1 - t) ** 2 * p + 2 * t * (1 - t) * b + t * t * q for t in np.linspace(0, 1, m, endpoint=False)]
    tri = [q + (c - q) * t for t in np.linspace(0, 1, n - 2 * m)]
    pts = np.array(one + two + tri)
    s = np.r_[0, np.cumsum(np.linalg.norm(np.diff(pts, axis=0), axis=1))]
    return pts, s / s[-1]


def ik(hip, ankle):
    d = ankle - hip; L = np.linalg.norm(d); lim = (THIGH + SHIN) * .995
    if L > lim:
        d *= lim / L; ankle = hip + d; L = lim
    L = max(L, .2); u = unit(d)
    ca = np.clip((THIGH ** 2 + L * L - SHIN ** 2) / (2 * THIGH * L), -1, 1)
    front = unit(np.cross(u, LAT)); front = front if front.dot(FWD) >= 0 or abs(u.dot(FWD)) > .9 and front.dot(UP) > 0 else -front
    return hip + u * THIGH * ca + front * THIGH * math.sqrt(1 - ca * ca), ankle


# Slender, modest torso: height above the pelvis, half width, half depth, y shift
TORSO = np.array([[-.10, .100, .084, .010], [-.04, .120, .096, .012], [.03, .122, .096, .012], [.10, .110, .088, .008], [.16, .090, .076, .002], [.21, .076, .066, -.002], [.25, .076, .066, -.005],
                  [.29, .087, .072, -.007], [.34, .101, .079, -.009], [.38, .111, .081, -.009], [.42, .116, .077, -.006], [.455, .116, .069, -.002], [.48, .101, .056, .005], [.505, .066, .046, .011], [.53, .038, .037, .015], [.56, .033, .034, .018], [.64, .033, .035, .016]])
_z = np.linspace(-.10, .64, 149); TORSO = np.c_[_z, PchipInterpolator(TORSO[:, 0], TORSO[:, 1:])(_z)]


class Rig:
    def __init__(self, seg):
        d = np.load(seg); v, f, lab, uv = d['v'], d['f'], d['lab'], d['uv']
        self.head = {}; self.fold, self.flare, self.hem = d['fold'], d['flare'], d['hem']; self.leg = d['leg']
        piv = np.array([0, .03, .62])
        for k, name in ((1, 'hair'), (2, 'face')):
            q = f[lab == k]; ids, inv = np.unique(q, return_inverse=True)
            p = v[ids].copy()
            front = (p[:, 1] < -.02) & (p[:, 2] < .66)       # locks that lay on the old bodice
            p[front, 1] = -.02 + (p[front, 1] + .02) * (1 - .30 * smooth((.66 - p[front, 2]) / .2))
            p = piv + (p - piv) * HEAD_SCALE
            self.head[name] = (p - [0, 0, .088], inv.reshape(-1, 3), uv[lab == k])
        body = f[lab == 0]; c = v[body].mean(1)
        wrist, ankle = np.array([-.236, .008, .118]), np.array([.034, -.036, -.80])
        elbow = np.array([-.175, .035, .31]); ax = unit(wrist - elbow); off = np.linalg.norm(np.cross(c - elbow, ax), axis=1)
        body = body[~((c[:, 2] > .10) & (c[:, 2] < .30) & (c[:, 0] < 0) & (off > .047))]; c = v[body].mean(1)
        self.hand = self._part(v, self._near(v, body[(c[:, 2] < .175) & (c[:, 0] < -np.interp(-c[:, 2], [-.27, -.2, -.1, 0], [.125, .172, .208, .22]))], wrist), wrist)
        self.foot = self._part(v, self._near(v, body[c[:, 2] < -.66], ankle), ankle)       # the foremost of the model's three
        self.hand_axis = unit(np.array([-.236, .0, .118]) - np.array([-.175, .035, .31]))
        # Tuck the cut ends inside the rebuilt limb, so no edge shows at wrist or ankle.
        def tuck(part, ax, start, run):
            q, f = part; d = q @ ax; near = np.abs(d - start) < .02; mid = q[near].mean(0) if near.any() else 0 * ax; mid = mid - ax * mid.dot(ax); r = q - mid - np.outer(d, ax)
            return mid * (1 - .6 * smooth((d - start) / run))[:, None] + np.outer(d, ax) + r * (1 - .62 * smooth((d - start) / run))[:, None], f
        self.hand = tuck(self.hand, -self.hand_axis, .004, .045)
        # Foot, ankle and lower shin stay one piece of the model; it bends at the ankle and joins mid-shin.
        q, ff = self.foot; mid = lambda z: (lambda m: (q[m].min(0) + q[m].max(0)) / 2)(np.abs(q[:, 2] - z) < .02)
        self.shin_axis = unit(mid(.11) - mid(.03)); foot0 = mid(.03) - self.shin_axis * .03; q = q - foot0 * smooth((q[:, 2:3] + .02) / .05)
        d = q @ self.shin_axis; r = q - np.outer(d, self.shin_axis); self.foot = np.outer(d, self.shin_axis) + r * (1 - .16 * smooth((d - .085) / .055))[:, None], ff

    @staticmethod
    def _part(v, f, origin):
        ids, inv = np.unique(f, return_inverse=True)
        return v[ids] - origin, inv.reshape(-1, 3)

    @staticmethod
    def _near(v, f, at):
        """The connected piece whose skin passes closest to `at`."""
        key = np.unique(np.round(v / 1e-5).astype(np.int64), axis=0, return_inverse=True)[1].ravel()
        par = {}
        def find(a):
            par.setdefault(a, a)
            while par[a] != a:
                par[a] = par[par[a]]; a = par[a]
            return a
        for t in key[f]:
            a = find(t[0]); par[find(t[1])] = a; par[find(t[2])] = a
        r = np.array([find(t[0]) for t in key[f]])
        return f[r == min(set(r), key=lambda k: np.linalg.norm(v[f[r == k]].reshape(-1, 3) - at, axis=1).min())]

    # ------------------------------------------------------------------ pose
    def solve(self, p):
        """p: see poses.py. Returns joints and transforms."""
        J = {}; root = FWD * p['x'] + UP * p['h']; J['root'] = root
        Rp, Rc = rx(p['lean'] * .5 + p.get('tuck', 0)), rx(p['lean'] + p['chest'])
        waist = np.array([0, 0, .19]); J['Rp'], J['Rc'] = Rp, Rc
        def body(q):
            q = np.asarray(q, float); w = smooth((q[..., 2:3] - .08) / .22)
            return root + (1 - w) * (q @ Rp.T) + w * ((q - waist) @ Rc.T + Rp @ waist)
        J['body'] = body
        Rh = Rc @ rz(p['yaw']) @ rx(p['nod']); J['Rh'] = Rh
        piv = np.array([0, .02, .535]); J['neck'] = body(piv)
        def head(q, t=None):
            h = (q - piv) @ Rh.T + J['neck']
            if t is None:
                return h
            b = (q - piv) @ Rc.T + J['neck']
            return h * (1 - t) + b * t
        J['headf'] = head
        for s, k in ((-1, 'R'), (1, 'L')):
            hip = body(np.array([s * .064, 0, -.02])); x, up, pitch = p['leg' + k]
            knee, ank = ik(hip, FWD * x + UP * up + LAT * s * p.get('stance', .045))
            J['leg' + k] = (hip, knee, ank, pitch)
            sw, ab, el = p['arm' + k]; sh = body(np.array([s * .120, .008, .455]))
            R = Rc @ rx(-sw) @ ry(-s * ab)          # raise forward, then away from the body
            elb = sh + R @ np.array([0, 0, -UPPER]); Rf = R @ rx(-el)
            wr = elb + Rf @ np.array([0, 0, -FORE])
            J['arm' + k] = (sh, elb, wr, Rf); J['hand' + k] = wr + Rf @ np.array([0, 0, -.07])
        return J

    # -------------------------------------------------------------- geometry
    def build(self, p, dress, pal):
        J = self.solve(p); M = {k: Mesh() for k in ('skin', 'slip', 'dress')}
        n = 40; a = np.linspace(0, 2 * np.pi, n, endpoint=False)
        def rings(prof, grow):
            return [np.stack([(w + grow) * np.sin(a), y - (d + grow) * np.cos(a), np.full(n, z)], 1) for z, w, d, y in prof]
        zs = np.linspace(-.10, .64, 60); prof = np.stack([zs] + [np.interp(zs, TORSO[:, 0], TORSO[:, i]) for i in (1, 2, 3)], 1)
        neck = prof[prof[:, 0] > .43]; low = prof[prof[:, 0] < .47]
        M['skin'].add(J['body'](np.concatenate(rings(neck, 0))), grid_faces(len(neck), n), pal['skin'])
        M['slip'].add(J['body'](np.concatenate(rings(low, -.004))), grid_faces(len(low), n), pal['slip'])
        legs = []; J['shell'] = []
        for k, s in (('R', -1), ('L', 1)):
            hip, knee, ank, pitch = J['leg' + k]; pts, t = limb(hip, knee, ank, .10)
            rad = np.interp(t, [0, .25, .5, .62, .74, .93, 1], [.066, .066, .054, .054, .050, .034, .0375]); legs.append((pts, rad))
            m = t > .30; j = THIGH / (THIGH + SHIN)
            # Shape from the model: real knee, shin and calf; a plain taper above them.
            g = self.leg[:, ::7]; low = np.clip((t - j + .02) / (1 - j + .02), 0, 1) * (len(g) - 1); i0 = np.minimum(low.astype(int), len(g) - 2); fr = (low - i0)[:, None]
            shape = g[i0] * (1 - fr) + g[i0 + 1] * fr; w = smooth((t - .30) / .20)[:, None]; shape = rad[:, None] * (1 - w) + shape * w
            tan = np.gradient(pts, axis=0); tan /= np.linalg.norm(tan, axis=1)[:, None]; ahead = np.cross(tan, LAT); ahead /= np.linalg.norm(ahead, axis=1)[:, None]
            ahead *= np.sign((ahead @ FWD) + (ahead @ UP) * .8 + 1e-9)[:, None]; out = np.cross(ahead, tan); out *= np.sign(out @ LAT)[:, None] * s
            q = np.linspace(0, 2 * np.pi, shape.shape[1], endpoint=False)
            keep = np.linalg.norm(pts - ank, axis=1) > .070; keep |= t < .7; shape = shape[keep] * (1 - .17 * smooth((t[keep] - t[keep][-1] + .12) / .12))[:, None]; pts, ahead, out = pts[keep], ahead[keep], out[keep]
            lv = pts[:, None] + shape[:, :, None] * (np.cos(q)[None, :, None] * ahead[:, None] + np.sin(q)[None, :, None] * out[:, None])
            J['shell'].append(dict(side=s, pts=pts, shape=shape, ahead=ahead, out=out, up=np.maximum(0, (1 - t[keep]) * (THIGH + SHIN))))      # for stockings and boots
            lf = grid_faces(len(pts), len(q)); M['skin'].add(lv.reshape(-1, 3), lf if s < 0 else [z[::-1] for z in lf], pal['skin'])
            tube(M['slip'], pts[:(~m).sum()], rad[~m] + .006, pal['slip'], 18)
            fv, ff = self.foot; fv = fv * [s * 1., 1, 1]
            def basis(z):
                x = unit(LAT - z * LAT.dot(z)); return np.stack([x, np.cross(z, x), z], 1)
            ax = self.shin_axis * [s, 1, 1]; shin = basis(unit(knee - ank)) @ basis(ax).T; up = smooth((fv @ ax + .015) / .065)[:, None]
            M['skin'].add((fv @ rx(pitch).T) * (1 - up) + (fv @ shin.T) * up + ank, ff if s > 0 else ff[:, ::-1], pal['skin'])
            J['shell'][-1].update(foot=(fv @ rx(pitch).T) * (1 - up) + (fv @ shin.T) * up + ank, faces=ff if s > 0 else ff[:, ::-1])
            sh, el, wr, Rf = J['arm' + k]; pts, t = limb(sh, el, wr, .07)
            tube(M['skin'], pts, np.interp(t, [0, .45, .66, .80, .87, .93, 1], [.038, .034, .0345, .0295, .0265, .017, .010]), pal['skin'], 28)
            hv, hf = self.hand; hv = hv * [-s, 1, 1]; ax = self.hand_axis * [-s, 1, 1]
            z = -ax; x = unit(LAT - z * LAT.dot(z)); B = np.stack([x, np.cross(z, x), z], 1)     # rest frame -> forearm frame
            M['skin'].add(hv @ B @ Rf.T + wr, hf if s < 0 else hf[:, ::-1], pal['skin'])
        dress(self, J, p, M['dress'], pal, legs)
        # A plain scalp, so any future hairstyle has something to sit on.
        th = np.linspace(0, np.pi, 14); b2 = np.linspace(0, 2 * np.pi, 28, endpoint=False)
        sk = np.array([[.088 * math.sin(t) * math.cos(b), .045 + .098 * math.sin(t) * math.sin(b), .715 + .125 * math.cos(t)] for t in th for b in b2])
        M['skin'].add(J['headf'](sk), grid_faces(14, 28), pal['skin'])
        out = {k: m.arrays() for k, m in M.items() if m.n}
        for name, (q, f, uv) in self.head.items():
            t = smooth((.50 - q[:, 2]) / .30)[:, None] * .85 if name == 'hair' else None
            w = J['headf'](q, t)
            if name == 'hair':
                d = np.clip((.56 - q[:, 2]) / .42, 0, 1.2); back = smooth((q[:, 1] + .03) / .10)
                ph = p['t'] * 2 * np.pi
                wind = p['wind'] * d ** 1.25 * (.30 + .70 * back)
                wave = np.sin(ph - d * 3.2 + q[:, 0] * 7) * .028 * d * (1 + 2.2 * abs(p['wind']))
                w = w - FWD * (wind * .42 + wave * .5)[:, None] + UP * (np.maximum(wind, 0) ** 1.4 * .33 + p['lift'] * d * .20 + wave * .7)[:, None]
                w = w + LAT * (np.sin(ph - d * 2.4) * .014 * d + q[:, 0] * p['wind'] * d * .25)[:, None]
            out[name] = (w, f, uv)
        return J, out
