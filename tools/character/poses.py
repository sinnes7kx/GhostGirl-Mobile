"""Her animations. Keys sit on eight beats; frames sample a smooth curve."""
import math
import numpy as np

A = .152
BASE = dict(x=0., h=1.018, lean=.05, chest=-.03, tuck=0., nod=.04, yaw=-.30, legR=(.10, A, 0.), legL=(-.07, A, .06), armR=(.18, .16, .30), armL=(-.05, .14, .22),
            wind=.12, lift=0., skirt=.05, puff=0., hook=1., blink=0.)
LOOPS = {'hook_idle', 'hook_walk', 'object_carry', 'carry_idle'}
FRAMES = {'hook_idle': 32}
ORDER = ['hook_idle', 'hook_walk', 'hook_jump', 'hook_release', 'hook_swing', 'hook_use', 'spell_cast', 'object_pickup', 'object_carry', 'object_throw', 'carry_idle']

STRIDE = 3.2      # model units travelled per cycle (see GAIT_CYCLE in player.gd)
DUTY = .33


def foot(ph):
    """Planted at constant ground speed, then a light recovery."""
    ph %= 1; half = STRIDE * DUTY / 2
    if ph < DUTY:
        t = ph / DUTY; push = max(0, t - .55) / .45
        return half * (1 - 2 * t), A + .07 * push ** 2, .55 * push ** 2 - .25 * max(0, .3 - t)
    t = (ph - DUTY) / (1 - DUTY); s = t * t * (3 - 2 * t)
    return -half + 2 * half * s, A + .07 * (1 - t) ** 2 + .34 * math.sin(math.pi * t ** .8) ** 1.2, .55 + .55 * math.sin(math.pi * t) - .62 * t


def run(u, carry=False):
    p = dict(BASE); w = 2 * math.pi
    p.update(h=.945 + .030 * math.cos(2 * w * (u - DUTY - .085)), lean=.17 if not carry else .04, legR=foot(u), legL=foot(u + .5), stance=.03,
             armR=(.22 - .26 * math.cos(w * (u - .05)), .15, .52), armL=(.10 + .62 * math.cos(w * (u - .05)), .12, .85), wind=.72, lift=.10 * math.sin(2 * w * u), skirt=.75,
             puff=.12 + .10 * math.sin(2 * w * (u - .1)), nod=-.10 + .03 * math.sin(2 * w * u), yaw=-.32 + .05 * math.sin(w * u))
    if carry:
        p.update(CARRY); p['nod'] = -.02
    return p


CARRY = dict(armR=(1.02, .10, .72), armL=(1.02, .10, .72), hook=0., chest=-.07)


def idle(u):
    w = 2 * math.pi * u; b = math.sin(w); p = dict(BASE)
    p.update(h=1.018 + .009 * b, chest=-.03 - .018 * b, nod=.04 + .022 * math.sin(w - .7), yaw=-.30 + .05 * math.sin(w - .3), armR=(.18 + .03 * b, .16 + .015 * b, .30), armL=(-.05 + .03 * b, .14, .24),
             wind=.14 + .07 * math.sin(w - .9), skirt=.06 + .10 * math.sin(w - 1.2), blink=1. if .70 < u < .79 else 0.)
    return p


def k(**kw):
    return {**BASE, **kw}


UP2 = dict(armR=(2.74, .06, .10), armL=(2.80, .02, .10), hook=0.)
AIR = dict(legR=(.10, .30, .5), legL=(-.16, .36, .7))
KEYS = {
    # beats 0-2 rise, 3 apex, 4 fall, 5-7 landing
    'hook_jump': [
        k(h=.86, lean=.26, nod=-.10, legR=(.06, A, 0), legL=(-.10, A, .1), armR=(-.35, .2, .4), armL=(-.7, .2, .3), wind=.2, skirt=.2, puff=.05),
        k(h=1.09, lean=.12, nod=-.16, legR=(-.08, .20, .5), legL=(-.22, .24, .7), armR=(.35, .3, .5), armL=(.5, .3, .6), wind=.55, lift=-.35, skirt=.5, puff=-.25),
        k(h=1.12, lean=.10, nod=-.12, legR=(.16, .42, .45), legL=(-.30, .36, .95), armR=(.40, .40, .55), armL=(.6, .45, .6), wind=.62, lift=-.30, skirt=.6, puff=-.15),
        k(h=1.12, lean=.10, nod=-.02, legR=(.22, .52, .35), legL=(-.18, .46, .85), armR=(.35, .60, .5), armL=(.4, .75, .5), wind=.55, lift=.55, skirt=.4, puff=.45),
        k(h=1.10, lean=.04, nod=.10, legR=(.16, .28, .15), legL=(-.10, .24, .45), armR=(.45, .85, .4), armL=(.4, 1.05, .4), wind=.45, lift=1.25, skirt=.25, puff=1.0),
        k(h=.84, lean=.32, nod=.02, legR=(.14, A, 0), legL=(-.14, A, .1), armR=(.10, .55, .45), armL=(-.2, .65, .4), wind=.35, lift=.8, skirt=.2, puff=.7),
        k(h=.90, lean=.22, nod=.06, legR=(.10, A, 0), legL=(-.10, A, 0), armR=(.15, .30, .4), armL=(-.1, .35, .3), wind=.22, lift=.15, skirt=.1, puff=.2),
        k(h=1.0, lean=.10, armR=(.18, .2, .32), armL=(-.05, .18, .24))],
    'hook_release': [
        k(**UP2, h=1.06, lean=.02, legR=(-.10, .22, .6), legL=(-.26, .28, .9), wind=.45, skirt=.5, nod=-.2),
        k(armR=(2.7, .25, .2), armL=(2.5, .3, .3), hook=0., h=1.08, lean=.12, legR=(-.16, .28, .7), legL=(-.34, .36, 1.), wind=.65, skirt=.6, nod=-.15),
        k(armR=(1.75, .25, .1), armL=(1.45, .4, .2), hook=0., h=1.10, lean=.24, legR=(-.24, .36, .9), legL=(-.42, .46, 1.1), wind=.8, skirt=.75, nod=-.18),
        k(armR=(1.35, .35, .1), armL=(.9, .65, .2), hook=0., h=1.10, lean=.28, legR=(-.28, .38, 1.), legL=(-.42, .48, 1.1), wind=.85, lift=.1, skirt=.8, nod=-.18),
        k(armR=(.8, .55, .2), armL=(.3, .85, .2), hook=0., h=1.10, lean=.22, legR=(-.16, .36, .9), legL=(-.34, .42, 1.), wind=.75, lift=.35, skirt=.6, puff=.15, nod=-.1),
        k(armR=(.5, .55, .3), armL=(.2, .8, .25), hook=0., h=1.10, lean=.16, legR=(-.02, .32, .7), legL=(-.24, .36, .9), wind=.65, lift=.5, skirt=.5, puff=.3),
        k(armR=(.4, .5, .4), armL=(.2, .75, .3), hook=0., h=1.10, lean=.11, legR=(.08, .29, .4), legL=(-.16, .31, .7), wind=.55, lift=.7, skirt=.35, puff=.5),
        k(armR=(.4, .6, .4), armL=(.3, .85, .35), hook=0., h=1.10, lean=.07, legR=(.14, .28, .2), legL=(-.12, .26, .5), wind=.5, lift=.95, skirt=.3, puff=.7)],
    'hook_swing': [
        k(**UP2, h=1.08, lean=0., nod=-.16, legR=(.02, .19, .5), legL=(-.05, .20, .6), wind=.12, skirt=.05),
        k(**UP2, h=1.08, lean=.03, nod=-.14, legR=(-.10, .22, .7), legL=(-.20, .24, .8), wind=.35, skirt=.35),
        k(**UP2, h=1.08, lean=.06, nod=-.12, legR=(-.22, .32, .9), legL=(-.34, .36, 1.1), wind=.62, skirt=.6),
        k(**UP2, h=1.08, lean=.08, nod=-.10, legR=(-.32, .44, 1.2), legL=(-.42, .50, 1.3), wind=.90, skirt=.85, puff=.05),
        k(**UP2, h=1.08, lean=.08, nod=-.10, legR=(-.30, .46, 1.2), legL=(-.40, .50, 1.3), wind=.86, lift=.2, skirt=.8, puff=.10),
        k(**UP2, h=1.08, lean=.05, nod=-.12, legR=(-.18, .34, .9), legL=(-.32, .38, 1.1), wind=.62, lift=.2, skirt=.55, puff=.10),
        k(**UP2, h=1.08, lean=.02, nod=-.14, legR=(-.04, .24, .6), legL=(-.16, .27, .8), wind=.36, skirt=.25, puff=.05),
        k(**UP2, h=1.08, lean=0., nod=-.16, legR=(.05, .20, .4), legL=(-.05, .20, .6), wind=.14, skirt=.05)],
    'hook_use': [
        k(armR=(-.1, .18, .4), h=1.02, lean=.02),
        k(armR=(-.55, .3, .75), armL=(.5, .15, .4), h=.99, lean=-.06, legR=(.12, A, 0), legL=(-.14, A, .1), wind=.15, skirt=-.05),
        k(armR=(-.1, .35, 1.3), armL=(.35, .2, .4), h=.99, lean=.06, legR=(.16, A, 0), legL=(-.16, A, .15), wind=.3, skirt=.1),
        k(armR=(1.72, .05, .08), armL=(-.35, .25, .3), hook=0., h=.99, lean=.20, nod=-.12, legR=(.22, A, 0), legL=(-.22, A + .03, .3), wind=.55, skirt=.45),
        k(armR=(1.80, .04, .02), armL=(-.45, .28, .3), hook=0., h=.99, lean=.22, nod=-.14, legR=(.23, A, 0), legL=(-.23, A + .04, .35), wind=.60, skirt=.5),
        k(armR=(1.74, .05, .10), armL=(-.35, .26, .3), hook=0., h=1.0, lean=.17, nod=-.12, legR=(.20, A, 0), legL=(-.20, A + .02, .25), wind=.45, skirt=.35),
        k(armR=(.85, .12, .9), armL=(-.1, .2, .3), h=1.02, lean=.06, legR=(.10, A, 0), legL=(-.12, A, .1), wind=.25, skirt=.1),
        k(armR=(.30, .16, .42), h=1.03)],
    'spell_cast': [
        k(armR=(.5, .15, .8), armL=(.45, .1, .8), hook=0., h=1.01),
        k(armR=(.85, .2, 1.5), armL=(.8, .1, 1.5), hook=0., h=.98, lean=.0, nod=.12, wind=.2, lift=.2),
        k(armR=(.75, .25, 1.9), armL=(.7, .12, 1.9), hook=0., h=.97, lean=-.05, nod=.08, legR=(.08, A, 0), legL=(-.1, A, .05), wind=.3, lift=.35, puff=.15),
        k(armR=(1.35, .10, .5), armL=(1.25, .08, .7), hook=0., h=1.0, lean=.10, nod=-.05, legR=(.14, A, 0), legL=(-.14, A, .1), wind=.5, lift=.3, skirt=.3, puff=.2),
        k(armR=(1.62, .06, .05), armL=(1.40, .08, .35), hook=0., h=1.0, lean=.16, nod=-.08, legR=(.18, A, 0), legL=(-.18, A + .02, .2), wind=.70, lift=.3, skirt=.55, puff=.2),
        k(armR=(1.60, .08, .08), armL=(1.32, .12, .35), hook=0., h=1.0, lean=.14, nod=-.06, legR=(.17, A, 0), legL=(-.17, A + .01, .15), wind=.6, lift=.25, skirt=.45, puff=.15),
        k(armR=(1.1, .14, .35), armL=(.7, .15, .4), hook=0., h=1.02, lean=.08, legR=(.10, A, 0), legL=(-.11, A, .05), wind=.35, skirt=.2),
        k(armR=(.45, .16, .35), armL=(.15, .14, .28), h=1.03, wind=.2, skirt=.1)],
    'object_pickup': [
        k(hook=0., armR=(.3, .16, .3), armL=(.2, .14, .3), h=1.01),
        k(hook=0., armR=(.75, .1, .3), armL=(.75, .1, .3), h=.85, lean=.32, nod=.12, legR=(.10, A, 0), legL=(-.14, A, .15), wind=.1),
        k(hook=0., armR=(1.05, .08, .1), armL=(1.05, .08, .1), h=.68, lean=.60, nod=.05, legR=(.12, A, 0), legL=(-.16, A, .3), wind=-.02, puff=.2),
        k(hook=0., armR=(1.00, .08, .1), armL=(1.00, .08, .1), h=.64, lean=.66, nod=.02, legR=(.12, A, 0), legL=(-.16, A, .3), wind=-.02, puff=.2),
        k(hook=0., armR=(1.05, .08, .3), armL=(1.05, .08, .3), h=.82, lean=.36, nod=0., legR=(.11, A, 0), legL=(-.14, A, .15), wind=.1, puff=.1),
        k(hook=0., armR=(1.05, .1, .55), armL=(1.05, .1, .55), h=.95, lean=.12, chest=-.03, legR=(.08, A, 0), legL=(-.10, A, .05), wind=.18),
        k(**{**CARRY, 'chest': -.06}, h=1.01, lean=.02, wind=.2),
        k(**CARRY, h=1.02, wind=.14)],
    'object_throw': [
        k(**CARRY, h=1.01),
        k(hook=0., armR=(1.0, .12, 1.1), armL=(1.0, .12, 1.1), h=.95, lean=-.08, chest=-.08, legR=(.12, A, 0), legL=(-.14, A, .1), wind=.05, skirt=-.1),
        k(hook=0., armR=(1.3, .12, 1.0), armL=(1.3, .12, 1.0), h=.94, lean=-.10, chest=-.06, legR=(.16, A, 0), legL=(-.16, A, .15), wind=.15, skirt=0.),
        k(hook=0., armR=(1.95, .08, .35), armL=(1.95, .08, .35), h=1.0, lean=.14, nod=-.1, legR=(.20, A, 0), legL=(-.20, A + .02, .25), wind=.45, skirt=.35),
        k(hook=0., armR=(2.15, .08, .05), armL=(2.15, .08, .05), h=1.02, lean=.26, nod=-.15, legR=(.22, A, 0), legL=(-.22, A + .05, .45), wind=.7, skirt=.6),
        k(hook=0., armR=(1.7, .12, .1), armL=(1.65, .14, .1), h=1.01, lean=.28, nod=-.1, legR=(.21, A, 0), legL=(-.22, A + .04, .4), wind=.65, skirt=.55),
        k(hook=0., armR=(.9, .16, .3), armL=(.75, .18, .3), h=1.0, lean=.16, legR=(.13, A, 0), legL=(-.15, A, .15), wind=.4, skirt=.3),
        k(armR=(.35, .16, .32), armL=(.1, .14, .25), h=1.03, wind=.2, skirt=.1)],
}


def _mix(a, b, t):
    return tuple(x + (y - x) * t for x, y in zip(a, b)) if isinstance(a, tuple) else a + (b - a) * t


def pose(name, i):
    n = FRAMES.get(name, 16); u = i / n
    if name == 'hook_idle':
        p = idle(u)
    elif name == 'carry_idle':
        p = idle(u); p.update(CARRY); p['armR'] = p['armL'] = (1.02 + .02 * math.sin(2 * math.pi * u), .10, .72); p['blink'] = 0.
    elif name in ('hook_walk', 'object_carry'):
        p = run(u, name == 'object_carry')
    else:
        keys = KEYS[name]; b = u * 8; j = min(7, int(b)); t = b - j; q = keys[min(7, j + 1)]; r = keys[j]
        p = {}
        for key in {**r, **q}:
            va, vb = r.get(key, 0.), q.get(key, 0.); before, after = keys[max(0, j - 1)].get(key, va), keys[min(7, j + 2)].get(key, vb)
            if key in ('hook', 'blink'):
                p[key] = va; continue
            f = lambda a0, a1, a2, a3: .5 * (2 * a1 + (a2 - a0) * t + (2 * a0 - 5 * a1 + 4 * a2 - a3) * t * t + (3 * a1 - a0 - 3 * a2 + a3) * t ** 3)
            p[key] = tuple(f(*z) for z in zip(before, va, vb, after)) if isinstance(va, tuple) else f(before, va, vb, after)
    p['t'] = u
    p.setdefault('stance', .045); p.setdefault('tuck', 0.)
    return p
