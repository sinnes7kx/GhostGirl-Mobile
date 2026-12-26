"""Moon-lock Conservatory: a glasshouse of forged tracery before the moonlit valley.

    python3 tools/level_art/moon_conservatory.py

The sky is the one painted for The Weighed Door (`outside.webp`), laid out by mirroring, never
stretched. The iron is relief lit like the clock hands. The basin wall is the arcade of the
clock hall. Also cuts the moon, the rafts, the moon gem and the sluice door.
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, str(Path(__file__).parent))
import clock_hands as forge
from clock_hands import metal, outlined

ART = Path(__file__).resolve().parents[2] / "art"
OUT = ART / "moon_lock"
K = 1.5                                   # pixels per world unit, as in the other halls
W, H, POOL, BED = 2080, 1080, 620, 970    # room, top of the basin wall, its floor
MOON = (274, 210)
GROW = 1.35
BAYS = [(0, 548), (548, 841), (841, 1134), (1134, 1427), (1427, 1720), (1720, 2013), (2013, 2306)]


def sky(night):
    part = lambda a, b: night.crop((a, 0, b, 800)).resize((round((b - a) * GROW), round(800 * GROW)), Image.LANCZOS)
    turn = lambda im: im.transpose(Image.FLIP_LEFT_RIGHT)
    whole, quiet = part(290, 1225), part(290, 770)      # with the moon, and without
    out = Image.new("RGB", (round(W * K), round(H * K)))
    x = 0
    for piece in (turn(whole), quiet, turn(quiet), quiet):
        out.paste(piece, (x, 0))
        x += piece.width
    return out


def pointed(d, x0, x1, spring, rise, width, fill=255):
    """A pointed arch between two posts, as a thick line."""
    s = K * 2
    span = x1 - x0
    r = (span * span / 4 + rise * rise) / span          # both arcs meet at the crown
    for cx, sign in ((x0 + r, -1), (x1 - r, 1)):
        top = np.arcsin(min(1, rise / r))
        pts = [((cx + sign * r * np.cos(a)) * s, (spring - r * np.sin(a)) * s) for a in np.linspace(0, top, 48)]
        d.line(pts, fill=fill, width=round(width * s), joint="curve")
        for px, py in pts[::4]:
            q = width * s / 2
            d.ellipse([px - q, py - q, px + q, py + q], fill=fill)


def iron(big):
    """The skeleton of the glasshouse, drawn at twice the size of the painting."""
    s = K * 2
    im = Image.new("L", (round(W * s), round(POOL * s)), 0)
    d = ImageDraw.Draw(im)
    bar = lambda x0, y0, x1, y1: d.rectangle([x0 * s, y0 * s, x1 * s, y1 * s], fill=255)

    def ring(x, y, r, w):
        d.ellipse([(x - r) * s, (y - r) * s, (x + r) * s, (y + r) * s], outline=255, width=round(w * s))
    for x0, x1 in BAYS:
        mid, span = (x0 + x1) / 2, x1 - x0
        spring, rise = (330, 300) if span > 400 else (300, 205)
        if big:
            pointed(d, x0, x1, spring, rise, 13)
            bar(x0 - 9, 0, x0 + 9, POOL)
            for y in (spring, 452):
                bar(x0 - 16, y - 5, x0 + 16, y + 5)
            bar(x0, 446, x1, 456)
            bar(x0, 604, x1, POOL)
        else:
            pointed(d, x0 + 17, x1 - 17, spring, rise - 24, 4)
            inner = 3
            step = span / inner
            for i in range(inner):
                a, b = x0 + i * step, x0 + (i + 1) * step
                if span < 400:
                    pointed(d, a, b, spring, step * 0.80, 4)
                    if i:
                        bar(a - 2.5, spring, a + 2.5, 604)
                    ring((a + b) / 2, spring - step * 0.80 - 13, 9, 3)
                else:                                    # nothing may cross the moon
                    pointed(d, a, b, 604, step * 0.55, 4)
                    if i:
                        bar(a - 2.5, 456, a + 2.5, 604)
            if span < 400:
                ring(mid, spring - rise * 0.62, 25, 4)
                for i in range(4):
                    way = i * np.pi / 2
                    ring(mid + np.cos(way) * 11, spring - rise * 0.62 + np.sin(way) * 11, 10, 2.4)
            else:
                ring(MOON[0], MOON[1], 136, 5)           # the moon's own frame
                ring(MOON[0], MOON[1], 146, 2)
                for i in range(12):
                    way = i * np.pi / 6
                    ring(MOON[0] + np.cos(way) * 141, MOON[1] + np.sin(way) * 141, 6, 6)
            for i in range(round(span / 24)):            # balustrade
                x = x0 + 12 + i * 24
                pointed(d, x - 11, x + 11, 566, 15, 2.6)
                bar(x + 10, 560, x + 13, 604)
            bar(x0, 540, x1, 546)
    return im


def glass(im):
    """No two panes hold the light alike; long soft reflections cross them."""
    rng = np.random.default_rng(5)
    a = np.asarray(im, float)
    h, w = a.shape[:2]
    shade = np.ones((h, w))
    for x0, x1 in BAYS:
        step = (x1 - x0) / 3
        for i in range(3):
            for y0, y1 in ((300, 451), (451, 620)):
                l, r = round((x0 + i * step) * K), round((x0 + (i + 1) * step) * K)
                if x1 - x0 > 400 and y0 < 451:
                    continue
                shade[round(y0 * K):round(y1 * K), l:r] *= rng.uniform(0.86, 1.08)
    yy, xx = np.mgrid[0:h, 0:w]
    shade = np.asarray(Image.fromarray((shade * 128).clip(0, 255).astype('uint8')).filter(ImageFilter.GaussianBlur(9)), float) / 128
    streak = np.sin((xx + yy * 0.55) / 210.0) * np.sin((xx + yy * 0.55) / 67.0 + 1.0)
    shade += np.clip(streak - 0.45, 0, 1) * 0.16
    # Night, not neon: a third of the violet goes, the far end of the hall lies deeper in dusk.
    grey = a @ np.array([0.35, 0.45, 0.20])
    a = a * 0.62 + grey[..., None] * np.array([0.94, 0.90, 1.12]) * 0.38
    shade = shade * (1.02 - 0.20 * np.clip((xx / K - 700) / 1300, 0, 1))
    fall = 0.92 - 0.42 * np.clip((yy / K - 300) / 330, 0, 1)
    return Image.fromarray((a * (shade * fall)[..., None] * np.array([0.86, 0.82, 0.94])).clip(0, 255).astype("uint8"))


def basin(clock):
    """The arcade of the clock hall, two courses deep, going down into shadow."""
    course = clock.crop((32, 938, 886, 1222))
    trim = clock.crop((590, 888, 870, 938))
    out = Image.new("RGB", (round(W * K), round((H - POOL) * K)))
    y = trim.height
    row = 0
    while y < out.height:
        x = -300 * (row % 2)
        k = row
        while x < out.width:
            piece = course if k % 2 == 0 else course.transpose(Image.FLIP_LEFT_RIGHT)
            out.paste(piece, (x, y))
            x += piece.width
            k += 1
        y += course.height
        row += 1
    x = 0
    k = 0
    while x < out.width:
        out.paste(trim if k % 2 == 0 else trim.transpose(Image.FLIP_LEFT_RIGHT), (x, 0))
        x += trim.width
        k += 1
    a = np.asarray(out, float)
    deep = np.linspace(0, 1, a.shape[0])[:, None, None]
    a = a * (1.02 - 0.42 * deep) * (np.array([0.80, 0.78, 1.0]) * (1 - deep) + np.array([0.62, 0.68, 1.02]) * deep)
    return Image.fromarray(a.clip(0, 255).astype("uint8"))


def boss(deck):
    """Moon gem and roses from the middle of the painted lift: the capital of every post."""
    part = deck.crop((414, 14, 610, 183)).copy()
    yy, xx = np.mgrid[0:part.height, 0:part.width]
    keep = np.clip((1.0 - np.hypot((xx - 98) / 92, (yy - 84) / 88)) * 9, 0, 1)
    part.putalpha(Image.fromarray((np.asarray(part.getchannel("A"), float) * keep).astype("uint8")))
    return part


def hall(night, clock, deck):
    out = sky(night)
    out = glass(out)
    # In the painting the moon is new; the room lays the lit part over it.
    m = Image.new("L", out.size, 0)
    r = 131 * GROW
    ImageDraw.Draw(m).ellipse([MOON[0] * K - r, MOON[1] * K - r, MOON[0] * K + r, MOON[1] * K + r], fill=255)
    dim = Image.fromarray((np.asarray(out, float) * np.array([0.25, 0.23, 0.36])).astype("uint8"))
    out.paste(dim, (0, 0), m.filter(ImageFilter.GaussianBlur(2)))
    for big in (False, True):
        shape = iron(big)
        made = metal(shape, 9 if big else 5, 0.7)
        made = made.resize((made.width // 2, made.height // 2), Image.LANCZOS)
        a = np.asarray(made).astype(float)
        a[..., :3] *= np.array([0.60, 0.53, 0.66]) * (0.95 if big else 0.80)
        made = Image.fromarray(a.clip(0, 255).astype("uint8"), "RGBA")
        shadow = Image.new("RGBA", made.size, (16, 10, 28, 0))
        shadow.putalpha(made.getchannel("A").filter(ImageFilter.GaussianBlur(5)).point(lambda v: int(v * 0.75)))
        out.paste(shadow, (3, 6), shadow)
        out.paste(made, (0, 0), made)
    out.paste(basin(clock), (0, round(POOL * K)))
    cap = boss(deck)
    a = np.asarray(cap).astype(float)
    a[..., :3] *= np.array([0.80, 0.74, 0.86])
    cap = Image.fromarray(a.astype("uint8"), "RGBA").resize((round(cap.width * 0.72), round(cap.height * 0.72)), Image.LANCZOS)
    for x0, x1 in BAYS[1:]:
        out.paste(cap, (round(x0 * K - cap.width / 2), round(452 * K - cap.height * 0.42)), cap)
        out.paste(cap, (round(x0 * K - cap.width / 2), round((330 if x0 == 548 else 300) * K - cap.height * 0.42)), cap)
    # Dusk gathers in the corners and along the roof.
    yy, xx = np.mgrid[0:out.height, 0:out.width]
    edge = np.minimum(np.minimum(xx, out.width - xx) / 260.0, yy / 120.0 + 0.45).clip(0, 1)
    a = np.asarray(out, float) * (0.62 + 0.38 * edge)[..., None]
    return Image.fromarray(a.clip(0, 255).astype("uint8"))


def moon(night):
    r = 134
    part = night.crop((920 - r, 233 - r, 920 + r, 233 + r)).convert("RGBA")
    m = Image.new("L", (r * 8, r * 8), 0)
    ImageDraw.Draw(m).ellipse([10, 10, r * 8 - 10, r * 8 - 10], fill=255)
    part.putalpha(m.resize(part.size, Image.LANCZOS))
    return part


def raft(deck, half):
    part = deck.crop((512 - half, 0, 512 + half, 183)).copy()
    x, y = np.arange(part.width), np.arange(part.height)
    limit = 4 + np.clip(y - 40, 0, None) ** 1.2 * 0.5
    keep = np.clip(np.minimum(x[None, :] - limit[:, None], (part.width - 1 - x)[None, :] - limit[:, None]) / 3, 0, 1)
    part.putalpha(Image.fromarray((np.asarray(part.getchannel("A"), float) * keep).astype("uint8")))
    return part


def gem(deck):
    part = deck.crop((466, 18, 558, 82)).copy()
    yy, xx = np.mgrid[0:part.height, 0:part.width]
    keep = np.clip((1.0 - np.hypot((xx - 46) / 45, (yy - 33) / 32)) * 10, 0, 1)
    part.putalpha(Image.fromarray((np.asarray(part.getchannel("A"), float) * keep).astype("uint8")))
    return part


def door(deck):
    """The sluice: one forged leaf, 104 x 122 world units at 2 px, with the rose and moon gem."""
    w, h = 208, 244
    im, poly, ring, curl = forge.sheet(w, h)
    poly([(2, 2), (w - 2, 2), (w - 2, h - 2), (2, h - 2)])
    base = metal(im, 12 * forge.OVER / 2, 0.5)
    im2, poly, ring, curl = forge.sheet(w, h)
    for x0, y0, x1, y1 in ((2, 2, 15, h - 2), (w - 15, 2, w - 2, h - 2), (2, 2, w - 2, 15), (2, h - 15, w - 2, h - 2)):
        poly([(x0, y0), (x1, y0), (x1, y1), (x0, y1)])
    for cx in (15, w / 2, w - 15):                       # crossing arches, like the arcade behind it
        for cy in (15, h - 15):
            ring(cx, cy, 93, 87)
    for cx, cy in ((w / 2, 33), (w / 2, h - 33), (33, h / 2), (w - 33, h / 2)):
        for i in range(4):
            a = i * np.pi / 2 + np.pi / 4
            ring(cx + np.cos(a) * 8, cy + np.sin(a) * 8, 9.5, 6)
    for x in (9, w - 9):
        for i in range(7):
            ring(x, 9 + i * (h - 18) / 6, 4.5)
    top = metal(im2, 6 * forge.OVER / 2, 0.9)
    a = np.asarray(base).astype(float)
    a[..., :3] = a[..., :3] * np.array([0.24, 0.22, 0.34])
    base = Image.fromarray(a.astype("uint8"), "RGBA")
    base.alpha_composite(outlined(top))
    leaf = forge.reduce(base)
    rose = boss(deck)
    rose = rose.resize((round(rose.width * 0.62), round(rose.height * 0.62)), Image.LANCZOS)
    leaf.alpha_composite(rose, ((leaf.width - rose.width) // 2, (leaf.height - rose.height) // 2))
    a = np.asarray(leaf).astype(float)
    inside = np.zeros(a.shape[:2])
    inside[2:-2, 2:-2] = 1
    a[..., 3] *= inside
    return Image.fromarray(a.clip(0, 255).astype("uint8"), "RGBA")


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    night = Image.open(ART / "weighed_door/depth/outside.webp").convert("RGB")
    clock = Image.open(ART / "clockwork_nave/second_hand.jpg").convert("RGB")
    deck = Image.open(ART / "clockwork_nave/elevator_deck_gothic.png").convert("RGBA")
    hall(night, clock, deck).save(OUT / "conservatory.jpg", quality=90)
    for name, im in {"moon": moon(night), "raft": raft(deck, 146), "raft_wide": raft(deck, 306), "moon_gem": gem(deck), "sluice": door(deck)}.items():
        im.save(OUT / f"{name}.png", optimize=True)
        print(name, im.size)
