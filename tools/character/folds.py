"""folds.py SEG: measure the model's skirt (radius by angle and height) and limbs."""
import sys
import numpy as np
from scipy.ndimage import gaussian_filter, gaussian_filter1d
d = dict(np.load(sys.argv[1])); v, f = d['v'], d['f'][d['lab'] == 0]; T = v[f]
M = T.mean(1); arm = np.abs(M[:, 0]) > np.interp(-M[:, 2], [-.32, -.2, -.1, 0, .05, .06], [.095, .172, .208, .245, .275, 9]); ALL = T; T = T[~arm]
NA, NS = 336, 64; ang = np.linspace(0, 2 * np.pi, NA, endpoint=False); cx, cy = .02, .0
def cast(z, cx=cx, cy=cy, T=T):
    """All radii where the horizontal plane z meets the surface, per angle (0 = front)."""
    t = T[(T[:, :, 2].min(1) < z) & (T[:, :, 2].max(1) > z)]; out = [[] for _ in ang]
    for q in t:
        p = []
        for a, b in ((0, 1), (1, 2), (2, 0)):
            A, B = q[a], q[b]
            if (A[2] - z) * (B[2] - z) < 0: w = (z - A[2]) / (B[2] - A[2]); p.append(A[:2] + w * (B[:2] - A[:2]) - [cx, cy])
        if len(p) < 2: continue
        t0, t1 = [np.arctan2(k[0], -k[1]) % (2 * np.pi) for k in p]
        if abs(t0 - t1) > np.pi: t0, t1 = (t0 + 2 * np.pi, t1) if t0 < t1 else (t0, t1 + 2 * np.pi)
        if t0 > t1: t0, t1, p = t1, t0, p[::-1]
        for i in range(int(np.ceil(t0 / (2 * np.pi) * NA)), int(np.floor(t1 / (2 * np.pi) * NA)) + 1):
            th = i / NA * 2 * np.pi; u = np.array([np.sin(th), -np.cos(th)]); e = p[1] - p[0]; det = u[0] * -e[1] + u[1] * e[0]
            if abs(det) > 1e-12: out[i % NA].append((p[0][0] * -e[1] + p[0][1] * e[0]) / det)
    return out
zs = np.linspace(.300, -.325, 90); R = np.full((90, NA), np.nan)
for k, z in enumerate(zs):
    prev = np.nanmedian(R[k - 1]) if k else .10
    for i, r in enumerate(cast(z)):
        r = [x for x in r if .04 < x < .42 and (k == 0 or not np.isfinite(R[k - 1, i]) or x < R[k - 1, i] + .035)]
        if r and (z > -.18 or max(r) > .17): R[k, i] = max(r)
last = np.array([np.max(np.where(np.isfinite(R[:, i]))[0]) for i in range(NA)]); hem = gaussian_filter1d(zs[last].astype(float), 2, mode='wrap')
G = np.zeros((NS, NA))
for i in range(NA):
    ok = np.where(np.isfinite(R[:last[i] + 1, i]))[0]; G[:, i] = np.interp(np.linspace(0, last[i], NS), ok, R[ok, i])
from scipy.ndimage import median_filter
G = median_filter(G, (1, 13), mode='wrap'); G = gaussian_filter(G, (1, 2), mode=('nearest', 'wrap')); low = gaussian_filter1d(G, NA / 14, axis=1, mode='wrap')
fade = np.clip(np.linspace(0, 1, NS) / .22, 0, 1)[:, None]
fold = np.clip(G - low, -.06, .06) * fade
d.update(fold=gaussian_filter(fold, (1.5, 1), mode=('nearest', 'wrap')), flare=low.mean(1), hem=np.clip(gaussian_filter1d(hem, 5, mode='wrap') - np.median(hem), -.035, .035)); np.savez(sys.argv[1], **d)
print('flare', low.mean(1)[::9].round(3), 'fold', np.abs(G - low).max(1)[::9].round(3), 'hem', hem.min().round(3), hem.max().round(3))

# The foremost leg, knee to ankle: radius by height and angle. Where it is fused
# to its neighbours the missing arc is bridged from both sides.
zl = np.linspace(-.345, -.80, 60); L = np.zeros((60, NA)); c = np.array([-.012, -.060]); C = np.zeros((60, 2))
for k, z in enumerate(zl):
    for it in range(4):
        hit = np.array([min([x for x in r if x > .008], default=np.nan) for r in cast(z, c[0], c[1], ALL)])
        ok = np.isfinite(hit) & (hit < 1.38 * np.nanpercentile(hit, 35)); ok &= np.roll(ok, 4) & np.roll(ok, -4)
        x = np.where(ok)[0]; r = np.interp(np.arange(NA), np.r_[x - NA, x, x + NA], np.tile(hit[x], 3))
        move = np.array([(r * np.sin(ang)).mean(), (-r * np.cos(ang)).mean()]) * 1.0; c = c + move
    L[k], C[k] = r, c
L = gaussian_filter(L, (1.5, 3), mode=('nearest', 'wrap')); d.update(leg=L, legc=gaussian_filter1d(C, 2, axis=0)); np.savez(sys.argv[1], **d)
print('leg r front/side/back/side', [(round(z, 2), *(L[k, [0, 84, 168, 252]].round(3))) for k, z in enumerate(zl) if k % 10 == 0]); print(C[::12].round(3))
