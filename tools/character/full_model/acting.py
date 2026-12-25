"""Her performances: a proud little princess with plenty of attitude.

Each clip is a list of (seconds, changes to STAND). Body, then head, then arms and
hands follow the same keys slightly later, so nothing ever moves all at once.
arm = swing forward, out, turn in, elbow, wrist, flare; grip 1 = fist; shut .45 = unimpressed; foot = forward, up, pitch, toe, side."""
import numpy as np
from scipy.interpolate import PchipInterpolator
import motion as M
from motion import rx, ry, rz, sm, side, TAU, REACH

HIP_HAND = (-.30, .62, 1.25, 1.62, .10, 0.)            # knuckles on her waist, elbow out
SOFT = (.05, .06, .10, .24, .02, .22)
HOLD = (.34, .10, -.02, .98, -.20, 0.)
STAND = dict(x=0., y=0., h=-.018, lean=-.02, yaw=0., roll=0., chest=-.05, twist=0., tilt=0., nod=-.12, look=0., cock=0., armR=HIP_HAND, armL=SOFT,
             footR=(.035, 0., 0., 0., 0.), footL=(-.055, 0., 0., 0., 0.), wind=.5, vz=0., shut=0., gripR=0., gripL=0., cant=0., hang=0., turn=0., cross=0.)
LAG = dict(nod=.035, look=.02, cock=.045, armR=.02, armL=.03, twist=.012, tilt=.02)
LEVER = (M.ANKLE - M.BALL)[1:]


HANGS = .525                                                          # how far below the chain her shoulders are: arms all but straight
CHAIN = np.array([0., .08, M.SHOULDER[2] + .47])                 # where she holds on, straight above her


class Clip:
    def __init__(s, time, keys, loop=False, prop=None, hop=None):
        s.T = time; s.loop = loop; s.prop = prop; s.hop = hop; full = [(t, {**STAND, **c}) for t, c in keys]; s.f = {}
        ts = np.array([t for t, _ in full])
        for k in STAND:
            v = np.array([np.atleast_1d(c[k]) for _, c in full], float)
            if loop: T = np.r_[ts[:-1] - time, ts, ts[1:] + time]; v = np.concatenate([v[:-1], v, v[1:]])
            else: T = np.r_[ts[0] - 1, ts, ts[-1] + 1]; v = np.concatenate([v[:1], v, v[-1:]])
            s.f[k] = PchipInterpolator(T, v)

    def __call__(s, t):
        g = lambda k: s.f[k](t - LAG.get(k, 0.)); q = lambda k: float(g(k)[0]); beat = TAU * t / M.IDLE_TIME
        p = dict(pos=np.array([q('x'), -q('y'), q('h') * REACH]), pelvis=rz(q('yaw')) * rx(q('lean')) * ry(q('roll')), spine=rz(q('twist')) * rx(q('chest')) * ry(q('tilt')),
                 head=rz(q('look')) * rx(q('nod')) * ry(q('cock')), wind=q('wind'), cant=q('cant'), turn=q('turn'), cross=q('cross'), vz=q('vz'), blink=float(np.clip(q('shut'), 0, 1)), beat=beat, feet=[], arms=[])
        for sg, n in ((-1, 'R'), (1, 'L')):
            fw, up, a, toe, x = g('foot' + n); c, z = np.cos(a), np.sin(a); b = side(M.BALL, sg); r = side(M.ANKLE, sg)
            p['feet'].append(dict(ankle=np.array([r[0] + sg * x, b[1] - fw + c * LEVER[0] - z * LEVER[1], b[2] + up + z * LEVER[0] + c * LEVER[1]]), pitch=a, toe=toe, yaw=sg * .04))
            grip = q('grip' + n); w = s.f['arm' + n](t - LAG['arm' + n] - .025); m = g('arm' + n); p['arms'].append(dict(swing=m[0], out=m[1], turn=m[2], flex=w[3], wrist=w[4], flare=w[5], grip=grip))
        p['act'] = True; w = q('hang')
        if w > .001:                                         # hanging: her weight finds its place under the chain
            top = M.PELVIS + p['pelvis'].apply(M.WAIST - M.PELVIS) + (p['pelvis'] * p['spine']).apply(M.SHOULDER * [0, 1, 1] - M.WAIST); ear = M.PELVIS + p['pelvis'].apply(M.WAIST - M.PELVIS) + (p['pelvis'] * p['spine']).apply(M.NECK - M.WAIST) + p['head'].apply([0, .075, .17]); d = (CHAIN - [0, 0, HANGS] - [top[0], ear[1], top[2]] - p['pos']) * w; p['pos'] = p['pos'] + d
            for f in p['feet']: f['ankle'] = f['ankle'] + d
            p.update(grab=[CHAIN - [0, 0, .055], CHAIN], hang=w)
        if s.prop == 'pick':                                 # her palms meet the sides of the crate and stay there until it is off the floor
            c = REST + [0, 0, BOX / 2 - .11]; r = BOX / 2 + .012; p.update(grab=[c - [r, 0, 0], c + [r, 0, 0]], reach=float(sm((t - .32) / .13) * (1 - sm((t - .58) / .20))))
        return p


def breath(t, T, **c):
    """Keys for a loop that never quite stands still."""
    return c


I = M.IDLE_TIME
A1 = dict(h=-.030, x=.030, roll=.060, tilt=-.10, cock=.10, look=-.10, nod=-.16)
IDLE = Clip(I, [
    (0, dict(**A1, chest=-.05, armL=(.03, .05, .1, .24, .05, .25), wind=.3)),
    (.55, dict(**{**A1, 'nod': -.20, 'h': -.022}, chest=-.10, armL=(.07, .10, .1, .30, .10, .42), wind=.7, footL=(-.055, 0, 0, -.38, 0))),
    (.75, dict(**{**A1, 'look': -.18}, chest=-.10, armL=(.08, .09, .1, .30, .0, .40), wind=.8, footL=(-.055, 0, 0, 0, 0))),
    (.95, dict(**{**A1, 'look': -.20, 'cock': .13}, chest=-.09, armL=(.08, .08, .1, .30, -.05, .34), wind=.9, footL=(-.055, 0, 0, -.38, 0))),
    (1.15, dict(**{**A1, 'look': -.20, 'cock': .13}, chest=-.08, wind=.9)),
    (1.62, dict(**{**A1, 'look': -.02, 'cock': .06, 'x': .024}, chest=-.05, armL=(.03, .04, .1, .22, -.05, .18), wind=.6)),
    (1.72, dict(**{**A1, 'look': .04, 'cock': .04, 'x': .024}, chest=-.055, shut=1., wind=.5)),
    (1.84, dict(**{**A1, 'look': .06, 'cock': .03, 'x': .024}, chest=-.07, wind=.4)),
    (2.2, dict(**{**A1, 'look': .02, 'nod': -.19}, chest=-.10, armL=(.00, .09, .1, .26, .0, .34), wind=.3)),
    (I, dict(**A1, chest=-.05, armL=(.03, .05, .1, .24, .05, .25), wind=.3))], loop=True)
N1 = dict(h=-.040, x=.036, roll=.075, tilt=-.12)
S0 = dict(**A1, chest=-.05, armL=(.03, .05, .1, .24, .05, .25), wind=.3)
NAILS = Clip(4.4, [
    (0, S0), (.30, dict(**{**A1, 'nod': -.20, 'look': .10}, chest=-.09, armL=(-.10, .12, .1, .30, .15, .2))),
    (.72, dict(**N1, chest=.0, nod=.12, look=-.24, cock=.14, armL=(.98, .06, .34, 1.50, -.55, .10))),                                 # brings them up
    (1.15, dict(**N1, chest=.02, nod=.17, look=-.26, cock=.20, armL=(1.02, .10, .30, 1.46, -.25, .30))),
    (1.50, dict(**N1, chest=.01, nod=.15, look=-.20, cock=.08, armL=(1.00, .04, .42, 1.56, -.80, -.20))),                              # tilts the hand to the light
    (1.85, dict(**N1, chest=.02, nod=.18, look=-.28, cock=.22, armL=(1.02, .10, .30, 1.46, -.15, .35))),
    (2.05, dict(**N1, chest=.02, nod=.18, look=-.28, cock=.22, armL=(1.02, .10, .30, 1.46, -.15, .35), shut=1.)),
    (2.18, dict(**N1, chest=.02, nod=.14, look=-.26, cock=.20, armL=(.90, .08, .40, 1.62, -.1, .20))),
    (2.40, dict(**N1, chest=-.04, nod=.10, look=-.14, cock=.10, armL=(.34, .10, .72, 2.18, .35, .0))),                                # buffs them on the dress
    (2.52, dict(**N1, chest=-.04, nod=.11, look=-.14, cock=.12, armL=(.42, .12, .60, 2.10, .30, .0))),
    (2.64, dict(**N1, chest=-.04, nod=.10, look=-.14, cock=.10, armL=(.34, .10, .72, 2.18, .35, .0))),
    (2.95, dict(**N1, chest=-.02, nod=.06, look=-.24, cock=.18, armL=(1.16, .18, .16, 1.08, -.80, .30))),                              # approves
    (3.22, dict(**N1, chest=-.06, nod=.02, look=-.10, cock=.05, armL=(.80, .50, .10, 2.10, .30, .2))),
    (3.45, dict(**{**A1, 'nod': -.34, 'look': .34, 'cock': -.12}, chest=-.15, armL=(.10, .72, .0, .80, -.4, .7), wind=1.2)),  # and a toss of the hair
    (3.75, dict(**{**A1, 'nod': -.24, 'look': .10}, chest=-.10, armL=(.02, .26, .1, .34, .2, .4), wind=.8)), (4.4, S0)])



def front(keys):
    """Play keys written for the near arm with the far one, where the camera sees it; the near hand stays on her hip."""
    out = []
    for t, c in keys:
        if c is not S0: c = {**c, 'armL': c.get('armR', SOFT), 'armR': HIP_HAND, 'twist': -c.get('twist', 0.)}
        out.append((t, c))
    return out


def fist(keys): return [(t, {**c, 'gripL': 1.}) for t, c in front(keys)]     # the hand that holds the hook never opens


UP, OUT = (.30, 1.10, .1, .45, -.2, .5), (-.25, .95, .1, .40, -.3, .6)
FALLR, FALLL = (.42, .10, .45, .42, -.45, .15), (.18, .16, .40, .50, -.45, .15)                                                     # both hands keep the skirt down
PRESSR, PRESSL = (.30, .04, .42, .30, -.35, 0.), (.26, .04, .42, .30, -.35, 0.)
JUMP = Clip(3.9, [
    (0, S0), (.07, dict(h=-.12, lean=.28, chest=.10, nod=-.05, armR=(-.75, .22, .1, .55, .1, .2), armL=(-.80, .25, .1, .6, .1, .2), footR=(.05, 0, 0, 0, 0), footL=(-.08, 0, .25, .25, 0), vz=0)),
    (.17, dict(h=.01, lean=.10, chest=-.14, nod=-.28, armR=(.95, .30, .1, .35, -.2, .3), armL=(.70, .45, .1, .4, -.2, .4), footR=(.02, .05, .75, .3, 0), footL=(-.12, .07, .85, .3, 0), vz=2, wind=1.5)),
    (.28, dict(h=.03, lean=.06, chest=-.16, twist=-.12, nod=-.26, look=-.10, armR=(1.75, .42, .1, .40, -.3, .5), armL=(.35, 1.15, .1, .35, -.2, .5), footR=(.24, .30, .55, 0, 0), footL=(-.42, .20, 1.25, .1, 0), vz=2, wind=1.5)),
    (.46, dict(h=.03, lean=.03, chest=-.18, twist=-.14, nod=-.22, look=-.22, cock=.12, armR=(1.90, .50, .1, .50, -.1, .6), armL=(.20, 1.25, .1, .30, .1, .6), footR=(.27, .33, .50, 0, 0), footL=(-.44, .24, 1.30, .1, 0), vz=.3, wind=1.3)),   # hangs there, enjoying it
    (.62, dict(h=.02, lean=.05, chest=-.05, nod=.08, look=-.05, armR=(.80, .45, .3, .55, -.2, .3), armL=(.30, .60, .3, .55, -.2, .3), footR=(.10, .22, .55, 0, 0), footL=(-.18, .20, .85, 0, 0), vz=-3, wind=1.2)),
    (.78, dict(h=.01, lean=.06, chest=.02, nod=.12, armR=FALLR, armL=FALLL, footR=(.05, .10, .45, 0, 0), footL=(-.08, .12, .60, 0, 0), vz=-5, wind=1.2)),
    (.86, dict(h=-.02, lean=.06, chest=.0, nod=.08, armR=FALLR, armL=FALLL, footR=(.05, .0, .40, .35, 0), footL=(-.07, .0, .45, .4, 0), vz=-4.5, wind=1.0)),
    (.93, dict(h=-.20, lean=.20, chest=.03, nod=.04, armR=(.10, .62, .1, .40, -.4, .5), armL=(.0, .66, .1, .40, -.4, .5), footR=(.07, 0, 0, 0, 0), footL=(-.12, 0, .35, .35, 0), vz=0, wind=.6)),       # lands in a curtsy
    (1.03, dict(h=-.17, lean=.14, chest=-.04, nod=.10, armR=(.0, .60, .1, .35, -.3, .7), armL=(-.05, .62, .1, .35, -.3, .7), footR=(.07, 0, 0, 0, 0), footL=(-.12, 0, .35, .35, 0), wind=.5)),
    (1.20, dict(h=-.035, lean=.03, chest=-.02, nod=-.02, look=-.02, armR=PRESSR, armL=PRESSL)),                                       # ...oh no
    (1.36, dict(h=-.035, lean=.03, chest=-.04, nod=-.05, look=-.62, cock=.04, armR=PRESSR, armL=PRESSL)),                             # did anyone
    (1.62, dict(h=-.035, lean=.03, chest=-.04, nod=-.05, look=-.64, cock=.07, armR=PRESSR, armL=PRESSL)),
    (1.78, dict(h=-.035, lean=.03, chest=-.04, nod=-.05, look=.50, cock=-.04, armR=PRESSR, armL=PRESSL)),                             # see that
    (1.98, dict(h=-.035, lean=.03, chest=-.04, nod=-.03, look=.52, cock=-.06, armR=PRESSR, armL=PRESSL)),
    (2.16, dict(h=-.05, lean=.10, chest=.06, nod=.20, look=-.08, armR=(.30, .12, .34, .95, -.2, .1), armL=(.30, .12, .34, .95, -.2, .1), shut=.3)),   # smooths the skirt, twice
    (2.30, dict(h=-.06, lean=.12, chest=.06, nod=.22, look=-.10, armR=(.34, .18, .30, .25, -.4, .3), armL=(.34, .18, .30, .25, -.4, .3), shut=.3)),
    (2.42, dict(h=-.05, lean=.10, chest=.05, nod=.18, look=-.08, armR=(.30, .12, .34, .90, -.2, .1), armL=(.30, .12, .34, .90, -.2, .1), shut=.3)),
    (2.56, dict(h=-.05, lean=.09, chest=.04, nod=.15, look=-.10, armR=(.30, .22, .30, .25, -.4, .4), armL=(.30, .22, .30, .25, -.4, .4))),
    (2.82, dict(**{**A1, 'nod': -.04, 'look': -.16, 'cock': -.14}, chest=-.06, armL=(1.25, .30, .55, 2.05, -.2, .2), gripL=.35)),                     # tucks her hair back
    (3.02, dict(**{**A1, 'nod': -.14, 'look': -.06, 'cock': -.10}, chest=-.12, armL=(1.00, .62, .30, 1.95, .1, .3), gripL=.2, shut=.45)),
    (3.24, dict(**{**A1, 'nod': -.36, 'look': .20, 'cock': -.06}, chest=-.17, shut=.55, armL=(.20, .34, .1, .35, -.2, .5), wind=.8)),                 # nothing happened
    (3.50, dict(**{**A1, 'nod': -.33, 'look': .16, 'cock': -.04}, chest=-.15, shut=.5, wind=.6)), (3.9, S0)], hop=(.13, .87, 1.15))

HANG, HANG2 = (3.2, .3, 1.6, .4, .0, 0.), (3.3, .4, 1.6, .6, .0, 0.)                                                          # both hands on the chain, one above the other
GRIPS = dict(hang=1., armL=HANG, armR=HANG2, gripL=1., gripR=1.)
# One pass of the swing, from the back of the arc to the front, drawn as if the chain hung straight down: Godot turns the
# picture with the chain and picks the frame from how far along the arc she is. She always faces the way she is going, so the
# next pass is the mirror image, and the last pose is the mirror image of the first: legs out in front become legs out behind.
APEX = dict(**GRIPS, h=.02, lean=.0, chest=-.10, nod=-.26, look=0., turn=1., footR=(-.10, .16, 1.15, 0, -.01), footL=(-.10, .16, 1.15, 0, -.01), wind=.5)     # long and straight, facing us: the same in a mirror
SWING = Clip(1.1, [
    (0, dict(APEX, shut=.35, cross=1.5)),
    (.10, dict(**GRIPS, h=.02, lean=.22, chest=-.10, nod=-.28, look=-.20, turn=.45, shut=.10, footR=(-.28, .22, 1.25, 0, 0), footL=(-.36, .26, 1.35, .05, 0), wind=1.4, cross=1.2)),
    (.24, dict(**GRIPS, h=.02, lean=.40, chest=-.16, nod=-.34, look=-.32, footR=(-.46, .24, 1.30, 0, 0), footL=(-.58, .34, 1.50, .1, 0), wind=3.0)),
    (.42, dict(**GRIPS, h=.02, lean=.24, chest=-.20, nod=-.34, look=-.34, footR=(-.26, .20, 1.10, 0, 0), footL=(-.42, .30, 1.40, .1, 0), wind=4.6)),
    (.60, dict(**GRIPS, h=.02, lean=-.10, chest=-.16, twist=-.08, nod=-.30, look=-.36, cock=.08, shut=.25, footR=(.24, .26, .75, 0, 0), footL=(.06, .24, 1.05, .1, 0), wind=3.6)),
    (.78, dict(**GRIPS, h=.02, lean=-.40, chest=-.10, twist=-.14, nod=-.30, look=-.38, cock=.16, shut=.55, footR=(.54, .38, .40, 0, 0), footL=(.44, .32, .50, 0, .0), wind=2.0)),       # legs out, ankles together, very pleased
    (.98, dict(**GRIPS, h=.02, lean=-.20, chest=-.10, twist=-.06, nod=-.28, look=-.18, cock=.06, turn=.50, shut=.50, footR=(.22, .24, .80, 0, 0), footL=(.14, .22, .90, 0, .0), wind=.9, cross=-1.2)),
    (1.1, dict(APEX, shut=.35, cross=-1.5))], prop='rope')
F0 = dict(h=.02, lean=.10, chest=.04, nod=.10, look=-.06, armR=(.40, .16, .42, .46, -.45, .15), armL=(.75, 1.15, .1, .40, .1, .6), vz=-3., wind=.9)
FALL = Clip(.9, [(0, dict(**F0, footR=(.08, .16, .55, 0, 0), footL=(-.16, .22, .85, 0, 0))),                                                 # a long drop: one hand on the skirt, one for balance
    (.45, dict(**{**F0, 'h': .035, 'lean': .06, 'nod': .06, 'cock': .06, 'armL': (.60, 1.30, .1, .30, -.2, .7)}, footR=(-.06, .20, .75, 0, 0), footL=(.04, .18, .60, 0, 0))),
    (.9, dict(**F0, footR=(.08, .16, .55, 0, 0), footL=(-.16, .22, .85, 0, 0)))], loop=True)
AIRBORNE = dict(h=.03, lean=.04, chest=-.12, nod=-.18, look=-.08, armR=(.55, .85, .1, .40, -.2, .5), armL=(.35, .75, .1, .45, -.2, .5), footR=(.16, .24, .60, 0, 0), footL=(-.30, .22, 1.10, .1, 0), gripL=1., wind=1.)
SWING_FROM = dict(**GRIPS, h=.02, lean=.42, chest=-.10, nod=-.30, look=-.34, footR=(-.46, .30, 1.35, 0, 0), footL=(-.58, .38, 1.55, .1, 0), wind=.2)
AIRHOOK = Clip(.95, [(0, AIRBORNE),
    (.09, dict(h=.02, lean=-.10, chest=-.20, twist=-.42, nod=-.30, look=.14, cant=-.9, armR=(1.20, .30, .1, .35, -.2, .4), armL=(-.65, .70, .1, .95, -.3, .2), footR=(.30, .34, .35, 0, 0), footL=(-.38, .34, 1.45, .1, 0), gripL=1., wind=1.2)),                  # coils up like a bow
    (.17, dict(h=.02, lean=.06, chest=-.16, twist=-.10, nod=-.34, look=.02, cant=-1.1, armR=(.80, .60, .1, .35, -.2, .4), armL=(1.60, .85, .1, 1.60, -.4, .1), footR=(.22, .30, .55, 0, 0), footL=(-.44, .36, 1.55, .1, 0), gripL=1., wind=1.4)),
    (.24, dict(h=.03, lean=.24, chest=-.06, twist=.40, nod=-.42, look=-.12, cant=-1., armR=(-.70, .80, .1, .30, -.4, .6), armL=(2.40, .05, .1, .05, .35, 0.), footR=(-.10, .18, 1.05, 0, 0), footL=(-.50, .30, 1.60, .1, 0), gripL=1., wind=1.6)),              # and lets fly
    (.34, dict(h=.03, lean=.22, chest=-.08, twist=.42, nod=-.40, look=-.14, cant=-1., armR=(-.80, .90, .1, .22, -.5, .6), armL=(2.42, .05, .1, .03, .45, 0.), footR=(-.14, .18, 1.10, 0, 0), footL=(-.52, .30, 1.60, .1, 0), gripL=1., wind=1.4)),
    (.52, dict(h=.02, lean=.10, chest=-.18, twist=.24, nod=-.34, look=-.30, cock=.16, shut=.5, armR=(-.20, 1.10, .1, .30, -.2, .7), armL=(2.46, .03, .0, .10, .2, 0.), footR=(.14, .26, .75, 0, 0), footL=(-.34, .28, 1.35, .1, 0), gripL=1., wind=1.)),          # caught it, naturally
    (.70, dict(h=.04, lean=.14, chest=-.16, twist=.14, nod=-.26, look=-.16, cock=.04, shut=.2, armR=(1.60, .30, .1, .40, .0, .3), gripR=.3, armL=HANG, footR=(-.30, .26, 1.20, 0, 0), footL=(-.50, .34, 1.52, .05, 0), gripL=1., wind=.6)),
    (.95, SWING_FROM)], prop='hook')                                                                                                                     # and the ride begins
LETGO = Clip(.95, [(0, dict(**GRIPS, h=.02, lean=-.26, chest=-.12, twist=-.12, nod=-.30, look=-.22, cock=.10, shut=.3, footR=(.44, .32, .50, 0, 0), footL=(.32, .27, .70, 0, 0), wind=2.4)),
    (.10, dict(h=.02, lean=.10, chest=-.20, nod=-.32, look=-.10, gripL=.2, armL=(2.5, .45, .1, .30, -.4, .5), armR=(1.6, .8, .1, .3, -.2, .5), footR=(.05, .20, 1.0, 0, 0), footL=(-.30, .26, 1.4, .1, 0), wind=3.6, vz=2.5)),
    (.30, dict(h=.02, lean=.20, chest=-.24, nod=-.30, look=-.22, cock=.12, armR=(1.7, .85, .1, .20, -.2, .6), armL=(.6, 1.35, .1, .20, -.1, .6), footR=(-.22, .22, 1.35, .1, 0), footL=(-.52, .38, 1.60, .1, 0), wind=4., vz=.8)),       # swan dive
    (.55, dict(h=.02, lean=.12, chest=-.10, nod=-.02, armR=(.95, .60, .3, .45, -.2, .4), armL=(.35, .85, .3, .45, -.2, .4), footR=(.04, .22, .75, 0, 0), footL=(-.26, .24, 1.05, 0, 0), wind=3., vz=-2.5)),
    (.75, dict(h=.01, lean=.06, chest=.02, nod=.12, armR=FALLR, armL=FALLL, footR=(.05, .10, .45, 0, 0), footL=(-.08, .12, .60, 0, 0), vz=-5, wind=2.)), (.95, dict(h=.01, lean=.06, chest=.02, nod=.12, armR=FALLR, armL=FALLL, footR=(.05, .10, .45, 0, 0), footL=(-.08, .12, .60, 0, 0), vz=-5, wind=2.))], prop='letgo')

HOOK = Clip(1.45, fist([(0, S0),
    (.10, dict(cant=-.35, h=-.06, y=-.03, lean=-.06, twist=.40, chest=-.08, nod=-.16, look=.06, armR=(-.75, .50, .1, .95, -.3, .2), footR=(.05, 0, 0, 0, 0), footL=(-.10, 0, .1, .1, 0))),
    (.19, dict(cant=-1.0, h=-.05, y=.0, lean=.02, twist=.30, chest=-.14, nod=-.22, armR=(1.25, 1.05, .1, 1.90, -.4, .2), footR=(.10, 0, 0, 0, 0), footL=(-.12, 0, .2, .2, 0))),          # over the shoulder
    (.27, dict(cant=-1.0, h=-.08, y=.08, lean=.17, twist=-.42, chest=.02, nod=-.24, look=-.04, armR=(2.05, .05, .1, .06, .35, 0.), footR=(.20, 0, 0, 0, 0), footL=(-.16, 0, .55, .55, 0), wind=1.2)),
    (.36, dict(cant=-1.0, h=-.08, y=.09, lean=.19, twist=-.46, chest=.02, nod=-.26, look=-.10, armR=(1.92, .05, .1, .05, .55, 0.), footR=(.20, 0, 0, 0, 0), footL=(-.16, 0, .60, .60, 0), wind=1.)),
    (.62, dict(cant=-.8, h=-.05, y=.05, lean=.06, twist=-.26, chest=-.10, nod=-.28, look=-.34, cock=.18, shut=.5, armR=(1.80, .08, .1, .16, .0, .2), footR=(.18, 0, 0, 0, 0), footL=(-.14, 0, .35, .35, 0))),     # of course it hit
    (.86, dict(cant=-.8, h=-.05, y=.05, lean=.05, twist=-.24, chest=-.11, nod=-.29, look=-.36, cock=.20, shut=.5, armR=(1.76, .08, .1, .20, .1, .2), footR=(.18, 0, 0, 0, 0), footL=(-.14, 0, .35, .35, 0))),
    (1.02, dict(cant=-.9, h=-.03, lean=.0, twist=-.05, chest=-.10, nod=-.26, look=-.14, cock=.06, shut=.3, armR=(.95, .22, .1, 1.25, -.5, .4), footR=(.10, .015, .1, 0, 0))),
    (1.18, dict(cant=-.7, h=-.03, chest=-.13, nod=-.30, look=.14, cock=-.08, shut=.4, armR=(.55, .30, .1, 1.05, .1, .6), footR=(.05, 0, 0, 0, 0))), (1.45, S0)]), prop='hook')
SPELL = Clip(1.55, [(0, S0),
    (.13, dict(h=-.12, y=-.03, lean=.06, twist=-.42, chest=.06, nod=.02, look=.10, cock=.08, shut=.3, armR=(-.35, .40, .3, 1.25, .5, .1), armL=(.10, .02, .95, 1.55, .5, .0), gripR=.5, gripL=.5, footR=(.05, 0, 0, 0, 0), footL=(-.09, 0, .15, .15, 0))),   # gathers it at her side
    (.30, dict(h=.035, y=.0, lean=-.05, twist=.10, chest=-.24, nod=-.34, look=-.06, shut=.6, armR=(2.45, .10, .1, .62, -.5, .1), armL=(2.45, .16, .1, .62, -.5, .1), gripR=.1, gripL=.1, footR=(.05, 0, .55, .55, 0), footL=(-.08, 0, .60, .60, 0), wind=1.4)),   # up on her toes, arms like a crown
    (.38, dict(h=.040, y=.0, lean=-.06, twist=.10, chest=-.26, nod=-.36, look=-.06, shut=.6, armR=(2.62, .14, .1, .58, -.75, .3), armL=(2.62, .20, .1, .58, -.75, .3), footR=(.05, 0, .58, .58, 0), footL=(-.08, 0, .62, .62, 0), wind=1.5)),
    (.50, dict(h=-.11, y=.11, lean=.20, twist=-.08, chest=.04, nod=-.22, look=-.06, armR=(1.38, -.48, .1, .06, .95, .1), armL=(1.54, .06, .1, .08, .95, .1), footR=(.24, 0, 0, 0, 0), footL=(-.18, 0, .60, .60, 0), wind=1.8)),   # and there it goes
    (.60, dict(h=-.10, y=.10, lean=.17, twist=-.10, chest=.02, nod=-.24, look=-.08, armR=(1.46, -.44, .1, .12, 1.05, .2), armL=(1.62, .10, .1, .14, 1.05, .2), footR=(.24, 0, 0, 0, 0), footL=(-.18, 0, .60, .60, 0), wind=1.6)),
    (.84, dict(h=-.06, y=.05, lean=.04, chest=-.12, nod=-.32, look=.22, cock=-.12, shut=.5, armR=(1.10, .42, .1, .45, .5, .5), armL=(1.20, .42, .1, .45, .5, .5), footR=(.18, 0, 0, 0, 0), footL=(-.13, 0, .3, .3, 0))),   # does not even watch
    (1.04, dict(**{**A1, 'nod': -.32, 'look': .16, 'cock': -.10}, chest=-.14, shut=.5, armR=HIP_HAND, armL=(1.05, .18, .1, 1.05, -.6, .2), footR=(.08, .015, .1, 0, 0))),
    (1.16, dict(**{**A1, 'nod': -.30, 'look': .10, 'cock': -.08}, chest=-.14, shut=.5, armR=HIP_HAND, armL=(1.00, .22, .1, .70, .55, .3))),               # you may go
    (1.55, S0)])

CR = dict(h=-.036, x=.02, lean=-.06, chest=-.11, nod=-.20, armR=HOLD, armL=HOLD)
PICK = Clip(1.3, [(0, S0),
    (.14, dict(h=.01, chest=-.20, nod=-.38, look=.16, cock=-.14, shut=.45, armR=(.25, .55, .1, .75, -.9, .6), armL=(.30, .58, .1, .75, -.9, .6))),
    (.26, dict(h=-.08, lean=.05, chest=.06, nod=.20, look=-.12, cock=.16, shut=.5, armR=(.25, .25, .1, .35, -.2, .3), armL=(.25, .25, .1, .35, -.2, .3))),                             # must I?
    (.44, dict(h=-.45, y=-.02, lean=.40, chest=.06, nod=-.02, look=-.22, armR=(1.00, .10, .0, .22, -.1, 0.), armL=(1.00, .10, .0, .22, -.1, 0.), footR=(.10, 0, 0, 0, 0), footL=(-.12, 0, .62, .62, 0))),
    (.56, dict(h=-.47, y=-.02, lean=.43, chest=.07, nod=-.02, look=-.24, armR=(1.00, .08, .0, .20, -.2, 0.), armL=(1.00, .08, .0, .20, -.2, 0.), footR=(.10, 0, 0, 0, 0), footL=(-.12, 0, .64, .64, 0))),
    (.76, dict(h=-.10, y=-.02, lean=.02, chest=-.12, nod=-.12, look=-.10, armR=(.62, .10, .0, .85, -.2, 0.), armL=(.62, .10, .0, .85, -.2, 0.), footR=(.08, 0, 0, 0, 0), footL=(-.10, 0, .3, .3, 0))),
    (.92, dict(**{**CR, 'h': .0, 'chest': -.20, 'nod': -.36}, look=.16, cock=-.10, shut=.45)), (1.05, dict(**{**CR, 'nod': -.28}, look=.10, cock=-.06, shut=.45)), (1.3, CR)], prop='pick')
CARRY_IDLE = Clip(I, [(0, dict(**CR, look=-.05)), (.7, dict(**{**CR, 'h': -.024, 'chest': -.14, 'nod': -.24}, look=-.30, cock=.16, shut=.45, wind=.7)), (1.35, dict(**{**CR, 'x': -.02, 'h': -.030}, look=-.10, cock=.0, footL=(-.055, 0, 0, -.3, 0), wind=.8)),
    (1.72, dict(**{**CR, 'x': -.02, 'h': -.026, 'chest': -.13}, look=.12, cock=-.05, shut=1., wind=.6)), (1.86, dict(**{**CR, 'x': -.018, 'h': -.026, 'chest': -.13}, look=.14, cock=-.06, wind=.5)), (I, dict(**CR, look=-.05))], loop=True, prop='held')
THROW = Clip(1.75, [(0, CR),
    (.14, dict(h=-.10, y=-.07, lean=-.12, chest=-.12, nod=-.12, armR=(.20, .10, .0, 1.50, -.3, 0.), armL=(.20, .10, .0, 1.50, -.3, 0.), footR=(.10, 0, 0, 0, 0), footL=(-.12, 0, 0, 0, 0))),
    (.27, dict(h=-.03, y=.10, lean=.22, chest=.03, nod=-.24, armR=(1.95, .05, .1, .22, -.3, 0.), armL=(1.95, .05, .1, .22, -.3, 0.), footR=(.18, 0, 0, 0, 0), footL=(-.16, 0, .72, .7, 0), wind=1.4)),
    (.38, dict(h=-.06, y=.10, lean=.26, chest=.05, nod=-.22, armR=(1.62, .10, .1, .10, .5, 0.), armL=(1.62, .10, .1, .10, .5, 0.), footR=(.18, 0, 0, 0, 0), footL=(-.16, 0, .72, .7, 0), wind=1.)),
    (.68, dict(h=-.04, lean=.0, chest=-.08, nod=-.06, look=-.08, armR=(.62, .10, .42, 1.35, -.10, .1), armL=(.50, .06, .42, 1.30, .15, .1), footR=(.12, 0, 0, 0, 0), footL=(-.08, 0, .1, .1, 0))),
    (.80, dict(h=-.04, chest=-.08, nod=.06, look=-.10, cock=.14, shut=.4, armR=(.40, .06, .46, 1.42, .20, .0), armL=(.66, .08, .42, 1.30, -.15, .1), footR=(.11, 0, 0, 0, 0))),            # dusts off her hands
    (.92, dict(h=-.04, chest=-.08, nod=.06, look=-.12, cock=.14, shut=.4, armR=(.66, .08, .42, 1.30, -.15, .1), armL=(.40, .06, .46, 1.42, .20, .0), footR=(.11, 0, 0, 0, 0))),
    (1.04, dict(h=-.04, chest=-.09, nod=.06, look=-.12, cock=.14, shut=.4, armR=(.40, .06, .46, 1.42, .20, .0), armL=(.66, .08, .42, 1.30, -.15, .1), footR=(.11, 0, 0, 0, 0))),
    (1.30, dict(h=-.02, chest=-.17, nod=-.36, look=.26, cock=-.14, shut=.5, armR=(-.25, .70, .8, 1.3, .1, 0.), armL=(-.05, .42, .1, .40, -.2, .6), footR=(.06, .015, .1, 0, 0), wind=.9)), (1.75, S0)], prop='throw')


def carry(t):
    """Runs with the crate held high, as if somebody else should be doing this."""
    p = M.run(t); w = TAU * t / M.RUN_TIME; b = 2 * w - np.pi / 2; j = .05 * np.cos(b - 1.2)
    p.update(pelvis=rz(.13 * np.cos(w)) * rx(.04), spine=rz(-.13 * np.cos(w - .1)) * rx(-.10 + .03 * np.cos(b - .7)), head=rz(-.06 * np.cos(w - .75)) * rx(-.14 + .08 * np.cos(b - 1.25)) * ry(.05 * np.cos(w - 1.3)))
    p['arms'] = [dict(swing=HOLD[0] + j, out=HOLD[1], turn=HOLD[2], flex=HOLD[3] + 2 * j, wrist=HOLD[4], flare=0.)] * 2; return p


CLIPS = dict(idle=IDLE, nails=NAILS, jump=JUMP, swing=SWING, fall=FALL, release=LETGO, hook=HOOK, airhook=AIRHOOK, spell=SPELL, pickup=PICK, carry_idle=CARRY_IDLE, throw=THROW)


# --- things she holds, for previews and for the attachment points -------------
BOX = .40
REST = np.array([.0, -.46, M.FLOOR + BOX / 2])                       # where a crate waits to be picked up


def crate(clip, t, o, grab):
    """Centre of the crate, or None. `grab` is where her hands meet it."""
    held = lambda h: (h[0] + h[1]) / 2 + [0, -.10, .07]
    if clip == 'pickup':
        w = float(sm((t - .56) / .30)); m = (o['hands'][0] + o['hands'][1]) / 2; g = (grab[0] + grab[1]) / 2; return REST if t < .56 else m + (REST - g) * (1 - w) + np.array([0, -.10, .07]) * w          # off the floor her hands slide underneath
    if clip in ('carry', 'carry_idle') or clip == 'throw' and t < .29: return held(o['hands'])
    if clip == 'throw': d = t - .29; return held(grab) + [0, -7.5 * d, 4.5 * d - 11 * d * d]


def crate_mesh(c):
    n = 13; g = np.linspace(-.5, .5, n); a, b = np.meshgrid(g, g, indexing='ij'); V, F, C = [], [], []
    for ax in range(3):
        for sg in (-1, 1):
            p = np.zeros((n * n, 3)); p[:, ax] = .5 * sg; p[:, (ax + 1) % 3] = a.ravel(); p[:, (ax + 2) % 3] = b.ravel(); e = np.maximum(np.abs(a), np.abs(b)).ravel(); i, j = np.meshgrid(np.arange(n - 1), np.arange(n - 1), indexing='ij'); q = (i * n + j).ravel() + len(V) * n * n
            f = np.r_[np.c_[q, q + n, q + 1], np.c_[q + 1, q + n, q + n + 1]]; F.append(f if sg > 0 else f[:, ::-1]); col = np.where((e > .40)[:, None], [.36, .28, .40], [.50, .39, .50]); col = np.where((np.abs(a - b).ravel() < .09)[:, None] & (e <= .40)[:, None], [.40, .31, .43], col); V.append(p * BOX * (1 + .03 * (e > .40))[:, None] + c); C.append(col)
    return np.concatenate(V), np.concatenate(F), np.concatenate(C)
