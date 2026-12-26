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
    for wrong in (dict(id='../up'), dict(id='gothic'), dict(kind='hat'), dict(wings=1), dict(colors=dict(bodice='blue')), dict(pattern=dict(type='stars', color='ffffff', count=99)), dict(pattern=dict(type='dots')), dict(puff=2)): assert recipes.problems({**ok, **wrong}), wrong
    assert not recipes.problems(ok) and recipes.problems([]) and recipes.problems(dict(id='x1', kind='hair', style='mohawk'))


def test_layers():
    """A small plate before a large one: each layer alone, and what hides what."""
    s = trace.Stage([quad(0, .3, [.9, .2, .2], 'body'), quad(-.2, .15, [.2, .2, .9], 'dress')]); r = s.shoot(dict(all=(('body', 'dress'), ()), seen=(('dress',), ('body',)), body=(('body',), ()), left=(('body',), ('dress',))), (0, 0, 0), 1., 0, 64, 64, pitch=0., masks=('seen',)); a = r['all']
    assert a[32, 32, 2] > a[32, 32, 0] and a[32, 16, 0] > a[32, 16, 2] and a[2, 2, 3] == 0; assert r['seen'][32, 32, 3] == 1 and r['seen'][32, 16, 3] == 0
    assert r['body'][32, 32, 3] == 1 and r['body'][32, 32, 0] > r['body'][32, 32, 2]; assert r['left'][32, 32, 3] == 0 and r['left'][32, 16, 3] == 1
    b = s.shoot(dict(all=(('body', 'dress'), ())), (0, 0, 0), 1., 0, 64, 64, pitch=0.)['all']; assert np.array_equal(a, b), 'the same picture twice is the same picture'


if __name__ == '__main__':
    for n, f in list(globals().items()):
        if n.startswith('test_'): f(); print('PASS', n)
