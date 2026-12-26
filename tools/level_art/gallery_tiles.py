"""Lay the painted gallery ledge over a room's floors at its own proportions:
python3 tools/level_art/gallery_tiles.py moon_lock long_chain
Every floor that carries GalleryTile sprites gets them anew. Shallow ledges crop the arcade, deep ones repeat it in
shadow; nothing is stretched. The sprites stay ordinary nodes in the scene."""
import os, re, sys
ROOT = os.path.dirname(os.path.abspath(__file__)) + '/../../rooms/'
K = .575; W, H, ARCADE = 200, 180, 86                                               # texture size, where its arches start


def tiles(parent, w, h):
    out = []; y = row = 0
    while y < h - .5:
        top = 0 if row == 0 else ARCADE; tall = min((H - top) * K, h - y); x = 0; tint = 1 if row == 0 else max(.2, .62 * .72 ** (row - 1))
        while x < w - .5:
            broad = min(W * K, w - x)
            out.append(f'[node name="GalleryTile{row}_{round(x)}" type="Sprite2D" parent="{parent}"]\ncentered = false\nposition = Vector2({x:g},{y:g})\n'
                       f'texture = ExtResource("99_surface")\nregion_enabled = true\nregion_rect = Rect2(0,{top},{broad / K:.6g},{tall / K:.6g})\nscale = Vector2({K},{K})\n'
                       + (f'modulate = Color({tint * .92:.3g},{tint * .87:.3g},{min(1, tint * 1.05):.3g},1)\n' if row else ''))
            x += W * K
        y += (H - top) * K; row += 1
    return out


for room in sys.argv[1:]:
    path = f'{ROOT}{room}.tscn'; s = open(path).read()
    old = r'\[node name="Gallery(?:Tile|Base)\w*" type="Sprite2D" parent="(\w+)"\]\n(?:[^\[\n][^\n]*\n)*\n?'
    parents = list(dict.fromkeys(re.findall(old, s))); s = re.sub(old, '', s).rstrip('\n') + '\n'
    for p in parents:
        body = re.search(r'\[node name="%s"[^\n]*\]\n((?:[^\[\n][^\n]*\n)*)' % p, s)[1]
        w, h = map(float, re.search(r'^size = Vector2\(([\d.]+), ?([\d.]+)\)', body, re.M).groups())
        s += '\n' + '\n'.join(tiles(p, w, h))
    open(path, 'w').write(s); print(room, parents)
