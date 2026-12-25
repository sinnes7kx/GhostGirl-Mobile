"""Her skeleton and performance. A pose is a dict of joint rotations and foot targets;
nothing here knows about meshes. x = her left, -y = forward, z = up, seconds for time."""
import os
import numpy as np
from scipy.interpolate import CubicSpline
from scipy.spatial.transform import Rotation as Rot

FLOOR = -.855
PELVIS, WAIST, NECK = np.array([0, 0, .08]), np.array([0, 0, .36]), np.array([.003, .025, .62])
HIP, KNEE, ANKLE, BALL = (np.array(p) for p in ((.078, -.005, .04), (.080, -.010, -.33), (.068, .034, -.775), (.086, -.062, -.835)))
SHOULDER, ELBOW, WRIST = (np.array(p) for p in ((.146, .031, .475), (.172, .018, .245), (.250, -.030, .085)))

# --- build: shorter legs and torso, slightly fuller limbs; head and feet keep their size ---
FIT = os.environ.get('GG_FIT', '1') == '1'
LEG, TORSO, WIDE, FULL = (.86, .95, 1.05, 1.03) if FIT else (1., 1., 1., 1.)
RAW = dict(hip=HIP, knee=KNEE, ankle=ANKLE, shoulder=SHOULDER, elbow=ELBOW, wrist=WRIST)


def fit_z(z):
    a, b, c = .62, .28, -.775; B = a - (a - b) * TORSO; C = B - (b - c) * LEG
    return np.interp(z, [c - 1, c, b, a, a + 1], [C - 1, C, B, a, a + 1])


def fit(v, bones=None):
    """Refit points of the original sculpt; `bones` is the limb they belong to, which also gets fuller."""
    v = np.array(v, float); one = v.ndim == 1; v = np.atleast_2d(v)
    if bones is not None:
        best = np.full(len(v), 9.); q = v.copy()
        for a, b in zip(bones, bones[1:]):
            d = b - a; c = a + np.clip((v - a) @ d / (d @ d), 0, 1)[:, None] * d; l = np.linalg.norm(v - c, axis=1); k = l < best; best[k] = l[k]; q[k] = c[k]
        end = np.clip(1 - np.maximum(0, (v - bones[-1]) @ (bones[-1] - bones[-2]) / np.linalg.norm(bones[-1] - bones[-2]) + .05) / .05, 0, 1); v = q + (v - q) * (1 + (FULL - 1) * end)[:, None]
    w = 1 + (WIDE - 1) * np.clip((.62 - v[:, 2]) / .08, 0, 1); v[:, 0] *= w; v[:, 1] *= w; v[:, 2] = fit_z(v[:, 2]); return v[0] if one else v


PELVIS, WAIST, NECK, HIP, KNEE, ANKLE, BALL, SHOULDER, ELBOW, WRIST = map(fit, (PELVIS, WAIST, NECK, HIP, KNEE, ANKLE, BALL, SHOULDER, ELBOW, WRIST)); FLOOR = float(fit_z(FLOOR))
KNUCKLE, KNUCKLE2 = fit(np.array([.262, -.035, .036])), fit(np.array([.270, -.035, .004]))
REACH = (np.linalg.norm(KNEE - HIP) + np.linalg.norm(ANKLE - KNEE)) / .8169     # how far she can step compared with the sculpt
RUN_STRIDE, RUN_TIME = 3.0 * REACH, 8 / 15          # model units and seconds per cycle
TAU = 2 * np.pi


def rx(a): return Rot.from_rotvec([a, 0, 0])
def ry(a): return Rot.from_rotvec([0, a, 0])
def rz(a): return Rot.from_rotvec([0, 0, a])
def side(p, s): return p * [s, 1, 1]
def sm(t): t = np.clip(t, 0, 1); return t * t * (3 - 2 * t)


def foot_rest(s, y=0., x=0., pitch=0., toe=0., yaw=0., lift=0.):
    return dict(ankle=side(ANKLE, s) + [s * x, y, lift], pitch=pitch, toe=toe, yaw=s * yaw)


# --- run -----------------------------------------------------------------
DUTY = .272


def _gait():
    """Ankle path, foot pitch and toe bend over one cycle; 0 = foot strikes."""
    T, K = [], []
    lever = (ANKLE - BALL)[1:]
    for t in np.linspace(0, DUTY, 13):                       # planted: moves exactly with the ground
        q = t / DUTY
        heel = 1.02 * sm((q - .38) / .62) ** 1.25; toe_up = .17 * (1 - sm(q / .30))
        ball = np.array([-.440 * REACH + RUN_STRIDE * t, BALL[2]])
        a = heel - toe_up; c, s = np.cos(a), np.sin(a)
        ank = ball + [c * lever[0] - s * lever[1], s * lever[0] + c * lever[1]]
        T.append(t); K.append([ank[0], ank[1], a, min(heel, .75)])
    for t, k in ((.37, (.470, -.525, 1.45, .15)), (.47, (.470, -.370, 1.62, .0)), (.58, (.170, -.455, 1.15, .0)),
                 (.69, (-.180, -.555, .48, -.05)), (.80, (-.385, -.635, -.04, -.12)), (.90, (-.445, -.710, -.24, -.12))):
        T.append(t); K.append((k[0] * REACH, float(fit_z(k[1])), k[2], k[3]))
    T.append(1.); K.append(K[0])
    return CubicSpline(T, np.array(K), bc_type='periodic')


GAIT = _gait()


def run(t):
    u = (t / RUN_TIME) % 1; w = TAU * u; b = 2 * TAU * (u - .125)      # b = 0 at the lowest point of each step
    p = dict(pos=np.array([.012 * np.cos(w - .9), 0, REACH * (-.078 - .034 * np.cos(b) - .006 * np.cos(2 * b))]),
             pelvis=rz(.20 * np.cos(w)) * rx(.17 + .035 * np.cos(b + .5)) * ry(-.055 * np.cos(w - .8)),
             spine=rz(-.46 * np.cos(w - .18)) * rx(.10 + .045 * np.cos(b - .7)) * ry(.075 * np.cos(w - 1.)),
             head=rz(-.085 * np.cos(w - .75)) * rx(.0 + .105 * np.cos(b - 1.25)) * ry(.075 * np.cos(w - 1.3)), feet=[], arms=[], wind=5.6, beat=w)
    for s, o in ((-1, 0.), (1, .5)):
        y, z, a, toe = GAIT((u + o) % 1); v = w + TAU * o
        p['feet'].append(dict(ankle=np.array([s * .048, y, z]), pitch=a, toe=toe, yaw=s * -.10))
        c = np.cos(v - .22); snap = np.cos(v - .55); fwd = .5 - .5 * snap
        p['arms'].append(dict(swing=-.20 - .78 * c - .07 * np.cos(2 * v), out=.13 + .10 * (1 - fwd), turn=.10 + .42 * fwd, flex=1.22 + .42 * fwd, wrist=.10 + .26 * np.cos(v - 1.5)))
    return p


# --- walk: a princess who owns the castle. Long heel-led strides, open chest, free arms ---
WALK_STRIDE, WALK_TIME, WALK_DUTY = 1.55 * REACH, 13 / 15, .56


def _stride():
    T, K = [], []; lever = (ANKLE - BALL)[1:]
    for t in np.linspace(0, WALK_DUTY, 17):
        q = t / WALK_DUTY; heel = .92 * sm((q - .52) / .48) ** 1.2; up = .24 * (1 - sm(q / .22)); a = heel - up; c, s = np.cos(a), np.sin(a)
        T.append(t); K.append([-.425 * REACH + WALK_STRIDE * t + c * lever[0] - s * lever[1], BALL[2] + s * lever[0] + c * lever[1] + .137 * np.sin(up), a, min(heel, .7)])
    for t, y, z, a, toe in ((.66, .370, -.625, 1.12, .12), (.77, .070, -.640, .72, 0.), (.88, -.250, -.690, .06, -.08)): T.append(t); K.append([y * REACH, float(fit_z(z)), a, toe])
    T.append(1.); K.append(K[0]); return CubicSpline(T, np.array(K), bc_type='periodic')


STEP = _stride()


def walk(t):
    u = (t / WALK_TIME) % 1; w = TAU * u; b = 2 * w - .40               # b = 0 while both feet are down
    p = dict(pos=np.array([.012 * np.cos(w - 1.6), 0, REACH * (-.034 - .021 * np.cos(b))]),
             pelvis=rz(.13 * np.cos(w - .1)) * rx(.025) * ry(-.022 * np.cos(w - 1.4)),
             spine=rz(-.27 * np.cos(w - .3)) * rx(-.085 + .020 * np.cos(b - .7)) * ry(.030 * np.cos(w - 1.7)),
             head=rz(.030 * np.cos(w - 1.1)) * rx(-.085 + .036 * np.cos(b - 1.2)) * ry(.035 * np.cos(w - 2.)), feet=[], arms=[], wind=2.0 + .25 * np.cos(b), beat=w)
    for s, o in ((-1, 0.), (1, .5)):
        y, z, a, toe = STEP((u + o) % 1); v = w + TAU * o
        p['feet'].append(dict(ankle=np.array([s * .046, y, z]), pitch=a, toe=toe, yaw=s * .02))
        p['arms'].append(dict(swing=-.04 - .43 * np.cos(v - .22), out=.13 + .02 * np.cos(b - 1.), turn=.12, flex=.36 - .19 * np.cos(v - .70), wrist=-.02 + .24 * np.cos(v - 1.5), flare=.34 + .10 * np.cos(b - 2.)))
    return p


# --- idle: weight drifts from one leg to the other, breath runs through it ---
IDLE_TIME = 8 / 3


def idle(t):
    w = TAU * t / IDLE_TIME; br = np.sin(2 * w - .4); sway = np.sin(w)
    p = dict(pos=np.array([.027 * sway, .006 * np.cos(w), -.016 + .006 * br - .006 * np.cos(2 * w)]),
             pelvis=rz(.035 * np.sin(w - .5)) * ry(.045 * sway) * rx(-.015),
             spine=rz(-.05 * np.sin(w - .9)) * ry(-.075 * np.sin(w - .35)) * rx(-.035 - .030 * br),
             head=rz(.12 * np.sin(w - 1.5)) * ry(.085 * np.sin(w - 1.1)) * rx(-.085 + .040 * np.sin(2 * w - 1.6)), feet=[], arms=[], wind=.45 + .45 * np.sin(w - .6), beat=w, blink=float(np.exp(-((t % IDLE_TIME - 1.72) / .055) ** 4)))
    for s in (-1, 1):
        p['feet'].append(foot_rest(s, y=.055 if s > 0 else -.035, yaw=.06))
        p['arms'].append(dict(swing=.04 + .055 * np.sin(w - .8 + .5 * s), out=.02 + .035 * np.sin(2 * w - .9) - .02 * s * sway, turn=.10, flare=.16 + .10 * np.sin(2 * w - 1.7), flex=.22 + .07 * np.sin(w - 1.5 + .5 * s), wrist=.05 + .13 * np.sin(w - 2.2 + .5 * s)))
    return p


# --- idle -> push-off -> run -> skid -> settle, as one performance ------------
SKID = dict(pos=np.array([0, .03, -.135 * REACH]), pelvis=rz(.30) * rx(-.20), spine=rz(-.22) * rx(.02), head=rz(-.04) * rx(.10), wind=0.,
            feet=[dict(ankle=fit([-.075, -.40, -.755]), pitch=-.20, toe=-.1, yaw=.05), dict(ankle=fit([.085, .20, -.715]), pitch=.62, toe=.62, yaw=.25)],
            arms=[dict(swing=-.62, out=.42, turn=.1, flex=.75, wrist=-.25), dict(swing=.72, out=.38, turn=.2, flex=.80, wrist=-.30)])
CROUCH = dict(pos=np.array([0, -.05, -.150 * REACH]), pelvis=rz(-.22) * rx(.36), spine=rz(.30) * rx(.20), head=rx(-.02), wind=0.,
              feet=[dict(ankle=fit([-.07, -.13, -.775]), pitch=0., toe=0., yaw=.0), dict(ankle=fit([.07, .24, -.700]), pitch=.70, toe=.70, yaw=.1)],
              arms=[dict(swing=.55, out=.12, turn=.3, flex=1.35, wrist=0.), dict(swing=-.85, out=.20, turn=.1, flex=1.05, wrist=0.)])


def blend(a, b, w, feet=None):
    f = w if feet is None else feet; L = lambda x, y, t: x + (y - x) * t; Q = lambda x, y: x * Rot.from_rotvec((x.inv() * y).as_rotvec() * w)
    return dict(pos=L(a['pos'], b['pos'], w), pelvis=Q(a['pelvis'], b['pelvis']), spine=Q(a['spine'], b['spine']), head=Q(a['head'], b['head']), wind=L(a['wind'], b['wind'], w), beat=b.get('beat', a.get('beat', 0.)), blink=L(a.get('blink', 0.), b.get('blink', 0.), np.clip(w, 0, 1)),
                feet=[{k: L(x[k], y[k], f) for k in x} for x, y in zip(a['feet'], b['feet'])], arms=[{k: L(x.get(k, 0.), y.get(k, 0.), w) for k in {**x, **y}} for x, y in zip(a['arms'], b['arms'])])


SPEED = RUN_STRIDE / RUN_TIME; GO, LAPS = .60, 3; STOP = GO + .10 + LAPS * RUN_TIME; DASH_TIME = STOP + 1.70


def speed(t): return SPEED * (sm((t - GO - .03) / .09) if t < STOP else 1 - sm((t - STOP) / .20))


def dash(t):
    if t < GO: p = idle(t)
    elif t < GO + .067: p = blend(idle(GO), CROUCH, sm((t - GO) / .055))
    elif t < STOP: p = blend(CROUCH, run(t - GO - .10 + .585 * RUN_TIME), sm((t - GO - .067) / .085))
    else:
        q = t - STOP; a = blend(run(STOP - GO - .10 + .585 * RUN_TIME + min(q, .06)), SKID, sm(q / .085)); s = max(0., q - .19)
        w = 1 - np.exp(-6.5 * s) * (np.cos(8.5 * s) + 6.5 / 8.5 * np.sin(8.5 * s)); f = sm(s / .26); p = blend(a, idle(1.72 - .25 + q - .55 if q > 0 else 0), w, f)
        for i, x in enumerate(p['feet']): x['ankle'] = x['ankle'] + [0, 0, (.055 if i else .02) * np.sin(np.pi * np.clip(s / .26, 0, 1))]
    v = speed(t); p['wind'] = v + p['wind'] * (1 - v / SPEED); p['push'] = (speed(t + .004) - speed(t - .004)) / .008; return p


# --- skeleton --------------------------------------------------------------
def _basis(d, pole):
    d = d / np.linalg.norm(d); x = np.cross(d, pole); x /= np.linalg.norm(x); return np.stack([x, np.cross(x, d), d], 1)


FIST = np.array([-.012, -.008, -.066])


def arm(chest, Rc, s, m):
    J, E, W = side(SHOULDER, s), side(ELBOW, s), side(WRIST, s); L = m.get('long', 1.); E, W = J + (E - J) * L, J + (W - J) * L; Ru = Rc * rx(-m['swing']) * ry(-s * m['out']) * rz(-s * m['turn']); d = (Rc.inv() * Ru).apply((E - J) / np.linalg.norm(E - J)); up = float(sm((np.arccos(np.clip(-d[2], -1, 1)) - 1.35) / 1.1))
    lift = np.array([-s * .010, 0, .032]) * up; sh = chest(J + lift); ax = np.array([-1, 0, -s * .12]); el = sh + Ru.apply(E - J); Re = Ru * Rot.from_rotvec(ax * m['flex'])          # a raised arm takes its shoulder along
    return sh, Ru, ax, el, Re, el + Re.apply(W - E), Re * Rot.from_rotvec([-m['wrist'], -s * m.get('flare', 0.), 0]), up, lift


def reach(chest, Rc, s, m, goal, w):
    """Bend the arm so that her fist closes around `goal`, staying near the pose it was given."""
    k = ('swing', 'out', 'turn', 'flex'); x0 = np.array([m[q] for q in k]); x = x0.copy()
    def miss(x): _, _, _, _, _, wr, Rw, _, _ = arm(chest, Rc, s, {**m, **dict(zip(k, x))}); return np.r_[(wr + Rw.apply(FIST * [s, 1, 1]) - goal) * 20, (x - x0) * [.05, .05, .10, .02], 5 * min(0, x[3])]
    for _ in range(9):
        r = miss(x); D = np.array([(miss(x + 1e-4 * np.eye(4)[i]) - r) / 1e-4 for i in range(4)]).T; x = x - np.clip(np.linalg.solve(D.T @ D + 1e-3 * np.eye(4), D.T @ r), -.35, .35)
    return {**m, **dict(zip(k, x0 + (x - x0) * w))}


def solve(p):
    """World transforms. Limbs come back as (root, root rotation, [(joint, local rotvec), ...]) from tip to root."""
    Rp = p['pelvis']; at = lambda q: PELVIS + p['pos'] + Rp.apply(q - PELVIS); spine = p['spine'].as_rotvec(); Rc = Rp * p['spine']
    chest = lambda q: at(WAIST + p['spine'].apply(q - WAIST)); Rh = p['head']; neck = chest(NECK)
    o = dict(pelvis=(PELVIS + p['pos'], Rp), spine=spine, chest=(at(WAIST), Rc), head=(neck, Rh), neck=(Rc.inv() * Rh).as_rotvec(), legs=[], arms=[], wind=p['wind'], turn=p.get('turn', 0.), cross=p.get('cross', 0.), push=p.get('push', 0.), beat=p.get('beat', 0.), vz=p.get('vz', 0.), hands=[], act=p.get('act', False), cant=p.get('cant', 0.), blink=p.get('blink', 0.), caps=[])
    for s, f in zip((-1, 1), p['feet']):
        H, K, A = side(HIP, s), side(KNEE, s), side(ANKLE, s); h = at(H); a = f['ankle'].copy(); l1, l2 = np.linalg.norm(K - H), np.linalg.norm(A - K)
        d = a - h; L = np.linalg.norm(d); M = (l1 + l2) * .9985
        o.setdefault('stretch', []).append(L / (l1 + l2))
        if L > M: a = h + d * M / L; d = a - h; L = M
        pole = np.array([s * .05, -1, 0]) + Rp.apply([0, -.3, 0]); pole = pole - d * pole.dot(d) / L ** 2; pole /= np.linalg.norm(pole)
        c = (l1 * l1 + L * L - l2 * l2) / (2 * l1 * L); k = h + d / L * l1 * c + pole * l1 * np.sqrt(max(0, 1 - c * c))
        rp = np.array([0, -1., 0]); Rt = Rot.from_matrix(_basis(k - h, pole) @ _basis(K - H, rp).T); Rs = Rot.from_matrix(_basis(a - k, pole) @ _basis(A - K, rp).T); Rf = rz(f['yaw']) * rx(f['pitch'])
        o['legs'].append((h, H, Rt, [(side(BALL, s), np.array([-f['toe'], 0, 0])), (A, (Rs.inv() * Rf).as_rotvec()), (K, (Rt.inv() * Rs).as_rotvec())]))
        o['caps'] += [(h, k, .070 * WIDE * FULL), (k, a, .060 * WIDE * FULL)]
    for s, m in zip((-1, 1), p['arms']):
        J, E, W = side(SHOULDER, s), side(ELBOW, s), side(WRIST, s)
        L = 1 + .25 * p.get('hang', 0.); far = (W - J) * (L - 1); m = {**m, 'long': L}; o.setdefault('long', []).append(L - 1)          # hanging by her hands stretches her a little, or they would not clear her head
        if p.get('grab') is not None: m = reach(chest, Rc, s, m, p['grab'][s > 0], p.get('reach', p.get('hang', 0.)))
        sh, Ru, ax, el, Re, wr, Rw, up, lift = arm(chest, Rc, s, m); o.setdefault('raised', []).append((up, lift)); g = m.get('grip', 0.); o['hands'].append(wr + Rw.apply(np.array([s * .025, -.01, -.085])))
        o.setdefault('grip', []).append((wr + Rw.apply(FIST * [s, 1, 1]), Rw.apply([0, -1., 0]))); o.setdefault('curl', []).append(g)      # the middle of her fist, and where a handle in it points
        o['arms'].append((sh, J, Ru, [(side(KNUCKLE2, s) + far, np.array([0, s * 1.35 * g, 0])), (side(KNUCKLE, s) + far, np.array([0, s * 1.25 * g, 0])), (W + far, np.array([-m['wrist'], -s * m.get('flare', 0.), 0])), (E + (E - J) * (L - 1), ax * m['flex'])]))
        o['caps'] += [(sh, el, .040), (el, wr, .030)]
    o['caps'] += [(chest(np.array([-.09, .005, .50])), chest(np.array([.09, .005, .50])), .098), (chest(np.array([0, -.01, .33])), chest(np.array([0, .0, .52])), .100), (neck, neck + Rh.apply([0, .02, .20]), .095)]
    return o
