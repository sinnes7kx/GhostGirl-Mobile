"""outfits.py patchwork   makes another dress for the same body and skirt physics: GG_WORK/outfit_NAME.npz.

An outfit replaces the colours of the plain dress, may round its sleeves and may hang extra
layers (`tiers`) on the moving skirt. The patchwork dress takes bodice colours and torn tiers from
the full model itself: first run  build.py patch patch-bare-long none 1 $GG_WORK/patchgirl.npz"""
import os, sys
import numpy as np
from scipy.spatial import cKDTree
S = os.environ['GG_WORK'].rstrip('/') + '/'
sm = lambda t: (lambda t: t * t * (3 - 2 * t))(np.clip(t, 0, 1)); hx = lambda h: np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255
M2 = 2 * np.pi
A, B = np.array([.118, .012, .548]), np.array([.160, .026, .405])                      # the sleeve's axis (see ivory.py)


def fewer(v, f, c, faces):
    import bpy
    m = bpy.data.meshes.new('m'); m.vertices.add(len(v)); m.vertices.foreach_set('co', v.astype(np.float32).ravel()); m.loops.add(f.size); m.loops.foreach_set('vertex_index', f.astype(np.int32).ravel()); m.polygons.add(len(f)); m.polygons.foreach_set('loop_start', np.arange(0, f.size, 3, dtype=np.int32)); m.update(calc_edges=True)
    o = bpy.data.objects.new('m', m); bpy.context.scene.collection.objects.link(o); q = o.modifiers.new('d', 'DECIMATE'); q.ratio = min(1, faces / len(f)); q.use_collapse_triangulate = True; r = o.evaluated_get(bpy.context.evaluated_depsgraph_get()).to_mesh()
    V = np.empty(len(r.vertices) * 3, np.float32); r.vertices.foreach_get('co', V); F = np.empty(len(r.polygons) * 3, np.int32); r.polygons.foreach_get('vertices', F); V = V.reshape(-1, 3); bpy.data.objects.remove(o)
    return V, F.reshape(-1, 3), near(v, c, V, 3)


def near(v, c, at, k=4):
    d, i = cKDTree(v).query(at, k=k, workers=2); w = 1 / (d + 1e-4); return (c[i] * w[..., None]).sum(1) / w.sum(1)[:, None]


def sleeve(v):
    """Place along the sleeve (0 shoulder, 1 cuff), distance from its axis, angle around it, and how much it is sleeve at all."""
    q = np.c_[np.abs(v[:, 0]), v[:, 1:]] - A; ab = B - A; t = q @ ab / (ab @ ab); r = q - t[:, None] * ab; l = np.linalg.norm(r, axis=1); e = np.cross(ab / np.linalg.norm(ab), [0, 1, 0]); return t, l, np.arctan2(r[:, 1], r @ e), r / (l[:, None] + 1e-9), sm((np.abs(v[:, 0]) - .108) / .03) * (l < .10)


def patchwork():
    d = np.load(S + 'patchgirl.npz'); lite = np.load(S + 'lite.npz'); fine = np.load(S + 'top.npz'); red, dark, pale, teal = map(hx, ('94384c', '262235', 'd9d5e8', '3d7080'))
    v, f, _ = fewer(fine['v'], fine['f'], np.zeros((len(fine['v']), 3)), 90000); ov, oc = d['v0'].astype(float), d['c0'].astype(float); t, l, a, out, w = sleeve(v)
    # the bodice: colours of the nearest spot of the original, looked up along the same height and direction
    flat = lambda p: np.c_[np.arctan2(p[:, 0], -(p[:, 1] + .01)) * .11, p[:, 2]]; body = (np.abs(ov[:, 0]) < .150) & ~((np.abs(ov[:, 0]) > .128) & (ov[:, 2] > .40)); c = near(flat(ov[body]), oc[body], flat(v))
    # sleeves: broad dark and wine stripes, a wine band and a pale frill at the cuff
    s = .5 + .5 * np.cos(a * 7 + .5 * np.sin(t * 4)); sc = dark * 1.35 * (1 - sm((s - .42) / .2))[:, None] + red * .82 * sm((s - .42) / .2)[:, None]; band = sm((t - .80) / .03) * (1 - sm((t - .92) / .02)); sc = sc * (1 - band[:, None]) + red * 1.25 * band[:, None]; fr = sm((t - .93) / .02); sc = sc * (1 - fr[:, None]) + pale * (.62 + .25 * np.cos(a * 22))[:, None] * fr[:, None]; c = c * (1 - w[:, None]) + sc * w[:, None]
    round_ = w * (.013 * np.sin(np.pi * np.clip(t * 1.02 + .02, 0, 1)) ** .8 * (t < .9) - .004 * band + fr * (.004 + .004 * np.cos(a * 11))); v = v + out * round_[:, None] * (l > .03)[:, None]
    # two torn tiers over a dark petticoat with a pale hem
    tiers = []
    for i, faces, up, low in ((4, 110000, .284, -.330), (5, 60000, .02, -.415)):
        q, g, k = d[f'v{i}'].astype(float), d[f'f{i}'], d[f'c{i}'].astype(float); q, g, k = fewer(q, g, k, faces); hem = np.quantile(q[:, 2], .02); top = q[:, 2].max(); q = q.astype(float); q[:, 2] = up + (q[:, 2] - top) * (up - low) / (top - hem); tiers.append((q, g, k * (1.12 if i == 4 else .95)))
    n = np.cumsum([0] + [len(q[0]) for q in tiers]); R, C = lite['skirtc'].shape[:2]; row, col = np.meshgrid(np.linspace(0, 1, R), np.arange(C) / C, indexing='ij'); k = 15; p = col * k + .10 * np.sin(row * 9 + col * 40); cloth = np.array([dark, teal * .62, dark * 1.3, red * .62, teal * .42])[[0, 1, 2, 3, 0, 4, 2, 1, 0, 3, 2, 4, 0, 1, 3]]
    petti = cloth[np.floor(p).astype(int) % k] * (1 + .16 * np.sin(p * M2 * 3) * np.sin(row * 60))[..., None]; e = np.abs(p - np.round(p)); stitch = (e < .055) * (np.sin(row * 150) > -.1) * .55; petti = petti * (1 - stitch[..., None]) + pale * .8 * stitch[..., None]
    q = row + .012 * np.sin(col * M2 * 40); lace = sm((q - .90) / .015); holes = (np.sin(col * M2 * 60) * np.sin(row * 210) > .45) * .35; petti = petti * (1 - lace[..., None]) + (pale * (.70 - holes)[..., None]) * lace[..., None]
    np.savez(S + 'outfit_patchwork.npz', top_v=v, top_f=f, top_c=c, belt_c=np.tile(dark * 1.2, (len(lite['belt_c']), 1)), skirtc=petti, hemc=pale * .72, tier_v=np.concatenate([q[0] for q in tiers]), tier_f=np.concatenate([q[1] + o for q, o in zip(tiers, n)]), tier_c=np.clip(np.concatenate([q[2] for q in tiers]), 0, 1))




def gothic():
    """The patchwork dress cut from black cloth: lace yoke and hems, wine lacing and bows, a silver thread here and there."""
    d = dict(np.load(S + 'outfit_patchwork.npz')); ink, coal, wine, silver = map(hx, ('17141f', '3a3548', '7d1f38', 'a9a4bd'))
    def dye(c, trim=.55):                                    # what was red trim turns wine, pale lace turns grey, every patch turns black but keeps its folds
        l = c.mean(1, keepdims=True); p = sm((l - .50) / .25); return ink + (coal - ink) * np.clip(l / .40, 0, 1.5) + (silver * trim - coal) * p
    v, c = d['top_v'].astype(float), d['top_c']; t, l, a, out, w = sleeve(v); th = np.arctan2(v[:, 0], -(v[:, 1] + .01)); z = v[:, 2]; k = dye(c, .72)
    m = (th * 20 / M2) % 1 - .5; u = ((z - .5) / .021 + .5 * (np.floor(th * 20 / M2) % 2)) % 1 - .5; d2 = np.hypot(m, u); lace = np.maximum(np.exp(-((d2 - .34) / .07) ** 2), (d2 < .13) * 1.); yoke = sm((z - .500) / .012) * (1 - w); k = k * (1 - yoke[:, None]) + (ink * 1.1 + (coal * 1.55 - ink) * lace[:, None]) * yoke[:, None]
    edge = np.exp(-((z - .500 - .007 * np.abs(np.cos(th * 9))) / .0045) ** 2) * (1 - w); k = k * (1 - edge[:, None]) + silver * .75 * edge[:, None]
    front = np.abs(v[:, 0]) * (v[:, 1] < 0) + (v[:, 1] >= 0); q = (z - .30) / .165; inside = (q > 0) & (q < 1); cross = np.minimum(np.abs(front - .021 * np.abs(2 * ((q * 3) % 1) - 1)), np.abs(front - .021 * np.abs(2 * ((q * 3 + .5) % 1) - 1))); cord = (1 - sm((cross - .0022) / .0016)) * inside; rail = np.exp(-((front - .027) / .0035) ** 2) * inside
    panel = (front < .027) & inside; k[panel] = ink * .9; k = k * (1 - rail[:, None] * .8) + coal * 1.5 * rail[:, None] * .8; k = k * (1 - cord[:, None]) + wine * 1.7 * cord[:, None]
    s = .5 + .5 * np.cos(a * 9); sc = ink * 1.1 + (coal - ink) * sm((s - .55) / .3)[:, None]; cuff = sm((t - .80) / .02); sc = sc * (1 - cuff[:, None]) + (wine * 1.15) * cuff[:, None]; fr = sm((t - .92) / .02); sc = sc * (1 - fr[:, None]) + (coal * 1.5 + silver * .25 * np.cos(a * 22)[:, None]) * fr[:, None]; k = k * (1 - w[:, None]) + sc * w[:, None]
    # the small sewn-on things stand off the cloth and were red: they become wine bows and roses
    c = d['tier_c']; red = sm((c[:, 0] - np.maximum(c[:, 1], c[:, 2]) - .10) / .10); base = dye(c, .62); tv = d['tier_v']; ta = np.arctan2(tv[:, 0], -tv[:, 1]); gore = (np.floor((ta + np.pi) / M2 * 9).astype(int) % 3 == 0) * 1.
    
    lap = cKDTree(tv).query(tv, k=60, workers=2)[1]; own = np.abs(red - red[lap].mean(1)); bow = np.clip(red * sm(own / .25) + red * (gore > 0) * .6, 0, 1)
    tier = base * (1 - bow[:, None]) + (wine * (.6 + 1.5 * c.mean(1))[:, None]) * bow[:, None]
    row, col = np.meshgrid(np.linspace(0, 1, d['skirtc'].shape[0]), np.arange(d['skirtc'].shape[1]) / d['skirtc'].shape[1], indexing='ij'); p = ink * 1.25 + (coal - ink) * (.35 + .35 * np.sin(col * M2 * 30))[..., None]
    m = (col * 30) % 1 - .5; arch = lambda y, h: np.exp(-((row - y - h * (1 - 4 * m * m)) / .010) ** 2); la = sm((row - .80) / .012)       # a lace hem: scallops with a small flower in each
    dots = np.exp(-(np.hypot(m / .20, (row - .895) / .022)) ** 2); lc = ink * .9 + (silver * .62 - ink) * np.clip(arch(.835, .035) * .7 + arch(.93, .035) + dots, 0, 1)[..., None]; p = p * (1 - la[..., None]) + lc * la[..., None]; rib = np.exp(-((row - .775) / .012) ** 2); p = p * (1 - rib[..., None]) + wine * 1.1 * rib[..., None]
    d.update(top_c=np.clip(k, 0, 1), tier_c=np.clip(tier, 0, 1), skirtc=np.clip(p, 0, 1), hemc=silver * .5, belt_c=np.tile(wine * 1.1, (len(d['belt_c']), 1))); np.savez(S + 'outfit_gothic.npz', **d)


def pigtails():
    """Two fluffy tails with ribbons over her own long hair. Needs  build.py patch patch-bare-half none 1 $GG_WORK/patchtails.npz"""
    d = np.load(S + 'patchtails.npz'); v, f, c = fewer(d['v4'].astype(float), d['f4'], d['c4'].astype(float), 60000); np.savez(S + 'hair_pigtails.npz', tail_v=v, tail_f=f, tail_c=np.clip(c, 0, 1))


if __name__ == '__main__': globals()[sys.argv[1]]()
