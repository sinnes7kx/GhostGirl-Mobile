"""Her feet alone, as templates for shoes: same cells and layout as her own sheets, one sheet per foot.

foot_sheets.py render SHEET PART/OF    renders into GG_WORK/feet
foot_sheets.py pack SHEET...           writes art/player/girl/feet/SHEET_near.png and SHEET_far.png (game size),
                                 templates/feet/*_2x.png for drawing, and feet.json
Both sheets go on top of her body: where the near leg or the dress hides a foot, it is already cut away.
The feet reach a little above the ankle. feet.json: ankle and toe tip of each foot in every cell, in game
pixels from her feet, y down."""
import os, sys, json
import numpy as np
from PIL import Image
import animate as A, scene, sheets as S, motion as M
OUT = A.W + 'feet/'; ART = S.ROOT + '/art/player/girl/feet/'; BIG = S.ROOT + '/tools/character/templates/feet/'; ABOVE = .035


def cut(v, f, c, home, z):
    """The part below height z on her resting leg, with a clean edge, and the part above."""
    v, c, up = list(v), list(c), home[:, 2] - z; low, high, seam = [], [], {}
    def mid(a, b):
        k = (min(a, b), max(a, b))
        if k not in seam: t = up[k[0]] / (up[k[0]] - up[k[1]]); seam[k] = len(v); v.append(v[k[0]] * (1 - t) + v[k[1]] * t); c.append(c[k[0]] * (1 - t) + c[k[1]] * t)
        return seam[k]
    over = (up[f] > 0).sum(1); low += f[over == 0].tolist(); high += f[over == 3].tolist()
    for t in f[(over == 1) | (over == 2)]:
        one = (up[t] > 0).sum() == 1; i = next(i for i in range(3) if (up[t[i]] > 0) == one); a, b, d = (int(t[(i + k) % 3]) for k in range(3)); p, q = mid(a, b), mid(a, d)
        (high if one else low).append([a, p, q]); (low if one else high).extend([[p, b, d], [p, d, q]])
    v, c = np.array(v), np.array(c); return (v, np.array(low), c), (v, np.array(high), c)


def split(girl, o, st):
    """Meshes of both feet, and of everything that can stand in front of them."""
    parts = girl.shape(o, st); show, rest, marks = {}, [], {}
    for side, name in (('R', 'near'), ('L', 'far')):
        v, f, c = parts.pop('leg' + side); home = girl.parts['leg' + side][0]; z = float(M.ANKLE[2]) + ABOVE + .06
        show[name], shin = cut(v, f, c, home, z); rest.append((name, shin))
        near = np.abs(home[:, 2] - M.ANKLE[2]) < .02; low = home[:, 2] < M.ANKLE[2]; tip = low & (home[:, 1] < np.percentile(home[low][:, 1], 4)); marks[name] = (v[near].mean(0), v[tip].mean(0))
    return show, rest, [q for k, q in parts.items() if S.KIND.get(k) == 'dress' or k.startswith('arm')], marks


def cell(girl, o, st, out):
    import bpy
    for q in list(bpy.data.objects):
        if q.type == 'MESH': me = q.data; bpy.data.objects.remove(q); bpy.data.meshes.remove(me)
    show, shins, front, marks = split(girl, o, st); feet = {k: scene.mesh(k, *q) for k, q in show.items()}; walls = [scene.mesh('w', *q) for _, q in shins] + [scene.mesh('w', *q) for q in front]
    cam, at, R, flat = A.view(o, -55); at = (at[0] + R[0] * (S.W / 2 - S.X0) / S.PX, at[1] + R[1] * (S.W / 2 - S.X0) / S.PX, M.FLOOR + (S.Y0 - S.H / 2) / S.PX); scene.lights(np.radians(cam + 55)); s = bpy.context.scene; s.cycles.max_bounces = 3; s.cycles.samples = 16
    for w in walls: w.is_holdout = True
    for name, ob in feet.items():
        for k, q in feet.items(): q.is_holdout = k != name
        u = (show[name][0][np.unique(show[name][1])] - at) @ np.array([R, [0, 0, 1]]).T * S.PX / [S.W, S.H] + .5; lo, hi = (u.min(0) - .03).clip(0, 1), (u.max(0) + .03).clip(0, 1)
        q = s.render; q.use_border = True; q.use_crop_to_border = False; q.border_min_x, q.border_min_y, q.border_max_x, q.border_max_y = lo[0], lo[1], hi[0], hi[1]
        scene.shot(out + name + '.png', at, S.H / S.PX, cam, S.W * 4, S.H * 4)
    xy = lambda p: [round(float((p - flat) @ R) * S.WORLD, 2), round(-float(p[2] - M.FLOOR) * S.WORLD, 2)]
    return {k: dict(ankle=xy(a), toe=xy(t)) for k, (a, t) in marks.items()}


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True)
    if sys.argv[1] == 'render':
        name = sys.argv[2]; i, n = map(int, sys.argv[3].split('/')); jobs = []; info = []
        for anim, clip, a, b, k, loop, hook, *more in S.SHEETS[name]:
            g, P, st, t, T = S.act(anim, clip, a, b, k, loop, *more); info.append(dict(name=anim, start=len(jobs), count=len(P))); jobs += [(g, o, s) for o, s in zip(P, st)]
        import bpy; s = scene.start(); s.render.use_persistent_data = True; s.render.threads_mode = 'FIXED'; s.render.threads = max(1, os.cpu_count() // n); marks = {}
        for j in range(i, len(jobs), n): marks[j] = cell(*jobs[j], OUT + f'{name}_{j:02d}_')
        json.dump(dict(info=info, marks=marks), open(OUT + f'{name}_{i}.json', 'w'))
    else:
        import glob
        for d in (ART, BIG): os.makedirs(d, exist_ok=True)
        path = BIG + 'feet.json'; clips = json.load(open(path)) if os.path.exists(path) else {}
        for name in sys.argv[2:]:
            marks = {}
            for p in glob.glob(OUT + name + '_[0-9].json'): q = json.load(open(p)); marks |= {int(k): v for k, v in q['marks'].items()}; info = q['info']
            for foot in ('near', 'far'):
                for scale, dest in ((1, ART + f'{name}_{foot}.png'), (2, BIG + f'{name}_{foot}_2x.png')):
                    w, h, k = S.W * scale, S.H * scale, 4 // scale; big = np.zeros((h * 8, w * 8, 4))
                    for j in marks: a = S.pre(np.asarray(Image.open(OUT + f'{name}_{j:02d}_{foot}.png').convert('RGBA')).astype(float) / 255); y, x = j // 8, j % 8; big[y * h:(y + 1) * h, x * w:(x + 1) * w] = a.reshape(h, k, w, k, 4).mean((1, 3))
                    Image.fromarray(S.straight(big)).save(dest, optimize=True)
            for c in info: clips[c['name']] = dict(sheet=name, start=c['start'], count=c['count'], feet=[marks[j] for j in range(c['start'], c['start'] + c['count'])])
        json.dump(clips, open(path, 'w'), separators=(',', ':'))
