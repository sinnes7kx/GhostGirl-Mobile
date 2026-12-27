"""Sprite sheets: 8 x 8 cells, one picture per layer (body, dress, hair, front), all cells aligned.

sheets.py render SHEET PART/OF [CELLS]   renders the cells of one sheet into GG_WORK/cells
sheets.py pack                   writes art/player/girl/*.png and player/ghost_girl_sheets.gd
`front` is a half-size mask of everything nearer than her palm: any hook she holds is hidden there.
The body stops shortly under the dress, so there is no undressed layer.
GG_OUTFIT=patchwork (see outfits.py) makes the full set for another dress, in girl/patchwork/.
GG_HAIR=pigtails makes one extra layer, `tie`, that goes over her hair with any dress, in girl/hair/pigtails/."""
import os, sys, json
import numpy as np
from PIL import Image
import animate as A, acting, scene
import motion as M
from motion import sm
from scipy.ndimage import gaussian_filter, binary_dilation
W, H, X0, Y0, PX, SS = 200, 256, 76, 250, 144, 2      # cell, her feet in it, pixels per unit, oversampling
WORLD = 62                                                       # game pixels per unit
HAIR = os.environ.get('GG_HAIR', ''); SET = '/'.join(q for q in ('hair' if HAIR else '', HAIR or A.OUTFIT) if q)          # default girl, another dress, or something tied into her hair
OUT = A.W + 'cells' + ('_' + SET.replace('/', '_') if SET else '') + '/'; ART = '/art/player/girl/' + (SET + '/' if SET else ''); ROOT = os.path.abspath(os.path.dirname(os.path.abspath(__file__)) + '/../../..')
HOLD = .8


def holds(name):                                                 # how closed the hand with the hook is in clips that do not say so
    T = A.CLIPS[name][1]
    return dict(idle=lambda t: HOLD, run=lambda t: HOLD, walk=lambda t: HOLD, jump=lambda t: HOLD * (1 - sm((t - 1.2) / .25) + sm((t - T + .3) / .25)), fall=lambda t: HOLD, release=lambda t: HOLD * sm((t - .25) / .2),
                nails=lambda t: HOLD * (1 - sm(t / .25) + sm((t - T + .3) / .25)), spell=lambda t: HOLD * sm((t - T + .3) / .25), throw=lambda t: HOLD * sm((t - T + .3) / .25)).get(name)


# animation in the game: clip, first and last moment, cells placed by movement, loop, hook in hand; then cells in all and the last moment the game shows
SHEETS = dict(
    idle=[('hook_idle', 'idle', 0, None, 64, True, True)],
    nails=[('idle_nails', 'nails', 0, None, 64, False, False)],
    walk=[('hook_walk', 'run', 0, None, 32, True, True), ('stroll', 'walk', 0, None, 32, True, True)],
    air=[('hook_jump', 'jump', .13, 1.2, 40, False, True, 64)], fall=[('fall', 'fall', 0, None, 54, True, True)],
    calm=[('land_tidy', 'jump', 1.2, None, 40, False, False), ('object_rest', 'carry_idle', 0, None, 24, True, False)],
    swing=[('hook_swing', 'swing', 0, None, 40, False, True, 64)], hook=[('hook_use', 'hook', 0, None, 32, False, True, 64)],
    aerial=[('hook_air', 'airhook', 0, None, 32, False, True, 36, .56), ('hook_release', 'release', 0, None, 24, False, True, 28, .65)],
    magic=[('spell_cast', 'spell', .30, None, 40, False, False, 64)], throw=[('object_throw', 'throw', 0, None, 32, False, False, 64)],
    carry=[('object_carry', 'carry', 0, None, 32, True, False), ('object_pickup', 'pickup', .20, None, 24, False, False, 32)])
# How much slower (above 1) or faster than the clip the game shows it, up to each moment; the in-between cells go where she would hold still on screen.
PACE = dict(hook_use=[(.27, .55), (.86, 1), (9, .8)], hook_air=[(.24, .62), (9, 1)], hook_release=[(9, .67)], hook_jump=[(.34, 1.37), (.72, .92), (9, .75)], object_pickup=[(9, .45)])


def act(name, clip, a, b, n, loop, full=0, cut=None):
    """Simulates a clip and picks n moments: evenly in a loop, else closer together where she moves fast.
    With `full`, the longest waits on screen are then halved, down to 1/120 s, until there are that many."""
    fn, T, k = A.CLIPS[clip]; g = holds(clip)
    if g:
        old = fn
        def fn(t):
            p = old(t); p['arms'] = [p['arms'][0], {**p['arms'][1], 'grip': max(p['arms'][1].get('grip', 0.), g(t % T if loop else t))}]; return p
        for q in ('T', 'loop', 'prop', 'hop'):
            if hasattr(old, q): setattr(fn, q, getattr(old, q))
    A.CLIPS[clip] = (fn, T, n if loop else k); girl, P, st = A.loop(clip) if loop else A.once(clip, 120); A.CLIPS[clip] = (old if g else fn, T, k)
    if loop: return girl, P, st, [i * T / n for i in range(n)], T
    fine = P, st; P, st = P[1::2], st[1::2]; b = T if b is None else b; lo, hi = round(a * 60), min(len(P), round(b * 60)) - 1
    pt = np.array([np.r_[np.ravel(P[i]['hands']), P[i]['head'][0], P[i]['head'][1].apply([0, -.2, 0]), P[i]['blink'] * .3, *(np.ravel(c[-1][::4]) * .15 for c in st[i])] for i in range(lo, hi + 1)]); d = np.linalg.norm(np.diff(pt, axis=0), axis=1)
    w = np.r_[0, np.cumsum(np.sqrt(d / d.mean()) + .30)]; ix = np.interp(np.linspace(0, w[-1], n), w, np.arange(len(w))).round().astype(int) + lo
    for i in range(1, n): ix[i] = max(ix[i], ix[i - 1] + 1)
    for i in range(n - 1, 0, -1): ix[i] = min(ix[i], hi - (n - 1 - i)); ix[i - 1] = min(ix[i - 1], ix[i] - 1)
    ix = [2 * int(i) + 1 for i in ix]; at = lambda i: (i - 1) / 120 - a; slow = lambda t: next(p for e, p in PACE.get(name, [(99, 1)]) if t < e); end = cut or b - a; ix = [i for i in ix if at(i) < end - .001]
    while len(ix) < full:
        wait = [(y - x) * slow((at(x) + at(y)) / 2) * (y - x > 1) for x, y in zip(ix, ix[1:] + [round((end + a) * 120)])]; w = int(np.argmax(wait))
        if wait[w] <= 0: break
        y = ix[w + 1] if w + 1 < len(ix) else round((end + a) * 120); ix.insert(w + 1, (ix[w] + y) // 2)
    P, st = fine; return girl, [P[i] for i in ix], [st[i] for i in ix], [float(at(i)) for i in ix], end


KIND = dict(top='dress', tier='dress', belt='dress', skirt='dress', hem='dress', hair='hair', tail='tie')


def cell(girl, o, st, out):
    import bpy
    for q in list(bpy.data.objects):
        if q.type == 'MESH': me = q.data; bpy.data.objects.remove(q); bpy.data.meshes.remove(me)
    obs = [(scene.mesh(n, v, f, c), KIND.get(n, 'body')) for n, (v, f, c) in girl.shape(o, st).items()]
    cam, at, R, _ = A.view(o, -55); at = (at[0] + R[0] * (W / 2 - X0) / PX, at[1] + R[1] * (W / 2 - X0) / PX, M.FLOOR + (Y0 - H / 2) / PX); scene.lights(np.radians(cam + 55)); s = bpy.context.scene

    def shot(tag, show, hold=(), near=None, spp=5, clean=True):
        for ob, k in obs: ob.visible_camera = k in show or k in hold; ob.is_holdout = k in hold
        s.cycles.max_bounces = 3 if clean else 0; s.cycles.samples = spp; s.cycles.use_denoising = clean; scene.shot(out + tag + '.png', at, H / PX, cam, W * SS, H * SS, near=near)
        return np.asarray(Image.open(out + tag + '.png').convert('RGBA')).astype(float) / 255
    if HAIR: shot('tie', ['tie'], ['body', 'dress', 'hair'], spp=8); return
    shot('b', ['body']); shot('bd', ['body', 'dress']); shot('all', ['body', 'dress', 'hair']); shot('md', ['dress'], ['body'], spp=8, clean=False); shot('mh', ['hair'], ['body', 'dress'], spp=8, clean=False)
    if o['curl'][1] > .3: shot('front', ['body', 'dress', 'hair'], near=o['grip'][1][0], spp=4, clean=False)


def pre(a): return np.concatenate([a[..., :3] * a[..., 3:], a[..., 3:]], -1)


def half(a): h, w = a.shape[:2]; return a.reshape(h // SS, SS, w // SS, SS, -1).mean((1, 3))


def tuck(low, full, mask, cover=0.):
    """Lets a layer run on under the edge of the one above it, so that no edge shows a gap or the other's colour."""
    need = np.clip(1 - (1 - full[..., 3]) / np.maximum(1 - mask, 1e-3), 0, 1); a = low[..., 3]; go = (mask > .01) & (mask < .97) & (a > .02) & (1 - (1 - a) * (1 - cover) < need - .005); b = np.where(go, need, a)
    return np.concatenate([low[..., :3] / np.maximum(a, 1e-3)[..., None] * b[..., None], b[..., None]], -1)


def over(full, below, mask):
    """The layer that, laid over `below`, gives `full` wherever `mask` says it is seen, in its own colour at the edges."""
    a = np.where(mask > .01, mask, 0); c = (full - below * (1 - a[..., None]))[..., :3] / np.maximum(a, 1e-3)[..., None]; solid = (a > .97)[..., None]; own = np.zeros_like(c); w = np.zeros_like(c[..., :1])
    for r in (.8, 1.6, 3.): f = gaussian_filter(solid * 1., (r, r, 0)); k = (w == 0) & (f > .02); own = np.where(k, gaussian_filter(np.where(solid, full[..., :3], 0), (r, r, 0)) / np.maximum(f, 1e-6), own); w = np.where(k, 1, w)
    t = np.clip((a[..., None] - .80) / .2, 0, 1) * (w > 0) + (w == 0); return np.concatenate([np.clip(np.clip(c, 0, 1) * t + own * (1 - t), 0, 1) * a[..., None], a[..., None]], -1)


def straight(a): q = a.copy(); q[..., :3] = np.where(a[..., 3:] > 1e-4, a[..., :3] / np.maximum(a[..., 3:], 1e-4), 0); return (np.clip(q, 0, 1) * 255 + .5).astype('uint8')


def layers(path): return compose(lambda t: half(pre(np.asarray(Image.open(path + t + '.png').convert('RGBA')).astype(float) / 255)), os.path.exists(path + 'front.png'))


def compose(r, fist):
    """Cuts the pictures of one cell into layers. r: tag -> picture, premultiplied, in cell size; fist: whether there is a `front`."""
    b, bd, al = r('b'), r('bd'), r('all')
    md, mh = r('md')[..., 3], r('mh')[..., 3]; b = tuck(b, bd, md); dr = over(bd, b, md); near = binary_dilation(dr[..., 3] < .98, iterations=9); b = b * near[..., None]; dr = tuck(dr, al, mh, 0.); b = tuck(b, al, mh, dr[..., 3])
    below = dr + b * (1 - dr[..., 3:]); hair = over(al, below, mh); got = hair + below * (1 - hair[..., 3:]); out = dict(body=b, dress=dr, hair=hair)
    f = r('front')[..., 3] if fist else np.zeros((H, W)); out['front'] = f.reshape(H // 2, 2, W // 2, 2).mean((1, 3)); return out, float(np.abs(got - al).mean((0, 1)).max()), float(np.abs(got - al).max())


def cells(name): return sum(len(q['points']) for q in json.load(open(A.W + 'cells/' + name + '.json')))


def sheet(name):
    """Puts the cells of one sheet together, one picture per layer."""
    if HAIR:
        big = np.zeros((H * 8, W * 8, 4))
        for j in range(cells(name)): y, x = j // 8, j % 8; big[y * H:(y + 1) * H, x * W:(x + 1) * W] = half(pre(np.asarray(Image.open(OUT + f'{name}_{j:02d}_tie.png').convert('RGBA')).astype(float) / 255))
        Image.fromarray(straight(big)).save(ROOT + ART + name + '_tie.png', optimize=True); return name, 0
    big = {k: np.zeros((H * 8, W * 8, 4)) for k in ('body', 'dress', 'hair')}; front = np.zeros((H * 4, W * 4)); worst = 0
    for j in range(cells(name)):
        L, e, m = layers(OUT + f'{name}_{j:02d}_'); worst = max(worst, e); y, x = j // 8, j % 8; front[y * H // 2:(y + 1) * H // 2, x * W // 2:(x + 1) * W // 2] = L['front']
        for k in big: big[k][y * H:(y + 1) * H, x * W:(x + 1) * W] = L[k]
    art = ROOT + ART + name
    for k in big: Image.fromarray(straight(big[k])).save(f'{art}_{k}.png', optimize=True)
    if front.max() > .1: Image.fromarray((front.clip(0, 1) * 255 + .5).astype('uint8')).save(art + '_front.png', optimize=True)
    return name, round(worst, 4)


if __name__ == '__main__':
    if sys.argv[1] == 'render':
        name = sys.argv[2]; i, n = map(int, sys.argv[3].split('/')); only = [int(x) for x in sys.argv[4].split(',') if x] if len(sys.argv) > 4 else None; os.makedirs(OUT, exist_ok=True)
        jobs = []; info = []
        for anim, clip, a, b, k, loop, hook, *more in SHEETS[name]:
            g, P, st, t, T = act(anim, clip, a, b, k, loop, *more); pts = [A.anchors(o, *A.view(o, -55)[2:]) for o in P]; info.append(dict(name=anim, start=len(jobs), time=t, length=T, loop=loop, hook=hook, points=pts)); jobs += [(g, o, s) for o, s in zip(P, st)]
        if i == 0: json.dump(info, open(OUT + name + '.json', 'w'))
        if only == []: sys.exit()
        import bpy; s = scene.start(); s.render.use_persistent_data = True; s.render.threads_mode = 'FIXED'; s.render.threads = max(1, os.cpu_count() // n)
        for j in list(range(len(jobs)) if only is None else only)[i::n]: cell(*jobs[j], OUT + f'{name}_{j:02d}_')
    else:
        from multiprocessing import Pool
        art = ROOT + ART; os.makedirs(art, exist_ok=True); clips = {}; todo = sys.argv[2:] or list(SHEETS)
        for name in () if SET else SHEETS:                        # timing and points are the same whatever she wears
            for q in json.load(open(OUT + name + '.json')):
                P = q['points']; r = lambda *v: [round(x, 3) for x in v]; xy = lambda p: r(p[0] * WORLD, -p[1] * WORLD)
                clips[q['name']] = dict(sheet=name, start=q['start'], count=len(P), length=round(q['length'], 4), loop=q['loop'], time=r(*q['time']), hands=sum((xy((np.array(p['hands'][0]) + p['hands'][1]) / 2) for p in P), []), grip=sum((xy(p['grip'][1][0]) + r(-p['grip'][1][1], p['grip'][1][2]) for p in P), []),
                                        head=sum((xy(p['head']) + r(p['head_lean']) for p in P), []), back=sum((xy(p['back']) + r(p['back_lean']) for p in P), []))
        if not SET:
            with open(ROOT + '/player/ghost_girl_sheets.gd', 'w') as f:
                f.write('extends RefCounted\n## Written by tools/character/full_model/sheets.py; do not edit by hand.\n## Positions are world pixels from her feet while she faces right, y down; angles in radians.\n'
                        f'const CELL := Vector2({W}, {H})\nconst ORIGIN := Vector2({X0}, {Y0})\nconst SCALE := {WORLD / PX:.5f}\n'
                        '## time: when each cell starts. hands: x, y between her palms. grip: x, y, angle and closing of the hand\n## that holds the hook. head and back: x, y, lean.\nconst CLIPS := ' + json.dumps(clips).replace('"loop": true', '"loop":true').replace('}, "', '},\n"') + '\n')
        if todo != ['none']:
            with Pool() as pool: print(pool.map(sheet, todo))
