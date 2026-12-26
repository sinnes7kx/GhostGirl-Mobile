"""Give a squeezed hall painting its breadth back: python3 tools/level_art/unsqueeze.py lantern_bride
The painting's roses, lamps and gown were pressed narrow, its moon was not. Each stretch of the wall is widened
only as much as the things painted there need, changing smoothly in between. Prints where the old world x went."""
import os, sys
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter1d
ROOT = os.path.dirname(os.path.abspath(__file__)) + '/../../art/'
# source, result, [(source pixel, widening)], world x of the old layout worth knowing
ROOMS = {'lantern_bride': ('clockwork_nave/lantern_bride.jpg', 'lantern_bride/hall.jpg',
                           [(0, 1.46), (880, 1.46), (1000, 1.30), (1180, 1.30), (1270, 1.02), (1430, 1.02), (1520, 1.16), (1640, 1.16), (1760, 1.46), (2400, 1.46)], [0, 85, 760, 1060, 1397, 1510, 1540, 1600]),
         'checkerboard_sacristy': ('clockwork_nave/checkerboard_sacristy.jpg', 'clockwork_nave/sacristy_hall.jpg',
                                   [(0, 1.45), (2400, 1.45)], [760, 1060, 1510, 1540, 1600])}


def banks(r, left, right, back):
    """The pit was a bare rectangle. A worn stone rim and the banks' own shade in the mist make it a break in the floor."""
    h = r.shape[0]; rng = np.random.default_rng(3); y = np.arange(h)
    d = np.arange(130)[None, :]; ease = np.clip((y - back) / 70, 0, 1)[:, None]
    for x0, way in ((left, 1), (right - 1, -1)):
        worn = 6 + 3 * gaussian_filter1d(rng.normal(size=h), 9) * 5 + 2 * gaussian_filter1d(rng.normal(size=h), 2)
        worn = np.clip(worn, 1.5, 16)[:, None] * ease
        cols = x0 + way * d[0]; stone = r[:, x0 - way * (1 + d[0] % 18)]
        shade = 1 - .55 * ease * np.exp(-(d / 42.) ** 1.3)
        inside = r[:, cols] * shade[..., None]; rim = stone * np.clip(.62 - .30 * d / np.maximum(worn, 1), .3, 1)[..., None]
        a = np.clip(worn - d, 0, 1)[..., None]; r[:, cols] = np.where(y[:, None, None] < back, r[:, cols], inside * (1 - a) + rim * a)


def main(name):
    src, out, knots, marks = ROOMS[name]
    a = np.asarray(Image.open(ROOT + src).convert('RGB')).astype(np.float32); h, w = a.shape[:2]
    k = np.array(knots, float); wide = gaussian_filter1d(np.interp(np.arange(w), k[:, 0], k[:, 1]), 30, mode='nearest')
    edge = np.concatenate([[0], np.cumsum(wide)]); W = int(round(edge[-1] / 30) * 30); edge *= W / edge[-1]
    at = np.interp(np.arange(W) + .5, edge, np.arange(w + 1)) - .5                 # source column of every new column
    i = np.floor(at).astype(int); f = (at - i)[None, :, None]; P = lambda d: a[:, np.clip(i + d, 0, w - 1)]
    p0, p1, p2, p3 = P(-1), P(0), P(1), P(2)                                         # Catmull-Rom keeps the brushwork crisp
    r = p1 + .5 * f * (p2 - p0 + f * (2 * p0 - 5 * p1 + 4 * p2 - p3 + f * (3 * (p1 - p2) + p3 - p0)))
    if name == 'checkerboard_sacristy': banks(r, 1653, 2306, 806)
    os.makedirs(os.path.dirname(ROOT + out), exist_ok=True)
    Image.fromarray(np.clip(r + .5, 0, 255).astype('uint8')).save(ROOT + out, quality=92, subsampling=0)
    print(out, W, 'x', h, '= world', W / 1.5, 'x', h / 1.5); print({m: round(float(edge[min(w, int(m * 1.5))]) / 1.5, 1) for m in marks})


main(sys.argv[1])
