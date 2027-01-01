"""Headpieces as real shapes for the Wardrobe's 3D view: art/parlour/models/ID.glb, one unit as in head_pieces.py, the
crown of her head in the origin, y up, her face to +z. Colours are in the points; how metallic a part shines is their alpha.

    GG_WORK=somewhere python head_models.py [ID...]"""
import sys, os, json, struct, types
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path[:0] = [HERE, HERE + '/../full_model']; sys.modules.setdefault('scene', types.ModuleType('scene'))
import numpy as np
import head_pieces as P, headpiece as HP, trace
OUT = HERE + '/../../../art/parlour/models/'; SHINE = dict(gold=1., pearl=.75, glass=.75, moon=.6, horn=.45, satin=.3, petal=.15, plain=.15)
OWN = dict(tiara_moon_pearl='tiara', halo_crescent_stars='halo', horns_silver_imp='imp', comb_black_rose='comb', bow_moon_satin='bow')
# The everyday pieces, whose recipes were not kept in examples/.
MORE = [dict(id='black_imp_horns', style='imp', size=1.2, colors=dict(foot='000000', tip='000000', metal='ffffff', gem='ffffff')),
        dict(id='night_horns', style='tall', colors=dict(foot='0d0a12', tip='8a3fc0', metal='c3c3d2', gem='f3edf4')),
        dict(id='sky_tiara', style='tiara', colors=dict(metal='ffd700', gem='ffffff', stone='3a6fd8'))]


def recipes():
    out = {i: dict(id=i.split('_', 1)[1], style=s) for i, s in OWN.items()}
    for r in [r for n in ('headpieces', 'storybook_headpieces') if os.path.exists(f'{HERE}/examples/{n}.json') for r in json.load(open(f'{HERE}/examples/{n}.json'))] + MORE: out[HP.game_id(r)] = r
    return out


def coarse():
    """Fewer points for the small things; on a phone a pearl is three pixels wide."""
    import crowns as K
    ball, tube = P.H.ball, P.tube
    def few(r, at, sq=(1, 1, 1)): a, b = np.meshgrid(np.linspace(0, np.pi, 7), np.linspace(0, 2 * np.pi, 10, endpoint=False), indexing='ij'); return P.H.grid(np.stack([np.sin(a) * np.cos(b), np.sin(a) * np.sin(b), np.cos(a)], -1) * r * np.array(sq) + at, True)
    def thin(Q, r, n=90, m=14, closed=False, flat=1.): return tube(Q, r, n, m, closed, flat) if n in (150, 170) or np.size(r) > 30 else tube(Q, r, max(8, n * 2 // 5), 6 if m < 16 else 12, closed, flat)
    P.H.ball = few; P.tube = thin
    for name in ('tube', 'ball'):
        if hasattr(K, name): setattr(K, name, dict(tube=thin, ball=few)[name])


def glb(parts, path):
    v, n, c, f, k = [], [], [], [], 0
    for p in parts: v.append(p['v']); n.append(trace.normals(p['v'], p['f'])); c.append(np.c_[np.clip(p['c'], 0, 1), np.full(len(p['v']), SHINE[p['kind']])]); f.append(p['f'] + k); k += len(p['v'])
    turn = lambda q: np.stack([q[:, 0], q[:, 2], -q[:, 1]], 1); v = turn(np.concatenate(v) - HP.CROWN).astype('<f4'); n = turn(np.concatenate(n)).astype('<f4'); c = (np.concatenate(c) * 255 + .5).astype('u1'); f = np.concatenate(f).astype('<u2' if k < 65536 else '<u4')
    body = [q.tobytes() for q in (v, n, c, f)]; body = [b + b'\0' * (-len(b) % 4) for b in body]; at = np.cumsum([0] + [len(b) for b in body]); acc = lambda i, count, kind, comp, **more: dict(bufferView=i, componentType=comp, count=count, type=kind, **more)
    doc = json.dumps(dict(asset=dict(version='2.0'), scene=0, scenes=[dict(nodes=[0])], nodes=[dict(mesh=0, name='Headpiece')], meshes=[dict(primitives=[dict(attributes=dict(POSITION=0, NORMAL=1, COLOR_0=2), indices=3)])], buffers=[dict(byteLength=int(at[-1]))], bufferViews=[dict(buffer=0, byteOffset=int(at[i]), byteLength=len(b)) for i, b in enumerate(body)],
        accessors=[acc(0, k, 'VEC3', 5126, min=v.min(0).tolist(), max=v.max(0).tolist()), acc(1, k, 'VEC3', 5126), acc(2, k, 'VEC4', 5121, normalized=True), acc(3, f.size, 'SCALAR', 5123 if f.itemsize == 2 else 5125)])).encode(); doc += b' ' * (-len(doc) % 4); body = b''.join(body)
    open(path, 'wb').write(struct.pack('<4sII', b'glTF', 2, 28 + len(doc) + len(body)) + struct.pack('<I4s', len(doc), b'JSON') + doc + struct.pack('<I4s', len(body), b'BIN\0') + body); return k, len(f)


if __name__ == '__main__':
    os.makedirs(OUT, exist_ok=True); coarse(); all_of = recipes()
    for i in sys.argv[1:] or all_of: print(i, *glb(HP.mesh(all_of[i]), OUT + i + '.glb'), os.path.getsize(OUT + i + '.glb') // 1024, 'KB')
