"""Clean edges for the hook ring and its chain: python3 tools/level_art/clean_props.py RING CHAIN [silver|blend|rose] [OUT_DIR]

Give it the painted ring and chain in any colour; it makes them polished metal and writes art/weighed_door/ring.png and chain.png. It takes the ring's own outline
from the paint, cuts the dark halo off, opens the holes between the links, smooths the edge at four times the
size and adds a little roundness: light from the upper left, a dark turn at the lower right."""
import sys, os
import numpy as np
from PIL import Image
from scipy.ndimage import gaussian_filter, distance_transform_edt, label, zoom
UP = 4
OUT = os.path.dirname(os.path.abspath(__file__)) + '/../../art/weighed_door/'


def big(path):
    im = Image.open(path).convert('RGBA'); a = np.asarray(im).astype(float) / 255; k = max(1, round(UP * 64 / max(im.width, 64))) if im.width > 100 else UP
    if im.width > 100: k = 1
    p = np.dstack([a[..., :3] * a[..., 3:], a[..., 3:]]); q = np.dstack([zoom(np.pad(p[..., i], 2), k, order=3) for i in range(4)]) if k > 1 else p
    return np.clip(q[..., :3] / np.maximum(q[..., 3:], .02), 0, 1), np.clip(q[..., 3], 0, 1)


def spread(rgb, solid):                                          # colour of the metal carried outwards under the edge
    i = distance_transform_edt(~solid, return_distances=False, return_indices=True); return rgb[i[0], i[1]]


def rounded(rgb, alpha, reach):
    d = np.minimum(distance_transform_edt(alpha > .5), reach) / reach; h = np.sqrt(np.clip(1 - (1 - d) ** 2, 0, 1)); h = gaussian_filter(h, reach * .22); gy, gx = np.gradient(h * reach * .8); n = np.dstack([-gx, -gy, np.ones_like(h)]); n /= np.linalg.norm(n, axis=2, keepdims=True)
    L = np.array([-.55, -.70, .46]); lit = np.clip((n * L / np.linalg.norm(L)).sum(2), 0, 1); H = L / np.linalg.norm(L) + [0, 0, 1]; H /= np.linalg.norm(H); spec = np.clip((n * H).sum(2), 0, 1) ** 40; rim = np.clip(-(n[..., 0] * .4 + n[..., 1] * -.9), 0, 1) ** 3
    return np.clip(rgb * (.66 + .62 * lit)[..., None] + spec[..., None] * np.array([.42, .38, .36]) + rim[..., None] * np.array([.14, .12, .24]), 0, 1)


METALS = dict(silver=[(.10, .09, .15), (.27, .26, .35), (.50, .51, .60), (.74, .76, .83), (.93, .95, .99), (1, 1, 1)],
              rose=[(.30, .15, .21), (.60, .36, .38), (.88, .60, .57), (.98, .79, .74), (1, .93, .89), (1, 1, .98)])
METALS['blend'] = [tuple((a + b) / 2 for a, b in zip(*c)) for c in zip(METALS['silver'], METALS['rose'])]
METAL = 'silver'


def polished(rgb, alpha):
    """Polished metal: the paint's light and shade only, stretched to the full range, dark in the turns, the metal's
    own colour in the body, near white where the moon catches it, and a second thin reflection as polished metal has."""
    v = rgb @ [.3, .59, .11]; on = alpha > .6; lo, hi = np.quantile(v[on], (.02, .985)); v = np.clip((v - lo) / (hi - lo), 0, 1); v = np.clip(v + .10 * np.sin(v * 9.4) * (1 - v), 0, 1)
    at = [0, .22, .48, .72, .90, 1.]; ramp = np.array(METALS[METAL]); return np.dstack([np.interp(v, at, ramp[:, i]) for i in range(3)])


def save(rgb, alpha, name):
    rgb = polished(rgb, alpha); Image.fromarray((np.dstack([rgb, alpha]) * 255 + .5).astype('uint8')).save(OUT + name, optimize=True); print(name, alpha.shape[::-1])


def smooth_edge(m, r): m = gaussian_filter(m.astype(float), r); return np.clip((m - .5) * 3.2 / 1. + .5, 0, 1)


def ring(path, name):
    rgb, a = big(path); lum = rgb @ [.3, .59, .11]; metal = (lum > .20) & (a > .5); lab, n = label(metal); metal = lab == 1 + np.argmax([(lab == i + 1).sum() for i in range(n)])
    y, x = np.nonzero(metal); lower = y > np.quantile(y, .35); hole = ~metal; hl, hn = label(hole); size = [(hl == i + 1).sum() for i in range(hn)]; inner = max((i for i in range(hn) if hl[0, 0] != i + 1), key=lambda i: size[i]); iy, ix = np.nonzero(hl == inner + 1)
    cx, cy = (ix.min() + ix.max()) / 2, iy.max() - (ix.max() - ix.min()) / 2; Y, X = np.mgrid[:a.shape[0], :a.shape[1]]; r = np.hypot(X - cx, Y - cy); th = np.arctan2(Y - cy, X - cx); R = (ix.max() - ix.min()) / 2
    # The painted outline is ragged: read where the metal starts and ends all the way round, leave the collar out, and keep only the slow curve.
    ang = np.linspace(-np.pi, np.pi, 180, endpoint=False); ins, outs = [], []
    for q in ang:
        d = np.arange(R * .7, R * 1.7, .5); u, v = np.clip(np.rint(cx + d * np.cos(q)).astype(int), 0, a.shape[1] - 1), np.clip(np.rint(cy + d * np.sin(q)).astype(int), 0, a.shape[0] - 1); w = d[metal[v, u]]; ins.append(w.min() if len(w) else np.nan); outs.append(w.max() if len(w) else np.nan)
    def curve(v, at):
        v = np.array(v); B = lambda q: np.stack([np.ones_like(q), np.cos(q), np.sin(q), np.cos(2 * q), np.sin(2 * q)], -1); ok = np.isfinite(v) & (np.abs(ang + np.pi / 2) > .62)
        for _ in range(4): c = np.linalg.lstsq(B(ang[ok]), v[ok], rcond=None)[0]; e = np.abs(v - B(ang) @ c); ok &= e < max(1.5, 2 * np.nanmedian(e[ok]))
        return B(at) @ c
    r0, r1 = curve(ins, th), curve(outs, th); band = np.clip(r1 - r + .5, 0, 1) * np.clip(r - r0 + .5, 0, 1); top = (np.abs(X - cx) < R * .40) & (Y < cy - R * .84); eye = smooth_edge(metal & top, 1.6); alpha = np.maximum(band, eye)
    core = metal & (r < r1 - 2) & (r > r0 + 2) | metal & top; rgb = spread(rgb, core); rgb = np.dstack([gaussian_filter(rgb[..., i], 1.1) for i in range(3)]); save(rounded(rgb, alpha, float(np.median(r1 - r0)) * .5), alpha, name)


def chain(path, name, links=5):
    """The painted chain is a few pixels wide and its links break when they are cut out, so they are drawn again as round
    metal, with the paint's own light and shade, with nothing between them and no seam where the picture repeats."""
    a = np.asarray(Image.open(path).convert('RGBA')).astype(float) / 255; px = a[a[..., 3] > .5][:, :3]; lum = px @ [.3, .59, .11]; px, lum = px[lum > np.quantile(lum, .60)], lum[lum > np.quantile(lum, .60)]
    o = np.argsort(lum); edge = np.linspace(0, len(o), 17).astype(int); ramp = np.array([px[o[i:j]].mean(0) for i, j in zip(edge, edge[1:])]); dark = ramp[0] * .55; ramp = np.vstack([dark, ramp])
    W, H, Q = 80, 368, 3; P = H * Q / links; Y, X = np.mgrid[:H * Q, :W * Q] + .5; X -= W * Q / 2; rgb, al = np.zeros((H * Q, W * Q, 3)), np.zeros((H * Q, W * Q)); L = np.array([-.55, -.62, .56]); L /= np.linalg.norm(L)
    def lay(cy, half, bend, tube, lit):                         # one link: a tube bent round a stadium (bend 0: seen from the side)
        nonlocal rgb, al
        for k in (-1, 0, 1):
            y = Y - cy - k * H * Q; v = y - np.clip(y, -half, half); d = np.hypot(X, v); u = d - bend; i = np.clip(1 - np.abs(u) / tube, 0, None); on = np.clip((tube - np.abs(u)) / Q + .5, 0, 1); n = np.clip(u / tube, -1, 1); nz = np.sqrt(1 - n * n); q = np.maximum(d, 1e-6); nx, ny = n * X / q, n * v / q
            lam = np.clip(nx * L[0] + ny * L[1] + nz * L[2], 0, 1); spec = np.clip(nz * .86 + (nx * L[0] + ny * L[1]) * .58, 0, 1) ** 14; shade = np.clip((.02 + .80 * lam ** 1.5 + .95 * spec) * lit, 0, 1) * (len(ramp) - 1); j = np.clip(shade.astype(int), 0, len(ramp) - 2); f = (shade - j)[..., None]; c = ramp[j] * (1 - f) + ramp[j + 1] * f
            rgb = rgb * (1 - on[..., None]) + c * on[..., None]; al = al + (1 - al) * on
    op, si = (8.5 * Q, 16.5 * Q, 6.2 * Q, .86), (17. * Q, 0, 6.4 * Q, 1.12)
    for i in range(links): lay((i + .5) * P, *op)
    for i in range(links): lay(i * P, *si)
    c0, a0 = rgb.copy(), al.copy()                               # each open link passes in front of the next side one, behind the last
    for i in range(links): lay((i + .5) * P, *op)
    low_half = ((Y / P) % 1 > .5); rgb = np.where(low_half[..., None], rgb, c0); al = np.where(low_half, al, a0)
    pre = np.dstack([rgb * al[..., None], al]).reshape(H, Q, W, Q, 4).mean((1, 3)); al = pre[..., 3]; rgb = np.where(al[..., None] > 0, pre[..., :3] / np.maximum(al[..., None], 1e-6), dark); rgb = spread(rgb, al > .5) * (al[..., None] < .5) + rgb * (al[..., None] >= .5); save(np.clip(rgb, 0, 1), al, name)


if __name__ == '__main__':
    METAL = sys.argv[3] if len(sys.argv) > 3 else METAL; OUT = sys.argv[4] + '/' if len(sys.argv) > 4 else OUT
    ring(sys.argv[1], 'ring.png'); chain(sys.argv[2], 'chain.png')
