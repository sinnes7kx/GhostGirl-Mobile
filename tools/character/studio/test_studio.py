"""python tools/character/studio/test_studio.py   recipes and light, in a few seconds; needs none of her files."""
import glob, json, os, sys
HERE = os.path.dirname(os.path.abspath(__file__)); sys.path.insert(0, HERE)
import numpy as np
import recipes, trace


def quad(z, size, c, group): v = np.array([[-size, z, -size], [size, z, -size], [size, z, size], [-size, z, size]], float); return dict(v=v, f=np.array([[0, 1, 2], [0, 2, 3]]), c=np.tile(c, (4, 1)), group=group)


def test_recipes():
    for p in glob.glob(HERE + '/examples/*.json'):
        q = json.load(open(p)); ids = [r['id'] for r in (q if isinstance(q, list) else [q])]; assert len(set(ids)) == len(ids)
        for r in q if isinstance(q, list) else [q]: assert not recipes.problems(r), recipes.problems(r)
    ok = dict(id='x1', kind='dress')
    for wrong in (dict(id='../up'), dict(id='gothic'), dict(kind='hat'), dict(wings=1), dict(colors=dict(bodice='blue')), dict(pattern=dict(type='stars', color='ffffff', count=99)), dict(pattern=dict(type='dots')), dict(puff=2), dict(size=1), dict(kind='headpiece', style='crown'), dict(kind='headpiece', size=2), dict(kind='headpiece', style='halo', size=1.3), dict(kind='headpiece', size=True), dict(kind='headpiece', light='neon'), dict(kind='headpiece', style='tiara', colors=dict(foot='ffffff')), dict(kind='headpiece', style=[]), dict(kind='headpiece', id='moon')): assert recipes.problems({**ok, **wrong}), wrong
    assert not recipes.problems(ok) and recipes.problems([]) and recipes.problems(dict(id='x1', kind='hair', style='mohawk'))


def test_layers():
    """A small plate before a large one: each layer alone, and what hides what."""
    s = trace.Stage([quad(0, .3, [.9, .2, .2], 'body'), quad(-.2, .15, [.2, .2, .9], 'dress')]); r = s.shoot(dict(all=(('body', 'dress'), ()), seen=(('dress',), ('body',)), body=(('body',), ()), left=(('body',), ('dress',))), (0, 0, 0), 1., 0, 64, 64, pitch=0., masks=('seen',)); a = r['all']
    assert a[32, 32, 2] > a[32, 32, 0] and a[32, 16, 0] > a[32, 16, 2] and a[2, 2, 3] == 0; assert r['seen'][32, 32, 3] == 1 and r['seen'][32, 16, 3] == 0
    assert r['body'][32, 32, 3] == 1 and r['body'][32, 32, 0] > r['body'][32, 32, 2]; assert r['left'][32, 32, 3] == 0 and r['left'][32, 16, 3] == 1
    b = s.shoot(dict(all=(('body', 'dress'), ())), (0, 0, 0), 1., 0, 64, 64, pitch=0.)['all']; assert np.array_equal(a, b), 'the same picture twice is the same picture'


def test_lessons():
    """Every lesson can be passed, and a slip in any one point fails it."""
    import copy, tempfile, lessons
    right = dict(first_shoes=dict(id='forest_heels', kind='shoes', style='ivory', colors=dict(upper='1f6b3a', bow='d4af37')), hair_colour=dict(id='violet_braid', kind='hair', style='braid', color='8a3fc0'),
        pattern_dress=dict(id='sweetheart', kind='dress', colors=dict(bodice='101014', skirt='101014'), pattern=dict(type='hearts', color='cc1122', count=10)),
        repair=dict(id='blue_stars', kind='dress', colors=dict(bodice='2244cc'), pattern=dict(type='stars', color='ffffff', count=10)),
        matching_set=[dict(id='winter_dress', kind='dress', colors=dict(skirt='88aaee'), lace='ffffff'), dict(id='winter_hair', kind='hair', color='f8f8ff'), dict(id='winter_shoes', kind='shoes', colors=dict(upper='88AAEE'))])
    right.update(first_headpiece=dict(id='sky_tiara', kind='headpiece', style='tiara', colors=dict(metal='d4af37', stone='3a6fd8')),
        horned_set=[dict(id='night_dress', kind='dress', colors=dict(skirt='6a3fb0')), dict(id='night_horns', kind='headpiece', style='tall', colors=dict(foot='101014', tip='6A3FB0'), size=1.15, light='sparkle')])
    assert set(right) == {L['id'] for L in lessons.LESSONS}
    with tempfile.TemporaryDirectory() as d:
        def grade(i, q): p = d + '/a.json'; open(p, 'w').write(q if isinstance(q, str) else json.dumps(q)); return lessons.grade(i, p)
        for L in lessons.LESSONS:
            r = grade(L['id'], right[L['id']]); assert r['ok'], r['errors']
            for place, test, value in L['checks']:
                q = copy.deepcopy(right[L['id']]); *way, last = place.split('.'); at = q
                for k in way: at = at[int(k)] if isinstance(at, list) else at[k]
                at[last] = ['bodice'] if test == 'only' else 'ff00aa' if test in ('shade', 'same') else 23 if last == 'count' else 'other'
                r = grade(L['id'], q); assert not r['ok'] and r['errors'], (L['id'], place)
            for junk in ('{oops', '[]', '{}', '5', 'null', '[[]]', '{"id": [], "kind": "dress", "pattern": 3}'): assert not grade(L['id'], junk)['ok'], junk
        example = lessons.GUIDE[lessons.GUIDE.index('Example: ') + 9:]; assert not recipes.problems(json.loads(example))


def test_headpieces():
    """Every style, smallest and largest, fits its picture and wears the colours asked for; the ram's horns stay out of her head."""
    import types; os.environ.setdefault('GG_WORK', '/tmp'); sys.modules.setdefault('scene', types.ModuleType('scene')); sys.path.insert(1, os.path.join(HERE, '..', 'full_model')); import headpiece as H
    a = np.radians(-55); X = np.array([np.cos(a), np.sin(a), 0]); half = H.P.SPAN / 2
    for style, parts in recipes.PARTS.items():
        for size in (.7, 1, recipes.LARGEST.get(style, 1.3)):
            assert not recipes.problems(dict(id='x1', kind='headpiece', style=style, size=size))
            v = np.concatenate([p['v'] for p in H.mesh(dict(style=style, size=size))]) - H.CROWN; assert np.isfinite(v).all() and max(np.abs(v @ X).max(), np.abs(v[:, 2]).max()) < half, (style, size, 'does not fit')
        for part in parts:
            r = dict(id='x1', kind='headpiece', style=style, colors={part: '00ff00'}); assert not recipes.problems(r); assert any((np.abs(p['c'] - [0, 1, 0]).max(1) < .2).any() for p in H.mesh(r)), (style, part, 'is not used')
        assert f'"{H.game_id(dict(id="x1", style=style))}": {{' in H.catalog(dict(id='x1', style=style))
    for s in (-1, 1):
        for size in (.7, 1, 1.3): _, _, line, thick, _, k = H.horn('ram', s, size); q = np.linalg.norm((line - H.C) / H.R, axis=1); assert (q[k > .2] > 1 + thick[k > .2] / H.R.max()).all(), 'a horn sinks into her head'


def test_needs():
    n = recipes.needs; assert n(dict(kind='shoes')) == [] and n(dict(kind='headpiece')) == [] and n(dict(kind='dress')) == ['lite.npz'] and n(dict(kind='dress', **{'from': 'gothic'})) == ['lite.npz', 'outfit_gothic.npz'] and n(dict(kind='hair')) == ['lite.npz'] and n(dict(kind='hair', style='bun')) == ['hair/body.npz']


if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_'): f(); print('PASS', n)
