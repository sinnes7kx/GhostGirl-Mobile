"""The sound of a moon crystal breaking, built from the parts in make_sfx.py: python3 tools/audio/make_crystal.py
A dry crack, the low knock of its root, then splinters that ring higher and thinner as they scatter."""
import os, sys, wave
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import numpy as np
import make_sfx as s

GLASS = (1, 2.32, 4.25, 6.63)


def splinters(n, sec):
    at = np.sort(sec * s.rng.uniform(0, 1, n) ** 1.7)
    return s.add(*[(s.ring(s.rng.uniform(1500, 4200) * (1 + .4 * a / sec), GLASS, (1, .6, .35, .15), (.10, .06, .035, .02), .35, 13), float(a), float(s.rng.uniform(.3, 1) * (1 - .75 * a / sec))) for a in at])


def shatter():
    crack = s.add((s.click(2200, 13000, .005), 0, 1.), (s.click(700, 4000, .012), .002, .7), (s.click(3000, 12000, .02, .12), .018, .5))
    return s.hall(s.add((crack, 0, .9), (s.thump(210, 62, .09, .45), 0, .85), (splinters(34, .75), .012, .42), (s.chord((s.CS5, s.FS5, s.B5), .02, .8), .004, .20), (s.air(3000, 13000, .6, .08), .004, .28)), .30, .45, 8000)


if __name__ == '__main__':
    s.rng = np.random.default_rng(1931)
    x = s.finish(shatter(), .9, 1.4, 1.5)
    with wave.open(s.DIR + 'crystal_shatter.wav', 'wb') as f:
        f.setnchannels(1); f.setsampwidth(2); f.setframerate(s.SR); f.writeframes((x * 32767).astype('<i2').tobytes())
    print('peak %.2f, %.2f s' % (abs(x).max(), len(x) / s.SR))
