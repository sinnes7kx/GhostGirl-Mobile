"""Ghost Girl's contact sounds, made from nothing: python3 tools/audio/make_sfx.py [name ...]

Every hit has the same three parts, which is what makes it feel like contact: a transient of a few
milliseconds that says exactly when, a body that says how heavy, and a tail that says what it was made of.
Sounds with several takes (name.wav, name_2.wav, ...) are played in turn, so nothing repeats like a machine.
44.1 kHz mono; peaks are set in OUT, loudness in the game by the tables in gameplay_feedback.gd and hook_audio.gd."""
import os, sys, wave
import numpy as np
from scipy.signal import butter, sosfilt, fftconvolve
SR = 44100
DIR = os.path.dirname(os.path.abspath(__file__)) + '/../../audio/'
rng = np.random.default_rng(7)


def t(sec): return np.arange(int(sec * SR)) / SR
def env(sec, decay, attack=.0004): x = t(sec); return np.minimum(1, x / attack) * np.exp(-x / decay)
def band(x, lo, hi, order=2): return sosfilt(butter(order, [lo, min(hi, SR * .49)], 'band', fs=SR, output='sos'), x)
def low(x, f): return sosfilt(butter(2, f, 'low', fs=SR, output='sos'), x)
def noise(sec): return rng.standard_normal(int(sec * SR))
def add(*parts):                                                 # (sound, start in seconds, gain)
    out = np.zeros(max(int(s * SR) + len(x) for x, s, _ in parts))
    for x, s, g in parts: i = int(s * SR); out[i:i + len(x)] += x * g
    return out


def click(lo, hi, decay, sec=.06): x = band(noise(sec), lo, hi) * env(sec, decay, .0002); return x / np.abs(x).max()
def thump(f0, f1, decay, sec=.4, bend=.03): x = t(sec); f = f1 + (f0 - f1) * np.exp(-x / bend); return np.sin(2 * np.pi * np.cumsum(f) / SR) * env(sec, decay, .001)
def air(lo, hi, sec, peak=.35, wobble=0.):
    """Something passing through the air: noise whose colour rises to `peak` and falls away."""
    n = int(sec * SR); u = np.linspace(0, 1, n); shape = np.where(u < peak, (u / peak) ** 2, ((1 - u) / (1 - peak)) ** 2.2); src = noise(sec); out = np.zeros(n); edges = np.geomspace(lo, hi, 7)
    for i, (a, b) in enumerate(zip(edges, edges[1:])): c = i / 5; out += band(src, a, b, 1) * np.exp(-((shape - c) / .38) ** 2)
    out *= shape * (1 + wobble * np.sin(u * 23)); return out / np.abs(out).max()


def ring(f, ratios, amps, decays, sec, beat=2.5, glide=0.):
    """A struck object: partials that are not in tune with one another, each a slowly beating pair."""
    x = t(sec); out = np.zeros(len(x))
    for r, a, d in zip(ratios, amps, decays):
        for s in (-1, 1): ph = rng.uniform(0, .6); out += a * .5 * np.sin(2 * np.pi * (f * r + s * beat * r ** .5 / 2) * (x + glide * .02 * (1 - np.exp(-x / .02))) + ph) * np.exp(-x / d)
    return out * np.minimum(1, x / .0003)


def hall(x, wet=.2, decay=.35, dark=4200, sec=.9):
    ir = low(noise(sec), dark) * np.exp(-t(sec) / decay) * np.minimum(1, t(sec) / .012); ir /= np.sqrt((ir ** 2).sum()); w = fftconvolve(x, ir); out = np.zeros(len(w)); out[:len(x)] = x; return out + w * wet


def finish(x, peak, drive=1.2, sec=None, loop=False):
    x = x[:int(sec * SR)] if sec else x; x = x if loop else x - low(x, 25); x = np.tanh(x / np.abs(x).max() * drive); n = 0 if loop else min(len(x), int(.05 * SR)); x[len(x) - n:] *= np.linspace(1, 0, n) ** 2; return x / np.abs(x).max() * peak


STEEL = (1, 1.51, 2.13, 2.76, 3.48, 4.31, 5.62, 7.17)


def clang(k):                                                    # the hook bites the ring: blade on blade
    f = (1180, 1255, 1120)[k]
    return hall(add((click(2800, 12000, .0022), 0, 1.1), (click(5000, 15000, .010), .001, .45), (ring(f, STEEL, (.55, .8, 1, .75, .6, .42, .3, .2), (.62, .50, .42, .30, .22, .15, .10, .06), 1.1, 4., 1), 0, .42),
                    (ring(f * 2.37, STEEL[:5], (.5, .4, .3, .2, .1), (.16, .12, .08, .05, .04), .4, 9), .013 + .004 * k, .22), (thump(190, 72, .055), 0, .75), (air(3500, 12000, .32, .08), .004, .16)), .26, .42, 6500)


def wood(k, f=235):                                              # carved box: short, hollow, a little loose inside
    f *= (1, 1.07, .94)[k]
    return add((click(900, 5200, .0035), 0, .7), (ring(f, (1, 1.71, 2.46, 3.7, 5.1), (1, .7, .45, .3, .15), (.060, .042, .030, .018, .012), .3, 6), 0, .8), (thump(150, 62, .07), 0, .95), (click(300, 1800, .02, .12), .030 + .008 * k, .16))


def links(sec, n, gain=1., f=2600):                              # loose chain
    return add(*[(ring(f * rng.uniform(.8, 1.35), STEEL[:4], (1, .6, .5, .3), (.035, .025, .018, .012), .15, 11), float(s), gain * rng.uniform(.35, 1)) for s in np.sort(rng.uniform(0, sec, n))])


def stone(k, weight=1.): return add((click(600, 3800, .006), 0, .5), (thump(120 + 9 * k, 48, .075 * weight), 0, 1.), (click(180, 900, .03, .2), .002, .5), (click(2500, 8000, .02, .15), .012 + .005 * k, .10))
def step(k): return add((click(700, 3200, .006), 0, .55), (thump(170 + 25 * k, 80, .022, .12), 0, .7), (click(1800, 6000, .014, .08), .018, .16 + .05 * k))
def cloth(sec, k=0): return air(500 + 90 * k, 4200, sec, .3, .4)
def bell(f, sec, soft=1.): return ring(f, (1, 2.0, 2.99, 4.21, 5.43), (1, .55, .3, .22 * soft, .1 * soft), (.55, .36, .22, .12, .07), sec, 1.6)


def chord(notes, gap, sec): return add(*[(bell(f, sec), i * gap, 1 - .12 * i) for i, f in enumerate(notes)])


def spell_launch(): return hall(add((click(2500, 9000, .003), 0, .30), (thump(420, 150, .06, .3, .05), 0, .55), (air(700, 9000, .42, .16), 0, .55), (chord((740, 1108.7, 1480), .022, .5), .004, .28)), .30, .35, 7000)
def spell_hit(): return hall(add((click(1800, 10000, .004), 0, .7), (thump(230, 58, .11, .5), 0, .95), (chord((554.4, 830.6, 1108.7, 1661.2), .028, 1.1), .002, .50), (air(2500, 12000, .5, .05), .002, .30)), .34, .5, 7500)
def spell_miss(): return hall(add((click(900, 3500, .006), 0, .35), (thump(210, 90, .05), 0, .5), (air(500, 3500, .35, .1), 0, .4)), .3, .25, 3000)
def spell_charge(): return hall(add((air(500, 7000, .5, .8), 0, .5), (chord((554.4, 740, 1108.7), .11, .5), .05, .3)), .3, .3)


def gate(): return hall(add((stone(0, 1.3), 0, .7), (links(.62, 22, .5, 1900), .02, .35), (air(120, 900, .75, .3, .3), .01, .75), (ring(196, STEEL[:5], (1, .7, .5, .4, .2), (.30, .22, .16, .10, .07), .9, 3), .56, .30), (stone(1, 1.2), .58, .9)), .28, .45, 3800)
def gate_ready(): return hall(add((ring(311, STEEL[:4], (1, .5, .4, .2), (.22, .16, .1, .07), .6, 3), 0, .45), (stone(2), 0, .5), (chord((622.3, 932.3, 1244.5), .075, 1.), .10, .42)), .32, .5, 5500)
def plate(): return hall(add((stone(0, 1.2), 0, 1), (ring(330, STEEL[:4], (1, .6, .4, .2), (.10, .08, .05, .03), .4, 4), .006, .35), (links(.09, 3, .3, 1500), .02, .3)), .2, .3, 3500)
def plate_release(): return hall(add((click(700, 3000, .005), 0, .4), (ring(392, STEEL[:3], (1, .5, .3), (.08, .05, .03), .3, 4), 0, .4), (thump(100, 70, .04), .05, .6)), .2, .25, 3500)


def around(sec, lo, hi):                                           # noise that ends where it began, for loops
    n = int(sec * SR); f = np.fft.rfftfreq(n, 1 / SR); s = np.exp(1j * rng.uniform(0, 2 * np.pi, len(f))) * ((f > lo) & (f < hi)) / np.maximum(f, 30) ** .5; x = np.fft.irfft(s, n); return x / np.abs(x).max()
def lift_loop():
    sec = 2.; x = around(sec, 45, 420) * (1 + .25 * np.sin(2 * np.pi * 3 * t(sec))) * .8 + around(sec, 1500, 4200) * .05
    for i in range(12):                                          # one link after another over the wheel
        q = add((ring(900 * rng.uniform(.9, 1.1), STEEL[:4], (1, .6, .5, .3), (.03, .02, .015, .01), .12, 9), 0, .16), (thump(140, 90, .02, .12), 0, .22)); at = int((i / 12 + rng.uniform(-.004, .004)) * len(x)); x[np.arange(at, at + len(q)) % len(x)] += q
    return x
def rustle(sec, n, f=4600, wrap=True):                          # fine silver links sliding over one another
    N = int(sec * SR); x = np.zeros(N)
    for i in range(n):
        q = ring(f * rng.uniform(.7, 1.5), STEEL[:3], (1, .5, .3), (.016, .011, .008), .07, 6) * rng.uniform(.15, 1) ** 2; at = int(((i + rng.uniform(-.8, .8)) / n if wrap else rng.uniform(0, .8) ** 1.6) * N); idx = np.arange(at, at + len(q))
        if wrap: x[idx % N] += q
        else: k = idx < N; x[idx[k]] += q[k]
    return x + (around(sec, 3000, 9000) if wrap else air(3000, 9000, sec, .1)[:N]) * .10
def harp(notes, gap, sec, wet=.4): return hall(add(*[(bell(f, sec, .7) + .35 * bell(f * 2, sec, .4), i * gap, 1 - .05 * i) for i, f in enumerate(notes)]), wet, .7, 7000, 1.4)
def shimmer(sec): return air(3000, 13000, sec, .25)
D4, FS4, A4, B4, CS5, D5, E5, FS5, A5, B5, CS6, D6, FS6, A6 = (293.7, 370, 440, 493.9, 554.4, 587.3, 659.3, 740, 880, 987.8, 1108.7, 1174.7, 1480, 1760)


def success(): return add((harp((D4, A4, D5, FS5, A5, D6), .065, 1.7), 0, .8), (shimmer(.9), .18, .16), (thump(147, 73, .25, .7, .05), 0, .45))
def record(): return add((harp((A4, D5, FS5, A5), .06, 1.2), 0, .7), (harp((D6, FS6, A6), .045, 1.6), .34, .75), (shimmer(1.2), .32, .25), (click(4000, 14000, .006), .34, .25))
def shortcut(): return add((harp((B4, D5, CS5, FS5), .075, 1.), 0, .7), (harp((B5, A5, CS6, FS6), .085, 1.4), .36, .65), (air(400, 6000, .5, .5), 0, .22))         # a wink: it goes where it should not
def start(): return add((harp((A4, E5), .09, .9, .45), 0, .8), (air(400, 5000, .45, .3), 0, .22))
def found(): return add((harp((FS5, B5, CS6, FS6), .10, 1.3, .55), 0, .6), (shimmer(1.1), .05, .22))
def got(): return add((click(2500, 9000, .003), 0, .4), (harp((D5, FS5, A5, D6, FS6), .045, 1.4), 0, .75), (shimmer(.8), .1, .22), (thump(294, 147, .1, .3), 0, .35))
def death():
    x = t(.9); f = np.interp(x, (0, .9), (620, 150)); sigh = (np.sin(2 * np.pi * np.cumsum(f) / SR) + .4 * np.sin(2 * np.pi * np.cumsum(f * 1.498) / SR)) * np.minimum(1, x / .02) * np.exp(-x / .3)
    return hall(add((sigh, 0, .5), (air(200, 4200, .8, .12), 0, .8), (thump(130, 45, .16, .6), 0, .8), (bell(FS4, 1.), .03, .3)), .5, .6, 4000)
def reform(): return hall(add((air(500, 9000, .5, .85), 0, .5), (chord((A4, D5, A5), .06, .7), .22, .45)), .4, .4, 6000)
def swing(k): return add((air(180 + 25 * k, 2600, .62, .45, .1), 0, 1), (cloth(.4, k), .12, .25))
def creak(k):
    x = t(.34); f = 210 + 40 * k + 60 * np.sin(x * 9); g = np.sin(2 * np.pi * np.cumsum(f) / SR); grit = (np.sin(2 * np.pi * np.cumsum(38 + 30 * x) / SR) > .55) * 1.
    return hall(add((band(np.tanh(4 * g) * grit, 250, 3800) * np.sin(np.pi * x / .34), 0, .8), (links(.25, 4, .4, 1700), .02, .35)), .15, .25)
def bounce(): x = t(.5); f = 150 + 330 * np.exp(-((x - .11) / .07) ** 2) + 60 * x; return add((np.sin(2 * np.pi * np.cumsum(f) / SR) * np.exp(-x / .12) * np.minimum(1, x / .002), 0, 1), (click(400, 2000, .02, .1), 0, .35), (bell(FS5, .5), .05, .18))
def crumble(): return hall(add((stone(0), 0, .8), *[(stone(int(k)), float(s), .5 * float(g)) for k, s, g in zip(rng.integers(0, 3, 9), np.sort(rng.uniform(.03, .6, 9)), np.linspace(1, .3, 9))], (band(noise(.8), 200, 2500) * env(.8, .22), 0, .5)), .2, .3, 3000)
def portal(): return hall(add((air(500, 11000, .5, .5), 0, .8), (chord((CS5, FS5, B5), .03, .7), .1, .4), (thump(90, 220, .12, .4, .09), 0, .5)), .45, .45, 7000)
def sine(f0, f1, sec, attack, decay):                            # one round, pure voice sliding from f0 to f1
    x = t(sec); u = np.minimum(1, x / (sec * .6)); f = f0 * (f1 / f0) ** (u * u * (3 - 2 * u)); return np.sin(2 * np.pi * np.cumsum(f) / SR) * (1 - np.exp(-x / attack)) * np.exp(-x / decay)
def portal_in(): return hall(add((sine(D5, D4, .5, .012, .16), 0, .55), (sine(A5, A4, .5, .02, .12), 0, .16), (low(air(300, 2600, .4, .3), 2600), 0, .30), (thump(130, 70, .10, .4, .06), .02, .40)), .35, .4, 3200)
def portal_out(): return hall(add((sine(D4, D5, .7, .02, .24), 0, .50), (chord((D5, A5, D6), .055, 1.), .07, .26), (low(air(400, 4200, .6, .3), 4000), 0, .26), (thump(75, 150, .10, .4, .08), 0, .38)), .42, .55, 4800)
def launcher():                                                  # the catch lets go, the rams slam open, the plate rattles, the air bleeds out
    return hall(add((click(2200, 11000, .003), 0, .8), (thump(210, 46, .10, .5, .025), .004, 1.1), (stone(1, 1.3), .006, .6), (air(700, 11000, .42, .10), 0, .85), (ring(208, STEEL[:5], (1, .7, .5, .3, .2), (.20, .14, .10, .07, .05), .6, 8, 6), .03, .38), (links(.16, 5, .5, 1900), .09, .35), (air(2600, 9000, .62, .16), .26, .20)), .2, .32, 5200)
def launcher_arm(): return hall(add((click(900, 5200, .003), 0, .55), (thump(120, 74, .05, .25), 0, .7), (air(1800, 7000, .22, .3), .01, .3), (ring(415, STEEL[:3], (1, .5, .3), (.07, .05, .03), .3, 5), .05, .3), (ring(622, STEEL[:3], (1, .4, .2), (.09, .05, .03), .3, 5), .13, .3)), .16, .25, 5000)
def lift_start(): return hall(add((stone(0), 0, .6), (links(.3, 9, .5, 1500), .02, .5), (thump(70, 105, .14, .5, .1), 0, .7)), .2, .3, 3500)
def lift_stop(): return hall(add((stone(1, 1.2), 0, .9), (ring(262, STEEL[:4], (1, .6, .4, .2), (.14, .1, .07, .04), .5, 3), 0, .35), (links(.16, 5, .4, 1500), .03, .35)), .22, .32, 3500)

def toll():                                                      # midnight: the great bell above the hall, struck three times
    bell_metal = (0.5, 1.0, 1.183, 1.506, 2.0, 2.514, 2.662, 3.011, 4.166)
    one = add((click(500, 3200, .008), 0, .5), (thump(110, 55, .16, .6), 0, .6), (ring(147, bell_metal, (.6, .8, .7, .4, 1, .3, .35, .3, .2), (3.2, 2.2, 1.7, 1.2, 1.5, .8, .6, .5, .25), 3.2, 1.3), 0, .5))
    return hall(add((one, 0, .8), (one, 1.15, .9), (one, 2.3, 1.)), .4, 1.1, 4200, 2.2)
def tock(k): return hall(add((stone(k, 1.3), 0, .8), (ring(233 + 8 * k, STEEL[:5], (1, .7, .5, .35, .2), (.20, .15, .1, .07, .05), .7, 3), 0, .5), (click(1500, 6000, .004), 0, .4), (links(.12, 4, .4, 1700), .03, .3)), .26, .4, 4200)


OUT = {
    'feedback_toll': (1, .9, lambda k: toll()), 'feedback_tock': (2, .9, tock),                                                          # name: (takes, peak, sound of take k)
    'hook_windup': (1, .7, lambda k: add((click(1800, 7000, .004), 0, .5), (cloth(.17), 0, .5), (links(.13, 5, .5), .01, .5))), 'hook_launch': (1, .85, lambda k: hall(add((click(1500, 7000, .003), 0, .5), (thump(260, 110, .035, .2), 0, .5), (air(900, 9000, .30, .14), 0, 1), (links(.26, 12, .5), .015, .45)), .15, .25)),
    'hook_latch': (3, .97, clang), 'hook_pull': (1, .9, lambda k: hall(add((wood(0), 0, 1), (click(2500, 9000, .003), 0, .5), (links(.22, 9, .6), .012, .5)), .18, .25)),
    'hook_release': (1, .8, lambda k: hall(add((ring(1500, STEEL[:5], (1, .7, .5, .3, .2), (.09, .07, .05, .03, .02), .4, 7), 0, .5), (cloth(.28), .01, .6), (links(.18, 7, .5), .02, .4)), .18, .25)), 'hook_tension': (1, .6, lambda k: add((links(.2, 6, .5, 1500), 0, .5), (air(200, 900, .3, .4, .5), 0, .5))),
    'feedback_step_a': (3, .8, step), 'feedback_step_b': (3, .8, lambda k: step(k + 1)), 'feedback_jump': (2, .8, lambda k: add((click(800, 3500, .005), 0, .35), (cloth(.24, k), 0, .8), (thump(150, 190, .03, .15), 0, .5))),
    'feedback_land': (3, .92, lambda k: hall(add((stone(k), 0, 1), (cloth(.2, k), .015, .28)), .14, .22, 3000)), 'feedback_throw': (3, .85, lambda k: add((air(350 + 60 * k, 5200, .30, .22), 0, 1), (thump(190, 95, .045, .2), .01, .5), (click(1200, 5000, .004), 0, .25))),
    'feedback_pickup': (2, .8, lambda k: add((click(900, 4500, .003), 0, .5), (ring(300 + 25 * k, (1, 1.7, 2.5), (1, .6, .3), (.045, .03, .02), .2, 6), 0, .7), (cloth(.2, k), .02, .35), (thump(120, 80, .04, .2), 0, .5))),
    'feedback_crate': (3, .95, lambda k: hall(add((wood(k), 0, 1), (stone(k), .001, .55), (click(400, 2500, .035, .25), .004, .22)), .18, .28, 3800)), 'feedback_plate': (1, .95, lambda k: plate()), 'feedback_plate_release': (1, .75, lambda k: plate_release()),
    'feedback_gate': (1, .95, lambda k: gate()), 'feedback_gate_ready': (1, .85, lambda k: gate_ready()), 'feedback_support': (1, .85, lambda k: hall(add((stone(1), 0, .8), (links(.2, 6, .4, 1700), .01, .35)), .22, .3, 3800)),
    'feedback_swing': (3, .7, swing), 'feedback_chain_loop': (1, .5, lambda k: rustle(2.4, 190)), 'feedback_chain': (3, .7, lambda k: hall(rustle(.42, 26, 3900, False), .15, .25)), 'feedback_creak': (2, .6, creak), 'feedback_lift_start': (1, .8, lambda k: lift_start()), 'feedback_lift_stop': (1, .85, lambda k: lift_stop()), 'feedback_lift_loop': (1, .5, lambda k: lift_loop()),
    'feedback_success': (1, .9, lambda k: success()), 'feedback_record': (1, .9, lambda k: record()), 'feedback_shortcut': (1, .88, lambda k: shortcut()), 'feedback_start': (1, .7, lambda k: start()), 'feedback_death': (1, .85, lambda k: death()), 'feedback_reform': (1, .7, lambda k: reform()),
    'feedback_secret': (1, .8, lambda k: found()), 'feedback_collect': (1, .88, lambda k: got()), 'feedback_bounce': (1, .85, lambda k: bounce()), 'feedback_crumble': (1, .9, lambda k: crumble()), 'feedback_portal': (1, .85, lambda k: portal()), 'feedback_portal_in': (1, .7, lambda k: portal_in()), 'feedback_portal_out': (1, .75, lambda k: portal_out()),
    'feedback_launcher': (1, .95, lambda k: launcher()), 'feedback_launcher_arm': (1, .7, lambda k: launcher_arm()),
    'feedback_spell_launch': (1, .85, lambda k: spell_launch()), 'feedback_spell_hit': (1, .95, lambda k: spell_hit()), 'feedback_spell_miss': (1, .7, lambda k: spell_miss()), 'feedback_spell_charge': (1, .7, lambda k: spell_charge()),
}
LENGTH = dict(feedback_launcher=1.2, feedback_launcher_arm=.5, feedback_toll=5.6, feedback_tock=.9, hook_latch=1.25, feedback_gate=1.5, feedback_gate_ready=1.4, feedback_spell_hit=1.3, feedback_spell_launch=.8, feedback_step_a=.14, feedback_step_b=.14, feedback_success=2.2, feedback_record=2.4, feedback_shortcut=2.2, feedback_start=1.3, feedback_secret=2., feedback_collect=1.7, feedback_death=1.4, feedback_reform=1.2, feedback_portal=1.1, feedback_portal_in=.9, feedback_portal_out=1.5, feedback_crumble=1.1, feedback_lift_loop=2., feedback_chain_loop=2.4, feedback_lift_stop=.8, feedback_lift_start=.8, feedback_swing=.65)

if __name__ == '__main__':
    for name in sys.argv[1:] or OUT:
        takes, peak, make = OUT[name]
        for k in range(takes):
            rng = np.random.default_rng(sum(map(ord, name)) * 31 + k); x = finish(make(k), peak, 1.6 if name == 'hook_latch' else 1.3, LENGTH.get(name, .55), name.endswith('_loop'))
            with wave.open(DIR + name + (f'_{k + 1}' if k else '') + '.wav', 'wb') as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(SR); f.writeframes((x * 32767).astype('<i2').tobytes())
