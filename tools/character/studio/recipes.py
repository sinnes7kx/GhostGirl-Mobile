"""What a cosmetic recipe may say, and what it does to her meshes. A recipe is a small JSON file; see README.md."""
import re
import numpy as np

HEX = re.compile(r'^#?[0-9a-fA-F]{6}$'); ID = re.compile(r'^[a-z][a-z0-9_]{1,30}$')
hx = lambda h: np.array([int(h.lstrip('#')[i:i + 2], 16) for i in (0, 2, 4)]) / 255
sm = lambda t: (lambda t: t * t * (3 - 2 * t))(np.clip(t, 0, 1))
PATTERNS = ('stars', 'dots', 'stripes', 'checks', 'hearts'); PLACES = ('skirt', 'bodice', 'sleeves')
COLORS = dict(dress=('bodice', 'sleeves', 'belt', 'skirt', 'skirt_low', 'trim'), shoes=('upper', 'edge', 'sole', 'sock', 'stripe', 'bow', 'rose', 'metal'),
              headpiece=('foot', 'tip', 'metal', 'gem', 'stone', 'moon', 'star', 'ribbon', 'rose', 'rose_dark', 'leaf'))
HORNS = ('imp', 'tall', 'ram'); LIGHTS = ('none', 'soft', 'sparkle', 'moonlit'); LARGEST = dict(halo=1.2)       # a larger halo does not fit its picture
# A headpiece has only the colours of its own style.
PARTS = {**{k: ('foot', 'tip', 'metal', 'gem') for k in HORNS}, 'tiara': ('metal', 'gem', 'stone'), 'halo': ('moon', 'star', 'metal', 'gem'), 'bow': ('ribbon', 'metal', 'gem'), 'comb': ('rose', 'rose_dark', 'leaf', 'metal', 'gem')}
FIELDS = dict(dress=('id', 'kind', 'name', 'from', 'colors', 'pattern', 'lace', 'puff'), hair=('id', 'kind', 'name', 'style', 'color'), shoes=('id', 'kind', 'name', 'style', 'colors', 'pearl', 'material'), headpiece=('id', 'kind', 'name', 'style', 'colors', 'size', 'light'))
BASES = dict(dress=('white', 'patchwork', 'gothic'), hair=('long', 'bun', 'braid', 'curls', 'bob'), shoes=('ivory', 'rose', 'patch', 'glass'), headpiece=tuple(PARTS))
TAKEN = {'patchwork', 'gothic', 'bridal', 'bloody', 'bun', 'braid', 'curls', 'bob', 'pigtails', 'ivory', 'rose', 'patch', 'glass', 'hair', 'shoes', 'feet',
         'silver_imp', 'moon_pearl', 'crescent_stars', 'black_rose', 'moon_satin', 'thorn', 'moon', 'ink_spore', 'jade_caps'}


def colors(kind, style=None):
    """The parts that may have a colour of their own."""
    return PARTS.get(style if isinstance(style, str) else None, PARTS['imp']) if kind == 'headpiece' else COLORS.get(kind, ())


def problems(r):
    """Everything wrong with a recipe, in words; empty when it can be made."""
    if not isinstance(r, dict): return ['a recipe is one JSON object']
    bad = []; kind = r.get('kind')
    if kind not in FIELDS: return [f'"kind" must be one of {", ".join(FIELDS)}']
    if not ID.match(str(r.get('id', ''))): bad.append('"id" must be 2-31 small letters, digits or _, starting with a letter')
    elif r['id'] in TAKEN: bad.append(f'"id": "{r["id"]}" already exists in the game, choose another')
    bad += [f'unknown field "{k}"; a {kind} may have {", ".join(FIELDS[kind])}' for k in r if k not in FIELDS[kind]]
    base = 'from' if kind == 'dress' else 'style'
    if r.get(base, BASES[kind][0]) not in BASES[kind]: bad.append(f'"{base}" must be one of {", ".join(BASES[kind])}')
    def color(where, v):
        if not (isinstance(v, str) and HEX.match(v)): bad.append(f'{where} must be a colour such as "2b2f5e"')
    if 'color' in r: color('"color"', r['color'])
    if 'lace' in r: color('"lace"', r['lace'])
    cs = r.get('colors', {}); allowed = colors(kind, r.get(base))
    if not isinstance(cs, dict): bad.append('"colors" must be an object')
    else:
        for k, v in cs.items(): bad.append(f'unknown colour "{k}"; use {", ".join(allowed)}') if k not in allowed else color(f'"colors.{k}"', v)
    if 'puff' in r and not (isinstance(r['puff'], (int, float)) and 0 <= r['puff'] <= 1): bad.append('"puff" is a number from 0 to 1')
    if 'size' in r:
        top = LARGEST.get(str(r.get('style')), 1.3)
        if not (type(r['size']) in (int, float) and .7 <= r['size'] <= top): bad.append(f'"size" is a number from 0.7 to {top}')
    if r.get('light', 'soft') not in LIGHTS: bad.append(f'"light" must be one of {", ".join(LIGHTS)}')
    if 'pearl' in r and not isinstance(r['pearl'], bool): bad.append('"pearl" is true or false')
    if r.get('material', 'satin') not in ('satin', 'patent', 'glass'): bad.append('"material" must be satin, patent or glass')
    p = r.get('pattern')
    if p is not None:
        if not isinstance(p, dict): return bad + ['"pattern" must be an object']
        bad += [f'unknown field "pattern.{k}"' for k in p if k not in ('type', 'color', 'on', 'count')]
        if p.get('type') not in PATTERNS: bad.append(f'"pattern.type" must be one of {", ".join(PATTERNS)}')
        color('"pattern.color"', p.get('color'))
        if not (isinstance(p.get('on', ['skirt']), list) and all(q in PLACES for q in p.get('on', ['skirt']))): bad.append(f'"pattern.on" is a list of {", ".join(PLACES)}')
        n = p.get('count', 16)
        if not (isinstance(n, int) and not isinstance(n, bool) and 4 <= n <= 24): bad.append('"pattern.count" is a whole number from 4 to 24: how many go around the skirt')
    return bad


def needs(r):
    """Her working files that a recipe cannot be made without."""
    if r['kind'] in ('shoes', 'headpiece'): return []
    if r['kind'] == 'hair': return ['lite.npz' if r.get('style', 'long') == 'long' else 'hair/body.npz']
    return ['lite.npz'] + ([f'outfit_{r["from"]}.npz'] if r.get('from', 'white') != 'white' else [])


def mark(kind, u, v, soft):
    """How much of a pattern covers each point; u and v count its repeats, v downwards."""
    if kind == 'stripes': return sm((np.abs(np.modf(u + 100)[0] - .5) - .25) / soft + .5)
    if kind == 'checks': a, b = (np.sin(2 * np.pi * q) / (2 * np.pi) for q in (u / 2, v / 2)); return sm(np.sign(a * b) * np.minimum(np.abs(a), np.abs(b)) / soft + .5)
    row = np.floor(v); x = np.modf(u + 100 + .5 * (row % 2))[0] - .5; y = .5 - np.modf(v + 100)[0]
    if kind == 'dots': d = np.hypot(x, y) - .20
    elif kind == 'hearts':
        k = .72; q, z = np.abs(x) / k, y / k + .55; tip = np.minimum(q ** 2 + (z - 1) ** 2, (q - .5 * np.maximum(q + z, 0)) ** 2 + (z - .5 * np.maximum(q + z, 0)) ** 2); d = k * np.where(q + z > 1, np.hypot(q - .25, z - .75) - .35355, np.sqrt(tip) * np.sign(q - z))
    else: a = np.arctan2(x, y); k = np.pi / 5; a = np.abs((a + k) % (2 * k) - k); r = np.hypot(x, y); d = r * np.cos(a) - .30 + 1.75 * r * np.sin(a) * .62       # five points
    return sm(.5 - d / soft)


def dress(r, lite, old=None):
    """Her dress in new colours: arrays that take the place of those in lite.npz. old: outfit_NAME.npz the recipe starts from."""
    import outfits as O
    d = dict(old) if old is not None else {}; get = lambda k: np.array(d.get(k, lite[k]), float); c = {k: hx(v) for k, v in r.get('colors', {}).items()}; plain = old is None
    v, top, skirt = get('top_v'), get('top_c'), get('skirtc'); t, l, a, out, w = O.sleeve(v)
    def dye(x, col, whole): x = x.reshape(-1, 3); g = x.max(1) / max(np.quantile(x.max(1), .9), .05); return np.clip(col[None] * (1 if whole else (.35 + .65 * g.clip(0, 1.3))[:, None]), 0, 1)
    body = dye(top, c['bodice'], plain) if 'bodice' in c else top; arm = dye(top, c.get('sleeves', c.get('bodice')), plain) if {'sleeves', 'bodice'} & set(c) else top; top = body * (1 - w[:, None]) + arm * w[:, None]
    R, C = skirt.shape[:2]; row, col = np.meshgrid(np.linspace(0, 1, R), np.arange(C) / C, indexing='ij')
    if 'skirt' in c:
        lo = c.get('skirt_low', c['skirt']); k = sm((row - .15) / .8)[..., None]; g = c['skirt'] * (1 - k) + lo * k; skirt = g if plain else dye(skirt, np.ones(3), False).reshape(skirt.shape) * g
        if 'tier_c' in d: tv = get('tier_v'); k = sm((tv[:, 2].max() - tv[:, 2]) / np.ptp(tv[:, 2]))[:, None]; d['tier_c'] = dye(get('tier_c'), np.ones(3), False) * (c['skirt'] * (1 - k) + lo * k)
    p = r.get('pattern')
    if p:
        ink = hx(p['color']); on = p.get('on', ['skirt']); n = p.get('count', 16)
        if 'skirt' in on:                                        # laid out by the true width of the cloth, so nothing is stretched
            ring = lite['skirt'].astype(float); wide = np.linalg.norm(np.diff(ring, axis=1, append=ring[:, :1]), axis=-1).sum(1); high = np.r_[0, np.cumsum(np.linalg.norm(np.diff(ring, axis=0), axis=-1).mean(1))]; size = wide[-1] / n
            soft = .16; V = np.broadcast_to((high / size)[:, None], row.shape); U = col * n; m = mark(p['type'], U, V, soft) * sm((row - .04) / .06); skirt = skirt * (1 - m[..., None]) + ink * m[..., None]
        else: size = .09
        U, V = np.arctan2(v[:, 0], -v[:, 1]) * .10 / (size * .62), -v[:, 2] / (size * .62)
        if 'bodice' in on: m = (mark(p['type'], U, V, .2) * (1 - w))[:, None]; top = top * (1 - m) + ink * m
        if 'sleeves' in on: m = (mark(p['type'], a * .058 / (size * .62), t * .15 / (size * .62), .2) * w)[:, None]; top = top * (1 - m) + ink * m
    trim = c.get('trim')
    if trim is not None: m = (sm((t - .86) / .03) * w)[:, None]; top = top * (1 - m) + trim * m; k = sm((row - .955) / .012)[..., None]; skirt = skirt * (1 - k) + trim * k; d['hemc'] = trim
    if 'lace' in r:                                              # scallops with a small flower in each, along the hem
        la = hx(r['lace']); m = (col * 30) % 1 - .5; arch = lambda y, h: np.exp(-((row - y - h * (1 - 4 * m * m)) / .012) ** 2); k = np.clip(arch(.85, .035) + arch(.93, .035) + np.exp(-(np.hypot(m / .20, (row - .905) / .022)) ** 2), 0, 1)[..., None]; skirt = skirt * (1 - k) + la * k; d['hemc'] = la
    if 'belt' in c or 'bodice' in c: d['belt_c'] = np.tile(c.get('belt', c.get('bodice')), (len(get('belt_c')), 1))
    if r.get('puff'): v = v + out * (w * r['puff'] * .020 * np.sin(np.pi * np.clip(t * 1.05 + .02, 0, 1)) ** .8 * (t < .95) * (l > .03))[:, None]
    d.update(top_v=v.astype('f4'), top_f=np.array(d.get('top_f', lite['top_f'])), top_c=np.clip(top, 0, 1), skirtc=np.clip(skirt, 0, 1), hemc=np.asarray(d.get('hemc', c.get('skirt_low', c.get('skirt', lite['hemc'])))))
    return d


def tint(c, color):
    """Hair in another colour, with its own light and dark strands."""
    g = c.max(1); g = g / np.quantile(g, .8); k = hx(color); return np.clip(k * (.30 + .70 * g.clip(0, 1.25))[:, None] + .10 * np.clip(g - 1, 0, 1)[:, None], 0, 1)


def shoe_style(r, base):
    """The entry of heels.STYLES for a shoe recipe."""
    q = {**base, **{k: v.lstrip('#') for k, v in r.get('colors', {}).items()}}
    if 'pearl' in r: q['pearl'] = r['pearl']
    if 'material' in r: q['cloth'] = r['material']
    return q
