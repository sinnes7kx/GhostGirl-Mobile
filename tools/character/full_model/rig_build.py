"""Second half of rig.py: skin the finished mesh to the baked bones and write a GLB."""
import json, os, struct
import numpy as np, bpy
from scipy.spatial.transform import Rotation as Rot
from scipy.ndimage import gaussian_filter, gaussian_filter1d
from scipy.interpolate import LinearNDInterpolator
from scipy.sparse import coo_matrix
import animate as A, motion as M, rig, scene
from motion import sm
MESHES = dict(Hair=['hair'], Dress=['top', 'belt', 'skirt', 'hem'], Head=['face'], Lashes=['lash'], Body=['neck', 'legR', 'legL', 'armR', 'armL'])


def rest_shape(g):
    """The body exactly as the bones find it: nothing bent."""
    d = A.D; V = {k: g.fv[k].astype(float) for k in ('top', 'belt', 'neck', 'face')}
    for S in 'RL': V['leg' + S] = g.parts['leg' + S][0]; V['arm' + S] = g.parts['arm' + S][0]
    V['hair'] = g.hv.astype(float); V['skirt'] = g.skirt.carry(g.skirt.X); return V


def hats(x, knots):                    # smooth shares of neighbouring knots
    i = np.clip(np.searchsorted(knots, x) - 1, 0, len(knots) - 2); f = sm((x - knots[i]) / (knots[i + 1] - knots[i])); w = np.zeros((len(x), len(knots))); r = np.arange(len(x)); w[r, i] = 1 - f; w[r, i + 1] = f; return w


def guess(g, names, V):
    """First weights straight from the shares the animation itself uses."""
    ix = {n: i for i, n in enumerate(names)}; W = {k: np.zeros((len(v), len(names)), 'f4') for k, v in V.items()}
    def chain(k, w, bones):                                # w runs from tip to root
        left = 1.
        for s, b in zip(w, bones): W[k][:, ix[b]] += left * s; left = left * (1 - s)
        W[k][:, ix[bones[-1]]] += left
    for S, L in (('R', 'Right'), ('L', 'Left')):
        chain('leg' + S, g.parts['leg' + S][3], [L + n for n in ('Toes', 'Foot', 'LowerLeg', 'UpperLeg')]); chain('arm' + S, g.parts['arm' + S][3], [L + n for n in ('FingerTips', 'Fingers', 'Hand', 'LowerArm', 'UpperArm')])
    W['belt'][:, ix['Hips']] = 1; W['face'][:, ix['Head']] = 1; W['neck'][:, ix['Head']] = g.nz; W['neck'][:, ix['Spine']] = 1 - g.nz
    left = 1.
    for i, L in enumerate(('Right', 'Left')): s = np.minimum(.5 * g.sl[i] + .5 * g.cuff[i], left); W['top'][:, ix[L + 'UpperArm']] = s; left = left - s
    W['top'][:, ix['Spine']] = left * g.tz; W['top'][:, ix['Hips']] += left * (1 - g.tz)
    for k, n, cl, (K, rows), top, hold in (('skirt', 'Skirt', g.skirt, rig.SKIRT, 'Hips', 1.), ('hair', 'Hair', g.hair, rig.HAIR, 'Head', None)):
        r = sum(b[2][:, 0] * b[0] for b in cl.B)
        i, j = cl.B[0][0], cl.B[0][1]; fc = np.zeros(len(r))
        for a, b, w, _ in cl.B: fc += w[:, 0] * (b != j)
        col = (j + fc) * K / cl.m; lo = np.floor(col).astype(int); f = sm(col - lo); mid = [(p + q) / 2 for p, q in zip(rows, rows[1:])]; R = hats(np.clip(r, mid[0], mid[-1]), np.array(mid)); h = g.hw[:, 0] if hold is None else sm((r - .4) / 1.6); q = np.arange(len(r))
        for s in range(len(mid)):
            b0 = np.array([ix[f'{n}{c + 1:02d}_{s + 1}'] for c in range(K)]); np.add.at(W[k], (q, b0[lo % K]), h * (1 - f) * R[:, s]); np.add.at(W[k], (q, b0[(lo + 1) % K]), h * f * R[:, s])
        W[k][:, ix[top]] += 1 - h
    return W


def best4(W):
    i = np.argsort(-W, 1)[:, :4]; w = np.take_along_axis(W, i, 1); return i, w / w.sum(1, keepdims=True)


def moved(v, i, w, T): h = np.c_[v, np.ones(len(v))]; return sum(w[:, k, None] * np.einsum('nij,nj->ni', T[i[:, k]][:, :3], h) for k in range(i.shape[1]))


def fit(v, W, Ts, Y, hold, steps=160, cand=6):
    """Nudge the weights until the bones reproduce the real shapes, then keep the best four."""
    for count in (cand, 4):
        i = np.argsort(-W, 1)[:, :count]; w0 = np.take_along_axis(W, i, 1); w0 = w0 / w0.sum(1, keepdims=True); h = np.c_[v, np.ones(len(v))]; G = np.zeros((len(v), count, count)); b = np.zeros((len(v), count))
        for T, y in zip(Ts, Y): p = np.stack([np.einsum('nij,nj->ni', T[i[:, k]][:, :3], h) for k in range(count)], 1) - y[:, None]; G += np.einsum('nki,nli->nkl', p, p)
        G /= len(Ts); G += hold * np.eye(count); b = hold * w0; L = np.trace(G, axis1=1, axis2=2)[:, None]; w = w0.copy()
        for _ in range(steps):
            q = w - (np.einsum('nkl,nl->nk', G, w) - b) / L; s = -np.sort(-q, 1); c = np.cumsum(s, 1) - 1; k = np.arange(1, count + 1); r = (s - c / k > 0).sum(1); q = np.maximum(q - (c[np.arange(len(q)), r - 1] / r)[:, None], 0); w = q      # closest shares that add up to one
        W = np.zeros_like(W); np.put_along_axis(W, i, w.astype('f4'), 1)
    return W


def smooth(W, f, grid=None, rounds=4):
    """Neighbours share their weights a little, so no single point tears a scratch into the cloth."""
    if grid: return gaussian_filter(W.reshape(*grid, -1), (1.6, 2.4, 0), mode=('nearest', 'wrap', 'nearest')).reshape(W.shape)
    e = np.r_[f[:, [0, 1]], f[:, [1, 2]], f[:, [2, 0]]]; e = np.r_[e, e[:, ::-1]]; N = coo_matrix((np.ones(len(e)), (e[:, 0], e[:, 1])), shape=(len(W),) * 2).tocsr(); n = np.asarray(N.sum(1)).ravel()[:, None] + 1e-9
    for _ in range(rounds): W = .5 * W + .5 * (N @ W) / n
    return W


def tint(name, c, n=256):
    """Her colours as a small texture: a flat gradient of the two directions they vary in, so every point keeps its own
    colour and blends to the next. Godot ignores colours stored in the points themselves."""
    mid = c.mean(0); ax = np.linalg.svd(c - mid, full_matrices=False)[2][:2]; q = (c - mid) @ ax.T; lo, size = q.min(0), np.ptp(q, 0) + 1e-6; uv = .02 + .96 * (q - lo) / size
    g = ((np.arange(n) + .5) / n - .02) / .96; u, v = np.meshgrid(g, g); col = np.clip(mid + (lo[0] + u * size[0])[..., None] * ax[0] + (lo[1] + v * size[1])[..., None] * ax[1], 0, 1)
    print(name, 'colour off by at most %.3f, on average %.4f' % (np.abs(mid + q @ ax - c).max(), np.abs(mid + q @ ax - c).mean())); img = bpy.data.images.new(name, n, n); img.pixels.foreach_set(np.dstack([col, np.ones((n, n))]).astype('f').ravel()); img.pack(); return uv, img


def normals(v, f):
    n = np.cross(v[f[:, 1]] - v[f[:, 0]], v[f[:, 2]] - v[f[:, 0]]); o = np.zeros_like(v)
    for k in range(3): np.add.at(o, f[:, k], n)
    return o / (np.linalg.norm(o, axis=1)[:, None] + 1e-12)


class CleanEyes:
    """Her eyes as one smooth outline each on a picture laid over her face, instead of colour stored point by point, which frays."""
    BOX = (-.105, .690, .21)                                     # left, bottom, size in the raw sculpt

    def __init__(s, g, c, n=768):
        v = s.v = A.D['face_v'].astype(float); s.n = n; s.front = v[:, 1] < -.015; dark = (c.max(1) < .30) & s.front; s.eyes = []; near = np.zeros(len(v), bool)
        for sg, x, top, low, _ in g.lids.eyes:
            e = v[dark & (v[:, 0] * sg > .008) & (v[:, 2] > low.min() - .008) & (v[:, 2] < top.max() + .008)][:, [0, 2]]; X = np.linspace(e[:, 0].min(), e[:, 0].max(), 40); cols = [e[np.abs(e[:, 0] - q) < .0015, 1] for q in X]; T, B = (np.array([np.percentile(q, k) if len(q) > 8 else np.nan for q in cols]) for k in (96, 4)); H = np.nan_to_num(T - B)
            full = H > .72 * H.max(); inner = X[H > .25 * H.max()]; inner = inner.min() if sg > 0 else inner.max(); m = np.array([X[full].mean(), (np.nanmax(gaussian_filter1d(T[full], 1)) + np.nanmin(gaussian_filter1d(B[full], 1))) / 2]); half = np.array([abs(m[0] - inner), H[full].max() / 2]); half[0] = min(half[0], half[1] * .92); m[0] = inner + sg * half[0]; print('eye', sg, m.round(4), half.round(4))
            s.eyes.append([m, half, inner, sg])
        half = np.maximum(s.eyes[0][1], s.eyes[1][1]); lum = c.max(1)
        for E in s.eyes:                                          # a matching pair
            E[1] = half; E[0][0] = E[2] + E[3] * half[0]; d = s.gap(v[:, [0, 2]], E); z = v[:, 2] - E[0][1]
            near |= s.front & (d < .0085) & ~((d < -.0025) & (lum > .55) & (z > 0))          # light spots well inside an eye are strands of hair before it
            near |= s.front & (d < .030) & (lum < .84) & (np.abs(z) < half[1] + .004)          # and stray ink around it goes
        good = s.front & ~near; s.base = LinearNDInterpolator(v[good][:, [0, 2]], c[good]); s.dark = np.median(c[dark], 0); s.near = near; s.c = c.copy(); fill = s.base(v[near][:, [0, 2]]); s.c[near] = np.where(np.isnan(fill), np.median(c[good], 0), fill)
        x0, z0, w = s.BOX; h = (np.arange(n) + .5) / n * w; X, Z = np.meshgrid(x0 + h, z0 + h); P = np.stack([X, Z], -1); mid = np.median(c[good], 0); img = s.base(P.reshape(-1, 2)).reshape(n, n, 3); img = np.where(np.isnan(img), mid, img)
        for e in s.eyes: k = sm(.5 - s.gap(P, e) / .0022)[..., None]; img = img * (1 - k) + s.dark * k
        s.img = np.clip(img, 0, 1)

    def gap(s, p, e):                      # distance outside (+) or inside (-) the outline, a rounded egg
        q = (p - e[0]) / e[1]; r = (np.abs(q[..., 0]) ** 2.15 + np.abs(q[..., 1]) ** 2.15) ** (1 / 2.15); return (r - 1) * e[1].min()

    def apply(s, uv, img, f):
        """The gradient keeps the left half of the texture, the picture of her eyes takes the right."""
        n = s.n; g = np.empty(img.size[0] * img.size[1] * 4, 'f4'); img.pixels.foreach_get(g); g = g.reshape(img.size[1], img.size[0], 4)[..., :3]; k = np.clip(((np.arange(n) + .5) / n * len(g)).astype(int), 0, len(g) - 1); both = np.concatenate([g[k][:, k], s.img], 1)
        out = bpy.data.images.new('Face', 2 * n, n); out.pixels.foreach_set(np.dstack([both, np.ones(both.shape[:2])]).astype('f4').ravel()); out.pack(); loop = uv[f] * [.5, 1]; pick = s.near[f].all(1); x0, z0, w = s.BOX; q = (s.v[f][:, :, [0, 2]] - [x0, z0]) / w; loop[pick] = q[pick] * [.5, 1] + [.5, 0]; print('eye picture on', pick.sum(), 'faces, uv', q[pick].min(), q[pick].max()); return loop, out


def eyelids(g, c):
    """Lids cut from her own face, so no edge shows. Open, they wait under the skin, deeper towards the bottom:
    the shape key lifts them out from the top down, level with the lashes. Returns open, closed, faces, colours, normals."""
    raw = A.D['face_v'].astype(float); F = A.D['face_f']; v = g.fv['face'].astype(float); N = normals(v, F); O, C, G, K, M_, n = [], [], [], [], [], 0
    for sg, x, top, low, zone in g.lids.eyes:
        lo = np.interp(raw[:, 0], x, low); inside = zone | ((raw[:, 1] < -.02) & (raw[:, 0] > x[0] - .014) & (raw[:, 0] < x[-1] + .014) & (raw[:, 2] < top.max() + .010) & (raw[:, 2] > low.min() - .010)); inside &= raw[:, 2] > lo + .003
        f = F[inside[F].all(1)]; u, f = np.unique(f, return_inverse=True); f = f.reshape(-1, 3); down = np.clip((np.interp(raw[u, 0], x, top) + .008 - raw[u, 2]) / (np.interp(raw[u, 0], x, top) - lo[u] + .008), 0, 1); col = c[u].copy(); col[zone[u]] = g.lids.skin * [.97, .97, .99]
        q = np.minimum(.97 * down, .965); front = np.array([0, -1., 0]); O.append(v[u] - front * (.0012 * q / (1 - q) + .0003)[:, None]); C.append(v[u] + front * .0012); G.append(f + n); K.append(col); M_.append(N[u]); n += len(u)
    return tuple(map(np.concatenate, (O, C, G, K, M_)))


def build(out):
    g = A.Girl(); B = rig.skeleton(g); names = list(B); clips = {c: np.load(f'{rig.OUT}{c}.npz') for c in rig.CLIPS if __import__('os').path.exists(f'{rig.OUT}{c}.npz')}; V = rest_shape(g); W = guess(g, names, V)
    st = (g.skirt.X.copy(), g.hair.X.copy()); o = M.solve(dict(pos=np.zeros(3), pelvis=M.rx(0), spine=M.rx(0), head=M.rx(0), feet=[M.foot_rest(-1), M.foot_rest(1)], arms=[dict(swing=0, out=0, turn=0, flex=0, wrist=0)] * 2, wind=0)); S = g.shape(o, st)
    Ts = [T for c in clips.values() for T in c['Wp']]; hold = dict(top=6e-4, hair=1e-3, skirt=1e-3)
    done = rig.OUT + 'weights.npz'; old = np.load(done) if os.path.exists(done) else {}
    for k in V:
        if k in old: W[k] = old[k]; continue
        Y = [y for c in clips.values() for y in c['v_' + k]]; err = lambda w: np.array([np.linalg.norm(moved(V[k], *best4(w), T) - y, axis=1) for T, y in zip(Ts, Y)]); e0 = err(W[k])
        if k in hold: W[k] = smooth(fit(V[k], W[k], Ts, Y, hold[k]), S[k][1], g.G.shape[:2] if k == 'skirt' else None)
        e = err(W[k]) if k in hold else e0; print(k, 'mean/99%%/worst off by  %.4f %.4f %.4f   first guess %.4f %.4f' % (e.mean(), np.percentile(e, 99), e.max(), e0.mean(), np.percentile(e0, 99)), flush=True)
    np.savez(done, **{k: W[k] for k in V}); n = g.G.shape[1]; V['hem'] = S['hem'][0]; W['hem'] = np.tile(W['skirt'][-n:], (10, 1))
    c0, (l0, lf, lc) = g.lids.shape(0.); _, (l1, _, _) = g.lids.shape(1.); eyes = CleanEyes(g, c0); c0 = eyes.c; eo, ec, ef, ek, en = eyelids(g, c0)
    S['face'] = (V['face'], S['face'][1], c0); V['lash'] = np.r_[l0, eo]; closed = np.r_[l1, ec]; S['lash'] = (V['lash'], np.r_[lf, ef + len(l0)], np.r_[lc, ek]); W['lash'] = np.zeros((len(V['lash']), len(names)), 'f4'); W['lash'][:, names.index('Head')] = 1

    scene.start(); sc = bpy.context.scene; sc.render.fps = 60; coll = sc.collection
    for x in list(bpy.data.objects): bpy.data.objects.remove(x)
    up = np.array([0, 0, -M.FLOOR]); arm = bpy.data.armatures.new('Skeleton'); rigob = bpy.data.objects.new('GhostGirl', arm); coll.objects.link(rigob); bpy.context.view_layer.objects.active = rigob; bpy.ops.object.mode_set(mode='EDIT')
    for b, (p, h, t) in B.items():
        e = arm.edit_bones.new(b); e.head, e.tail = h + up, t + up; e.use_connect = False
        if p: e.parent = arm.edit_bones[p]
        if b.endswith('Point') or b == 'Root': e.use_deform = b == 'Root'
    bpy.ops.object.mode_set(mode='OBJECT'); R0 = np.array([np.array(arm.bones[b].matrix_local) for b in names])
    for name, keys in MESHES.items():
        n = 0; vs, fs, cs, ws = [], [], [], []
        for k in keys: _, f, c = S[k]; vs.append(V[k]); fs.append(f + n); cs.append(c); ws.append(W[k]); n += len(V[k])
        v, f, c, w = map(np.concatenate, (vs, fs, cs, ws)); assert len(v) == len(c); me = bpy.data.meshes.new(name); me.from_pydata((v + up).tolist(), [], f.tolist()); me.shade_smooth()
        tint_uv, img = tint(name, c); uv = tint_uv; lay = me.uv_layers.new(name='UVMap'); uv = uv[f]
        if name == 'Head': uv, img = eyes.apply(tint_uv, img, f)
        lay.uv.foreach_set('vector', uv.astype('f').ravel())
        m = bpy.data.materials.new(name); m.use_nodes = True; m.use_backface_culling = False; t = m.node_tree; b = t.nodes['Principled BSDF']; q = t.nodes.new('ShaderNodeTexImage'); q.image = img; t.links.new(q.outputs[0], b.inputs['Base Color']); b.inputs['Roughness'].default_value = .7; me.materials.append(m)
        ob = bpy.data.objects.new(name, me); coll.objects.link(ob); ob.parent = rigob; mod = ob.modifiers.new('Skeleton', 'ARMATURE'); mod.object = rigob; i, s = best4(w)
        for b in np.unique(i):
            vg = ob.vertex_groups.new(name=names[b]); at, col = np.nonzero((i == b) & (s > .002))
            for x, y in zip(at.tolist(), s[at, col].tolist()): vg.add([x], y, 'REPLACE')
        if name == 'Lashes': me.normals_split_custom_set_from_vertices(np.r_[normals(l0, lf), en].tolist()); ob.shape_key_add(name='Basis'); key = ob.shape_key_add(name='Blink'); key.data.foreach_set('co', (closed + up).astype('f').ravel()); key.value = 0; lash = ob
    par = [names.index(B[b][0]) if B[b][0] else -1 for b in names]; shift = np.eye(4); shift[:3, 3] = up; back = np.linalg.inv(shift); inv0 = np.linalg.inv(R0)
    for b in rigob.pose.bones: b.rotation_mode = 'QUATERNION'
    rigob.animation_data_create(); kd = lash.data.shape_keys; kd.animation_data_create()
    for c, d in clips.items():
        P = shift @ d['W'].astype(float) @ back @ R0; F = d['t'] * 60; label = c + ('-loop' if c in rig.LOOPS else ''); act = bpy.data.actions.new(label); act.use_fake_user = True
        slot = act.slots.new('OBJECT', rigob.name); bag = act.layers.new('l').strips.new(type='KEYFRAME').channelbag(slot, ensure=True); sk = act.slots.new('KEY', kd.name); bk = act.layers[0].strips[0].channelbag(sk, ensure=True)
        def curve(bag, path, i, y):
            fc = bag.fcurves.new(path, index=i); fc.keyframe_points.add(len(F)); fc.keyframe_points.foreach_set('co', np.c_[F, y].astype('f').ravel()); fc.keyframe_points.foreach_set('interpolation', [1] * len(F)); fc.update()
        for j, b in enumerate(names):
            if b.endswith('Point') or b == 'Root': continue
            basis = np.linalg.inv(inv0[par[j]] @ R0[j]) @ np.linalg.inv(P[:, par[j]]) @ P[:, j]; q = Rot.from_matrix(basis[:, :3, :3]).as_quat()[:, [3, 0, 1, 2]]
            for r in range(1, len(q)):
                if q[r] @ q[r - 1] < 0: q[r] *= -1
            for x in range(4): curve(bag, f'pose.bones["{b}"].rotation_quaternion', x, q[:, x])
            if b == 'Hips' or b[:4] in ('Skir', 'Hair'):
                for x in range(3): curve(bag, f'pose.bones["{b}"].location', x, basis[:, x, 3])
        curve(bk, 'key_blocks["Blink"].value', 0, np.clip(d['blink'] * 1.2, 0, 1))
        for owner, sl in ((rigob, slot), (kd, sk)): tr = owner.animation_data.nla_tracks.new(); tr.name = label; s = tr.strips.new(label, 0, act); s.action_slot = sl; tr.mute = True
    bpy.ops.export_scene.gltf(filepath=out, export_format='GLB', export_vertex_color='NONE', export_animation_mode='NLA_TRACKS', export_force_sampling=True, export_optimize_animation_size=False, export_skins=True, export_morph=True, export_morph_normal=False, export_influence_nb=4)
    raw = open(out, 'rb').read(); n = struct.unpack('<I', raw[12:16])[0]; j = json.loads(raw[20:20 + n]); rest = bytearray(raw[20 + n:]); acc, bv = j['accessors'], j['bufferViews']
    for q in j['samplers']: q['minFilter'] = 9729                # no smaller copies of a gradient: they would grey her eyes
    at = lambda i: 8 + bv[acc[i]['bufferView']].get('byteOffset', 0) + acc[i].get('byteOffset', 0)
    for a in j['animations']:                                    # the exporter holds one blink value for a whole clip, so the real ones go in here
        d = clips[a['name'].removesuffix('-loop')]
        for ch in a['channels']:
            if ch['target']['path'] != 'weights': continue
            s = a['samplers'][ch['sampler']]; m = acc[s['input']]['count']; assert acc[s['output']]['count'] == m; t = np.frombuffer(rest, 'f4', m, at(s['input'])); y = np.interp(t, d['t'], np.clip(d['blink'] * 1.2, 0, 1)).astype('<f4'); rest[at(s['output']):at(s['output']) + 4 * m] = y.tobytes()
            for lim, fn in (('min', min), ('max', max)):
                if lim in acc[s['output']]: acc[s['output']][lim] = [float(fn(y))]
    t = json.dumps(j, separators=(',', ':')).encode(); t += b' ' * (-len(t) % 4); open(out, 'wb').write(struct.pack('<4sII', b'glTF', 2, 20 + len(t) + len(rest)) + struct.pack('<I4s', len(t), b'JSON') + t + rest)
