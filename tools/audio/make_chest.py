"""The Memory Chest's sounds: py -3.14 tools/audio/make_chest.py

One chest, one voice. The opening is the same sound for all five rarities: the lid giving way, then the same
little rising harp figure. A rarer piece only makes it higher, longer, deeper underneath and more sparkling.
Around it: the latch, the lid's hinge, and a hum that gathers for as long as the chest holds its breath.
The building blocks come from make_sfx.py. Loudness in the game is set in effects/chest_audio.gd."""
import wave
import numpy as np
import make_sfx as s
from make_sfx import add, air, bell, click, hall, ring, shimmer, stone, t, thump, wood, D5, FS5, A5, D6, FS6, A6

HOLD = (.34, .44, .62, .84, 1.10)                                # the same seconds as HOLD in props/memory_chest.gd
LENGTH = (1.1, 1.5, 2.0, 2.7, 3.6)
PITCH = tuple(2 ** (n / 12) for n in (-3, 0, 2, 4, 7))           # the same figure, a little higher each time
PEAK = (.50, .60, .72, .84, .95)


def latch(): return hall(add((click(2200, 8500, .003), 0, .7), (ring(1250, s.STEEL[:4], (1, .6, .4, .2), (.05, .04, .03, .02), .3, 6), 0, .5), (wood(0), .004, .7), (click(1500, 6000, .003), .07, .45), (wood(1), .075, .45)), .16, .22, 4200)


def hinge():                                                     # old iron turning, slower and slower
    x = t(.55); f = 150 + 130 * x + 26 * np.sin(x * 17)
    grit = np.sin(2 * np.pi * np.cumsum(46 - 36 * x) / s.SR) > .45
    voice = s.band(np.tanh(4 * np.sin(2 * np.pi * np.cumsum(f) / s.SR)) * grit, 260, 3000) * np.sin(np.pi * np.minimum(1, x / .55)) ** .7
    return hall(add((voice, 0, .6), (air(200, 1400, .55, .3), 0, .5), (wood(2), .46, .35)), .2, .3, 3400)


def sigh(f, sec, rise, soft):                                     # a breathy choir far away: voices a hair apart, on an open "ah"
    x = t(sec); out = np.zeros(len(x))
    for cents, drift in ((-9, 4.3), (-3, 5.1), (4, 4.7), (10, 5.6)):
        g = f * 2 ** (cents / 1200); ph = 2 * np.pi * g * x + .18 * np.sin(2 * np.pi * drift * x + cents)
        out += sum(np.sin(ph * n + n * cents) * a for n, a in ((1, 1), (2, .55), (3, .28), (4, .10), (5, .05)))
    out = .25 * out + .5 * s.band(s.noise(sec), f * 1.9, f * 4.2) * .5
    return out * np.minimum(1, x / rise) ** 1.5 * np.exp(-np.maximum(0, x - rise) / soft)


def blow(k):                                                     # the weight: oak, stone and a deep skin that sags as it rings
    return add((stone(0, 1.2 + .25 * k), 0, .6), (wood(2), .003, .5), (thump(128 - 7 * k, 50 - 3 * k, .12 + .07 * k, 1.4, .045), 0, 1.), (np.tanh(2.2 * thump(190, 74 - 3 * k, .06 + .02 * k, .5, .03)), 0, .42))


def gather(k):                                                   # the hum climbs to the very moment it opens
    sec = HOLD[k]; x = t(sec); u = x / sec
    f = 147 * PITCH[k] * 2 ** (u * u * (.5 + .125 * k))
    hum = sum(np.sin(2 * np.pi * np.cumsum(f * r) / s.SR) * g for r, g in ((1, .6), (2, .35), (3, .15)))
    rattle = [(wood(i % 3), float(at), .16 + .07 * i / (k + 2)) for i, at in enumerate(np.linspace(.04, max(.1, sec - .12), k + 2))]
    return add((hum * u ** 1.6, 0, .55), (air(500, 9000, sec, .93), 0, .30 + .06 * k), *rattle)


def release(k):
    p = PITCH[k]; rest = LENGTH[k]
    figure = [(f * p, i * .062) for i, f in enumerate((D5, FS5, A5, D6))]
    parts = [(bell(f, 1.2), at, .5) for f, at in figure]
    parts += [(click(1800, 9000, .004), 0, .45), (blow(k), 0, .62 + .17 * k), (air(400, 8000, .35 + .1 * k, .12), 0, .25 + .05 * k)]
    parts += [(sigh(f * p / 2, rest - .1, .22 + .10 * k, .22 + .24 * k), .05, .05 + .028 * k) for f in (D5, A5, FS5)[:2 + (k > 1)]]
    if k >= 1: parts.append((shimmer(.5 + .3 * k), .10, .07 + .035 * k))
    for turn in range(1, k):                                     # the figure answers itself, higher and softer
        parts += [(bell(f * p * 2, 1.3, .6), .30 * turn + i * .058, .30 / turn ** .5) for i, f in enumerate((D5, A5, D6))]
    if k >= 3: parts += [(ring(147 * p, (1, 1.5, 2, 3), (1, .6, .5, .2), (1.1, .9, .7, .4), 2.4, .8), .02, .16 + .06 * (k - 3))]
    if k == 4: parts += [(bell(f * p, 2., .7), .95 + i * .05, .26) for i, f in enumerate((D5, FS5, A5, D6, FS6))] + [(shimmer(1.8), .9, .2)]
    rng = np.random.default_rng(40 + k)                          # sparkle tail: single bright grains, further and further apart
    grains = (0, 3, 7, 13, 22)[k]
    for at in .35 + (rest - .9) * np.sort(rng.random(grains)) ** 1.3:
        parts.append((bell(float(rng.choice((D6, FS6, A6))) * p * float(rng.choice((1, 2))), .5, .4), float(at), float(.14 * (1 - .6 * at / rest))))
    return hall(add(*parts), .20 + .05 * k, .30 + .16 * k, 6000 + 500 * k, .8 + .35 * k)


def reveal(k):                                                   # the find appears: a soft boom, everything flies up, paper and gold flutter down
    p = PITCH[k]; rest = .9 + .55 * k; r = np.random.default_rng(70 + k)
    flutter = [(click(2600, 9000, .010, .05), float(at), float(.16 * (1 - .8 * at / rest))) for at in .12 + (rest - .4) * np.sort(r.random(6 + 12 * k)) ** 1.4]
    climb = [(bell(f * p, 1.4, .6), .05 + i * .042, .22 + .03 * k) for i, f in enumerate((A5, D6, FS6, A6)[:2 + min(k, 2)])]
    return hall(add((blow(k), 0, .30 + .14 * k), (air(300, 9000, .5 + .18 * k, .10), 0, .40 + .09 * k), (shimmer(.6 + .4 * k), .06, .08 + .05 * k), (sigh(D5 * p / 2, rest, .30, .3 + .2 * k), .04, .04 + .03 * k), *climb, *flutter), .22 + .05 * k, .35 + .15 * k, 6500, .9 + .3 * k)


OUT = {'latch': (latch, .7, .5), 'hinge': (hinge, .55, .75)}
for tier in range(5):
    OUT[f'gather_{tier}'] = (lambda k=tier: gather(k), PEAK[tier] * .8, HOLD[tier])
    OUT[f'reveal_{tier}'] = (lambda k=tier: reveal(k), PEAK[tier] * .92, .9 + .55 * tier)
    OUT[f'open_{tier}'] = (lambda k=tier: release(k), PEAK[tier], LENGTH[tier])

if __name__ == '__main__':
    for name, (make, peak, sec) in OUT.items():
        s.rng = np.random.default_rng(sum(map(ord, name.rstrip('_01234'))) * 31)      # the same noise for every rarity
        x = make()[:int(sec * s.SR)]
        if name.startswith(('open', 'reveal')):                              # let it die away instead of being cut
            x = x * np.minimum(1, (sec - t(sec)[:len(x)]) / (sec * .35)) ** 1.5
        x = s.finish(x, peak, 1.25)
        with wave.open(s.DIR + 'chest_' + name + '.wav', 'wb') as f: f.setnchannels(1); f.setsampwidth(2); f.setframerate(s.SR); f.writeframes((x * 32767).astype('<i2').tobytes())
        heard = x[np.abs(x) > .003]
        print(f'chest_{name:9s} {len(x) / s.SR:5.2f} s   peak {20 * np.log10(np.abs(x).max()):6.1f} dB   rms {20 * np.log10(np.sqrt((x ** 2).mean())):6.1f} dB   energy {10 * np.log10((x ** 2).sum() / s.SR):6.1f} dB')
