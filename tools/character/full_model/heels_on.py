"""heels_on.py render STYLE SHEET   the shoes in the foot pose of every frame, into GG_WORK/heels
heels_on.py pack STYLE SHEET...          her legs in stockings and those shoes: art/player/girl/shoes/STYLE/SHEET_shoes.png
heels_on.py legs SHEET...                art/player/girl/shoes/SHEET_legs.png, the bare legs they take the place of

Needs `heels.py make` and templates/feet/feet.json (foot_sheets.py). No model of her is needed: the shoes follow the
ankle and toe of each frame, and the bare legs in her sheets turn into stockings with their own light and shadow.
Any pair goes with any dress: the legs are as long as the shortest dress shows them, and lie under it.
She stands LIFT pixels higher in them, which the game adds."""
import os, sys, json, math
import numpy as np
from PIL import Image
import heels as H
ROOT = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../../..'); GIRL = ROOT + '/art/player/girl/'; OUT = H.S + 'heels/'
W, HH, X0, Y0, PX, WORLD, BOX, SS = 200, 256, 76, 250, 144, 62, 88, 4
DRESSES = ('', 'gothic/', 'patchwork/', 'bridal/', 'bloody/'); LIFT = 5; YAW = math.radians(-55); RIGHT = np.array([math.cos(YAW), math.sin(YAW), 0]); LIT = .80; SKIN = np.array([.84, .85, .94])
FEET = json.load(open(ROOT + '/tools/character/templates/feet/feet.json'))
rz = lambda a: np.array([[math.cos(a), -math.sin(a), 0], [math.sin(a), math.cos(a), 0], [0, 0, 1]]); rx = lambda a: np.array([[1, 0, 0], [0, math.cos(a), -math.sin(a)], [0, math.sin(a), math.cos(a)]])


def frames(sheet):
    """cell -> foot -> (ankle, toe) in pixels of the cell."""
    p = lambda q: np.array([X0 + q[0] * PX / WORLD, Y0 + q[1] * PX / WORLD]); return {c['start'] + i: {k: (p(q['ankle']), p(q['toe'])) for k, q in f.items()} for c in FEET.values() if c['sheet'] == sheet for i, f in enumerate(c['feet'])}


def turn(ankle, toe, foot):
    """The turn of a foot about her ankle that lays its toe where the frame has it. At rest her toe is .144 ahead and .047 down."""
    from scipy.optimize import least_squares
    m = 1 if foot == 'near' else -1; t = np.array([m * .012, -.160, -.050]); want = (toe - ankle) / PX * [1, -1]; rest = math.radians(8) * m
    def err(p): q = rz(p[0]) @ rx(p[1]) @ t; return [(q @ RIGHT - want[0]) / .01, (q[2] - want[1]) / .01, (p[0] - rest) / .30]
    best = min((least_squares(err, [rest, a]) for a in (-1.6, -.8, 0, .8)), key=lambda r: r.cost); return rz(best.x[0]) @ rx(best.x[1])


def render(style, sheet):
    """All poses of one foot stand side by side in a single picture, eight by eight; copies share their mesh."""
    import scene, bpy; from mathutils import Matrix
    os.makedirs(OUT, exist_ok=True); s = scene.start(); s.cycles.samples = 6; s.cycles.use_denoising = False; s.cycles.max_bounces = 6 if style == 'glass' else 2; s.render.threads_mode = 'FIXED'; s.render.threads = int(os.environ.get('GG_THREADS', 2))      # each pixel of the sheet averages 16 of these
    d = np.load(H.S + 'shoe.npz'); pin = d['ankle'] - [0, 0, .014]; F = frames(sheet); toward = np.array([math.sin(YAW), -math.cos(YAW), .05]); toward /= np.linalg.norm(toward); upward = np.cross(toward, RIGHT)
    parts = [(name, v - pin, f[(v[f][:, :, 2] < d['ankle'][2] - .002).all(1)] if name == 'sock' else f, c, kind) for name, v, f, c, kind in H.pieces(style)]
    for foot in ('near', 'far'):
        for o in [o for o in bpy.data.objects if o.type == 'MESH']: bpy.data.objects.remove(o)
        H.place(parts, (0, 0, 0), 0, foot == 'far'); own = [o for o in bpy.data.objects if o.type == 'MESH']
        for j, marks in F.items():
            a, t = marks[foot]; off = a - np.floor(a); right = (j % 8 - 3.5) * BOX + off[0]; down = (j // 8 - 3.5) * BOX + off[1]; at = (RIGHT * right - upward * down) / PX; m = Matrix.Translation(at.tolist()) @ Matrix(turn(a, t, foot).tolist()).to_4x4()
            for o in own: c = o.copy(); s.collection.objects.link(c); c.matrix_world = m
        for o in own: o.hide_render = True
        scene.shot(f'{OUT}{style}_{sheet}_{foot}.png', (0, 0, 0), 8 * BOX / PX, -55, 8 * BOX * SS, 8 * BOX * SS)


def shoes(style, sheet, marks_of):
    """cell -> foot -> the shoe in a picture of the whole cell."""
    out = {j: {} for j in marks_of}
    for k in ('near', 'far'):
        im = pre(load(f'{OUT}{style}_{sheet}_{k}.png')); n = 8 * BOX; im = im.reshape(n, SS, n, SS, 4).mean((1, 3))
        for j, marks in marks_of.items():
            one = im[j // 8 * BOX:(j // 8 + 1) * BOX, j % 8 * BOX:(j % 8 + 1) * BOX]; cx, cy = (np.floor(marks[k][0]) - BOX // 2 + 100).astype(int); low = np.nonzero(one[..., 3].max(1) > .3)[0].max() + cy - 100 - (Y0 + LIFT); cy -= max(0, min(low, 4))      # never through the floor
            room = np.zeros((HH + 200, W + 200, 4)); room[cy:cy + BOX, cx:cx + BOX] = one; out[j][k] = room[100:-100, 100:-100]
    return out


pre = lambda a: np.concatenate([a[..., :3] * a[..., 3:], a[..., 3:]], -1); load = lambda p: np.asarray(Image.open(p).convert('RGBA')).astype(float) / 255; lay = lambda a, b: a + b * (1 - a[..., 3:])
def straight(a): q = a.copy(); q[..., :3] = a[..., :3] / np.maximum(a[..., 3:], 1e-4); return (np.clip(q, 0, 1) * 255 + .5).astype('uint8')


def legs_of(body, bare):
    """Which part of her body layer is legs: what hangs together with a foot, or lies low."""
    from scipy.ndimage import label
    y = np.mgrid[:HH, :W][0] + .5; a = body[..., 3]; lab, n = label(a > .02, np.ones((3, 3))); foot = bare['near'][..., 3] + bare['far'][..., 3]; leg = np.zeros(a.shape, bool)
    for k in range(1, n + 1): m = lab == k; leg |= m & ((foot[m] > .3).any() or y[m].min() > 160)
    return leg


def bare_legs(sheet, F, feet):
    """cell -> her bare legs alone, as far up as any dress shows them, and where they are."""
    B = [pre(load(GIRL + d + sheet + '_body.png')) for d in DRESSES]; out = {}
    for j in F:
        s = np.s_[j // 8 * HH:(j // 8 + 1) * HH, j % 8 * W:(j % 8 + 1) * W]; f = {k: v[s] for k, v in feet.items()}; best = np.zeros((HH, W, 4))
        for b in B: q = b[s] * legs_of(b[s], f)[..., None]; best = np.where(q[..., 3:] > best[..., 3:], q, best)
        out[j] = best
    return out


def cell(style, body, bare, marks, shoe):
    """One frame: her legs in stockings, bare feet taken out and the shoes put on. All premultiplied."""
    from scipy.ndimage import gaussian_filter
    y, x = np.mgrid[:HH, :W] + .5; q = H.STYLES[style]; a = body[..., 3]; skin = body[..., :3] / np.maximum(a, 1e-3)[..., None]
    leg = a > .02
    up = {}; near = {}; gone = np.zeros_like(a); dist = {}
    for k, (an, toe) in marks.items():
        R = turn(an, toe, k); u = R @ [0, 0, 1]; u = np.array([u @ RIGHT, -u[2]]); u /= np.linalg.norm(u); s = (x - an[0]) * u[0] + (y - an[1]) * u[1]; w = bare[k][..., 3] * (s > 6)
        v = np.array([(w * (x - an[0])).sum(), (w * (y - an[1])).sum()]); v = v / np.linalg.norm(v) if w.sum() > 60 else u; up[k] = v; along = (x - an[0]) * v[0] + (y - an[1]) * v[1]; across = np.abs((x - an[0]) * v[1] - (y - an[1]) * v[0])
        dist[k] = (along, across); gone = np.maximum(gone, np.maximum(np.clip(-3.5 - along, 0, 1), np.clip(across - 5.5, 0, 1) * np.clip(2.5 - along, 0, 1)) * (np.hypot(x - an[0], y - an[1]) < 34) * np.clip(gaussian_filter(bare[k][..., 3], .8) * 3, 0, 1))
    which = np.where(dist['near'][1] + 9 * (dist['near'][0] < -3) <= dist['far'][1] + 9 * (dist['far'][0] < -3), dist['near'][0], dist['far'][0]); c = np.tile(H.hx(q['sock']), (HH, W, 1))
    if q.get('stripe'): z = (which + 13) / PX + .055; t = H.sm((np.sin(z * 2 * np.pi / .062) + .10) / .5 + .3)[..., None]; c = c * (1 - t) + H.hx(q['stripe']) * t
    sock = np.clip(c ** 2.2 * skin ** 2.2 / SKIN ** 2.2, 0, 1) ** (1 / 2.2) * a[..., None]                                  # the light that fell on her skin, on the stocking instead
    out = body.copy(); out[..., :3] = np.where(leg[..., None], sock, body[..., :3]); out *= (1 - gone * leg)[..., None]
    for k in ('far', 'near'):
        im = shoe[k].copy(); b = bare[k][..., 3] > .5; f = bare[k][..., :3][b]; light = float(np.clip((f @ [.3, .5, .2]).mean() / LIT, .55, 1.05)) if b.sum() > 12 else .72; im[..., :3] *= light
        if k == 'far': al, ac = dist['near']; front = (al > -4) & (al < 60) & (ac < 11) & leg & (bare['far'][..., 3] < .4) & (a > .3); im *= 1 - gaussian_filter(front * 1., .6)[..., None]
        al, ac = dist[k]; shin = out * (np.clip(al + 3.5, 0, 1) * np.clip(9 - al, 0, 1) * (ac < np.where(al > 1, 9, 5)) * leg * (gaussian_filter(bare[k][..., 3], .6) > .3))[..., None]
        out = lay(shin, lay(im, out))                           # her shin goes on over the edge of the foot below it
    return out


def pack(style, *sheets):
    dest = GIRL + 'shoes/' + style + '/'; os.makedirs(dest, exist_ok=True)
    for sheet in sheets:
        feet = {k: pre(load(GIRL + f'feet/{sheet}_{k}.png')) for k in ('near', 'far')}; F = frames(sheet); on = shoes(style, sheet, F); big = np.zeros((HH * 8, W * 8, 4)); bare = bare_legs(sheet, F, feet)
        for j, marks in F.items(): s = np.s_[j // 8 * HH:(j // 8 + 1) * HH, j % 8 * W:(j % 8 + 1) * W]; big[s] = cell(style, bare[j], {k: v[s] for k, v in feet.items()}, marks, on[j])
        Image.fromarray(straight(big)).save(dest + sheet + '_shoes.png', optimize=True); print(style, sheet, flush=True)


def legs(*sheets):
    from scipy.ndimage import binary_dilation
    for sheet in sheets:
        feet = {k: pre(load(GIRL + f'feet/{sheet}_{k}.png')) for k in ('near', 'far')}; F = frames(sheet); big = np.zeros((HH * 8, W * 8), 'uint8')
        for j, b in bare_legs(sheet, F, feet).items(): big[j // 8 * HH:(j // 8 + 1) * HH, j % 8 * W:(j % 8 + 1) * W] = binary_dilation(b[..., 3] > .02, np.ones((3, 3))) * 255
        Image.fromarray(big).save(GIRL + f'shoes/{sheet}_legs.png', optimize=True); print('legs', sheet, flush=True)


if __name__ == '__main__': dict(render=render, pack=pack, legs=legs)[sys.argv[1]](*sys.argv[2:])
