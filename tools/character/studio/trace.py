"""A small, fast stand-in for the Blender renders of full_model/scene.py: same lights, same camera, same materials.

One scene is traced once and gives every layer (body, dress, hair, ...) from the same rays, where Blender needs a render
per layer. Needs only numpy and embreex (`pip install embreex`), no Blender and no graphics card.

parts: list of dict(v, f, c, group, kind) with sRGB vertex colours; group is a name such as 'body', kind a key of KINDS."""
import math
import numpy as np
from embreex import rtcore_scene
from embreex.mesh_construction import TriangleMesh

SUNS = ((2.0, (-.5, -1, .9), (1, .97, .95)), (1.1, (.9, .7, .6), (.7, .78, 1)))      # strength, where it comes from, colour: scene.start()
SKY = np.array([.62, .66, .85]) * .5; SPREAD = .15                                     # half the angle of a sun, in radians
KINDS = dict(plain=dict(rough=.62), satin=dict(rough=.50, sheen=.55), patent=dict(rough=.36, coat=.22, coat_rough=.16), knit=dict(rough=.88, sheen=.45), petal=dict(rough=.66, sheen=.6),
             horn=dict(rough=.42), moon=dict(rough=.38, coat=.4, coat_rough=.10, glow=.22), pearl=dict(rough=.16, coat=.6, coat_rough=.03, sheen=.3), gold=dict(rough=.33, metal=1.), glass=dict(rough=.13, coat=.5, coat_rough=.06, clear=.72))
TINY = 2e-4
unit = lambda a: a / np.maximum(np.linalg.norm(a, axis=-1, keepdims=True), 1e-12)
dot = lambda a, b: np.einsum('ij,ij->i', a, b)


def srgb(x): x = np.clip(x, 0, 1); return np.where(x <= .0031308, x * 12.92, 1.055 * np.maximum(x, 1e-9) ** (1 / 2.4) - .055)


def normals(v, f):
    """Smooth normals, each face weighted by its angle at the corner, as Blender does."""
    p = v[f]; e = unit(p[:, [1, 2, 0]] - p); n = np.cross(p[:, 1] - p[:, 0], p[:, 2] - p[:, 0]); n = unit(n); out = np.zeros_like(v)
    for k in range(3):
        a = np.arccos(np.clip(-dot(e[:, k], e[:, k - 1]), -1, 1))
        for i in range(3): out[:, i] += np.bincount(f[:, k], n[:, i] * a, len(v))
    return unit(out)


def _glare(rough):
    """How much a glossy surface throws back in all, by the cosine it is seen at: scale and offset for its base reflection."""
    a = rough * rough; mu = np.linspace(.02, 1, 32); u = (np.arange(4096) + .5) / 4096; w = np.modf(np.arange(4096) * .61803398875)[0] * 2 * np.pi; c = np.sqrt((1 - u) / (1 + (a * a - 1) * u)); s = np.sqrt(1 - c * c); out = []
    for m in mu:
        V = np.array([math.sqrt(1 - m * m), 0, m]); h = np.c_[s * np.cos(w), s * np.sin(w), c]; vh = np.maximum(h @ V, 1e-6); l = 2 * vh * c - m; k = l > 0; g = lambda x: 2 * x / (x + np.sqrt(a * a + (1 - a * a) * x * x)); q = (g(l.clip(1e-6)) * g(m) * vh / (c * m))[k]; fr = (1 - vh[k]) ** 5
        out.append(((q * (1 - fr)).sum() / 4096, (q * fr).sum() / 4096))
    return mu, np.array(out)


GLARE = {}
def glare(rough, mu):
    if rough not in GLARE: GLARE[rough] = _glare(rough)
    x, y = GLARE[rough]; return np.interp(mu, x, y[:, 0]), np.interp(mu, x, y[:, 1])


def lobe(N, V, L, rough):
    a2 = rough ** 4; H = unit(V + L); nh = np.clip(dot(N, H), 0, 1); nl = np.clip(dot(N, L), 1e-4, 1); nv = np.clip(dot(N, V), 1e-4, 1); g = lambda x: x + np.sqrt(a2 + (1 - a2) * x * x)
    return a2 / (np.pi * (nh * nh * (a2 - 1) + 1) ** 2) / (g(nl) * g(nv)) * nl, (1 - np.clip(dot(V, H), 0, 1)) ** 5


def _filter():                                                   # Blender's pixel filter: Blackman-Harris, 1.5 pixels wide
    x = np.linspace(-.75, .75, 512); t = (x / 1.5 + .5) * 2 * np.pi; w = .35875 - .48829 * np.cos(t) + .14128 * np.cos(2 * t) - .01168 * np.cos(3 * t); c = np.cumsum(w); return c / c[-1], x
CDF = _filter()


class Stage:
    def __init__(s, parts):
        parts = [p for p in parts if len(p['f'])]; s.names = list(dict.fromkeys(p['group'] for p in parts)); s.kinds = list(dict.fromkeys(p.get('kind', 'plain') for p in parts)); n = np.cumsum([0] + [len(p['v']) for p in parts])
        s.v = np.concatenate([p['v'] for p in parts]).astype(np.float32); s.f = np.concatenate([p['f'] + k for p, k in zip(parts, n)]).astype(np.int32); s.c = np.clip(np.concatenate([p['c'] for p in parts]), 0, 1).astype(np.float32) ** 2.2
        s.n = np.concatenate([normals(np.asarray(p['v'], float), p['f']) for p in parts]).astype(np.float32); size = [len(p['f']) for p in parts]
        s.group = np.repeat([s.names.index(p['group']) for p in parts], size).astype(np.int8); s.kind = np.repeat([s.kinds.index(p.get('kind', 'plain')) for p in parts], size).astype(np.int8)
        s.scene = rtcore_scene.EmbreeScene(); TriangleMesh(s.scene, s.v, s.f)

    def hit(s, o, d):
        r = s.scene.run(o.astype(np.float32), d.astype(np.float32), output=1); return r['primID'], r['tfar'], r['u'], r['v'], r['Ng']

    def dark(s, o, d): return s.scene.run(o.astype(np.float32), d.astype(np.float32), query='OCCLUDED') != -1

    def nearest(s, o, d, want, before=None, only=None, limit=40):
        """The first surface of the wanted groups along each ray, looking through all others; -1 where there is none.
        before: the answer for more groups than these, to go on from. only: which rays matter."""
        n = len(o); start = np.zeros(n); prim = np.full(n, -1, np.int32); t = np.zeros(n, np.float32); uv = np.zeros((n, 2), np.float32); Ng = np.zeros((n, 3), np.float32); ok = np.zeros(len(s.names) + 1, bool); ok[[s.names.index(g) for g in want if g in s.names]] = True; at = start.astype(np.float32); left = np.arange(n)
        if before is not None:
            good = ok[np.where(before[0] >= 0, s.group[before[0]], -1)]; prim, t, uv, Ng = (z.copy() for z in before); prim[~good] = -1; left = np.flatnonzero((before[0] >= 0) & ~good); at[left] = t[left] + 2e-5
        if only is not None: left = left[only[left]]
        for _ in range(limit):
            p, q, a, b, g = s.hit(o[left] + d[left] * at[left, None], d[left]); got = p >= 0; left, p, q, a, b, g = left[got], p[got], q[got], a[got], b[got], g[got]
            if not len(left): break
            yes = ok[s.group[p]]; i = left[yes]; prim[i] = p[yes]; t[i] = at[i] + q[yes]; uv[i] = np.c_[a[yes], b[yes]]; Ng[i] = g[yes]; at[left] += q + 2e-5; left = left[~yes]
            if not len(left): break
        return prim, t, uv, Ng

    def surface(s, prim, uv, Ng, d):
        f = s.f[prim]; w = np.c_[1 - uv.sum(1), uv]; g = unit(np.cross(s.v[f[:, 1]] - s.v[f[:, 0]], s.v[f[:, 2]] - s.v[f[:, 0]])); back = dot(g, d) > 0; flip = np.where(back, -1, 1)[:, None]
        N = unit(np.einsum('ij,ijk->ik', w, s.n[f])) * flip; g = g * flip; V = -d; x = dot(N, V); N = np.where((x < .01)[:, None], unit(N + V * (.01 - x)[:, None]), N); return np.einsum('ij,ijk->ik', w, s.c[f]), N, g, back

    def suns(s, P, N, g, u, turn):
        """Light of both suns at each point, before the material: directions, strength x cosine, already in shadow or not."""
        for k, (e, L, col) in enumerate(SUNS):
            L = unit(np.array(L, float)); L = np.array([L[0] * math.cos(turn) - L[1] * math.sin(turn), L[0] * math.sin(turn) + L[1] * math.cos(turn), L[2]]); a = unit(np.cross(L, [0, 0, 1.])); b = np.cross(L, a); r = np.sqrt(u[:, 2 * k]) * math.tan(SPREAD); w = u[:, 2 * k + 1] * 2 * np.pi
            D = unit(L + (r * np.cos(w))[:, None] * a + (r * np.sin(w))[:, None] * b); nl = dot(N, D); lit = (nl > 0) & (dot(g, D) > 0); i = np.flatnonzero(lit); lit[i] = ~s.dark(P[i] + g[i] * TINY, D[i]); yield D, np.where(lit, nl, 0)[:, None] * (e / np.pi * np.array(col)), np.pi * lit[:, None] * (e / np.pi * np.array(col))

    def shade(s, P, d, prim, uv, Ng, u, turn):
        """Light on the diffuse part (without its colour) and the light added on top, for each point."""
        alb, N, g, back = s.surface(prim, uv, Ng, d); V = -d; n = len(P); D = np.zeros((n, 3)); G = np.zeros((n, 3)); mu = np.clip(dot(N, V), .02, 1); K = s.kind[prim]
        r, w = np.sqrt(u[:, 4]), u[:, 5] * 2 * np.pi; sg = np.where(N[:, 2] < 0, -1., 1.); q = -1 / (sg + N[:, 2]); b = N[:, 0] * N[:, 1] * q; T = np.c_[1 + sg * N[:, 0] ** 2 * q, sg * b, -sg * N[:, 0]]; B = np.c_[b, sg + N[:, 1] ** 2 * q, -N[:, 1]]
        way = unit(T * (r * np.cos(w))[:, None] + B * (r * np.sin(w))[:, None] + N * np.sqrt(np.maximum(0, 1 - u[:, 4]))[:, None]); below = dot(way, g) < .01; way[below] = unit(way[below] + g[below] * (.02 - dot(way[below], g[below]))[:, None])
        sky = s.incoming(P + g * TINY, way, u, turn); light = list(s.suns(P, N, g, u, turn)); gain = np.ones((n, 3)); lost = np.zeros((n, 3))
        for k, name in enumerate(s.kinds):                       # diffuse underneath, then gloss, cloth sheen and lacquer on top
            m = K == k
            if not m.any(): continue
            q = KINDS[name]; ro, metal = q['rough'], q.get('metal', 0.); F0 = np.full((m.sum(), 3), .0337) * (1 - metal) + alb[m] * metal; a, b = glare(ro, mu[m]); E = F0 * a[:, None] + b[:, None]; top = E * sky[m]; base = (1 - E) * (1 - metal)
            for L, dif, raw in light: x, fr = lobe(N[m], V[m], L[m], ro); top = top + (F0 + (1 - F0) * fr[:, None]) * np.minimum(x, 40)[:, None] * raw[m]
            sh = q.get('sheen', 0.)
            if sh: e = sh * (.045 + .28 * (1 - mu[m]) ** 3)[:, None]; around = sky[m] + sum(l[1][m] for l in light); top = top * (1 - e) + e * around; base = base * (1 - e)
            if q.get('coat'):
                a, b = glare(q['coat_rough'], mu[m]); e = q['coat'] * (.04 * a + b)[:, None]; top = top * (1 - e) + e * sky[m]; base = base * (1 - e)
                for L, dif, raw in light: x, fr = lobe(N[m], V[m], L[m], max(.12, q['coat_rough'])); top = top + q['coat'] * (.04 + .96 * fr[:, None]) * np.minimum(x, 12)[:, None] * raw[m]
            if q.get('clear'):                                   # what stands behind the glass, or the sky
                i = np.flatnonzero(m); o = P[i] + d[i] * 2e-3; solid = [z for z in range(len(s.kinds)) if not KINDS[s.kinds[z]].get('clear')]; seen = np.tile(SKY, (len(i), 1)); pr, t, a_, b_, _ = s.hit(o, d[i])
                for _ in range(8):
                    j = np.flatnonzero((pr >= 0) & ~np.isin(s.kind[pr], solid))
                    if not len(j): break
                    o[j] += d[i][j] * (t[j] + 1e-4)[:, None]; pr[j], t[j], a_[j], b_[j], _ = s.hit(o[j], d[i][j])
                j = np.flatnonzero(pr >= 0)
                if len(j): seen[j] = s.simple(o[j] + d[i][j] * t[j, None], d[i][j], pr[j], np.c_[a_[j], b_[j]], u[i][j], turn)
                top = top + base * q['clear'] * alb[m] * seen; base = base * (1 - q['clear'])
            gain[m] = base; G[m] = top
        for k, name in enumerate(s.kinds):                       # a little light of its own
            if KINDS[name].get('glow'): G[K == k] += KINDS[name]['glow'] * alb[K == k]
        D = gain * (sky + sum(l[1] for l in light)); G = G + (.2 * back)[:, None] * alb; return alb, N, D, G      # the inside of cloth glows faintly: scene.mesh()

    def simple(s, P, d, prim, uv, u, turn):
        alb, N, g, back = s.surface(prim, uv, None, d); E = sum(l[1] for l in s.suns(P, N, g, u, turn)); return alb * (E * .95 + SKY * .55 + (.2 * back)[:, None]) + .05 * SKY

    def incoming(s, o, d, u, turn):
        out = np.tile(SKY, (len(o), 1)); p, t, a, b, g = s.hit(o, d); i = np.flatnonzero(p >= 0)
        if len(i): out[i] = s.simple(o[i] + d[i] * t[i, None], d[i], p[i], np.c_[a[i], b[i]], np.roll(u[i], 1, 1), turn)
        return out

    def shoot(s, layers, at, scale, yaw, w, h, turn=0., pitch=.05, near=None, masks=(), fringe=None, extra=(), smooth=True):
        """layers: name -> (groups shown, groups that hide them). Returns name -> h x w x 4 picture (sRGB, straight alpha).
        masks: names of layers of which only the coverage is wanted. scale is the height of the picture.
        near: things behind this point are left out for the layers named in `extra`.
        fringe: {layer: other}: the layer is only needed where `other` does not hide it, and a little beyond."""
        a = math.radians(yaw); X = np.array([math.cos(a), math.sin(a), 0]); toward = np.array([math.sin(a), -math.cos(a), pitch]); toward = toward / np.linalg.norm(toward); Y = np.cross(toward, X); at = np.asarray(at, float); px = scale / h
        q = (s.v - at); x = (q @ X) / px + w / 2; y = h / 2 - (q @ Y) / px; x0, x1 = (int(np.clip(z, 0, w)) for z in (x.min() - 2, x.max() + 3)); y0, y1 = (int(np.clip(z, 0, h)) for z in (y.min() - 2, y.max() + 3)); cw, ch = x1 - x0, y1 - y0; out = {}
        if cw <= 0 or ch <= 0: return {k: np.zeros((h, w, 4)) for k in layers}
        jj, ii = np.mgrid[y0:y1, x0:x1]; jj, ii = (np.repeat(z.ravel(), 4) for z in (jj, ii)); k = np.tile(np.arange(4), cw * ch); fx = ((k % 2) + .25 + .5 * (jj % 2)) / 2; fy = ((k // 2) + .25 + .5 * (ii % 2)) / 2; sx, sy = (np.interp(z, *CDF) for z in (fx, fy))
        far = 4.; O = at + ((ii + .5 + sx - w / 2) * px)[:, None] * X + ((h / 2 - jj - .5 - sy) * px)[:, None] * Y + toward * far; O = O.astype(np.float32); ray = np.tile(-toward, (len(O), 1)).astype(np.float32); pix = (jj - y0) * cw + ii - x0
        ign = np.modf(52.9829189 * np.modf(.06711056 * ii + .00583715 * jj)[0])[0]; ign2 = np.modf(52.9829189 * np.modf(.06711056 * (jj + 47) + .00583715 * (ii + 17))[0])[0]; seq = lambda m: np.modf((ign if m % 2 else ign2) + k / 4 * (1 if m % 2 else 0) + (0 if m % 2 else ((k * 2) % 4 + k // 2) / 4) + m * .754877)[0]; U = np.stack([seq(m) for m in range(6)], 1)
        cache = {}
        def first(show, only=None):
            key = frozenset(g for g in show if g in s.names)
            if key not in cache:
                wider = [k for k in cache if k > key and len(k) == min((len(q) for q in cache if q > key), default=0)]; got = s.nearest(O, ray, key, cache[wider[0]] if wider else None, only)
                if only is not None: return got
                cache[key] = got
            return cache[key]
        lit = {}
        for name, (show, hold) in layers.items():
            if name in extra: limit = float((np.asarray(near) - at) @ toward); prim, t, uv, Ng = first((*show, *hold)); prim = np.where(far - t > limit, prim, -1)
            else:
                only = None
                if fringe and name in fringe:
                    from scipy.ndimage import binary_dilation
                    only = binary_dilation(out[fringe[name]][y0:y1, x0:x1, 3] < .97, iterations=24).ravel()[pix]
                prim, t, uv, Ng = first((*show, *hold), only)
            seen = prim >= 0; seen[seen] = np.isin(s.group[prim[seen]], [s.names.index(g) for g in show if g in s.names]); cover = np.bincount(pix, seen, cw * ch) / 4; im = np.zeros((h, w, 4)); im[y0:y1, x0:x1, 3] = cover.reshape(ch, cw); out[name] = im
            if name in masks or name in extra: continue
            i = np.flatnonzero(seen if only is None else seen & only)
            if not len(i): continue
            key = prim[i].astype(np.int64) * len(O) + i; done = lit.get('key'); new = np.arange(len(i))
            P = O[i] + ray[i] * t[i, None]; val = np.zeros((len(i), 12), np.float32)
            if done is not None: j = np.searchsorted(done, key).clip(0, len(done) - 1); same = done[j] == key; val[same] = lit['val'][j[same]]; new = np.flatnonzero(~same)
            if len(new): val[new] = np.concatenate(s.shade(P[new], ray[i[new]], prim[i[new]], uv[i[new]], Ng[i[new]], U[i[new]], turn), 1)
            o = np.argsort(key); K, Q = key[o], val[o]
            if done is not None: K = np.r_[done, K]; Q = np.r_[lit['val'], Q]; K, z = np.unique(K, return_index=True); Q = Q[z]
            lit = dict(key=K, val=Q); alb, N, D, G = val[:, :3], val[:, 3:6], val[:, 6:9], val[:, 9:12]
            n = np.bincount(pix[i], minlength=cw * ch); box = lambda z: np.stack([np.bincount(pix[i], z[:, c], cw * ch) for c in range(z.shape[1])], 1) / np.maximum(n, 1)[:, None]
            col = box(alb * D); dif, top, nor, dep = box(D), box(G), unit(box(N)), box(t[i, None])
            if smooth: d2, g2 = calm(dif.reshape(ch, cw, 3), top.reshape(ch, cw, 3), nor.reshape(ch, cw, 3), dep.reshape(ch, cw), n.reshape(ch, cw) > 0); col = col * (d2.reshape(-1, 3) / np.maximum(dif, 1e-4)); top = g2.reshape(-1, 3)
            im[y0:y1, x0:x1, :3] = srgb(col + top).reshape(ch, cw, 3)
        return out


def calm(dif, top, nor, dep, ok):
    """Takes the grain out of the light but leaves colours, folds and edges alone."""
    z = np.concatenate([dif, top], -1).astype(np.float32); nor = nor.astype(np.float32); dep = dep.astype(np.float32); h, w = ok.shape
    for step in (1, 2, 4):
        acc = z.copy() * ok[..., None]; tot = ok.astype(np.float32)
        for dy in (-step, 0, step):
            for dx in (-step, 0, step):
                if not dx and not dy: continue
                a = np.s_[max(0, dy):h + min(0, dy), max(0, dx):w + min(0, dx)]; b = np.s_[max(0, -dy):h + min(0, -dy), max(0, -dx):w + min(0, -dx)]
                k = np.clip(np.einsum('ijk,ijk->ij', nor[a], nor[b]), 0, 1) ** 32 * np.exp(-np.abs(dep[a] - dep[b]) / (.006 * step)) * ok[a] * ok[b] * (.6 if dx and dy else .8); acc[a] += z[b] * k[..., None]; tot[a] += k
        z = acc / np.maximum(tot, 1e-6)[..., None]
    return z[..., :3], z[..., 3:]


def parts_of(meshes, group=lambda n: n, kind='plain'): return [dict(v=np.asarray(v, float), f=np.asarray(f), c=np.asarray(c, float), group=group(n), kind=kind) for n, (v, f, c) in meshes.items()]
