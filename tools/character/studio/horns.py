"""Horns from a recipe: the picture the game puts on her head, its card for the wardrobe, and snapshots.

The same head, view and size as full_model/head_pieces.py, drawn by trace.py. Her model files are not needed."""
import os, json, math, shutil
import numpy as np
from PIL import Image
import head_pieces as P, trace, snap
C, R, unit = P.C, P.R, P.unit; CROWN = C + [0, 0, R[2]]; CELL = P.SPAN * 144; ZOOM = 3                       # 144 cell pixels to a unit, as in sheets.py
SHOWN = '{"halo": 0.0, "sweep": 0.45, "twinkle": 0.25}'


def path(style, s, a, o):
    k = np.linspace(0, 1, 40)[:, None]; side, back, up = np.array([s, 0, 0]), np.array([0, 1., 0]), np.array([0, 0, 1.]); out = np.sin(np.minimum(k * 5, 1) * np.pi / 2)
    if style == 'tall': return o * .034 * out + up * .150 * k ** 1.15 + side * .026 * np.sin(k * np.pi * 1.15) + back * .042 * np.sin(k * np.pi * .9)
    if style == 'ram': w = k * 1.62 * np.pi; q = .056 * (1 - .52 * k); return o * .022 * out + side * (.040 * k) + back * np.sin(w) * q + up * (np.cos(w) * q - .056)
    return o * .070 * np.sin(k * 1.75) + side * .034 * np.sin(k * 2.4) + back * .052 * k ** 1.6 + up * .040 * k ** 2.2              # imp: small, curling back, as the silver ones


def mesh(r):
    """Two horns, a pair of rings around the foot of each and a small gem in front."""
    c = {**dict(foot='3a3346', tip='c3c3d2', ring='dba08f', gem='f3edf4'), **r.get('colors', {})}; c = {k: P.hx(v.lstrip('#')) for k, v in c.items()}; z = r.get('size', 1.); style = r['style']; out = []; n, m = 170, 26; k = np.linspace(0, 1, n)
    for s in (-1, 1):
        a = C + P.way(s * 48, .74) * .985; o = unit((a - C) / R ** 2); line = a + path(style, s, a, o) * z; g = np.sin(k * (62 if style == 'imp' else 88) - .6 * np.sin(k * 9)); w = .0150 * z * (1 - k ** 1.35) ** .95 * (1 + .075 * g * (1 - k)) + .0005
        v, f = P.tube(line, w, n, m); t = np.r_[np.repeat(k, m), 0, 1][:, None]; mix = P.sm(t * 1.15); shade = np.r_[np.repeat(g, m), 0, 0][:, None]; out.append((v, f, np.clip((c['foot'] * (1 - mix) + c['tip'] * mix) * (1 + .16 * shade), 0, 1), 'horn'))
        T = o if style == 'imp' else unit(line[4] - line[0]); A = unit(np.cross(T, [0, 0, 1.])); B = np.cross(T, A); turn = np.linspace(0, 2 * np.pi, 20, endpoint=False)[:, None]
        for h, q in ((.010, .0178), (.015, .0172)): out.append((*P.tube(a + (T * h + (np.cos(turn) * A + np.sin(turn) * B) * q) * z, .0017 * z, 60, 10, True), c['ring'], 'gold'))
        out += P.gem(a + (T * .0125 + unit(np.array([s * .3, -1, .2])) * .0182) * z, .0032 * z, c['gem'])
    return [dict(v=v, f=f, c=np.tile(q, (len(v), 1)) if np.ndim(q) == 1 else q, group='horns', kind=kind) for v, f, q, kind in out]


def shoot(parts, at, scale, yaw, turn, layer, n=512): r = trace.Stage(parts).shoot(dict(a=layer), at=at, scale=scale, yaw=yaw, w=n * 2, h=n * 2, turn=math.radians(turn))['a']; q = np.concatenate([r[..., :3] * r[..., 3:], r[..., 3:]], -1); q = (q[::2, ::2] + q[1::2, ::2] + q[::2, 1::2] + q[1::2, 1::2]) / 4; q[..., :3] /= np.maximum(q[..., 3:], 1e-4); return q
def image(a): return Image.fromarray((a.clip(0, 1) * 255 + .5).astype('uint8'))


def on_her(piece, clips, girl, name, j, hair='', body=None):
    """One frame of the game with the horns on, placed as effects/cosmetic_accessories.gd does it."""
    clip = clips[name]; s = clip['sheet']; cut = lambda k: snap.cut(Image.open(f'{girl}{s}_{k}.png'), j); lit = snap.light(cut('body'), cut('dress'), cut('hair')); base = snap.picture(lit, ZOOM).convert('RGBA')
    x, y, lean = clip['head'][3 * (j - clip['start']):][:3]; k = CELL / 512 * ZOOM; cx, cy = ((76 + x * 144 / 62) * ZOOM, (250 + y * 144 / 62) * ZOOM); a, b = math.cos(lean), math.sin(lean)
    top = piece.transform(base.size, Image.AFFINE, (a / k, b / k, 256 - (a * cx + b * cy) / k, -b / k, a / k, 256 - (-b * cx + a * cy) / k), Image.BICUBIC); return Image.alpha_composite(base, top).convert('RGB').resize((snap.W * 2, snap.H * 2), Image.LANCZOS)


def make(r, dest, art, girl, clips, turns, preview, install):
    os.makedirs(dest, exist_ok=True); id_ = 'horns_' + r['id']; horns = mesh(r); v, f = P.H.ball(1., (0, 0, 0)); head = dict(v=v * R * 1.005 + C, f=f, c=np.tile(P.hx('b9b6cc'), (len(v), 1)), group='head', kind='plain'); parts = [*horns, head]
    piece = image(shoot(parts, CROWN, P.SPAN, -55, 0, (('horns',), ('head',)))); edge = np.asarray(piece)[..., 3]; assert not (edge[[0, -1]].any() or edge[:, [0, -1]].any()), 'the horns do not fit the picture; use a smaller "size"'
    files = {'world': dest + id_ + '.png', 'icons': dest + id_ + '_card.png'}; piece.save(files['world'], optimize=True)
    pts = np.concatenate([p['v'] for p in horns]); a = math.radians(-22); u = np.c_[pts @ [math.cos(a), math.sin(a), 0], pts[:, 2]]; lo, hi = u.min(0), u.max(0); mid = (lo + hi) / 2; image(shoot(horns, (mid[0] * math.cos(a), mid[0] * math.sin(a), mid[1]), (hi - lo).max() * 1.12, -22, -25, (('horns',), ()))).save(files['icons']); P.card(files['icons'])
    title = f'{r.get("name", r["id"])}  (horns)'; shots = [dest + 'poses.png', dest + 'turn.png']; snap.strip([on_her(piece, clips, girl, c, snap.frame(clips[c], q)) for c, q in snap.POSES], title).save(shots[0])
    back = lambda q: image(q[..., :3] * q[..., 3:] + snap.BACK * (1 - q[..., 3:])); snap.strip([back(shoot(parts, C + [0, 0, .06], .46, y, y + 55, (('horns', 'head'), ()))) for _, y in turns], title).save(shots[1]); placed = ''
    if install and not preview:
        placed = art
        for k, p in files.items(): shutil.copyfile(p, f'{art}{k}/{id_}.png')
    json.dump(r, open(dest + 'recipe.json', 'w'), indent=1); return dict(ok=True, kind='horns', sheets=list(files.values()), snapshots=shots, installed=placed)


def catalog(r): i = 'horns_' + r['id']; return f'{{"id": "{i}", "name": {json.dumps(r.get("name", r["id"].replace("_", " ").title()))}, "slot": "headpiece", "tier": Tier.LACE,\n\t"tints": [["Original","ffffff"]], "sku": ""}},\nand for MODELLED in effects/cosmetic_accessories.gd:\n"{i}": {SHOWN},'
