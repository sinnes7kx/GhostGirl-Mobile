"""Paints over the renders of launcher.py and lays them out for the game: py tools/level_art/launcher_paint.py WORK_DIR [OUT_DIR]
The shades are pulled onto the violet stone, bone and tarnished brass of the painted props, broken into brush strokes that
follow the form, and given an ink line. Lamps become a white picture of their own; the game gives them colour."""
import sys, os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates, sobel, shift, distance_transform_edt
WORK = sys.argv[1]; OUT = sys.argv[2] if len(sys.argv) > 2 else os.path.dirname(os.path.abspath(__file__)) + '/../../art/launcher'
COLS = 4


def strokes(rgb, alpha, length, seed):                               # drag the colour along the form, as a flat brush would
    grey = gaussian_filter(rgb.mean(-1), 1.6); gx, gy = sobel(grey, 1), sobel(grey, 0); xx, yy, xy = (gaussian_filter(q, 3.) for q in (gx * gx, gy * gy, gx * gy))
    th = .5 * np.arctan2(2 * xy, xx - yy) + np.pi / 2; h, w = grey.shape; Y, X = np.mgrid[0:h, 0:w].astype(float)
    grain = gaussian_filter(np.random.default_rng(seed).standard_normal((h, w)), .9); grain /= grain.std(); out, tot, n = np.zeros_like(rgb), np.zeros((h, w)), np.zeros((h, w))
    for d in range(-length, length + 1):
        at = [Y + d * np.sin(th), X + d * np.cos(th)]; c = map_coordinates(alpha, at, order=1) + 1e-4; tot += c; n += map_coordinates(grain, at, order=1)
        for i in range(3): out[..., i] += map_coordinates(rgb[..., i], at, order=1) * c
    return out / tot[..., None], n / n.std()


def paint(path, seed):
    raw = np.asarray(Image.open(path).convert('RGBA')).astype(float) / 255; a = raw[..., 3]; rgb = raw[..., :3]
    keep = distance_transform_edt(a < .5, return_indices=True)[1]; rgb = rgb[keep[0], keep[1]]                       # colour runs on under the soft edge
    soft, grain = strokes(rgb, a, 3, seed); rgb = .45 * rgb + .55 * soft
    blot = gaussian_filter(np.random.default_rng(seed + 1).standard_normal(a.shape), 6); blot /= blot.std()
    v = rgb.max(-1, keepdims=True); rgb = rgb * (1 + (.055 * grain + .05 * blot)[..., None] * (1 - .5 * v))
    lum = rgb.mean(-1, keepdims=True); brass = np.clip((rgb[..., :1] - rgb[..., 2:]) * 6, 0, 1); rgb = lum + (rgb - lum) * (.42 + .5 * brass)      # bone and slate stay quiet, only brass keeps its colour
    cool, warm = np.array((.90, .85, 1.08)), np.array((1.0, .955, .97)); rgb = rgb * (cool * (1 - lum) + warm * lum) * .93      # violet in the dark, rose-bone in the light
    detail = lum[..., 0] - gaussian_filter(lum[..., 0], 2.2); ink = np.clip(-detail * 5.5 - .06, 0, .75)                                              # line work gathers in the seams
    rim = np.clip(a - shift(a, (3, 2), order=1), 0, 1); inner = np.clip(1 - gaussian_filter(a, 1.4), 0, 1) * (a > .3)
    rgb = rgb * (1 - ink[..., None]) + np.array((.07, .045, .11)) * ink[..., None]
    rgb = rgb * (1 - .75 * np.clip(inner * 1.6, 0, 1)[..., None]) + np.array((.07, .045, .11)) * .75 * np.clip(inner * 1.6, 0, 1)[..., None]
    rgb = rgb + (np.array((.72, .66, .92)) * (rim * np.clip(.30 + .12 * grain, 0, 1))[..., None])
    rgb = rgb * (gaussian_filter(a, 3) > .002)[..., None]                                 # nothing hidden far outside the picture
    return np.dstack([np.clip(rgb, 0, 1), a])


def lamps(path):
    raw = np.asarray(Image.open(path).convert('RGBA')).astype(float) / 255; v = raw[..., :3].max(-1) * raw[..., 3]; a = np.clip((v - .02) / .85, 0, 1)
    return np.dstack([np.ones(a.shape + (3,)), a])


def save(x, name): Image.fromarray((np.clip(x, 0, 1) * 255 + .5).astype(np.uint8)).save(f'{OUT}/{name}.png', optimize=True)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    for sheet, count, cols in (('plate', 14, COLS), ('pad', 2, 2)):
        for pas, f in (('base', lambda p: paint(p, 5)), ('glow', lamps)):
            cells = [f(f'{WORK}/{sheet}_{i:02d}_{pas}.png' if sheet == 'plate' else f'{WORK}/{sheet}_{i}_{pas}.png') for i in range(count)]
            h, w = cells[0].shape[:2]; rows = -(-count // cols); big = np.zeros((rows * h, cols * w, 4))
            for i, c in enumerate(cells): big[i // cols * h:(i // cols + 1) * h, i % cols * w:(i % cols + 1) * w] = c
            save(big, sheet if pas == 'base' else sheet + '_glow')
    for i, name in enumerate(('eye', 'seal', 'tracery', 'hoop', 'moon', 'candle')):
        save(paint(f'{WORK}/{name}_base.png', 9 + i), name)
        if name in ('eye', 'seal'): save(lamps(f'{WORK}/{name}_glow.png'), name + '_glow')
