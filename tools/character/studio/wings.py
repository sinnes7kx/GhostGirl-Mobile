"""Wings for the Wardrobe and the game, modelled and drawn by trace.py: art/parlour/world/ID.png, a pair seen from the front
with the clasp at (.5, .46). The game folds them behind her and beats them (effects/painted_wing.gdshader).

    GG_WORK=somewhere python wings.py ID OUT.png [SIZE]"""
import sys, os, math, types
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, HERE + '/../full_model']; sys.modules.setdefault('scene', types.ModuleType('scene'))
import numpy as np
from PIL import Image
import head_pieces as P, heels as H, trace
hx = P.hx; mix = lambda a, b, t: a + (b - a) * t; sm = P.sm; rng = np.random.default_rng(7)
turn = lambda a: np.array([math.sin(a), 0, math.cos(a)])                       # a direction in the plane of the wings; 0 is up, positive outwards


def part(v, f, c, kind): c = np.asarray(c, float); return dict(v=np.asarray(v, float), f=np.asarray(f), c=np.tile(c, (len(v), 1)) if c.ndim == 1 else c, kind=kind, group='a')
def rod(pts, r, c, kind='gold', n=60, m=10):
    """A bar along points; head_pieces.tube measures from her head, so this one has its own."""
    Q = P.spline(np.asarray(pts, float), n); r = np.interp(np.linspace(0, 1, n), np.linspace(0, 1, np.size(r)), np.atleast_1d(r)); T = P.unit(np.gradient(Q, axis=0)); N = np.cross(T, [0, 1., 0]); N = P.unit(N); B = np.cross(T, N); a = np.linspace(0, 2 * np.pi, m, endpoint=False)
    v, f = H.grid(Q[:, None] + r[:, None, None] * (np.cos(a)[None, :, None] * N[:, None] + np.sin(a)[None, :, None] * B[:, None]), True); return part(v, f, c, kind)
def bead(at, r, c, kind='pearl', sq=(1, 1, 1)): v, f = H.ball(r, (0, 0, 0), sq); return part(v + at, f, c, kind)


def blade(at, a, long, wide, c0, c1, kind, bend=0., deep=0., shape=.9, ribs=0., edge=None, n=70, m=17, tip=1., cup=.10):
    """A feather, petal or plate from `at` in direction a. shape: where it is widest; ribs: fine lines across it."""
    t = np.linspace(0, 1, n); s = np.linspace(-1, 1, m); ang = a + bend * t; path = at + np.cumsum(np.stack([np.sin(ang), 0 * t, np.cos(ang)], 1), 0) * long / n
    w = wide * np.sin(np.pi * t ** shape) ** .62 * (1 - .15 * t) if tip >= 1 else wide * np.minimum(1, (t * 9) ** .6) * np.sqrt(np.maximum(1 - ((t - .0) / 1.) ** (8 * tip + 2), 0)); N = np.stack([np.cos(ang), 0 * t, -np.sin(ang)], 1)
    V = path[:, None] + N[:, None] * (w[:, None] * s)[..., None]; V[..., 1] += deep - cup * wide * (1 - s ** 2)[None] * 2 - .03 * long * np.sin(np.pi * t)[:, None]; v, f = H.grid(V)
    k = np.clip(t[:, None] * .85 + .15 * np.abs(s), 0, 1)[..., None]; c = mix(hx(c0), hx(c1), k); line = np.cos((t[:, None] * long * 90 - np.abs(s) * 5) * 2.2)[..., None]; c = c * (1 + ribs * line); c = c * (1 - .35 * np.exp(-(s / .07) ** 2))[None, :, None]
    if edge: c = mix(c, hx(edge), (np.abs(s) > .84)[None, :, None] * .85)
    return part(v, f, np.clip(c, 0, 1).reshape(-1, 3), kind)


def feathers(layers, arm, **more):
    """Rows of blades along an arm: (count, from, to, angle from, angle to, length from, to, width, colours, depth)."""
    out = []; A = P.spline(np.asarray(arm, float), 200)
    for n, u0, u1, a0, a1, l0, lm, l1, wide, c0, c1, deep, kind in layers:
        for i in range(n): k = i / max(n - 1, 1); u = mix(u0, u1, k); at = A[int(u * 199)]; long = np.interp(k, [0, .5, 1], [l0, lm, l1]); out.append(blade(at, mix(a0, a1, k), long, wide * (.8 + .4 * long), c0, c1, kind, deep=deep + .006 * i, **more))
    return out


ARM = [(.03, 0, .0), (.16, 0, .20), (.34, 0, .36), (.50, 0, .40)]


def rose():
    """Wings of rose petals on a thorny branch."""
    o = feathers([(9, .25, 1., 2.9, .75, .46, .62, .60, .115, '2a0712', 'b3203f', .10, 'petal'), (8, .18, .95, 2.75, .8, .30, .42, .42, .105, '4d0d1f', 'd9486a', .05, 'petal'), (7, .15, .9, 2.6, .9, .18, .25, .25, .09, '7d1f38', 'f3a0b4', .0, 'petal')], ARM, bend=.18, cup=.35, shape=1.25, edge=None)
    o.append(rod(np.array(ARM) + [0, -.09, 0], [.020, .017, .011, .004], hx('3b2a24'), 'horn'))
    for i, k in enumerate(np.linspace(.12, .95, 9)): at = P.spline(np.array(ARM) + [0, -.10, 0], 100)[int(k * 99)]; a = (-.6 if i % 2 else 1.9); o.append(rod([at, at + turn(a) * .022, at + turn(a + .3) * .045], [.007, .004, .0006], hx('5a4038'), 'horn', 14, 8))
    for (x, z), s, c in (((.34, .36), 4.4, P.WINE), ((.17, .20), 3.4, hx('a14a62')), ((.48, .40), 2.6, hx('c9607c'))):
        o += [part(np.array([x, -.15, z]) + np.asarray(v) * s * 1.35, f, c, 'petal') for v, f in H.rose(1.)]
        for q in (-1, 1): v, f = H.leaf(q, 1.); o.append(part(np.array([x, -.12, z]) + np.asarray(v) * s * 1.5, f, hx('33523f'), 'satin'))
    return o


def clockwork():
    """Brass plates that open like a fan, driven by cogs."""
    import crowns as K
    o = feathers([(8, .25, 1., 2.85, .7, .48, .66, .62, .062, '5a3a1a', 'd9a441', .10, 'gold'), (7, .2, .95, 2.7, .8, .30, .42, .42, .056, '7a3b20', 'd98a5a', .05, 'gold'), (6, .18, .9, 2.55, .9, .17, .24, .24, .050, 'a8792f', 'f3d48a', .0, 'gold')], ARM, tip=.5, ribs=.06, edge='f6dfa0', cup=.25)
    o.append(rod(np.array(ARM) + [0, -.10, 0], [.022, .018, .013, .008], hx('8a5a24')))
    for (x, z), r, t, c in (((.34, .355), .105, 16, 'd9a441'), ((.175, .205), .078, 13, 'b0703a'), ((.495, .40), .060, 11, 'e7c26a'), ((.235, .345), .046, 9, '8a5a24')):
        made = K.cog(r, t, .018); made = made if isinstance(made, list) else [made]; whole = np.concatenate([np.asarray(q[0], float) for q in made]); flat = np.argmin(np.ptp(whole, 0)); order = [i for i in range(3) if i != flat]; turned = [order[0], flat, order[1]]; mid = (whole.max(0) + whole.min(0))[turned] / 2
        for q in made: o.append(part(np.asarray(q[0], float)[:, turned] - mid + [x, -.16 if r > .05 else -.13, z], q[1], hx(c), 'gold'))
        o.append(bead(np.array([x, -.18, z]), r * .20, hx('e0466e'), 'glass'))
    return o


def frost():
    """Shards of ice, longest at the tip, with small ones floating beyond."""
    def shard(at, a, long, wide, c0, c1, deep):
        d = turn(a); s = np.array([d[2], 0, -d[0]]); ring = lambda k, w: [at + d * long * k + s * w * math.cos(q) + np.array([0, deep - .6 * w * math.sin(q), 0]) for q in np.arange(6) * np.pi / 3 + .2]
        v = np.array([at + [0, deep, 0]] + ring(.14, wide * .62) + ring(.72, wide) + [at + d * long + [0, deep, 0]]); f = [[0, 1 + i, 1 + (i + 1) % 6] for i in range(6)] + [q for i in range(6) for q in ([1 + i, 7 + i, 1 + (i + 1) % 6], [1 + (i + 1) % 6, 7 + i, 7 + (i + 1) % 6])] + [[7 + i, 13, 7 + (i + 1) % 6] for i in range(6)]
        t = v[np.array(f)].reshape(-1, 3); k = np.clip((t - at) @ d / long, 0, 1)[:, None]; face = np.repeat(rng.uniform(.82, 1.15, len(f)), 3)[:, None]; return part(t, np.arange(len(t)).reshape(-1, 3), np.clip(mix(hx(c0), hx(c1), k) * face, 0, 1), 'glass')
    o = []; A = P.spline(np.array(ARM), 200)
    for n, u0, u1, a0, a1, l, w, c0, c1, deep in ((9, .2, 1., 2.8, .55, (.40, .60, .66), .040, '3f6fc4', 'dff4ff', .12), (8, .15, .95, 2.65, .7, (.26, .38, .44), .034, '6a8fe0', 'f4fbff', .06), (7, .12, .9, 2.5, .8, (.14, .22, .26), .028, 'a8c6f7', 'ffffff', .0)):
        for i in range(n): k = i / (n - 1); j = rng.uniform(.88, 1.1); o.append(shard(A[int(mix(u0, u1, k) * 199)], mix(a0, a1, k) + rng.uniform(-.05, .05), np.interp(k, [0, .5, 1], l) * j, w * j, c0, c1, deep + .005 * i))
    for a, r in ((.75, 1.02), (1.1, 1.0), (1.5, .93), (1.95, .82), (2.4, .68)): o.append(shard(turn(a) * r * .88 + [.06, 0, .10], a + .15, .075, .014, '8fb6f5', 'ffffff', 0))
    o.append(rod(np.array(ARM) + [0, -.08, 0], [.018, .015, .010, .004], hx('e6f2ff'), 'pearl'))
    for k in np.linspace(.08, .98, 9): o.append(bead(A[int(k * 199)] + [0, -.10, 0], .016 - .006 * k, hx('ffffff'), 'pearl'))
    return o


def lace():
    """A bat's wings of black lace, edged in violet."""
    root, wrist = np.array([.03, 0, .02]), np.array([.30, 0, .44]); tips = [np.array(q) for q in ((.80, 0, .50), (.84, 0, .10), (.66, 0, -.26), (.36, 0, -.46), (.07, 0, -.34))]; o = []; n = 210
    ends = [wrist] + tips
    for i in range(5):                                           # between two fingers, with a scalloped hem
        a, b = (tips[i], tips[i + 1]) if i < 4 else (None, None)
        if a is None: break
        foot = wrist if i < 3 else root * .5 + wrist * .5; u, r = np.meshgrid(np.linspace(0, 1, n), np.linspace(0, 1, n), indexing='ij'); start = mix(wrist, wrist if i < 3 else root, u[..., None]); hem = mix(a, b, u[..., None]); mid = .5 * (a + b); hem = hem + (start - hem) * (.30 * np.sin(np.pi * u) ** .8)[..., None]; V = mix(start, hem, r[..., None]); V[..., 1] += .05 * np.sin(np.pi * u) * r + .05; v, f = H.grid(V)
        x, z = V[..., 0], V[..., 2]; g = 30; hexa = np.cos(x * g * 2 * np.pi) + np.cos((x * .5 + z * .866) * g * 2 * np.pi) + np.cos((x * .5 - z * .866) * g * 2 * np.pi)
        fl = np.zeros_like(x); cen = [(uu, rr) for rr in (.42, .72) for uu in ((.5,) if rr < .5 else (.28, .72))]
        for uu, rr in cen: c = V[int(uu * (n - 1)), int(rr * (n - 1))]; d = np.hypot(x - c[0], z - c[2]); th = np.arctan2(z - c[2], x - c[0]); R = .050 * (1 + .30 * np.cos(5 * th)); fl = np.maximum(fl, sm((R - d) / .006)); fl = np.maximum(fl, sm((.007 - np.abs(d - R * 1.28)) / .003) * .9)
        rim = np.maximum(sm((r - .955) / .015), sm((.05 - np.abs(r - .88)) / .03) * (np.cos(u * 60) > -.2)); edge = np.maximum(rim, np.maximum(sm((.025 - u) / .01), sm((u - .975) / .01))); solid = np.maximum(np.maximum(fl, edge), (hexa < .55) * .55); keep = solid > .3
        col = mix(hx('120c1a'), hx('54308c'), (.25 * r + .15 * fl)[..., None]); col = mix(col, hx('b98cf5'), (sm((r - .965) / .01) * .9)[..., None]); col = mix(col, hx('3a2458'), (fl * .5)[..., None]); k = keep.reshape(-1)[f].all(1); o.append(part(v, f[k], np.clip(col, 0, 1).reshape(-1, 3), 'satin'))
    for t, w in zip(tips, (.016, .014, .013, .012, .010)):
        s = wrist if t is not tips[4] else root; mid = .5 * (s + t) + np.array([.03, 0, .045]); o.append(rod([s, mid, t], [w, w * .7, .0015], hx('3a2350'), 'horn'))
    o.append(rod([root, .5 * (root + wrist) + [.05, 0, -.03], wrist], [.024, .019, .020], hx('3a2350'), 'horn')); o.append(rod([wrist, wrist + [.0, 0, .05], wrist + [-.035, 0, .10]], [.014, .009, .0008], hx('c9b2f0'), 'horn', 30)); o.append(bead(wrist + [0, -.02, 0], .026, hx('a55cff'), 'glass')); return o


def glass():
    """A butterfly of stained glass in gold."""
    o = []; shades = ['2b4fc4', '7a2fc4', 'c43f9a', 'f0789a', 'f7b86a', '4fc4c0']
    for a0, a1, reach, rows, cols, c0 in ((.28, 1.72, lambda a: .92 * (1 - .50 * (abs(a - .80) / .92) ** 2.2) * (1 + .035 * math.cos(a * 11)), (.10, .30, .52, .76, 1.), 7, 0), (1.78, 2.98, lambda a: .66 * (1 - .46 * (abs(a - 2.42) / .64) ** 2.2) * (1 + .05 * math.cos(a * 12)), (.10, .36, .66, 1.), 5, 2)):
        root = np.array([.03, 0, .02 if a0 < 1 else -.02]); pt = lambda a, k: root + turn(a) * reach(a) * k
        for j in range(len(rows) - 1):
            m = cols if j else max(3, cols // 2 + 1)
            if j == len(rows) - 2: m = cols + 2
            A = np.linspace(a0, a1, m + 1)
            for i in range(m):
                s = np.linspace(0, 1, 14); u, r = np.meshgrid(s, s, indexing='ij'); g = .035; V = np.array([[pt(mix(A[i], A[i + 1], g + (1 - 2 * g) * p), mix(rows[j], rows[j + 1], g + (1 - 2 * g) * q) + .05 * math.sin(math.pi * p) * (j < len(rows) - 2)) for q in s] for p in s]); V[..., 1] = -.018 * np.sin(np.pi * u) * np.sin(np.pi * r); v, f = H.grid(V)
                q = (c0 + j + .8 * i / m) % 6; base = mix(hx(shades[int(q)]), hx(shades[(int(q) + 1) % 6]), q % 1); streak = 1 + .16 * np.sin(u * 9 + r * 5 + i * 2.1 + j) + rng.uniform(-.1, .12); o.append(part(v, f, np.clip(base * (streak * (.75 + .55 * r))[..., None], 0, 1).reshape(-1, 3), 'glass')); o.append(rod([pt(A[i], rows[j]), pt(A[i], mix(rows[j], rows[j + 1], .5)), pt(A[i], rows[j + 1])], .0062, hx('d9a441'), n=12, m=8))
            for k in ([rows[j]] if j else []) + [rows[j + 1]]:
                lob = lambda a, K=k, jj=j, AA=A: K + (.05 * abs(math.sin(math.pi * (a - a0) / (AA[1] - AA[0]))) if (K == rows[jj + 1] and jj < len(rows) - 2) else 0); o.append(rod([pt(a, lob(a)) for a in np.linspace(a0, a1, 60)], .011 if k == 1. else .0058, hx('e7c26a'), n=140, m=8))
        for a in (a0, a1): o.append(rod([root, pt(a, .5), pt(a, 1.)], [.014, .011, .010], hx('d9a441')))
        for a in np.linspace(a0, a1, cols + 3): o.append(bead(pt(a, 1.) + [0, -.01, 0], .015, hx('f3edf4'), 'pearl'))
    return o


def clasp(metal, stone): return [bead(np.array([0, -.16, .0]), .050, hx(metal), 'gold', (1, .5, 1.25)), bead(np.array([0, -.19, .0]), .032, hx(stone), 'glass', (1, .6, 1.3))]
WINGS = dict(wings_rose_petal=(rose, ('c98a6a', 'e0466e'), 1.), wings_clockwork=(clockwork, ('d9a441', 'e0466e'), 1.), wings_frost=(frost, ('dfe8ff', '6fb0ff'), .93), wings_black_lace=(lace, ('8a7aa8', 'a55cff'), .97), wings_stained_glass=(glass, ('e7c26a', 'f0789a'), .84))


def draw(name, size=512):
    wide = 2.34 if name == 'wings_frost' else 2.0
    make, (metal, stone), through = WINGS[name]; one = make(); two = []
    for p in one: v = p['v'] * [-1, 1, 1]; two.append(dict(p, v=v, f=p['f'][:, ::-1]))
    n = size * 2; q = trace.Stage(one + two + clasp(metal, stone)).shoot(dict(a=(('a',), ())), at=(0, 0, -.04 * wide), scale=wide, yaw=0, pitch=0, w=n, h=n)['a']; a = q[..., 3:]; p = np.concatenate([q[..., :3] * a, a], -1).reshape(size, 2, size, 2, 4).mean((1, 3)); al = p[..., 3:]; c = p[..., :3] / np.maximum(al, 1e-4)
    c = np.clip(c * 1.12, 0, 1); light = c.max(-1, keepdims=True); return Image.fromarray((np.concatenate([c, al * (through + (1 - through) * light)], -1).clip(0, 1) * 255 + .5).astype('uint8'))


if __name__ == '__main__': im = draw(sys.argv[1], int(sys.argv[3]) if len(sys.argv) > 3 else 512); im.save(sys.argv[2], optimize=True); print(sys.argv[1], im.getbbox())
