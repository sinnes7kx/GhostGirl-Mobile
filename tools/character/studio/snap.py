"""Snapshots of a look, put together from its sheets with the painted light of player/ghost_girl_layers.gdshader. No Godot needed."""
import numpy as np
from PIL import Image, ImageDraw
from scipy.ndimage import gaussian_filter, map_coordinates
W, H = 200, 256; BACK = np.array([52, 46, 78]) / 255; LUM = np.array([.30, .59, .11])
POSES = (('hook_idle', .0), ('hook_walk', .3), ('hook_jump', .22), ('hook_swing', .2), ('spell_cast', .45), ('object_carry', .5))      # clip and how far into it
smooth = lambda a, b, x: (lambda t: t * t * (3 - 2 * t))(np.clip((x - a) / (b - a), 0, 1)); mix = lambda a, b, t: a * (1 - t) + b * t


def cut(sheet, j): y, x = j // 8 * H, j % 8 * W; return np.asarray(sheet.crop((x, y, x + W, y + H)).convert('RGBA')).astype(float) / 255


def over(a, b): k = a[..., 3:] + b[..., 3:] * (1 - a[..., 3:]); return np.concatenate([(a[..., :3] * a[..., 3:] + b[..., :3] * b[..., 3:] * (1 - a[..., 3:])) / np.maximum(k, 1e-4), k], -1)


def look(p, dx, dy, lod=0.):                                    # the texture a little further on, as the shader reads it
    q = np.concatenate([p[..., :3] * p[..., 3:], p[..., 3:]], -1)
    if lod: q = gaussian_filter(q, (.45 * 2 ** lod,) * 2 + (0,))
    y, x = np.mgrid[:H, :W]; at = [np.clip(y + dy, 1, H - 2), np.clip(x + dx, 1, W - 2)]; q = np.stack([map_coordinates(q[..., k], at, order=1) for k in range(4)], -1); q[..., :3] /= np.maximum(q[..., 3:], 1e-4); return q


def light(body, dress, hair):
    """ghost_girl_layers.gdshader at full strength, one texel to a pixel."""
    girl = over(hair, over(dress, body)); l = girl[..., :3] @ LUM; k = lambda x: x[..., None]; L = (-.62, -.78)
    def relief(p, here):
        n = lambda dx, dy, lod=0.: (lambda q: mix(here, q[..., :3] @ LUM, smooth(.5, .95, q[..., 3])))(look(p, dx, dy, lod)); a, b, c, d = n(L[0] * 1.6, L[1] * 1.6), n(-L[0] * 1.6, -L[1] * 1.6), n(-5, 2, 1.), n(5, -2, 1.); return (b - a) / (here + .3), (here - (a + b + c + d) / 4) / (here + .3)
    def tone(sh, hi, s): s = k(s); return np.where(s < .5, mix(np.array(sh), 1., s * 2), mix(1., np.array(hi), s * 2 - 1))
    c = girl[..., :3]; x, y = relief(hair, l); q = smooth(.6, .98, hair[..., 3]); s = np.clip(.5 + x * q * 1.6 + y * q * 3.1, 0, 1); A = c * tone((.66, .66, .90), (1.12, 1.12, 1.13), s) * mix(np.array([.74, .72, .98]), np.array([1.04, 1.03, 1.05]), k(smooth(.25, .68, l)))
    band = smooth(.35, .95, look(hair, L[0] * 6, -15, 3.)[..., 3]) * (1 - smooth(.05, .75, look(hair, L[0] * 6, -29, 3.)[..., 3])); A = A + np.array([.26, .27, .30]) * k(band * smooth(.3, .85, s) * smooth(.35, .75, l)) + np.array([.12, .13, .16]) * k(smooth(.62, 1., s) * smooth(.4, .8, l))
    pl = dress[..., :3] @ LUM; x, y = relief(dress, pl); cl = dress[..., 3] * (1 - hair[..., 3]); q = smooth(.6, .98, cl); s = np.clip(.5 + x * q * 3 + y * q * 5, 0, 1); B = c * tone((.70, .62, .88), (1.08, 1.06, 1.06), s) * mix(np.array([.84, .76, .96]), np.array([1.08, 1.06, 1.07]), k(smooth(.62, .86, pl + 1 - smooth(.25, .6, pl)))) + np.array([.17, .155, .19]) * k(smooth(.62, 1., s) * (.35 + .65 * pl))
    x, y = relief(body, l); q = smooth(.6, .98, girl[..., 3] - hair[..., 3] - cl); s = np.clip(.55 + x * q * 1.5 + y * q * 1.7, 0, 1); S = c * tone((.84, .74, .90), (1.07, 1.05, 1.05), s) * mix(np.array([.94, .82, .98]), np.array([1.12, 1.06, 1.05]), k(smooth(.45, .8, l))); S = mix(c, S, k(smooth(.18, .5, l)))
    lit = np.where(k(hair[..., 3]) > .5, A, np.where(k(cl) > .5, B, S)); rim = 1 - np.minimum(sum(look(p, L[0] * 3.4, L[1] * 3.4)[..., 3] for p in (hair, dress, body)), 1); lit = lit + np.array([.30, .36, .52]) * k(rim * (.25 + .75 * smooth(.1, .5, l)))
    return np.concatenate([np.clip(lit, 0, 1), girl[..., 3:]], -1)


def picture(cell, zoom=2, back=BACK):
    im = Image.fromarray((np.concatenate([cell[..., :3] * cell[..., 3:] + back * (1 - cell[..., 3:])], -1).clip(0, 1) * 255 + .5).astype('uint8')); return im.resize((W * zoom, H * zoom), Image.LANCZOS)


def frame(clip, share): return clip['start'] + min(clip['count'] - 1, int(np.searchsorted(clip['time'], share * clip['length'] + 5e-4, 'right')) - 1)


def strip(pictures, title='', columns=None):
    n = columns or len(pictures); w, h = pictures[0].size; rows = -(-len(pictures) // n); bar = 34 if title else 0; out = Image.new('RGB', (w * n, h * rows + bar), tuple((BACK * 255).astype(int)))
    for i, p in enumerate(pictures): out.paste(p, (i % n * w, i // n * h + bar))
    if title: ImageDraw.Draw(out).text((12, 8), title, fill=(236, 230, 250), font_size=18)
    return out


def gif(pictures, seconds, path):
    q = pictures[0].quantize(200); pictures = [p.quantize(palette=q, dither=0) for p in pictures]; pictures[0].save(path, save_all=True, append_images=pictures[1:], duration=max(20, round(1000 * seconds / len(pictures))), loop=0)
