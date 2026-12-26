"""Lantern Bride's lace and candles, lifted from the room's own painting:
    python3 tools/level_art/lantern_bride_props.py
Writes art/lantern_bride/*.png. The bridal veil's hem is straightened into a hanging valance, the altar candles
stand on a column capital as a wall sconce, and the flame is kept apart so the game can light it."""
import os
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import gaussian_filter, map_coordinates
ROOT = os.path.dirname(os.path.abspath(__file__)) + '/../../'
OUT = ROOT + 'art/lantern_bride/'
PAINT = Image.open(ROOT + 'art/clockwork_nave/lantern_bride.jpg').convert('RGB')
UP = 3
os.makedirs(OUT, exist_ok=True)


def crop(box):
    return PAINT.crop(box).resize(((box[2] - box[0]) * UP, (box[3] - box[1]) * UP), Image.LANCZOS)


def save(rgb, alpha, name):
    Image.fromarray((np.clip(np.dstack([rgb, alpha]), 0, 1) * 255 + .5).astype('uint8')).save(OUT + name, optimize=True)
    print(name, alpha.shape[::-1])


def lace():
    """Slide every column so the veil's rolled hem lies level, then mirror it: one seamless valance."""
    a = np.asarray(PAINT).astype(float) / 255
    hem = np.array([(498, 250), (504, 257), (512, 265), (520, 273), (530, 282), (540, 287), (548, 284), (558, 279), (568, 272), (578, 262), (588, 249), (594, 239)], float)
    x = np.arange(500, 592, 1 / UP); top = gaussian_filter(np.interp(x, hem[:, 0], hem[:, 1]), 5) - 4; deep = np.arange(0, 150, 1 / UP)
    Y, X = top[None, :] + deep[:, None], np.broadcast_to(x, (len(deep), len(x)))
    rgb = np.dstack([map_coordinates(a[..., i], [Y, X], order=3, mode='nearest') for i in range(3)])
    v = np.clip(rgb, 0, 1) @ [.45, .35, .20]; ground = gaussian_filter(v, 60) * .25 + .115
    alpha = np.clip((v - ground - .015) / .17, 0, 1); alpha = alpha * alpha * (3 - 2 * alpha)
    # The column painted behind the veil is not lace.
    spread = np.interp(x, [500, 506, 538, 540, 546, 551, 554, 580, 586, 592], [62, 78, 78, 106, 126, 106, 74, 82, 66, 54])
    alpha *= np.clip((spread[None, :] - deep[:, None]) / 5, 0, 1)
    alpha *= np.clip((deep[:, None] - .5) / 1.5, 0, 1)
    warm = np.clip(rgb * 1.42 + np.array([.05, .03, .04]), 0, 1)
    rgb, alpha = np.concatenate([warm, warm[:, ::-1]], 1), np.concatenate([alpha, alpha[:, ::-1]], 1)
    save(rgb, alpha, 'lace.png')


def cut(box, shapes, soft=1.2):
    im = crop(box); m = Image.new('L', im.size, 0); d = ImageDraw.Draw(m)
    for s in shapes: d.polygon([((x - box[0]) * UP, (y - box[1]) * UP) for x, y in s], fill=255)
    return im, m.filter(ImageFilter.GaussianBlur(soft))


def candle(cx, top, pan, foot, half, base):
    """Outline of one candlestick: wax, drip pan, turned stem, foot."""
    right = [(half * .55, top - 1), (half, top + 2.5), (half, pan), (half + 2.8, pan + 1), (half + 2.4, pan + 6), (half * .8, pan + 10), (half * .75, foot - 11), (base, foot - 5), (base, foot)]
    return [(cx + a, b) for a, b in right] + [(cx - a, b) for a, b in right[::-1]]


def sconce():
    """Three altar candles on a column capital."""
    stone, sm = cut((864, 176, 964, 322), [[(869, 196), (894, 183), (927, 180.5), (958, 195), (958.5, 209), (956, 233), (949, 239), (948.5, 256), (941, 272), (938.5, 298), (941.5, 303), (940, 312), (934, 319), (892, 319), (889, 312), (888.5, 303), (892, 296), (890, 276), (881, 254), (879, 241), (872, 232), (870, 210)]])
    big, bm = cut((740, 575, 788, 702), [candle(763.6, 583, 645, 698, 3.5, 11)])
    small, lm = cut((790, 626, 824, 702), [candle(806.7, 633.5, 671, 698.5, 3.2, 6.5)])
    W, H = 118 * UP, 262 * UP; out = Image.new('RGBA', (W, H))
    out.paste(stone, (9 * UP, 112 * UP), sm)
    seat = 124
    for im, m, dx, flip in ((small, lm, -27, True), (small, lm, 27, False), (big, bm, 0, False)):
        if flip: im, m = im.transpose(Image.FLIP_LEFT_RIGHT), m.transpose(Image.FLIP_LEFT_RIGHT)
        at = (int((59 + dx) * UP - im.width / 2 + (0 if im is big else (0.3 * UP))), int((seat + (0 if dx == 0 else 3)) * UP - im.height + 4 * UP)); out.alpha_composite(Image.merge('RGBA', (*im.split(), m)), at)
    a = np.asarray(out).astype(float) / 255; a[..., :3] = np.clip(a[..., :3] * 1.12, 0, 1); save(a[..., :3], a[..., 3], 'sconce.png')


def flame():
    im = np.asarray(crop((751, 552, 776, 586))).astype(float) / 255; v = im[..., 0]
    Y, X = np.mgrid[:im.shape[0], :im.shape[1]]; far = np.hypot((X - im.shape[1] / 2) / 12.5 / UP, (Y - 18.5 * UP) / 17 / UP)
    save(im, np.clip((v - .52) / .42, 0, 1) * np.clip((1 - far) / .35, 0, 1) * np.clip((29 * UP - Y) / 4 / UP, 0, 1), 'flame.png')


lace(); sconce(); flame()
