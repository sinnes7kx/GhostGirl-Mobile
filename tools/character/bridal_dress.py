"""The lace gown from the mannequin in Lantern Bride: python3 tools/character/bridal_dress.py
Cut from the finished sheets of the black gown, whose tiers already move with her in every frame: all of its cloth turns
to ivory lace, and the painting's own rose is pinned to her waist, where the gown's front panel begins. Body, hair and
hand mask are the black gown's, because the outline is the same. `bloody/` is the same gown
after something terrible: splashes, drips and a hem that has soaked it up, painted once and laid along the skirt. (A floor-length gown needs the 3D model, see full_model/.)"""
import os, re, glob, shutil, sys
from multiprocessing import Pool
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, map_coordinates, median_filter
HERE = os.path.dirname(os.path.abspath(__file__)) + '/../../'; ROOT = HERE + 'art/player/girl/'; CW, CH = 200, 256
sm = lambda t: (lambda t: t * t * (3 - 2 * t))(np.clip(t, 0, 1))
SHADE, IVORY, LIGHT, BLUSH = np.array([.56, .49, .62]), np.array([.88, .83, .85]), np.array([1., .975, .955]), np.array([.93, .74, .78])


def rose():
    """The bloom on the mannequin's belt, cut out by its colour."""
    c = np.asarray(Image.open(HERE + 'art/lantern_bride/hall.jpg').convert('RGB').crop(BLOOM)).astype(np.float32) / 255
    h, w = c.shape[:2]; y, x = np.mgrid[:h, :w]; r = np.hypot((x - w / 2) / (w / 2), (y - h / 2) / (h / 2))
    return np.dstack([np.clip(c * 1.25 + .02, 0, 1), sm((1 - r) / .16)])


BLOOM = (625, 537, 663, 575)


def waist(red, al):
    """Where the front panel begins, cell by cell; hidden or uncertain cells follow their neighbours."""
    at = np.full((64, 2), np.nan)
    for i in range(64):
        y0, x0 = i // 8 * CH, i % 8 * CW; m = (gaussian_filter(red[y0:y0 + CH, x0:x0 + CW], 3) > .45) & (al[y0:y0 + CH, x0:x0 + CW] > .5)
        rows = np.flatnonzero(m.sum(1) >= 6)
        if len(rows) < 12: continue
        top = np.quantile(np.nonzero(m)[0], .10); xs = np.nonzero(m[int(top):int(top) + 7])[1]; at[i] = np.median(xs), top + 2
    return at


def spill():
    """The stains, once, as amounts of blood: the skirt (across, waist to hem) and the bodice (pixels around the waist)."""
    rng = np.random.default_rng(11); n = 320; v, u = np.mgrid[:n, :n] / n
    ripple = lambda s, k: (lambda g: g / g.std())(gaussian_filter(rng.normal(size=(n, n)), s, mode='wrap')) * k
    rough = ripple(9, .012) + ripple(3.5, .006)
    def drop(cu, cv, ru, rv, soft=.012): return sm((1 - np.hypot((u - cu) / ru, (v - cv) / rv) + rough / min(ru, rv) * .55) * min(ru, rv) / soft)
    a = np.zeros((n, n)); add = lambda x: np.maximum(a, x, out=a)
    for cu, cv, size, spray in ((.21, .34, .095, 15), (.83, .24, .075, 12), (.64, .66, .060, 9), (.38, .74, .045, 6)):
        add(drop(cu, cv, size, size * 1.05))
        for k in range(spray):                                                                  # drops thrown outward, longer the farther they flew
            way = rng.uniform(0, 2 * np.pi); far = size * rng.uniform(1.25, 2.9); small = size * rng.uniform(.10, .26); add(drop(cu + np.cos(way) * far, cv + np.sin(way) * far, small, small * rng.uniform(1, 1.7)))
        for k in range(3):                                                                      # and it runs down
            x = cu + size * rng.uniform(-.7, .7); end = cv + size * rng.uniform(1.7, 4.2); wide = rng.uniform(.009, .016)
            run = sm((wide * (1.15 - .45 * np.clip((v - cv) / (end - cv), 0, 1)) - np.abs(u - x - .008 * np.sin(v * 21 + k))) / .009 + .5) * (v > cv) * sm((end - v) / .02); add(run); add(drop(x + .008 * np.sin(end * 21 + k), end, wide * 1.35, wide * 1.9))
    climb = .87 - .055 * np.sin(u * 17 + 1) - .035 * np.sin(u * 41) + 1.6 * gaussian_filter(rough, (12, 2)); hem = sm((v - climb) / .10); add(hem * .93)
    y, x = np.mgrid[-90:10, -50:50]; b = np.zeros((100, 100)); dot = lambda cx, cy, q, t=1.: np.maximum(b, sm((1 - np.hypot((x - cx) / q, (y - cy) / (q * t))) * q / 1.3), out=b)
    for cx, cy, q, t in ((-15, -24, 2.5, 1.5), (-12, -29, 1.7, 1.2), (-11, -20, 1.5, 2.4), (-17, -16, 1.6, 2.8), (-7, -33, 1.4, 1.), (-6, -25, 1.2, 1.6), (-1, -37, 1.3, 1.1), (3, -30, 1.1, 1.), (-13, -37, 1.2, 1.), (8, -21, 1.3, 1.5), (5, -42, 1.1, 1.), (-3, -14, 1.2, 1.8)): dot(cx, cy, q, t)
    return a, b


SKIRT, TOP = spill()


def around(al, p):
    """How the skirt opens below the waist: its two edges as angles, and how far the cloth reaches between them."""
    y, x = np.mgrid[:CH, :CW]; dx, dy = x - p[0], y - p[1]; low = (al > .5) & (dy > 8); mid = np.array([(dx * low).sum(), (dy * low).sum()]); lean = np.arctan2(mid[0], mid[1])
    turn = (np.arctan2(dx, dy) - lean + np.pi) % (2 * np.pi) - np.pi; far = np.hypot(dx, dy); bins = np.linspace(-1.7, 1.7, 69); reach = np.zeros(69); k = np.clip(np.round((turn + 1.7) / .05).astype(int), 0, 68)
    use = (al > .5) & (np.abs(turn) < 1.7); np.maximum.at(reach, k[use], far[use]); wide = np.flatnonzero(reach > .62 * reach[24:45].max()); return np.r_[lean, bins[wide[0]], bins[wide[-1]], reach]


def stain(al, p, g):
    y, x = np.mgrid[:CH, :CW]; dx, dy = x - p[0], y - p[1]; lean, lo, hi, reach = g[0], g[1], g[2], g[3:]; turn = (np.arctan2(dx, dy) - lean + np.pi) % (2 * np.pi) - np.pi
    u = (turn - lo) / (hi - lo); v = np.hypot(dx, dy) / np.maximum(np.interp(turn, np.linspace(-1.7, 1.7, 69), reach), 20); n = len(SKIRT)
    down = map_coordinates(SKIRT, [np.clip(v, 0, .999) * n, np.clip(u, 0, .999) * n], order=1, mode='nearest') * (np.abs(turn) < 1.7) * sm((v - .10) / .06) * (1 - sm((v - .70) / .12) * sm((np.abs(turn) - .85) / .22))
    c, s = np.cos(lean * .6), np.sin(lean * .6); bx, by = dx * c - dy * s, dx * s + dy * c
    return np.maximum(down, map_coordinates(TOP, [by + 90, bx + 50], order=1, cval=0) * (by < 4)) * (al > 0)


def gown(job):
    path, out, clips, stained = job
    a = np.asarray(Image.open(path).convert('RGBA')).astype(np.float32) / 255; c, al = a[..., :3], a[..., 3]
    near = lambda x, s: gaussian_filter(x * al, s) / (gaussian_filter(al, s) + 1e-3)
    red = sm((c[..., 0] - c[..., 1:].max(-1) - .05) / .16); l = c.max(-1) * red * .42 + (c @ np.array([.30, .59, .11])) * (1 - red)
    broad = near(l, 8.0); tone = np.clip(.62 + (broad - .20) * .8 + (l - broad) * 2.6, .08, 1)[..., None]
    cloth = np.where(tone < .6, SHADE + (IVORY - SHADE) * sm(tone / .6), IVORY + (LIGHT - IVORY) * (tone - .6) / .4)
    cloth = cloth * (1 - .30 * red[..., None]) + BLUSH * cloth.mean(-1, keepdims=True) * 1.12 * .30 * red[..., None]
    at = waist(red * al, al); bloom = Image.fromarray((rose() * 255).astype('uint8')).resize((19, 19), Image.LANCZOS)
    b = np.asarray(bloom).astype(np.float32) / 255
    for start, count, loop in clips:
        p = at[start:start + count].copy(); ok = ~np.isnan(p[:, 0]); n = np.arange(count)
        if not ok.any(): print('no waist', path, start); continue
        for k in (0, 1): p[:, k] = gaussian_filter(median_filter(np.interp(n, n[ok], p[ok, k]), 7, mode='wrap' if loop else 'nearest'), 1.2, mode='wrap' if loop else 'nearest')
        if stained:
            cut = lambda i: np.s_[(start + i) // 8 * CH:(start + i) // 8 * CH + CH, (start + i) % 8 * CW:(start + i) % 8 * CW + CW]
            shape = gaussian_filter(np.array([around(al[cut(i)], p[i]) for i in range(count)]), (1.2, 0), mode='wrap' if loop else 'nearest'); shape[:, 3:] = gaussian_filter(shape[:, 3:], (0, 1.5))
            for i in range(count):
                q = cut(i); a_ = al[q]; w = stain(a_, p[i], shape[i]); t = tone[q]; halo = np.clip(gaussian_filter(w, 3.2) * 1.15 - w * .4, 0, .5)[..., None]
                rim = np.clip((w - gaussian_filter(w, 1.8)) * 1.6, 0, .35)[..., None]                       # it dries darkest at its edge
                blood = (np.array([.23, .012, .035]) + np.array([.47, .035, .055]) * np.clip(t * 1.25 - .28, 0, 1)) * (1 - rim)
                k = cloth[q] * (1 - halo) + cloth[q] * np.array([.86, .47, .46]) * halo; m = (w * (.90 + .08 * t[..., 0]))[..., None]; cloth[q] = k * (1 - m) + blood * m
        for i in range(count):
            y0, x0 = (start + i) // 8 * CH, (start + i) % 8 * CW; x, y = int(round(p[i, 0])) - 9 + x0, int(round(p[i, 1])) - 9 + y0
            s = np.s_[y:y + 19, x:x + 19]; cloth[s] = cloth[s] * (1 - b[..., 3:]) + b[..., :3] * b[..., 3:]
    Image.fromarray((np.dstack([np.clip(cloth, 0, 1), al]) * 255 + .5).astype('uint8')).save(out)


if __name__ == '__main__':
    t = open(HERE + 'player/ghost_girl_sheets.gd').read(); clips = {}
    for m in re.finditer(r'"(\w+)": \{[^{}]*?"sheet": "(\w+)"[^{}]*?\}', t):
        g = lambda k: re.search(r'"%s": ?(\w+)' % k, m[0])[1]; clips.setdefault(m[2], []).append((int(g('start')), int(g('count')), g('loop') == 'true'))
    jobs = []
    for name in ('bridal', 'bloody'):
        os.makedirs(ROOT + name, exist_ok=True)
        for p in sorted(glob.glob(ROOT + 'gothic/*.png')):
            n = os.path.basename(p); q = ROOT + name + '/' + n
            if n.endswith('_dress.png'): jobs.append((p, q, clips[n[:-10]], name == 'bloody'))
            else: shutil.copyfile(p, q)
    with Pool(3) as pool: pool.map(gown, jobs)
