"""wardrobe_cards.py   the pictures of the Wardrobe collection, made from the art the game already has (needs Pillow)

art/menu/wardrobe_plate.webp        the painted Wardrobe without its girl, cards and lettering
art/menu/wardrobe_card*.webp        its small card frame and the glowing one, empty inside
art/menu/wardrobe_name/action.webp  the swirl under a name and the big button
art/parlour/wardrobe/ID.png         one icon per cosmetic: alone, the same size, on the same light"""
import os, re, sys
from PIL import Image, ImageChops, ImageDraw, ImageEnhance, ImageFilter
ROOT = os.path.dirname(os.path.dirname(os.path.abspath(__file__)))
MENU, PARLOUR, GIRL = (os.path.join(ROOT, *p) for p in (('art', 'menu'), ('art', 'parlour'), ('art', 'player', 'girl')))
SIZE = 320
NIGHT = (21, 18, 30)


def load(*path): return Image.open(os.path.join(*path)).convert('RGBA')


def soft_box(size, box, blur, radius=0):
    m = Image.new('L', size, 0); ImageDraw.Draw(m).rounded_rectangle(box, radius, fill=255); return m.filter(ImageFilter.GaussianBlur(blur))


# ------------------------------------------------------------------ the painted screen

def plate():
    art = load(MENU, 'exact_wardrobe_live.webp').convert('RGB'); w, h = art.size; art.paste(art.crop((1600, 455, w, 560)), (1600, 350))   # the arrow on the right border
    sky = Image.new('RGB', (1, 8)); [sky.putpixel((0, i), c) for i, c in enumerate([(38, 32, 50), (30, 26, 42), (24, 21, 34), (21, 18, 30), (21, 18, 30), (24, 20, 33), (31, 26, 41), (36, 30, 47)])]
    sky = sky.resize((w, h), Image.BICUBIC); m = Image.new('L', (w, h), 0); d = ImageDraw.Draw(m)
    d.rectangle((385, 196, 1590, 772), fill=255); d.rectangle((1540, 262, 1636, 550), fill=255); d.rectangle((470, 158, 705, 230), fill=255)     # cards, arrows and what is written under them
    d.polygon([(120, 100), (320, 80), (360, 250), (470, 520), (480, 905), (270, 905), (215, 740), (120, 590), (36, 566), (36, 300), (72, 262), (80, 150)], fill=255)  # the painted girl
    out = Image.composite(sky, art, m.filter(ImageFilter.GaussianBlur(11))); d.rectangle((0, 0, w, h), fill=0); d.rounded_rectangle((690, 80, 990, 138), 20, fill=255); out = Image.composite(sky, out, m.filter(ImageFilter.GaussianBlur(5))); side = out.crop((w - 34, 228, w, 566)).transpose(Image.FLIP_LEFT_RIGHT); out.paste(side, (0, 228)); out.save(os.path.join(MENU, 'wardrobe_plate.webp'), quality=92)


def ornament(im, low=34, high=92):
    """Only the bright metal and its light; the dark of the painting becomes clear."""
    r, g, b, _ = im.split(); top = ImageChops.lighter(ImageChops.lighter(r, g), b)
    im.putalpha(top.point(lambda v: max(0, min(255, int((v - low) * 255 / (high - low)))))); return im


def frames():
    strip = load(MENU, 'wardrobe_carousel_0.webp')
    for name, source, box, inner in (('wardrobe_card', strip, (520, 96, 734, 374), (20, 22, 194, 258)), ('wardrobe_card_glow', load(MENU, 'wardrobe_carousel_2.webp'), (0, 0, 296, 406), (24, 44, 270, 378))):
        im = ornament(source.crop(box), 40, 100 if name.endswith('card') else 130); hole = soft_box(im.size, inner, 2, 14); im.putalpha(ImageChops.subtract(im.getchannel('A'), hole)); im.save(os.path.join(MENU, name + '.webp'), quality=95, exact=True)
    live = load(MENU, 'exact_wardrobe_live.webp')
    im = ornament(live.crop((455, 625, 860, 740)), 58, 112); im.putalpha(ImageChops.subtract(im.getchannel('A'), soft_box(im.size, (80, 0, 325, 82), 3, 10))); im.save(os.path.join(MENU, 'wardrobe_name.webp'), quality=95, exact=True)
    im = ornament(live.crop((1118, 638, 1502, 738)), 40, 96); im.putalpha(ImageChops.subtract(im.getchannel('A'), soft_box(im.size, (46, 26, 338, 74), 3, 10))); im.save(os.path.join(MENU, 'wardrobe_action.webp'), quality=95, exact=True)


# ------------------------------------------------------------------ icons

def finish(name, im, room=264, light=1.0, glow=True):
    """Trim, bring to the common size, and set on a little moonlight."""
    im = im.crop(im.getchannel('A').point(lambda v: 255 if v > 24 else 0).getbbox()); k = room / max(im.size); im = im.resize((max(1, round(im.width * k)), max(1, round(im.height * k))), Image.LANCZOS)
    a = im.getchannel('A'); im = ImageEnhance.Brightness(im.convert('RGB')).enhance(light).convert('RGBA'); im.putalpha(a); at = ((SIZE - im.width) // 2, (SIZE - im.height) // 2); out = Image.new('RGBA', (SIZE, SIZE), (150, 128, 205, 0))
    if glow:
        halo = Image.new('L', (SIZE, SIZE), 0); ImageDraw.Draw(halo).ellipse((62, 62, SIZE - 62, SIZE - 62), fill=62); out.putalpha(halo.filter(ImageFilter.GaussianBlur(32)))
    one = Image.new('RGBA', (SIZE, SIZE)); one.paste(im, at); shade = Image.new('RGBA', (SIZE, SIZE), (10, 6, 18, 0)); shade.putalpha(ImageChops.offset(one.getchannel('A'), 3, 6).filter(ImageFilter.GaussianBlur(6)).point(lambda v: v * 6 // 10))
    save(name, Image.alpha_composite(Image.alpha_composite(out, shade), one))


def save(name, im): im.save(os.path.join(PARLOUR, 'wardrobe', name + '.png'), optimize=True)


def painted(name, path, box):
    """A painted card without its frame and caption, fading into the card it is laid on."""
    im = load(PARLOUR, path); w, h = im.size; im = im.crop([round(v * s) for v, s in zip(box, (w, h, w, h))]); im = im.resize([round(v * SIZE / max(im.size)) for v in im.size], Image.LANCZOS)
    edge = soft_box(im.size, (13, 13, im.width - 13, im.height - 13), 8, 24); im = ornament(im, 14, 58); im.putalpha(ImageChops.multiply(im.getchannel('A'), edge)); out = Image.new('RGBA', (SIZE, SIZE)); out.paste(im, ((SIZE - im.width) // 2, (SIZE - im.height) // 2)); save(name, out)


def cell(*path):
    """Her first cell of a sheet; a look that leaves a layer alone has none of its own."""
    own = os.path.join(GIRL, *path); return load(own if os.path.exists(own) else os.path.join(GIRL, path[-1])).crop((0, 0, 200, 256))


def worn(outfit, dress):
    """Her in a dress, down to just below the hem."""
    im = Image.alpha_composite(Image.alpha_composite(cell(outfit, 'idle_body.png'), dress), cell(outfit, 'idle_hair.png')); im.putalpha(ImageChops.multiply(im.getchannel('A'), soft_box(im.size, (0, 0, 200, 212), 5))); return im


def icons():
    os.makedirs(os.path.join(PARLOUR, 'wardrobe'), exist_ok=True); inside, caption = (.085, .085, .915, .915), (.085, .075, .915, .80)
    for n in ('hook_silver_thorn', 'hook_moonclasp', 'glow_pale_wisp', 'glow_rose_spark', 'trail_moon_dust', 'trail_rose_petals'): painted(n, f'icons/{n}.png', caption)
    painted('hook_bleeding_heart', 'icons/hook_default.png', caption); painted('dress_moonlace', 'icons/dress_moonlace.png', inside); painted('dress_mourning', 'dress_mourning.png', (.03, .02, .97, .98)); painted('dress_moth_wing', 'dress_moth_wing.png', (.14, .03, .97, .98))
    painted('glow_lunar_requiem', 'glow_lunar_requiem.png', (.05, .05, .95, .95)); painted('companion_midnight_watch', 'companion_midnight_watch.png', (.10, .03, .98, .98)); painted('ribbon_bone_lace', 'ribbon_bone_lace.png', (.05, .03, .98, .97))
    bow = load(PARLOUR, 'icons/bow_moon_satin.png').crop((95, 95, 417, 417)); bow.putalpha(bow.getchannel('B').point(lambda v: max(0, min(255, (v - 104) * 8)))); finish('bow_moon_satin', bow)   # seen from the front
    bright = dict(comb_black_rose=1.45, halo_ink_spore=1.55, veil_black_lace=1.45, halo_thorn=1.25, companion_vesper_moth=1.2, wings_nocturne=1.25, horns_silver_imp=1.15, horns_ember=1.2, horns_black_imp_horns=1.5, horns_night_horns=1.25)
    for f in sorted(os.listdir(os.path.join(PARLOUR, 'world'))):
        n = f[:-4]
        if f.endswith('.png') and not os.path.exists(os.path.join(PARLOUR, 'wardrobe', f)) or n in bright: finish(n, load(PARLOUR, 'world', f), light=bright.get(n, 1.0))
    for n, s in dict(dress_patchwork='patchwork', dress_gothic='gothic', dress_bridal='bridal', dress_bloody='bloody', dress_black_dot='black_dot_dress', dress_blue_stars='blue_stars').items(): finish(n, worn(s, cell(s, 'idle_dress.png')), 292, 1.25 if s == 'black_dot_dress' else 1.2 if s == 'gothic' else 1.06)
    for n, rgb in dict(dress_stained_glass='b9adf0', dress_rose_mourning='8e536d').items():        # her white dress in their colour, as it is worn
        im = cell('idle_dress.png'); c = tuple(round(255 + (int(rgb[i:i + 2], 16) - 255) * .55) for i in (0, 2, 4)); a = im.getchannel('A'); im = ImageChops.multiply(im.convert('RGB'), Image.new('RGB', im.size, c)).convert('RGBA'); im.putalpha(a); finish(n, worn('', im), 292)
    for s in ('bob', 'braid', 'bun', 'curls', 'pigtails', 'violet_braid'):
        im = cell('idle_body.png'); im = Image.alpha_composite(im, cell('hair', s, 'idle_hair.png') if s != 'pigtails' else cell('idle_hair.png'))
        if s == 'pigtails': im = Image.alpha_composite(im, cell('hair', s, 'idle_tie.png'))
        im.putalpha(ImageChops.multiply(im.getchannel('A'), soft_box(im.size, (0, 0, 200, 74 if 'braid' not in s else 84), 3))) if s in ('bob', 'bun', 'curls') else im.putalpha(ImageChops.multiply(im.getchannel('A'), ImageChops.lighter(soft_box(im.size, (0, 0, 200, 76), 2), (cell('hair', s, 'idle_hair.png') if s != 'pigtails' else cell('idle_hair.png')).getchannel('A'))))
        finish('hair_' + s, im, 270)
    for s in ('glass', 'ivory', 'patch', 'rose'):
        im = cell('shoes', s, 'idle_body.png'); im.putalpha(ImageChops.multiply(im.getchannel('A'), soft_box(im.size, (0, 200, 200, 262), 5))); finish('shoes_' + s, im, 230, 1.7 if s == 'rose' else 1.12)
    storybook()


def made(*path):
    """What has sheets in a folder of hers so far."""
    at = os.path.join(GIRL, *path); return sorted(d for d in os.listdir(at) if os.path.isdir(os.path.join(at, d))) if os.path.isdir(at) else []


def storybook():
    """The looks made from models, on the figure they were made for. Also alone: wardrobe_cards.py storybook"""
    for figure, s in (('two_legs', d) for d in ('black_lace', 'burgundy', 'pale_blue') if d in made('two_legs')):
        im = Image.alpha_composite(Image.alpha_composite(cell(figure, 'idle_body.png'), cell(figure, s, 'idle_dress.png')), cell(figure, 'idle_hair.png')); im.putalpha(ImageChops.multiply(im.getchannel('A'), soft_box(im.size, (0, 0, 200, 214), 4))); finish('dress_' + s, im, 292, 1.10)
    for figure, s in (('two_legs', h) for h in made('two_legs', 'hair')):      # her head in it, without the dress
        im = Image.alpha_composite(cell(figure, 'idle_body.png'), cell(figure, 'hair', s, 'idle_hair.png')); im.putalpha(ImageChops.multiply(im.getchannel('A'), soft_box(im.size, (0, 0, 200, 92), 4))); finish('hair_' + s, im, 264, 1.10)
    for figure, s in (('two_legs', h) for h in made('two_legs', 'shoes')):
        im = cell(figure, 'shoes', s, 'idle_body.png'); im.putalpha(ImageChops.multiply(im.getchannel('A'), soft_box(im.size, (0, 170, 200, 262), 4))); finish('shoes_' + s, im, 250, 1.15)


if __name__ == '__main__':
    if sys.argv[1:] == ['storybook']: storybook()
    else: plate(); frames(); icons()
