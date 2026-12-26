"""Cosmetics for Ghost Girl from small recipe files: sprite sheets and snapshots in minutes. See README.md.

cosmetics.py check RECIPE...                 says what is wrong with a recipe, or `ok`
cosmetics.py make RECIPE... [--preview] [--install] [--jobs N]
cosmetics.py watch FOLDER [--install]        makes every recipe that is dropped into FOLDER/inbox
cosmetics.py kit save|load FILE.zip          her working files, to take to another computer
cosmetics.py game-dress patchwork [--install]     a finished dress of outfits.py again, without a recipe

--preview: only the snapshots, in seconds. --install: also puts the sheets into art/player/girl.
--hair-shadow: let her long hair shade body and dress, as in the first sheets; without it any hairstyle fits."""
import os, sys, json, time, types, glob, pickle, hashlib, argparse, zipfile, shutil
for _k in ('OPENBLAS_NUM_THREADS', 'OMP_NUM_THREADS', 'MKL_NUM_THREADS'): os.environ.setdefault(_k, '1')      # one process per core does it better
HERE = os.path.dirname(os.path.abspath(__file__)); WORK = os.environ.setdefault('GG_WORK', os.path.join(os.path.expanduser('~'), 'ghostgirl_studio')).rstrip('/\\') + '/'
os.makedirs(WORK, exist_ok=True); sys.path[:0] = [HERE, os.path.join(HERE, '..', 'full_model')]; sys.modules.setdefault('scene', types.ModuleType('scene'))      # Blender is not needed here
import numpy as np
from PIL import Image
import recipes, snap
ROOT = os.path.abspath(HERE + '/../../..'); GIRL = ROOT + '/art/player/girl/'; CACHE = WORK + 'studio/'
KIT = ('lite.npz', 'outfit_*.npz', 'hair/body.npz', 'shoe.npz'); NEED = dict(dress='lite.npz', hair='hair/body.npz', shoes='shoe.npz')
TURNS = (('game', -55), ('front', 0), ('side', 90), ('back', 180))                 # the fixed angles of the turnaround


def game():
    t = open(ROOT + '/player/ghost_girl_sheets.gd', encoding='utf-8').read(); t = t[t.index('const CLIPS := ') + 15:]; return json.loads(t[:t.rindex('}') + 1])
CLIPS = game(); SHEETS = list(dict.fromkeys(c['sheet'] for c in CLIPS.values()))


# ---------------------------------------------------------------------------- her, in every worker once
class Her: pass
her = Her(); her.girls = {}; her.hairs = {}; her.poses = {}


def tools():
    """The modules of full_model, without its Blender parts. hair_on moves GG_WORK for itself, so the order matters."""
    if hasattr(her, 'M'): return her
    import motion, trace; her.M, her.trace = motion, trace; her.body = os.path.exists(WORK + 'hair/body.npz')
    import heels, outfits; her.heels, her.outfits = heels, outfits
    if os.path.exists(WORK + 'lite.npz'): import sheets; her.S = sheets
    import hair_on, animate; os.environ['GG_WORK'] = WORK; her.H, her.A = hair_on, animate
    if not hasattr(her, 'S'): import sheets; her.S = sheets
    return her


def girl(look):
    """Her with one dress on. look: a recipe, or the name of a finished outfit ('' for the white dress)."""
    key = json.dumps(look, sort_keys=True)
    if key not in her.girls:
        A = tools().A; lite = dict(np.load(WORK + 'lite.npz')); old = lambda n: dict(np.load(WORK + f'outfit_{n}.npz')) if n not in ('', 'white') else None
        if isinstance(look, str): lite.update(old(look) or {})
        else: lite.update(recipes.dress(look, lite, old(look.get('from', 'white'))))
        if len(her.girls) > 3: her.girls.clear()
        her.girls[key] = lite, A
        A.D.clear(); A.D.update(lite); her.girls[key] = lite, A.Girl()
    lite, g = her.girls[key]; her.A.D.clear(); her.A.D.update(lite); return g


def wig(style):
    if style not in her.hairs: B = dict(np.load(WORK + 'hair/body.npz')); her.hairs[style] = tools().H.Hair(style, B), B
    return her.hairs[style]


# ---------------------------------------------------------------------------- the moves: solved once, kept on disk
def stamp(what):
    """Changes when anything that moves her changes, so old poses are never used again."""
    h = hashlib.sha256(json.dumps([CLIPS[c]['time'] for c in CLIPS]).encode()); F = os.path.join(HERE, '..', 'full_model')
    for n in ('motion.py', 'acting.py', 'animate.py', 'sheets.py') + (('hair_on.py', 'hairdo.py') if what else ()): h.update(open(os.path.join(F, n), 'rb').read())
    if what: h.update(open(WORK + 'hair/body.npz', 'rb').read())
    else: q = np.load(WORK + 'lite.npz'); h.update(q['skirt'].tobytes()); h.update(q['hair_v'].tobytes())
    return (what or 'girl') + '_' + h.hexdigest()[:12]


def solve(job):
    """One animation with settled cloth and hair, at exactly the moments the game shows."""
    folder, style, name = job; path = f'{folder}/{name}.pkl'; clip = CLIPS[name]; T = tools()
    if style: P, st = T.H.act(name, clip, wig(style)[0])
    else:
        girl(''); kind, a, loop, n = next((q[1], q[2], q[5], q[4]) for s in T.S.SHEETS.values() for q in s if q[0] == name)
        old = T.A.CLIPS[kind]; fn = grip(old[0], T.S.holds(kind), old[1], loop); T.A.CLIPS[kind] = (fn, old[1], n if loop else old[2]); _, P, st = T.A.loop(kind) if loop else T.A.once(kind, 120); T.A.CLIPS[kind] = old
        if not loop: ix = [round((t + a) * 120) + 1 for t in clip['time']]; P, st = [P[i] for i in ix], [st[i] for i in ix]
    miss = float(T.H.off(P, clip).max())
    with open(path + f'.{os.getpid()}', 'wb') as f: pickle.dump((P, st), f)
    os.replace(path + f'.{os.getpid()}', path); return name, miss


def grip(old, hold, T, loop):                                   # her hand stays closed around the hook, as in sheets.act
    if not hold: return old
    def fn(t): p = old(t); p['arms'] = [p['arms'][0], {**p['arms'][1], 'grip': max(p['arms'][1].get('grip', 0.), hold(t % T if loop else t))}]; return p
    for q in ('T', 'loop', 'prop', 'hop'):
        if hasattr(old, q): setattr(fn, q, getattr(old, q))
    return fn


def pose(folder, name, i):
    if (folder, name) not in her.poses: her.poses[folder, name] = pickle.load(open(f'{folder}/{name}.pkl', 'rb'))
    P, st = her.poses[folder, name]; return P[i], st[i]


# ---------------------------------------------------------------------------- one picture
def eye(o, yaw=-55, zoom=1):
    S, M = her.S, her.M; cam, at, R, _ = her.A.view(o, yaw)
    if yaw == -55: at = (at[0] + R[0] * (S.W / 2 - S.X0) / S.PX, at[1] + R[1] * (S.W / 2 - S.X0) / S.PX, M.FLOOR + (S.Y0 - S.H / 2) / S.PX)
    else: at = (0, .06, M.FLOOR + (S.Y0 - S.H / 2) / S.PX)
    return dict(at=at, scale=S.H / S.PX, yaw=cam, w=S.W * 2 * zoom, h=S.H * 2 * zoom, turn=np.radians(cam + 55))


def paint(job):
    kind, look, name, i, opt = job; T = tools(); S, tr = T.S, T.trace; small = lambda im: S.half(S.pre(im)); u8 = S.straight; turn = opt.get('yaw')
    if kind == 'shoes': return job, shoe(look, name, i)
    if kind == 'dress' or look.get('style') == 'long':
        g = girl(look if kind == 'dress' else ''); o, st = pose(opt['poses'], name, i); m = g.shape(o, st)
        if kind == 'hair': v, f, c = m['hair']; m['hair'] = v, f, recipes.tint(c, look['color']) if 'color' in look else c
        parts = [dict(v=v, f=f, c=c, group=S.KIND.get(n, 'body')) for n, (v, f, c) in m.items()]; hair = [p for p in parts if p['group'] == 'hair']
    else:
        h, B = wig(look['style']); o, st = pose(opt['poses'], name, i); J, R = o['head']; up = B['f'][(B['v'][B['f']][:, :, 2] > -.35).any(1)]; grey = lambda v: np.full((len(v), 3), .85); c = recipes.tint(h.c, look['color']) if 'color' in look else h.c
        parts = [dict(v=T.H.body(o, B), f=up, c=grey(B['v']), group='body'), dict(v=J + R.apply(B['head'] - T.M.NECK), f=B['hf'], c=grey(B['head']), group='body'), dict(v=h.shape(o, st), f=h.f, c=c, group='hair')]
    if turn is not None:
        r = tr.Stage(parts).shoot(dict(all=(('body', 'dress', 'hair') if kind == 'dress' else ('body', 'hair'), ())), **eye(o, turn, 1))['all']; return job, dict(all=(r * 255 + .5).astype('uint8'))
    if kind == 'hair': return job, dict(hair=u8(small(tr.Stage(parts).shoot(dict(h=(('hair',), ('body', 'dress'))), **eye(o))['h'])))
    fist = o['curl'][1] > .3; whole = tr.Stage(parts); all_ = dict(all=(('body', 'dress', 'hair'), ())); top = dict(mh=(('hair',), ('body', 'dress'))); low = dict(bd=(('body', 'dress'), ()), md=(('dress',), ('body',)), b=(('body',), ())); e = eye(o)
    front = dict(front=(('body', 'dress', 'hair'), ())) if fist else {}; near = dict(near=o['grip'][1][0], extra=('front',)) if fist else {}
    if opt.get('shadow'): r = whole.shoot({**all_, **low, **top, **front}, masks=('md', 'mh'), fringe=dict(b='md'), **near, **e)
    else: r = whole.shoot({**all_, **top, **front}, masks=('mh',), **near, **e); r.update(tr.Stage([p for p in parts if p['group'] != 'hair']).shoot(low, masks=('md',), fringe=dict(b='md'), **e))
    L, _, _ = S.compose(lambda k: small(r[k]), fist); out = {k: u8(L[k]) for k in ('body', 'dress', 'hair')}; out['front'] = (L['front'].clip(0, 1) * 255 + .5).astype('uint8'); return job, out


def style_of(look):
    """The four shoes know their seams and bows by name, so a recipe borrows the name of the pair it starts from."""
    base = look.get('style', 'ivory'); T = tools().heels
    if not hasattr(her, 'styles'): her.styles = dict(T.STYLES)
    T.STYLES[base] = recipes.shoe_style(look, her.styles[base]); return base


def shoe(look, sheet, k):
    """One foot in one pose, as heels_on.render draws it."""
    import heels_on as O; H = her.heels; base = style_of(look); key = json.dumps(look, sort_keys=True)
    if getattr(her, 'shoe', (0,))[0] != key: d = np.load(WORK + 'shoe.npz'); pin = d['ankle'] - [0, 0, .014]; her.shoe = key, [(v - pin, f[(v[f][:, :, 2] < d['ankle'][2] - .002).all(1)] if n == 'sock' else f, np.clip(c, 0, 1), q) for n, v, f, c, q in H.pieces(base)]
    near = np.array([1, 1, 1.]) if k[0] == 'near' else np.array([-1, 1, 1.]); parts = lambda R: [dict(v=(v * near) @ R.T, f=f if near[0] > 0 else f[:, ::-1], c=c, group='shoe', kind=q) for v, f, c, q in her.shoe[1]]
    if k[1] == 'turn': r = her.trace.Stage(parts(np.eye(3))).shoot(dict(s=(('shoe',), ())), at=(0, -.035, -.005), scale=.26, yaw=k[2], w=512, h=512, turn=np.radians(k[2] + 55), pitch=.3); return dict(all=(r['s'] * 255 + .5).astype('uint8'))
    if not hasattr(her, 'marks'): her.marks = {}
    if sheet not in her.marks: her.marks[sheet] = O.frames(sheet)
    a, t = her.marks[sheet][k[1]][k[0]]; off = a - np.floor(a); X = O.RIGHT; toward = np.array([np.sin(O.YAW), -np.cos(O.YAW), .05]); toward /= np.linalg.norm(toward); Y = np.cross(toward, X)
    n = O.BOX * O.SS; at = -(X * (off[0]) - Y * (off[1])) / O.PX; r = her.trace.Stage(parts(O.turn(a, t, k[0]))).shoot(dict(s=(('shoe',), ())), at=at, scale=O.BOX / O.PX, yaw=-55, w=n, h=n, smooth=False); return dict(shoe=(r['s'] * 255 + .5).astype('uint8'))


# ---------------------------------------------------------------------------- whole sets
def say(*a): print(*a, flush=True)


def make(looks, preview=False, install=False, jobs=None, shadow=False, out=None):
    """looks: recipes with an id. Returns id -> result; every set is written as soon as it is finished."""
    from concurrent.futures import ProcessPoolExecutor, as_completed
    t0 = time.time(); n = jobs or max(1, min(os.cpu_count() or 1, 16)); out = out or CACHE + 'out/'; result = {}; ready = []
    for r in looks:
        if r['kind'] == 'horns':
            import horns
            try: result[r['id']] = {**horns.make(r, out + r['id'] + '/', ROOT + '/art/parlour/', GIRL, CLIPS, TURNS, preview, install), 'catalog': horns.catalog(r)}; result[r['id']]['seconds'] = round(time.time() - t0, 1); say(f'{r["id"]}: horns after {time.time() - t0:.0f} s, {out}{r["id"]}/')
            except AssertionError as e: result[r['id']] = dict(ok=False, errors=[str(e)])
            continue
        need = NEED['dress' if r.get('style') == 'long' else r['kind']]; more = f'outfit_{r["from"]}.npz' if r.get('from', 'white') != 'white' and r['kind'] == 'dress' else need; gone = [q for q in {need, more} if not os.path.exists(WORK + q)]
        if gone and r['kind'] == 'shoes': shoes_mesh(); gone = []
        if gone: result[r['id']] = dict(ok=False, errors=[f'{WORK}{q} is missing: load the kit first (cosmetics.py kit load FILE.zip)' for q in gone]); continue
        ready.append(r)
    with ProcessPoolExecutor(n) as pool:
        folders = {}
        for style in {('' if r['kind'] == 'dress' or r.get('style') == 'long' else r['style']) for r in ready if r['kind'] != 'shoes'}:
            folders[style] = CACHE + 'poses/' + stamp(style); os.makedirs(folders[style], exist_ok=True); names = [c for c in CLIPS if not preview or c in dict(snap.POSES)]
            todo = [c for c in names if not os.path.exists(f'{folders[style]}/{c}.pkl')]
            if todo: say(f'solving {len(todo)} moves{" for " + style if style else ""}, only this once ...')
            for name, miss in pool.map(solve, [(folders[style], style, c) for c in sorted(todo, key=lambda c: -CLIPS[c]['length'])]):
                if miss > .15: os.remove(f'{folders[style]}/{name}.pkl'); raise SystemExit(f'{name}: her head is {miss:.2f} pixels from where the game expects it; player/ghost_girl_sheets.gd belongs to other moves')
        work = []
        for r in ready:
            poster = [(c, snap.frame(CLIPS[c], q) - CLIPS[c]['start']) for c, q in snap.POSES]; opt = dict(shadow=shadow); r_ = r.get('outfit', r)
            if r['kind'] == 'shoes':
                import heels_on as O
                cells = {(CLIPS[c]['sheet'], CLIPS[c]['start'] + i) for c, i in poster}
                for s in SHEETS: work += [('shoes', r_, s, (f, j), opt) for j in O.frames(s) for f in ('near', 'far') if not preview or (s, j) in cells]
                work += [('shoes', r_, 'turn', ('near', 'turn', y), opt) for _, y in TURNS]
            else:
                opt['poses'] = folders['' if r['kind'] == 'dress' or r['style'] == 'long' else r['style']]
                work += [(r['kind'], r_, c, i, opt) for c, i in (poster if preview else [(c, i) for c in CLIPS for i in range(CLIPS[c]['count'])])]; work += [(r['kind'], r_, 'hook_idle', 0, {**opt, 'yaw': y}) for _, y in TURNS]
        got = {r['id']: {} for r in ready}; left = {r['id']: 0 for r in ready}; owner = {json.dumps(r.get('outfit', r), sort_keys=True): r for r in ready}; futures = []
        for w in work: left[owner[json.dumps(w[1], sort_keys=True)]['id']] += 1; futures.append(pool.submit(paint, w))
        say(f'{len(work)} pictures for {len(ready)} look(s) on {n} cores ...'); beat = time.time()
        for k, f in enumerate(as_completed(futures)):
            (kind, look, name, i, opt), pics = f.result(); r = owner[json.dumps(look, sort_keys=True)]; key = ('turn', i[2] if kind == 'shoes' else opt['yaw']) if 'all' in pics else (name, i); got[r['id']][key] = pics; left[r['id']] -= 1
            if time.time() - beat > 15: beat = time.time(); say(f'  {k + 1}/{len(work)}, about {(time.time() - t0) / (k + 1) * (len(work) - k - 1):.0f} s left')
            if not left[r['id']]: result[r['id']] = finish(r, got.pop(r['id']), out + r['id'] + '/', preview, install, t0)
    fine = [q for q in (result[r['id']] for r in looks) if q['ok']]
    if len(fine) > 1: rows = [Image.open(q['snapshots'][0]) for q in fine]; path = out + 'gallery.png'; snap.strip(rows, columns=1).save(path); say('gallery:', path)
    return result


def shoes_mesh():
    import subprocess
    say('building her feet and the shoe, only this once ...'); F = os.path.join(HERE, '..', 'full_model')
    for a in (['feet.py'], ['heels.py', 'make']): subprocess.run([sys.executable, a[0], *a[1:]], cwd=F, check=True, stdout=subprocess.DEVNULL, env={**os.environ, 'GG_WORK': WORK.rstrip('/')})


def finish(r, pics, dest, preview, install, t0):
    """Puts the pictures of one look together: sheets, snapshots, and if asked for, into the game."""
    os.makedirs(dest, exist_ok=True); kind = r['kind']; home = {'dress': '', 'hair': 'hair/', 'shoes': 'shoes/'}[kind] + r['id'] + '/'; files = []
    if kind == 'shoes': files = shoe_sheets(r, pics, dest, preview)
    elif not preview:
        for s in SHEETS:
            big = {k: np.zeros((2048, 1600, 4), 'uint8') for k in (('body', 'dress', 'hair') if kind == 'dress' else ('hair',))}; front = np.zeros((1024, 800), 'uint8')
            for c, clip in CLIPS.items():
                if clip['sheet'] != s: continue
                for i in range(clip['count']):
                    j = clip['start'] + i; y, x = j // 8, j % 8; p = pics[c, i]
                    for k in big: big[k][y * 256:(y + 1) * 256, x * 200:(x + 1) * 200] = p[k]
                    if 'front' in p: front[y * 128:(y + 1) * 128, x * 100:(x + 1) * 100] = p['front']
            for k in big: Image.fromarray(big[k]).save(f'{dest}{s}_{k}.png', compress_level=7); files.append(f'{s}_{k}.png')
            if kind == 'dress' and front.max() > 25: Image.fromarray(front).save(f'{dest}{s}_front.png', compress_level=7); files.append(f'{s}_front.png')
    shots = snapshots(r, pics, dest, preview); placed = ''
    if install and not preview:
        placed = GIRL + home; os.makedirs(placed, exist_ok=True)
        for f in files: shutil.copyfile(dest + f, placed + f)
    if 'outfit' not in r: json.dump(r, open(dest + 'recipe.json', 'w'), indent=1)
    say(f'{r["id"]}: {"preview" if preview else str(len(files)) + " sheets"} after {time.time() - t0:.0f} s, {dest}'); return dict(ok=True, kind=kind, sheets=[dest + f for f in files], snapshots=shots, installed=placed, seconds=round(time.time() - t0, 1), catalog=catalog(r))


def catalog(r):
    """The line for autoload/cosmetics.gd."""
    name = r.get('name', r['id'].replace('_', ' ').title()); slot = dict(dress='dress', hair='hairstyle', shoes='shoes')[r['kind']]; field = dict(dress='outfit', hair='hair', shoes='shoes')[r['kind']]
    return f'{{"id": {json.dumps(slot.replace("style", "") + "_" + r["id"])}, "name": {json.dumps(name)}, "slot": "{slot}", "tier": Tier.LACE, "{field}": "{r["id"]}",\n\t"tints": [["Original","ffffff"]], "sku": ""}},'


def shoe_sheets(r, pics, dest, preview):
    """The feet into heels_on's own pictures, then its own packing, but written to `dest` instead of the game."""
    import heels_on as O; base = style_of(r); O.OUT = dest + 'feet/'; os.makedirs(O.OUT, exist_ok=True); n = O.BOX * O.SS; files = []; stage = dest + 'pack/'; real, load = O.GIRL, O.load
    for s in SHEETS:
        for f in ('near', 'far'):
            big = np.zeros((8 * n, 8 * n, 4), 'uint8')
            for (name, k), p in pics.items():
                if name == s and k[0] == f: j = k[1]; big[j // 8 * n:(j // 8 + 1) * n, j % 8 * n:(j % 8 + 1) * n] = p['shoe']
            if big.any(): Image.fromarray(big).save(f'{O.OUT}{base}_{s}_{f}.png', compress_level=1)
    O.GIRL = stage; O.load = lambda p: load(p if os.path.exists(p) else p.replace(stage, real)); frames = O.frames
    if preview: O.frames = lambda s: {j: m for j, m in frames(s).items() if (s, ('near', j)) in pics}
    if hasattr(O, 'DRESS'): was = O.DRESS[base]; O.DRESS[base] = ''
    try:
        for s in SHEETS:
            if not O.frames(s): continue
            O.pack(base, s)
            for p in glob.glob(f'{stage}shoes/{base}/{s}_*.png'): f = os.path.basename(p); os.replace(p, dest + f); files.append(f)
    finally:
        O.GIRL, O.load, O.frames = real, load, frames
        if hasattr(O, 'DRESS'): O.DRESS[base] = was
    shutil.rmtree(stage, ignore_errors=True); shutil.rmtree(O.OUT, ignore_errors=True); return files


def snapshots(r, pics, dest, preview):
    """poses.png with the painted light of the game, turn.png from four fixed angles, run.gif."""
    kind = r['kind']; shots = []; sheet = lambda p: Image.open(p)
    def dressed(c, i):
        clip = CLIPS[c]; j = clip['start'] + i; s = clip['sheet']; own = lambda k: snap.cut(sheet(f'{GIRL}{s}_{k}.png'), j); new = lambda k: pics[c, i][k].astype(float) / 255
        if kind == 'dress': return snap.light(new('body'), new('dress'), new('hair'))
        if kind == 'hair': return snap.light(own('body'), own('dress'), new('hair'))
        shoes = [k for k in ('shoes', 'body') if os.path.exists(f'{dest}{s}_{k}.png')][0]; b = snap.cut(sheet(f'{dest}{s}_{shoes}.png'), j)
        if shoes == 'shoes': o = own('body'); y = np.mgrid[:256, :200][0]; o[..., 3] *= 1 - ((b[..., 3] > 0) & (y > 130)); b = snap.over(b, o)
        return snap.light(b, own('dress'), own('hair'))
    title = f'{r.get("name", r["id"])}  ({r["kind"]})'; cells = [snap.picture(dressed(c, snap.frame(CLIPS[c], q) - CLIPS[c]['start'])) for c, q in snap.POSES]; snap.strip(cells, title).save(dest + 'poses.png'); shots.append(dest + 'poses.png')
    turn = []
    for _, y in TURNS: q = pics['turn', y]['all'].astype(float) / 255; turn.append(Image.fromarray(((q[..., :3] * q[..., 3:] + snap.BACK * (1 - q[..., 3:])).clip(0, 1) * 255 + .5).astype('uint8')))
    snap.strip(turn, title).save(dest + 'turn.png'); shots.append(dest + 'turn.png')
    if not preview: clip = CLIPS['hook_walk']; snap.gif([snap.picture(dressed('hook_walk', i)) for i in range(0, clip['count'], 2)], clip['length'], dest + 'run.gif'); shots.append(dest + 'run.gif')
    return shots


# ---------------------------------------------------------------------------- the command line
def read(path):
    """(recipes, errors) of a file that holds one recipe or a list."""
    try: q = json.load(open(path, encoding='utf-8-sig'))
    except (OSError, ValueError) as e: return [], [f'{path}: not readable as JSON: {e}']
    q = q if isinstance(q, list) else [q]; bad = [f'{path}{f" #{i + 1}" if len(q) > 1 else ""}: {e}' for i, r in enumerate(q) for e in recipes.problems(r)]; return ([], bad) if bad else (q, [])


def whole(r): return {**dict(dress={'from': 'white'}, hair={'style': 'long'}, shoes={'style': 'ivory'}, horns={'style': 'imp'})[r['kind']], **r}


def gather(paths):
    looks, bad = [], []
    for p in paths: a, b = read(p); looks += map(whole, a); bad += b
    ids = [r['id'] for r in looks]; bad += [f'"{i}" is used twice' for i in dict.fromkeys(ids) if ids.count(i) > 1]; return looks, bad


def watch(folder, opt):
    """inbox/NAME.json -> done/NAME.json, or failed/NAME.json, and results/NAME.json with the outcome. One batch at a time."""
    q = {k: os.path.join(folder, k) for k in ('inbox', 'done', 'failed', 'results')}; [os.makedirs(p, exist_ok=True) for p in q.values()]; say('watching', q['inbox'], '(Ctrl+C stops)')
    while True:
        new = [p for p in sorted(glob.glob(q['inbox'] + '/*.json')) if time.time() - os.path.getmtime(p) > 1]; batch = {}; answer = {}; ids = set()
        for p in new:
            looks, bad = gather([p]); bad += [f'"{r["id"]}" is already in this batch' for r in looks if r['id'] in ids]
            if bad: answer[p] = dict(ok=False, errors=bad)
            else: batch[p] = looks; ids |= {r['id'] for r in looks}
        if batch:
            try: res = make([r for l in batch.values() for r in l], **opt)
            except (Exception, SystemExit) as e: res = {r['id']: dict(ok=False, errors=[f'{type(e).__name__}: {e}']) for l in batch.values() for r in l}
            for p, l in batch.items(): each = {r['id']: res[r['id']] for r in l}; answer[p] = dict(ok=all(e['ok'] for e in each.values()), errors=[x for e in each.values() for x in e.get('errors', [])], looks=each)
        for p, a in answer.items(): name = os.path.basename(p); json.dump(a, open(os.path.join(q['results'], name), 'w'), indent=1); os.replace(p, os.path.join(q['done' if a['ok'] else 'failed'], name)); say(name, 'done' if a['ok'] else 'failed: ' + '; '.join(a['errors']))
        time.sleep(1)


def main():
    p = argparse.ArgumentParser(description=__doc__, formatter_class=argparse.RawDescriptionHelpFormatter); p.add_argument('what', choices=('check', 'make', 'watch', 'kit', 'game-dress')); p.add_argument('args', nargs='+'); p.add_argument('--preview', action='store_true'); p.add_argument('--install', action='store_true'); p.add_argument('--hair-shadow', action='store_true'); p.add_argument('--jobs', type=int); a = p.parse_args(); opt = dict(preview=a.preview, install=a.install, jobs=a.jobs, shadow=a.hair_shadow)
    if a.what == 'watch': return watch(a.args[0], opt)
    if a.what == 'kit':
        if len(a.args) != 2 or a.args[0] not in ('save', 'load'): p.error('kit save FILE.zip or kit load FILE.zip')
        if a.args[0] == 'save':
            files = sorted({q for k in KIT for q in glob.glob(WORK + k)}); z = zipfile.ZipFile(a.args[1], 'w', zipfile.ZIP_DEFLATED); [z.write(q, os.path.relpath(q, WORK).replace('\\', '/')) for q in files]; z.close(); return say('packed', ', '.join(os.path.relpath(q, WORK) for q in files))
        import fnmatch; z = zipfile.ZipFile(a.args[1]); names = [q for q in z.namelist() if '..' not in q and any(fnmatch.fnmatch(q, k) for k in KIT)]; [z.extract(q, WORK) for q in names]; return say('unpacked', ', '.join(names), 'into', WORK)
    if a.what == 'game-dress': looks, bad = [dict(id=n, kind='dress', outfit=n, **({'from': n})) for n in a.args], []
    else: looks, bad = gather(a.args)
    if bad: say('\n'.join(bad)); sys.exit(1)
    if a.what == 'check': return say('ok')
    res = make(looks, **opt)
    for i, r in res.items():
        if not r['ok']: say(i + ':', '; '.join(r['errors']))
        elif not a.preview and a.what == 'make': say('for autoload/cosmetics.gd:\n' + r['catalog'])
    sys.exit(0 if all(r['ok'] for r in res.values()) else 1)


if __name__ == '__main__': main()
