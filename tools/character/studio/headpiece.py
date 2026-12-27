"""Headpieces from a recipe: the picture the game puts on her head, its card for the wardrobe, and snapshots.

The same head, view and size as full_model/head_pieces.py, drawn by trace.py. Her model files are not needed."""
import os, json, math, shutil, hashlib
import numpy as np
from PIL import Image
import head_pieces as P, recipes, trace, snap
C, R, unit, hx = P.C, P.R, P.unit, P.hx
CROWN = C + [0, 0, R[2]]; CELL = P.SPAN * 144; ZOOM = 3                       # 144 cell pixels to a unit, as in sheets.py
HORNS = dict(foot='3a3346', tip='c3c3d2', metal='dba08f', gem='f3edf4')
# What each colour of a finished piece in head_pieces.py is called in a recipe.
ROLES = dict(tiara=dict(metal=P.ROSEGOLD, gem=P.PEARL, stone=P.LILAC), halo=dict(moon=hx('dfe0f2'), star=hx('f1e6ee'), metal=P.ROSEGOLD, gem=P.PEARL),
             bow=dict(ribbon=hx('b9a6d8'), metal=P.ROSEGOLD, gem=P.PEARL), comb=dict(rose=P.WINE, rose_dark=P.INK, rose_mid=hx('4d1a33'), rose_pale=hx('a14a62'), leaf=hx('33463f'), metal=P.SILVER, gem=P.PEARL))
BUILD = dict(tiara=P.tiara, halo=P.halo, bow=P.ribbon, comb=P.comb)
# How the game lights a piece: the numbers of MODELLED in effects/cosmetic_accessories.gd.
LIGHT = dict(none=(0., 0., 0.), soft=(0., .45, .25), sparkle=(.35, .75, 1.), moonlit=(1., .45, .9))


# ---------------------------------------------------------------------------- the shapes
def path(style, s, k):
    """The middle line of one horn, from its foot. s: which side; k: 0 at the foot, 1 at the tip."""
    az, z = (66, .62) if style == 'ram' else (48, .74); a = C + P.way(s * az, z) * .985; o = unit((a - C) / R ** 2)
    side, back, up = np.array([s, 0, 0]), np.array([0, 1., 0]), np.array([0, 0, 1.]); k = k[:, None]; out = np.sin(np.minimum(k * 5, 1) * np.pi / 2)
    if style == 'tall': return a, o, o * .034 * out + up * .150 * k ** 1.15 + side * .026 * np.sin(k * np.pi * 1.15) + back * .042 * np.sin(k * np.pi * .9)
    if style == 'ram':                                           # up, back, down and forward again, further out the more it has turned
        w = k * 1.95 * np.pi; q = .062 * (1 - .52 * k); return a, o, o * .020 * out + side * .050 * k + back * np.sin(w) * q + up * (.012 * out - q * (1 - np.cos(w)))
    return a, o, o * .070 * np.sin(k * 1.75) + side * .034 * np.sin(k * 2.4) + back * .052 * k ** 1.6 + up * .040 * k ** 2.2        # imp: small, curling back, as the silver ones


def outside(line, thick, k):
    """Moves the middle line of a horn off her head wherever it would sink in, but leaves its foot planted."""
    q = (line - C) / R; n = np.linalg.norm(q, axis=1); want = 1.02 + thick / R.min(); push = np.maximum(want / n, 1.); return C + q * (1 + (push - 1) * recipes.sm(k / .16))[:, None] * R


def horn(style, s, z):
    """Middle line, thickness and ridges of one horn, with the place and direction of its foot."""
    k = np.linspace(0, 1, 170); a, o, way = path(style, s, k); g = np.sin(k * (62 if style == 'imp' else 88) - .6 * np.sin(k * 9)); thick = (.0185 if style == 'ram' else .0150) * z * (1 - k ** (1.9 if style == 'ram' else 1.35)) ** .95 * (1 + .075 * g * (1 - k)) + .0005
    line = a + way * z; return a, o, (outside(line, thick, k) if style == 'ram' else line), thick, g, k


def horns(style, z, c):
    """Two horns, a pair of rings around the foot of each and a small gem in front."""
    out = []; m = 26
    for s in (-1, 1):
        a, o, line, thick, g, k = horn(style, s, z); v, f = P.tube(line, thick, len(k), m); t = np.r_[np.repeat(k, m), 0, 1][:, None]; mix = P.sm(t * 1.15); ridge = np.r_[np.repeat(g, m), 0, 0][:, None]
        out.append((v, f, np.clip((c['foot'] * (1 - mix) + c['tip'] * mix) * (1 + .16 * ridge), 0, 1), 'horn'))
        T = o if style == 'imp' else unit(line[8] - line[0]); A = unit(np.cross(T, [0, 0, 1.])); B = np.cross(T, A); turn = np.linspace(0, 2 * np.pi, 20, endpoint=False)[:, None]; wide = thick[0] / z / .0150
        for h, q in ((.010, .0178), (.015, .0172)): out.append((*P.tube(a + (T * h + (np.cos(turn) * A + np.sin(turn) * B) * q * wide) * z, .0017 * z, 60, 10, True), c['metal'], 'gold'))
        out += P.gem(a + (T * .0125 + unit(np.array([s * .3, -1, .2])) * .0182 * wide) * z, .0032 * z, c['gem'])
    return out


def grow(style, v, z):
    """A finished piece larger or smaller, still sitting where it belongs."""
    if style == 'tiara':                                         # the band keeps to her head, only what stands on it grows
        az = np.degrees(np.arctan2((v[:, 0] - C[0]) / R[0], -(v[:, 1] - C[1]) / R[1])); band = C + P.way(az, .60 + .12 * np.cos(np.radians(az))) * 1.075; return band + (v - band) * z
    at = dict(halo=C + [0, .115, .058], bow=C + P.way(158, .80) * 1.04, comb=C + P.way(-74, .45) * 1.02)[style]; return at + (v - at) * z


def mesh(r):
    """All parts of a headpiece in the colours of the recipe."""
    style, z = r['style'], r.get('size', 1.); mine = {k: hx(v.lstrip('#')) for k, v in r.get('colors', {}).items()}
    if style in recipes.HORNS: made = horns(style, z, {**{k: hx(v) for k, v in HORNS.items()}, **mine})
    else:
        role = ROLES[style]
        if style == 'comb': a, b = mine.get('rose', role['rose']), mine.get('rose_dark', role['rose_dark']); mine |= dict(rose_mid=a * .45 + b * .55, rose_pale=a * .72 + .28 * np.array([1, .86, .90])) if {'rose', 'rose_dark'} & set(mine) else {}
        def dye(c): return next((mine.get(k, q) for k, q in role.items() if np.allclose(c, q)), c)
        made = [(grow(style, np.asarray(v, float), z), f, dye(c), kind) for v, f, c, kind in BUILD[style]()]
    return [dict(v=np.asarray(v, float), f=np.asarray(f), c=np.tile(c, (len(v), 1)) if np.ndim(c) == 1 else c, group='piece', kind=kind) for v, f, c, kind in made]


# ---------------------------------------------------------------------------- the pictures
def shoot(parts, at, scale, yaw, turn, layer, n=512, fine=True):
    if not fine: return trace.Stage(parts).shoot(dict(a=layer), at=at, scale=scale, yaw=yaw, w=n, h=n, turn=math.radians(turn))['a']
    r = trace.Stage(parts).shoot(dict(a=layer), at=at, scale=scale, yaw=yaw, w=n * 2, h=n * 2, turn=math.radians(turn))['a']; q = np.concatenate([r[..., :3] * r[..., 3:], r[..., 3:]], -1)
    q = (q[::2, ::2] + q[1::2, ::2] + q[::2, 1::2] + q[1::2, 1::2]) / 4; q[..., :3] /= np.maximum(q[..., 3:], 1e-4); return q


def image(a): return Image.fromarray((a.clip(0, 1) * 255 + .5).astype('uint8'))


def plain(clip, girl, j):
    """Her without a headpiece in one frame. Kept on disk, because every headpiece is shown on the same pictures."""
    files = [f'{girl}{clip["sheet"]}_{k}.png' for k in ('body', 'dress', 'hair')]; h = hashlib.sha256(open(snap.__file__, 'rb').read())
    for p in files: q = os.stat(p); h.update(f'{os.path.abspath(p)} {q.st_size} {q.st_mtime_ns} {j}'.encode())
    home = os.path.join(os.environ['GG_WORK'], 'studio', 'her'); path = os.path.join(home, h.hexdigest()[:16] + '.png')
    if not os.path.exists(path):
        os.makedirs(home, exist_ok=True); part = f'{path[:-4]}.{os.getpid()}.part'; image(snap.light(*(snap.cut(Image.open(p), j) for p in files))).save(part, 'PNG')
        try: os.replace(part, path)
        except PermissionError: os.remove(part)                  # another worker has just finished the same one
    return Image.open(path).convert('RGBA').resize((snap.W * ZOOM, snap.H * ZOOM), Image.LANCZOS)


def on_her(piece, clips, girl, name, j, behind):
    """One frame of the game with the piece on, placed as effects/cosmetic_accessories.gd does it."""
    clip = clips[name]; her = plain(clip, girl, j)
    x, y, lean = clip['head'][3 * (j - clip['start']):][:3]; k = CELL / 512 * ZOOM; cx, cy = (76 + x * 144 / 62) * ZOOM, (250 + y * 144 / 62) * ZOOM; a, b = math.cos(lean), math.sin(lean)
    top = piece.transform(her.size, Image.AFFINE, (a / k, b / k, 256 - (a * cx + b * cy) / k, -b / k, a / k, 256 - (-b * cx + a * cy) / k), Image.BICUBIC); out = Image.new('RGBA', her.size, (*(int(q * 255 + .5) for q in snap.BACK), 255))
    for q in ((top, her) if behind else (her, top)): out = Image.alpha_composite(out, q)
    return out.convert('RGB').resize((snap.W * 2, snap.H * 2), Image.LANCZOS)


def game_id(r): return ('horns' if r['style'] in recipes.HORNS else r['style']) + '_' + r['id']


def make(r, dest, art, girl, clips, turns, preview, install):
    os.makedirs(dest, exist_ok=True); name = game_id(r); behind = r['style'] == 'halo'; piece = mesh(r); v, f = P.H.ball(1., (0, 0, 0)); head = dict(v=v * R * 1.005 + C, f=f, c=np.tile(hx('b9b6cc'), (len(v), 1)), group='head', kind='plain'); parts = [*piece, head]
    world = image(shoot(parts, CROWN, P.SPAN, -55, 0, (('piece',), () if behind else ('head',)))); edge = np.asarray(world)[..., 3]
    if edge[[0, -1]].any() or edge[:, [0, -1]].any(): return dict(ok=False, errors=['the headpiece does not fit the picture; use a smaller "size"'])
    files = dict(world=dest + name + '.png', icons=dest + name + '_card.png'); world.save(files['world'], optimize=True)
    pts = np.concatenate([p['v'] for p in piece]); a = math.radians(-22); u = np.c_[pts @ [math.cos(a), math.sin(a), 0], pts[:, 2]]; lo, hi = u.min(0), u.max(0); mid = (lo + hi) / 2
    image(shoot(piece, (mid[0] * math.cos(a), mid[0] * math.sin(a), mid[1]), (hi - lo).max() * 1.12, -22, -25, (('piece',), ()), fine=not preview)).save(files['icons']); P.card(files['icons'])
    title = f'{r.get("name", r["id"])}  ({r["style"]})'; shots = [dest + 'poses.png', dest + 'turn.png']; snap.strip([on_her(world, clips, girl, c, snap.frame(clips[c], q), behind) for c, q in snap.POSES], title).save(shots[0])
    flat = lambda q: image(q[..., :3] * q[..., 3:] + snap.BACK * (1 - q[..., 3:])); snap.strip([flat(shoot(parts, C + [0, 0, .05], .52, y, y + 55, (('piece', 'head'), ()), fine=False)) for _, y in turns], title).save(shots[1]); placed = ''
    if install and not preview:
        placed = art
        for k, p in files.items(): shutil.copyfile(p, f'{art}{k}/{name}.png')
    with open(dest + 'recipe.json', 'w', encoding='utf-8') as out: json.dump(r, out, indent=1)
    return dict(ok=True, kind='headpiece', sheets=list(files.values()), snapshots=shots, installed=placed)


def catalog(r):
    """The lines for the wardrobe and for the light on the piece."""
    i = game_id(r); halo, sweep, twinkle = LIGHT[r.get('light', 'moonlit' if r['style'] == 'halo' else 'soft')]; behind = '"behind": true, ' if r['style'] == 'halo' else ''
    return f'{{"id": "{i}", "name": {json.dumps(r.get("name", r["id"].replace("_", " ").title()))}, "slot": "headpiece", "tier": Tier.LACE,\n\t"tints": [["Original","ffffff"]], "sku": ""}},\n# and this one into MODELLED in effects/cosmetic_accessories.gd:\n"{i}": {{{behind}"halo": {halo}, "sweep": {sweep}, "twinkle": {twinkle}}},'
