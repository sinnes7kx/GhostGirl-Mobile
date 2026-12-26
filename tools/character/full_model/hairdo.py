"""hairdo.py make GIRL.glb STYLE OUT.glb   her finished figure with another hairstyle: bun, braid, curls or bob
hairdo.py look OUT.glb OUT.png [YAW]     a studio picture of head and shoulders

Hair is made of locks: ribbons with strand grooves, swept along curves over the shape of her head."""
import sys, math
import numpy as np
C = np.array([.047, .058, 1.478]); R = np.array([.112, .128, .127])           # her head with a layer of hair, in the pose of the GLB; the face looks to -y
DARK, MID, PALE = (np.array(q) for q in ((.43, .47, .66), (.70, .75, .88), (.93, .94, .99))); STYLES = ('bun', 'braid', 'curls', 'bob')
sm = lambda t: (lambda t: t * t * (3 - 2 * t))(np.clip(t, 0, 1)); unit = lambda v: v / np.maximum(np.linalg.norm(v, axis=-1, keepdims=True), 1e-9)


def spline(P, n):
    from scipy.interpolate import CubicSpline
    P = np.asarray(P, float); t = np.r_[0, np.cumsum(np.linalg.norm(np.diff(P, axis=0), axis=1))]; return CubicSpline(t / t[-1], P)(np.linspace(0, 1, n))


def lock(P, width, thick, out, seed=0, n=60, m=26, ends=(.35, .06), strands=5, twist=0.):
    """One lock along the points P. `out` points away from her head: one direction, or one per point."""
    rng = np.random.default_rng(seed); P = spline(P, n); t = np.linspace(0, 1, n); T = unit(np.gradient(P, axis=0)); out = np.broadcast_to(out, P.shape) if np.ndim(out) == 1 else spline(out, n); N = unit(out - (out * T).sum(1)[:, None] * T); B = np.cross(T, N)
    a = twist * t; N, B = N * np.cos(a)[:, None] + B * np.sin(a)[:, None], B * np.cos(a)[:, None] - N * np.sin(a)[:, None]
    w = np.interp(t, [0, .12, .6, 1], [ends[0], 1, .95, ends[1]]); w = np.where(t > .6, ends[1] + (.95 - ends[1]) * np.sqrt(np.clip(1 - ((t - .6) / .4) ** 2, 0, 1)), w); h = np.maximum(w, .25) * thick * np.interp(t, [0, .1, .8, 1], [.6, 1, 1, .5]); u = np.linspace(0, 2 * np.pi, m, endpoint=False)
    ph = rng.uniform(0, 6.28, 3); x = np.sign(np.cos(u)) * np.abs(np.cos(u)) ** .8; g = .5 + .5 * np.cos(x * strands * np.pi + ph[0]) * .7 + .15 * np.cos(x * strands * 2.3 * np.pi + ph[1]); wav = .10 * np.sin(t * 7 + ph[2])
    r = 1 - .20 * (1 - g); V = P[:, None] + (B[:, None] * (x[:, None] * (width * w)[:, None, None]) + N[:, None] * ((np.sin(u) * r)[None, :, None] * h[:, None, None]) + B[:, None] * (wav * width * .3)[:, None, None])
    k = np.clip(.18 + .62 * g[None] * np.ones((n, 1)) + .10 * np.sin(t * 5 + ph[1])[:, None] + rng.uniform(-.06, .06) + .14 * np.sin(u)[None], 0, 1)[..., None]; c = np.where(k < .5, DARK + (MID - DARK) * k * 2, MID + (PALE - MID) * (k * 2 - 1))
    i, j = np.meshgrid(np.arange(n - 1), np.arange(m), indexing='ij'); q = lambda a, b: (a * m + b % m).ravel(); f = np.r_[np.c_[q(i, j), q(i, j + 1), q(i + 1, j)], np.c_[q(i, j + 1), q(i + 1, j + 1), q(i + 1, j)]]; V = np.r_[V.reshape(-1, 3), P[:1], P[-1:]]; c = np.r_[c.reshape(-1, 3), c[0].mean(0)[None], c[-1].mean(0)[None]]; e = np.arange(m)
    return V, np.r_[f, np.c_[np.full(m, n * m), (e + 1) % m, e], np.c_[np.full(m, n * m + 1), (n - 1) * m + e, (n - 1) * m + (e + 1) % m]], c


on = lambda d, lift=1.: C + np.asarray(d, float) / np.linalg.norm(np.asarray(d, float) / R, axis=-1, keepdims=True) * lift      # the point of her head in a direction
def way(az, z):
    """A direction from the middle of her head: az 0 is her face, 90 her left, 180 the back; z is the height, -1 to 1."""
    a = np.radians(az); s = np.sqrt(np.maximum(1 - np.asarray(z) ** 2, 0)); return np.stack([np.sin(a) * s * R[0], -np.cos(a) * s * R[1], np.asarray(z) * np.ones_like(a) * R[2]], -1)


HAIRLINE = ((0, 28, 50, 72, 95, 125, 180), (.40, .36, .12, -.30, -.72, -.90, -.94))                                                                            # height of the hairline around the head
line = lambda az: np.interp(np.abs(az), *HAIRLINE)


def swept(goal, n=54, seed=1, parted=False):
    """All her hair combed back from the hairline to one place, from a middle parting if she has one."""
    out = [shell()]; g = unit(goal / R)
    def comb(a, over, i, w0=.0155):
        s = np.linspace(0, 1, 9); K = [unit(a / R)] + [unit(q / R) for q in over] + [g]; D = unit(spline(K, 9)) if len(K) > 2 else None
        if D is None: w = math.acos(np.clip(K[0] @ g, -1, 1)); D = unit((np.sin((1 - s) * w)[:, None] * K[0] + np.sin(s * w)[:, None] * g) / max(math.sin(w), 1e-3))
        lift = np.interp(s, [0, .15, .6, 1], [.975, 1.015, 1.03, 1.0]) + .006 * ((i * 7) % 5) / 5; out.append(lock(C + D * R * lift[:, None], w0, .0085, D * R, seed + i, 46, 22, (.8, .6), 4))
    if not parted:
        for i, az in enumerate(np.linspace(-180, 180, n, endpoint=False)): comb(way(az, line(az)), [], i)
        return out
    for s in (-1, 1):
        for i, az in enumerate(np.linspace(60, 176, 15)): comb(way(s * az, line(az)), [], i + 40 * (s > 0))
        for i, k in enumerate(np.linspace(0, 1, 15)):            # from the parting, down the side and back
            th = math.radians(np.interp(k, [0, 1], [24, 184])); a = np.array([s * .004, -math.cos(th) * R[1], math.sin(th) * R[2]]); m = way(s * np.interp(k, [0, .5, .8, 1], [58, 92, 140, 165]), np.interp(k, [0, .5, .8, 1], [.30, .52, .25, -.20])); comb(a, [m], 90 + i + 40 * (s > 0), .0185)
    return out


def shell():
    """A dark under-layer, so no gap between two locks looks into her head."""
    a, z = np.meshgrid(np.linspace(-180, 180, 97), np.linspace(0, 1, 34), indexing='ij'); h = line(a) + .03 + (1 - line(a) - .03) * z; V = C + way(a, np.clip(h, -1, 1)) * .985; n, m = a.shape; i, j = np.meshgrid(np.arange(n - 1), np.arange(m - 1), indexing='ij'); q = lambda a, b: (a * m + b).ravel()
    return V.reshape(-1, 3), np.r_[np.c_[q(i, j), q(i + 1, j), q(i, j + 1)], np.c_[q(i + 1, j), q(i + 1, j + 1), q(i, j + 1)]], np.tile(DARK * .8, (n * m, 1))


def wisps(seed=70):
    """The soft pieces that frame her face."""
    out = []
    for s in (-1, 1):
        for k, (az, x, y, drop, w) in enumerate(((50, .098, -.050, .165, .0125), (62, .104, -.016, .125, .0110), (36, .086, -.066, .085, .0085))):
            a = C + way(s * az, line(az) + .16); b = C + way(s * (az + 8), .02) * 1.05; e = np.array([C[0] + s * x, C[1] + y, 1.478 - drop]); mid = (b + e) / 2 + [s * .013, -.010, 0]; out.append(lock([a, b, mid, e + [s * .006, -.002, .020], e + [-s * .010, .004, 0]], w, .0055, np.array([s * .75, -.7, .1]), seed + k + 10 * (s > 0), 60, 20, (.6, .03), 4))
    return out


def bun():
    """A high princess bun, wound from three thick strands, with a plait around its foot."""
    d = way(180, .80); at = C + d * 1.20; up = unit(d / R * R); e = unit(np.cross(up, [1, 0, 0])); q = np.cross(up, e); out = swept(d) + wisps()
    for i in range(11):                                          # coils laid over a ball
        a0 = i * 2 * np.pi / 11; s = np.linspace(0, 1, 11); th = .03 + 2.55 * s; a = a0 + 2.6 * s; r = .056; P = at + r * ((np.sin(th) * np.cos(a))[:, None] * e + (np.sin(th) * np.sin(a))[:, None] * q + (np.cos(th) * .86)[:, None] * up); out.append(lock(P, .0165, .0105, P - at, 200 + i, 60, 24, (.25, .4), 5))
    return out + plait([at - up * .034 + .053 * (math.cos(t) * e + math.sin(t) * q) for t in np.linspace(0, 2 * np.pi, 25)], lambda p: p - at, .0085, 11, 300)


def plait(P, away, w, turns, seed, taper=(1, 1)):
    """Three strands crossing over and under along a path."""
    n = turns * 14; P = spline(P, n); t = np.linspace(0, 1, n); T = unit(np.gradient(P, axis=0)); N = np.array([away(p) for p in P], float); N = unit(N - (N * T).sum(1)[:, None] * T); B = np.cross(T, N); k = np.interp(t, [0, .75, 1], [taper[0], (taper[0] + taper[1]) / 2, taper[1]])[:, None]; out = []
    for i in range(3): a = 2 * np.pi * (t * turns / 2 + i / 3); out.append(lock(P + (B * np.sin(a)[:, None] * w * 1.05 + N * np.sin(2 * a)[:, None] * w * .52) * k, w * .92 * float(k.mean()), w * .62 * float(k.mean()), N, seed + i, n * 2, 20, (.7, .5), 4))
    return out


def braid():
    """One long braid that comes forward over her left shoulder."""
    d = way(148, -.50); out = swept(d, parted=True) + wisps(); a = C + d * 1.0; P = [a, a + [.034, -.010, -.030], [.146, .085, 1.345], [.158, .015, 1.312], [.140, -.062, 1.255], [.118, -.112, 1.165], [.110, -.132, 1.060], [.106, -.140, .975]]
    out += plait(P, lambda p: p - np.array([.03, .02, p[2] - .06]), .0235, 15, 400, (1.05, .66)); e = np.array(P[-1])
    for i in range(7): s = (i - 3) / 3; out.append(lock([e + [0, 0, .012], e + [s * .012, -.002 + .004 * (i % 2), -.020], e + [s * .016, 0, -.050], e + [s * .006, -.004, -.082 + .012 * abs(s)]], .0075, .0048, np.array([.3, -1, 0]), 450 + i, 40, 16, (.7, .04), 3))
    for i in range(3): p = e + [0, 0, .006 - .005 * i]; out.append(lock([p + .0135 * np.array([math.cos(t), math.sin(t), 0]) for t in np.linspace(0, 2 * np.pi, 12)], .0030, .0026, np.array([0, 0, 1.]), 470 + i, 40, 12, (1, 1), 2))
    return out


def parting(s, k):
    """A point on the middle parting, k from 0 at the forehead to 1 at the back."""
    th = math.radians(np.interp(k, [0, 1], [22, 168])); return np.array([s * .003, -math.cos(th) * R[1], math.sin(th) * R[2]])


def curls():
    """The crown combed from a middle parting, and loose ringlets down to her shoulders."""
    out = [shell()]
    for s in (-1, 1):
        for i, k in enumerate(np.linspace(0, 1, 17)):
            az = np.interp(k, [0, .25, 1], [50, 78, 178]); D = spline([unit(q / R) for q in (parting(s, k), way(s * np.interp(k, [0, 1], [38, 172]), np.interp(k, [0, .7, 1], [.46, .40, -.05])), way(s * az, np.interp(k, [0, .3, 1], [-.02, -.35, -.66])))], 9); out.append(lock(C + unit(D) * R * np.linspace(1.02, 1.09, 9)[:, None], .0195, .010, unit(D) * R, 500 + i + 40 * (s > 0), 50, 24, (.7, .8), 5))
        for ring, (n, r0, len_, z0) in enumerate(((8, 1.06, .235, .00), (7, .92, .275, -.30))):
            for i, az in enumerate(np.linspace(60, 171, n)):
                seed = int(600 + i + 20 * ring + 100 * (s > 0)); rng = np.random.default_rng(seed); a = C + way(s * (az + rng.uniform(-3, 3)), z0 - .30 * sm((az - 70) / 50) * (ring == 0)) * r0; L = len_ * rng.uniform(.84, 1.10) * np.interp(az, [60, 85, 171], [.80, 1, 1.08]); tz = np.linspace(0, 1, 60); turns = rng.uniform(2.5, 3.2) * L / .235; ph = rng.uniform(0, 6.28); rad = rng.uniform(.0165, .0205) * np.interp(tz, [0, .2, .7, 1], [.15, .9, 1, .55]); flare = unit(way(s * az, 0.) * [1, 1, 0]) * .030
                mid = a + np.c_[0 * tz, 0 * tz, -L * tz] + flare * sm(tz * 1.3)[:, None]; go = s * turns * 2 * np.pi * tz ** 1.12 + ph; P = mid + np.c_[rad * np.cos(go), rad * np.sin(go), 0 * tz]; out.append(lock(P, .0175, .0055, P - mid + unit(way(s * az, 0.)) * 1e-4, 700 + seed, 170, 16, (.7, .10), 4))
    return out


def bob():
    """Combed from a middle parting, cut at the chin and turned under."""
    out = [shell()]
    for s in (-1, 1):
        for layer in (0, 1):
            for i, k in enumerate(np.linspace(0, 1, 18 - 3 * layer)):
                az = np.interp(k, [0, .22, 1], [47, 74, 178]); seed = 500 + i + 40 * (s > 0) + 100 * layer; rng = np.random.default_rng(seed); f = 1.085 - .06 * layer; low = np.interp(k, [0, .25, 1], [1.352, 1.338, 1.350]) + rng.uniform(-.006, .006) + .006 * layer
                D = [C + parting(s, k * .80) * 1.02, C + way(s * np.interp(k, [0, .8, 1], [32, 150, 174]), np.interp(k, [0, .7, 1], [.60, .58, .38])) * 1.04, C + way(s * np.interp(k, [0, .22, 1], [43, 70, 176]), np.interp(k, [0, .7, 1], [.12, .12, -.12])) * f]; q = way(s * az, 0.) * [1, 1, 0] + C * [1, 1, 0]; o = (q - C * [1, 1, 0]); D += [C * [1, 1, 0] + o * (f + .035) + [0, 0, 1.415], C * [1, 1, 0] + o * (f + .015) + [0, 0, low + .024], C * [1, 1, 0] + o * (f - .13) + [0, 0, low]]
                out.append(lock(D, .0205, .0095, np.array(D) - C * [1, 1, 0] - [0, 0, 1.40], seed, 70, 24, (.7, .30), 5))
    return out


def pieces_of(me):
    """For every vertex the number of the connected piece it belongs to."""
    from scipy.sparse import coo_matrix; from scipy.sparse.csgraph import connected_components
    v = np.array([w.co for w in me.vertices]).round(5); iv = np.unique(v, axis=0, return_inverse=True)[1].ravel(); e = iv[np.array([q.vertices[:] for q in me.edges])]; return connected_components(coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(iv.max() + 1,) * 2), False)[1][iv]


def make(glb, style, path):
    import scene, bpy
    scene.start(); bpy.ops.import_scene.gltf(filepath=glb)
    for o in [o for o in bpy.data.objects if o.type in ('LIGHT', 'CAMERA')]: bpy.data.objects.remove(o)
    h = bpy.data.objects['Hair']
    parts = globals()[style](); q = bpy.data.objects['Head']; a = q.data.color_attributes[0]; c = np.zeros((len(q.data.vertices), 3)); c[[l.vertex_index for l in q.data.loops]] = np.array([x.color[:3] for x in a.data]); x = np.array([w.co[0] for w in q.data.vertices]); hair = (c[:, 2] > 1.75 * c[:, 0]) & (c[:, 2] > .10) & (np.abs(x - C[0]) > .035)      # hair is far bluer than skin
    loose = pieces_of(q.data)
    for i in np.unique(loose): m = loose == i; hair |= m & (m.sum() > 500) & (hair[m].mean() > .5)      # a strand goes whole, with its pale edges
    import bmesh; bm = bmesh.new(); bm.from_mesh(q.data); bm.verts.ensure_lookup_table(); bmesh.ops.delete(bm, geom=[bm.verts[i] for i in np.nonzero(hair)[0]], context='VERTS'); bm.to_mesh(q.data); bm.free()      # what was left of the long style on her face
    bpy.data.objects.remove(h); n = np.cumsum([0] + [len(p[0]) for p in parts]); scene.mesh('Hair', np.concatenate([p[0] for p in parts]), np.concatenate([p[1] + k for p, k in zip(parts, n)]), np.clip(np.concatenate([p[2] for p in parts]), 0, 1))
    for m in bpy.data.materials:
        for l in list(m.node_tree.links):
            if l.to_socket.name.startswith('Emission'): m.node_tree.links.remove(l)
        m.node_tree.nodes['Principled BSDF'].inputs['Emission Strength'].default_value = 0
    bpy.ops.export_scene.gltf(filepath=path, export_vertex_color='ACTIVE', export_all_vertex_colors=False, export_yup=True)


def look(glb, path, yaw=25):
    import scene, bpy, os
    s = scene.start(); bpy.ops.import_scene.gltf(filepath=glb); s.cycles.samples = int(os.environ.get('GG_SAMPLES', 16)); s.render.threads_mode = 'FIXED'; s.render.threads = int(os.environ.get('GG_THREADS', 2)); yaw = float(yaw); scene.lights(math.radians(yaw) * .6)
    for o in bpy.data.objects:
        if o.type == 'MESH': n = o.data.materials[0].node_tree; b = n.nodes['Principled BSDF']; q = n.nodes.new('ShaderNodeVertexColor'); q.layer_name = o.data.color_attributes[0].name; n.links.new(q.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .46 if o.name == 'Hair' else .62
    w = s.world.node_tree.nodes['Background'].inputs; scene.shot(path, (.047, .02, 1.335), .74, yaw, 640, 760)


if __name__ == '__main__': dict(make=make, look=look)[sys.argv[1]](*sys.argv[2:])
