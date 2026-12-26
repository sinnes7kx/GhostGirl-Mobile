"""rig.py bake CLIP... | rig.py build OUT.glb   the finished character as a rigged GLB with her performances.

`bake` turns clips of motion.py/acting.py into bone movement (GG_WORK/rig/CLIP.npz); run several side by side.
`build` skins the same mesh to those bones, fitting the weights to the real shapes, and writes the file.
Bones follow Godot's humanoid names; hair and skirt are chains that carry the simulated cloth.
Clips where she hangs from a chain are left out: her arms are longer there than bones allow."""
import os, sys
import numpy as np
from scipy.spatial.transform import Rotation as Rot
import animate as A
import motion as M
OUT = A.W + 'rig/'
CLIPS = ['idle', 'nails', 'walk', 'run', 'jump', 'fall', 'hook', 'spell', 'pickup', 'carry', 'carry_idle', 'throw']
LOOPS = {'idle', 'walk', 'run', 'fall', 'carry', 'carry_idle'}
SKIRT, HAIR = (12, (0, 4, 8, 12, 16)), (14, (1, 4, 7, 10, 14))            # chains around her, sheet rows where their joints sit
COLLAR = M.fit(np.array([.028, .020, .500]))


def skeleton(g):
    """name -> (parent, head, tail) at rest, parents first."""
    B = dict(Root=(None, [0, 0, M.FLOOR], [0, 0, M.FLOOR + .12]), Hips=('Root', M.PELVIS, M.WAIST), Spine=('Hips', M.WAIST, M.NECK), Head=('Spine', M.NECK, [.003, .02, .95]))
    for i, S in enumerate(('Right', 'Left')):
        s = (-1, 1)[i]; q = lambda p: M.side(p, s); toe = M.BALL + [0, -.055, 0]
        B.update({S + 'Shoulder': ('Spine', q(COLLAR), q(M.SHOULDER)), S + 'UpperArm': (S + 'Shoulder', q(M.SHOULDER), q(M.ELBOW)), S + 'LowerArm': (S + 'UpperArm', q(M.ELBOW), q(M.WRIST)), S + 'Hand': (S + 'LowerArm', q(M.WRIST), q(M.KNUCKLE)),
                  S + 'Fingers': (S + 'Hand', q(M.KNUCKLE), q(M.KNUCKLE2)), S + 'FingerTips': (S + 'Fingers', q(M.KNUCKLE2), q(M.fit(np.array([.285, -.035, -.035])))),
                  S + 'UpperLeg': ('Hips', q(M.HIP), q(M.KNEE)), S + 'LowerLeg': (S + 'UpperLeg', q(M.KNEE), q(M.ANKLE)), S + 'Foot': (S + 'LowerLeg', q(M.ANKLE), q(M.BALL)), S + 'Toes': (S + 'Foot', q(M.BALL), q(toe))})
        grip = M.WRIST + M.FIST; B[S + 'GripPoint'] = (S + 'Hand', q(grip), q(grip) + [0, -.04, 0])
    B['WingsPoint'] = ('Spine', M.fit(np.array([0, .10, .50])), M.fit(np.array([0, .10, .50])) + [0, .04, 0]); B['HaloPoint'] = ('Head', [.003, .02, .95], [.003, .02, .99])
    for n, cl, (k, rows), top in (('Skirt', g.skirt, SKIRT, 'Hips'), ('Hair', g.hair, HAIR, 'Head')):
        for c, j in enumerate(columns(cl, k)):
            up = top
            for r in range(len(rows) - 1): B[f'{n}{c + 1:02d}_{r + 1}'] = (up, cl.X[rows[r], j], cl.X[rows[r + 1], j]); up = f'{n}{c + 1:02d}_{r + 1}'
    return {n: (p, np.array(h, float), np.array(t, float)) for n, (p, h, t) in B.items()}


def columns(cl, k): return np.round(np.arange(k) * cl.m / k).astype(int) % cl.m


def mat(R, at, frm):
    m = np.eye(4); m[:3, :3] = R.as_matrix() if hasattr(R, 'as_matrix') else R; m[:3, 3] = at - m[:3, :3] @ frm; return m


def world(o, st, g):
    """What every bone does to the resting body: rest point -> posed point."""
    W = dict(Root=np.eye(4)); J, R = o['pelvis']; W['Hips'] = mat(R, J, M.PELVIS); cj, cr = o['chest']; W['Spine'] = W['WingsPoint'] = mat(cr, cj, M.WAIST); nj, hr = o['head']; W['Head'] = W['HaloPoint'] = mat(hr, nj, M.NECK)
    go = lambda m, p: m[:3, :3] @ p + m[:3, 3]
    for i, S in enumerate(('Right', 'Left')):
        s = (-1, 1)[i]; h, H, Rt, ((b, toe), (a, ank), (k, knee)) = o['legs'][i]; m = W[S + 'UpperLeg'] = mat(Rt, h, H); R = Rt
        for n, j, v in (('LowerLeg', k, knee), ('Foot', a, ank), ('Toes', b, toe)): R = R * Rot.from_rotvec(v); m = W[S + n] = mat(R, go(m, j), j)
        lift = o['raised'][i][1]; c, J0 = M.side(COLLAR, s), M.side(M.SHOULDER, s); turn = Rot.align_vectors([J0 + lift - c], [J0 - c])[0] if np.abs(lift).max() > 1e-9 else Rot.identity(); m = W[S + 'Shoulder'] = mat(cr * turn, go(W['Spine'], c), c)
        _, J0, R, (t2, t1, wr, el) = o['arms'][i]; m = W[S + 'UpperArm'] = mat(R, go(m, J0), J0)
        for n, (j, v) in (('LowerArm', el), ('Hand', wr), ('Fingers', t1), ('FingerTips', t2)): R = R * Rot.from_rotvec(v); m = W[S + n] = mat(R, go(m, j), j)
        W[S + 'GripPoint'] = W[S + 'Hand']
    for n, cl, (k, rows), p in (('Skirt', g.skirt, SKIRT, st[0]), ('Hair', g.hair, HAIR, st[1])):
        F0, F = cl.F0, cl.frames(p)
        for c, j in enumerate(columns(cl, k)):
            for r in range(len(rows) - 1):
                a, b = rows[r], rows[r + 1]
                def basis(X, f): d = X[b, j] - X[a, j]; d = d / np.linalg.norm(d); x = f[a:b + 1, j, :, 0].mean(0); x = x - d * (x @ d); x /= np.linalg.norm(x); return np.stack([x, d, np.cross(x, d)], 1)
                W[f'{n}{c + 1:02d}_{r + 1}'] = mat(basis(p, F) @ basis(cl.X, F0).T, p[a, j], cl.X[a, j])
    return W


def bake(name):
    g, P, st = A.loop(name); os.makedirs(OUT, exist_ok=True); names = list(skeleton(g)); T = A.CLIPS[name][1]; n = len(P)
    W = np.array([[world(o, s, g)[b] for b in names] for o, s in zip(P, st)]); t = np.arange(1, n + 1) / n * T
    if name in LOOPS: W = np.concatenate([W[-1:], W]); t = np.r_[0, t]
    else: t = t - t[0]
    pick = np.unique(np.linspace(0, n - 1, 7 if name in ('run', 'walk', 'jump') else 5).round().astype(int)); V = [g.shape(P[i], st[i]) for i in pick]
    np.savez(OUT + name + '.npz', W=W.astype('f4'), t=t, names=names, blink=np.array([P[i]['blink'] for i in ([n - 1] if name in LOOPS else []) + list(range(n))]), Wp=np.array([W[i + (name in LOOPS)] for i in pick]), **{'v_' + k: np.array([v[k][0] for v in V], 'f4') for k in V[0]})
    print('baked', name, W.shape, flush=True)


if __name__ == '__main__':
    if sys.argv[1] == 'bake':
        for c in sys.argv[2:]: bake(c)
    else: import rig_build; rig_build.build(sys.argv[2])
