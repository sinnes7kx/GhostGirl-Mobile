"""Practice for a program that learns to write recipes (Lily). The checks are fixed here, no model judges anything.

lessons.py guide               how recipes work, short enough for a small model's prompt
lessons.py list                the lessons as JSON, easiest first
lessons.py grade ID FILE.json  checks an answer; prints JSON; exit code 0 passed, 1 not passed, 2 wrong command

Nothing is drawn and her model files are not needed."""
import os, sys, json, colorsys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import recipes

LIMIT = 'Shows that she can write a correct recipe. Whether it looks good is for a person to judge from the snapshots.'
# A check is (place, test, value). Place: a path into the recipe; in a batch it starts with the number of the look.
LESSONS = [
    dict(id='first_shoes', project='Ghost Girl shoes', title='A first pair of shoes',
         task='Write one shoes recipe with id "forest_heels", starting from the style ivory, with a green upper and a gold bow.',
         checks=[('id', 'is', 'forest_heels'), ('kind', 'is', 'shoes'), ('style', 'is', 'ivory'), ('colors.upper', 'shade', 'green'), ('colors.bow', 'shade', 'gold')]),
    dict(id='hair_colour', project='Ghost Girl hair', title='A braid in a new colour',
         task='Write one hair recipe with id "violet_braid": the braid, in purple.',
         checks=[('id', 'is', 'violet_braid'), ('kind', 'is', 'hair'), ('style', 'is', 'braid'), ('color', 'shade', 'purple')]),
    dict(id='first_headpiece', project='Ghost Girl headpieces', title='A tiara',
         task='Write one headpiece recipe with id "sky_tiara": the tiara, in gold metal with blue stones.',
         checks=[('id', 'is', 'sky_tiara'), ('kind', 'is', 'headpiece'), ('style', 'is', 'tiara'), ('colors.metal', 'shade', 'gold'), ('colors.stone', 'shade', 'blue')]),
    dict(id='pattern_dress', project='Ghost Girl dresses', title='A dress with a pattern',
         task='Write one dress recipe with id "sweetheart": bodice and skirt black, and between 8 and 12 red hearts around the skirt only.',
         checks=[('id', 'is', 'sweetheart'), ('kind', 'is', 'dress'), ('colors.bodice', 'shade', 'black'), ('colors.skirt', 'shade', 'black'), ('pattern.type', 'is', 'hearts'),
                 ('pattern.color', 'shade', 'red'), ('pattern.on', 'only', ['skirt']), ('pattern.count', 'between', [8, 12])]),
    dict(id='repair', project='Ghost Girl dresses', title='Repair a broken recipe',
         task='This recipe is refused. Correct it and keep what it wanted: a blue bodice, white stars, 10 around the skirt. Use the id "blue_stars".\n'
              '{"id": "Blue Stars!", "kind": "dress", "colors": {"bodice": "blue"}, "pattern": {"type": "star", "color": "white", "count": "10"}, "sparkle": true}',
         checks=[('id', 'is', 'blue_stars'), ('kind', 'is', 'dress'), ('colors.bodice', 'shade', 'blue'), ('pattern.type', 'is', 'stars'), ('pattern.color', 'shade', 'white'), ('pattern.count', 'is', 10)]),
    dict(id='matching_set', project='Ghost Girl collections', title='A matching set',
         task='Write a JSON list of three recipes in this order: a dress with id "winter_dress", hair with id "winter_hair" and shoes with id "winter_shoes". '
              'The skirt and the upper of the shoes have the same blue, the hair is white, and the dress has a white lace hem.',
         checks=[('0.id', 'is', 'winter_dress'), ('1.id', 'is', 'winter_hair'), ('2.id', 'is', 'winter_shoes'), ('0.kind', 'is', 'dress'), ('1.kind', 'is', 'hair'), ('2.kind', 'is', 'shoes'),
                 ('0.colors.skirt', 'shade', 'blue'), ('2.colors.upper', 'same', '0.colors.skirt'), ('1.color', 'shade', 'white'), ('0.lace', 'shade', 'white')]),
    dict(id='horned_set', project='Ghost Girl headpieces', title='Horns that match a dress',
         task='Write a JSON list of two recipes in this order: a dress with id "night_dress" and a purple skirt, and a headpiece with id "night_horns". '
              'The headpiece is the tall horns, black at the foot, with the tip in exactly the purple of the skirt. Its size is from 1.1 to 1.2 and its light is sparkle.',
         checks=[('0.id', 'is', 'night_dress'), ('1.id', 'is', 'night_horns'), ('0.kind', 'is', 'dress'), ('1.kind', 'is', 'headpiece'), ('1.style', 'is', 'tall'), ('0.colors.skirt', 'shade', 'purple'),
                 ('1.colors.foot', 'shade', 'black'), ('1.colors.tip', 'same', '0.colors.skirt'), ('1.size', 'number', [1.1, 1.2]), ('1.light', 'is', 'sparkle')]),
]

GUIDE = 'Answer with JSON only: one recipe object, or a list of them. "id" (2-31 small letters, digits or _, starting with a letter) and "kind" are required.\n' + '\n'.join(
    f'{k}: fields {", ".join(recipes.FIELDS[k])}; "{"from" if k == "dress" else "style"}" is one of {", ".join(recipes.BASES[k])}' + (f'; "colors" may have {", ".join(recipes.COLORS[k])}.' if k in recipes.COLORS and k != 'headpiece' else '.') for k in recipes.FIELDS) + \
    '\nHeadpiece colours: ' + '; '.join(f'{"/".join(q for q in recipes.PARTS if recipes.PARTS[q] == v)}: {", ".join(v)}' for v in dict.fromkeys(recipes.PARTS.values())) + f'. imp, tall and ram are horns. "size" is 0.7 to 1.3, for a halo to 1.2. "light" is one of {", ".join(recipes.LIGHTS)}.' + \
    f'\nEvery colour is a string of six hex digits without #, never a word. "lace" is a colour. "puff" is 0 to 1.\n"pattern" is an object: "type" ({", ".join(recipes.PATTERNS)}), "color", "on" (a list of {", ".join(recipes.PLACES)}) and "count", a whole number from 4 to 24.\n' \
    'Example: {"id": "mint_dots", "kind": "dress", "colors": {"skirt": "9fe0c4"}, "pattern": {"type": "dots", "color": "ffffff", "on": ["skirt"], "count": 12}}'


def shade(color, name):
    try: h, l, s = colorsys.rgb_to_hls(*(int(color.lstrip('#')[i:i + 2], 16) / 255 for i in (0, 2, 4)))
    except (AttributeError, ValueError): return False
    h *= 360
    if name == 'black': return l < .16
    if name == 'white': return l > .88
    low, high = dict(red=(345, 375), gold=(35, 62), green=(80, 170), blue=(185, 255), purple=(255, 312))[name]
    return s > .2 and .12 < l < .9 and (low <= h <= high or low <= h + 360 <= high)


def find(q, place):
    for k in place.split('.'):
        try: q = q[int(k)] if isinstance(q, list) else q[k]
        except (KeyError, IndexError, TypeError, ValueError): return None
    return q


def passes(q, place, test, value):
    v = find(q, place)
    if test == 'is': return type(v) is type(value) and v == value
    if test == 'shade': return shade(v, value)
    if test == 'only': return (['skirt'] if v is None else v) == value                        # the skirt is what the studio takes by itself
    if test == 'between': return type(v) is int and value[0] <= v <= value[1]
    if test == 'number': return type(v) in (int, float) and value[0] <= v <= value[1]
    w = find(q, value); return isinstance(v, str) and isinstance(w, str) and v.lower() == w.lower()


def grade(lesson, path):
    """The outcome in the shape of a learning journal: checks that ran, the file they ran against, and what they do not show."""
    L = next(q for q in LESSONS if q['id'] == lesson); checks = []
    add = lambda name, ok, say='': checks.append(dict(name=name, ok=bool(ok), say='' if ok else say))
    try: q = json.load(open(path, encoding='utf-8-sig')); add('readable JSON', True)
    except (OSError, ValueError) as e: q = None; add('readable JSON', False, str(e))
    if checks[0]['ok']:
        bad = [e for r in (q if isinstance(q, list) else [q]) for e in recipes.problems(r)]; add('the studio accepts it', q != [] and not bad, '; '.join(bad) or 'the list is empty')
        for place, test, value in L['checks']:
            want = dict(shade=f'a {value} colour', only=f'only {value}', between=f'from {value[0]} to {value[-1]}' if test in ('between', 'number') else '', same=f'the same as {value}', number=f'from {value[0]} to {value[-1]}' if test == 'number' else '').get(test, json.dumps(value))
            add(f'{place} is {want}', passes(q, place, test, value), f'found {json.dumps(find(q, place))}')
    ok = all(c['ok'] for c in checks)
    return dict(ok=ok, lesson=L['id'], title=L['title'], project=L['project'], skill='Ghost Girl cosmetic recipes', path=os.path.abspath(path), checks=checks, errors=[f'{c["name"]}: {c["say"]}' for c in checks if not c['ok']], limit=LIMIT)


def main(a):
    if a == ['guide']: print(GUIDE); return 0
    if a == ['list']: print(json.dumps([{k: L[k] for k in ('id', 'title', 'project', 'task')} for L in LESSONS], indent=1)); return 0
    if len(a) == 3 and a[0] == 'grade' and a[1] in [L['id'] for L in LESSONS]: r = grade(*a[1:]); print(json.dumps(r, indent=1)); return 0 if r['ok'] else 1
    print(__doc__, file=sys.stderr); return 2


if __name__ == '__main__': sys.exit(main(sys.argv[1:]))
