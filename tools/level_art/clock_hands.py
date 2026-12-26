"""Second Hand: the two hands of the great clock, the deck one of them carries, the stone banks
cut out of the hall so that the hand passes behind them, and the small dial over the door.

    python3 tools/level_art/clock_hands.py

Metal is relief: a height map of the shape is lit from the upper left, in the bronze and
patina of `throwing_cog.png`. Roses, slab and dial are cropped from paintings already here.
"""
from pathlib import Path
import numpy as np
from scipy.ndimage import distance_transform_edt, gaussian_filter
from PIL import Image, ImageDraw, ImageFilter

NAVE = Path(__file__).resolve().parents[2] / "art/clockwork_nave"
OVER = 4                     # drawn this much larger, then reduced
rng = np.random.default_rng(12)


def noise(shape, cells):
    small = Image.fromarray((rng.random(cells) * 255).astype("uint8"))
    return np.asarray(small.resize(shape[::-1], Image.BICUBIC), float) / 255


def metal(mask, bevel, warm=1.0):
    """Light a drawn silhouette (L image) as worn rose-gold metal."""
    a = np.asarray(mask, float) / 255
    # Forged with a ridge: the height grows with the distance from the edge.
    deep = np.minimum(distance_transform_edt(a > 0.5), bevel * 3.2)
    height = gaussian_filter(deep, OVER * 0.7) / bevel
    wear = 0.6 * noise(a.shape, (a.shape[0] // 26 + 2, a.shape[1] // 26 + 2)) + 0.4 * noise(a.shape, (a.shape[0] // 8 + 2, a.shape[1] // 8 + 2))
    gy, gx = np.gradient(height + wear * 0.10)
    slope = bevel * 0.95
    nx, ny, nz = -gx * slope, -gy * slope, np.ones_like(gx)
    n = np.sqrt(nx * nx + ny * ny + nz * nz)
    lit = (nx * -0.45 + ny * -0.68 + nz * 0.58) / n
    lit = np.clip(lit, 0, 1)
    shine = np.clip(lit, 0, 1) ** 14
    ramp = np.array([[34, 22, 34], [74, 48, 52], [124, 82, 74], [176, 124, 104], [226, 178, 146], [255, 226, 196]], float)
    level = np.clip(-0.02 + lit * 0.68 + (wear - 0.5) * 0.34, 0, 1) * (len(ramp) - 1)
    lo = np.floor(level).astype(int).clip(0, len(ramp) - 2)
    t = (level - lo)[..., None]
    rgb = ramp[lo] * (1 - t) + ramp[lo + 1] * t
    rgb += shine[..., None] * np.array([70, 48, 40]) * warm
    violet = np.clip((wear - 0.55) * 2.2, 0, 0.45)[..., None]      # patina
    rgb = rgb * (1 - violet) + np.array([92, 72, 108]) * violet
    edge = np.clip((np.asarray(mask.filter(ImageFilter.GaussianBlur(bevel * 0.22)), float) / 255 - 0.5) * 2.6, 0, 1)
    rgb = rgb * (0.30 + 0.70 * edge[..., None])
    return Image.fromarray(np.dstack([rgb.clip(0, 255), a * 255]).astype("uint8"), "RGBA")


def sheet(w, h):
    im = Image.new("L", (w * OVER, h * OVER), 0)
    d = ImageDraw.Draw(im)
    k = OVER

    def poly(points, fill=255):
        d.polygon([(x * k, y * k) for x, y in points], fill=fill)

    def ring(x, y, r, inner=0.0):
        d.ellipse([(x - r) * k, (y - r) * k, (x + r) * k, (y + r) * k], fill=255)
        if inner:
            d.ellipse([(x - inner) * k, (y - inner) * k, (x + inner) * k, (y + inner) * k], fill=0)

    def curl(x, y, r, start, turns, way, width):
        steps, pts = 70, []
        for i in range(steps + 1):
            u = i / steps
            ang = start + way * u * turns * 2 * np.pi
            rr = r * (1 - 0.78 * u)
            pts.append((x + np.cos(ang) * rr, y + np.sin(ang) * rr, width * (1 - 0.45 * u)))
        for px, py, pw in pts:
            d.ellipse([(px - pw) * k, (py - pw) * k, (px + pw) * k, (py + pw) * k], fill=255)

    return im, poly, ring, curl


def shaft(poly, y, x0, x1, w0, w1):
    poly([(x0, y - w0), (x1, y - w1), (x1, y + w1), (x0, y + w0)])


def reduce(im, grow=1):
    return im.resize((im.width // OVER, im.height // OVER), Image.LANCZOS)


def outlined(im, spread=1.2):
    """The thin plum line every painted prop has round it."""
    a = im.getchannel("A").filter(ImageFilter.GaussianBlur(spread * OVER * 0.6)).point(lambda v: min(255, int(v * 2.4)))
    back = Image.new("RGBA", im.size, (24, 14, 28, 0))
    back.putalpha(a.point(lambda v: int(v * 0.85)))
    back.alpha_composite(im)
    return back


def long_hand():
    """Along +x, axle at x=60. 2 px per world unit; the tip is 265 units from the axle."""
    w, h, y, ax = 620, 132, 66, 60
    im, poly, ring, curl = sheet(w, h)
    shaft(poly, y, 8, ax, 5, 9)                      # counterweight end
    poly([(2, y), (18, y - 15), (34, y), (18, y + 15)])
    ring(ax, y, 30)
    shaft(poly, y, ax, 380, 10, 6)
    ring(204, y, 21, 12)
    shaft(poly, y, 188, 220, 3, 3)
    for side in (-1, 1):
        curl(130, y + side * 20, 15, -side * np.pi / 2, 0.95, side, 3.6)
        curl(276, y + side * 17, 13, -side * np.pi / 2, 0.95, -side, 3.2)
        poly([(330, y), (400, y + side * 26), (424, y + side * 9), (404, y)])   # leaf
        poly([(414, y), (452, y + side * 15), (520, y + side * 5), (520, y)])
    shaft(poly, y, 380, 600, 5.5, 4)
    return reduce(outlined(metal(im, 7 * OVER / 2)))


def short_hand(rose):
    """The hour hand, tip 160 units from the axle: a heart of openwork with a rose in it."""
    w, h, y, ax = 400, 150, 75, 60
    im, poly, ring, curl = sheet(w, h)
    ring(ax, y, 34)
    shaft(poly, y, ax, 236, 12, 9)
    shaft(poly, y, 14, ax, 8, 11)
    ring(14, y, 11)
    for side in (-1, 1):
        curl(142, y + side * 24, 18, -side * np.pi / 2, 1.0, side, 4.4)
        curl(196, y + side * 21, 14, -side * np.pi / 2, 0.95, -side, 3.8)
    ring(270, y, 46, 31)
    for side in (-1, 1):
        poly([(286, y + side * 45), (322, y + side * 34), (316, y + side * 18), (296, y + side * 32)])
        curl(258, y + side * 48, 13, side * np.pi / 2, 0.8, side, 3.6)
    poly([(306, y - 24), (380, y), (306, y + 24)])
    out = reduce(outlined(metal(im, 9 * OVER / 2, 0.8)))
    bloom = rose.resize((72, int(72 * rose.height / rose.width)), Image.LANCZOS)
    out.alpha_composite(bloom, (270 - 36, y - bloom.height // 2))
    return out


def rose_cut(deck):
    r = deck.crop((186, 40, 242, 96)).convert("RGBA")
    g = np.asarray(r).astype(float)
    yy, xx = np.mgrid[0:r.height, 0:r.width]
    red = np.clip((g[..., 0] - g[..., 1] * 1.25 - 8) / 14, 0, 1)
    round_ = np.clip((26 - np.hypot(xx - 28, yy - 28)) / 3, 0, 1)
    soft = Image.fromarray((np.clip(red + (np.hypot(xx - 28, yy - 28) < 19), 0, 1) * round_ * 255).astype("uint8")).filter(ImageFilter.GaussianBlur(1))
    r.putalpha(soft)
    return r


def footplate(deck):
    """The middle of the painted lift: slab, moon gem and rose."""
    part = deck.crop((366, 0, 648, 183)).copy()
    a = np.asarray(part.getchannel("A"), float)
    x = np.arange(part.width)
    y = np.arange(part.height)
    # Below the slab the ironwork closes in a curve instead of being sawn off.
    limit = 6 + np.clip(y - 40, 0, None) ** 1.25 * 0.42
    keep = np.clip(np.minimum(x[None, :] - limit[:, None], (part.width - 1 - x)[None, :] - limit[:, None]) / 3, 0, 1)
    slab = np.clip(np.minimum(x, part.width - 1 - x) / 2, 0, 1)[None, :]
    a *= np.where((y < 40)[:, None], slab, keep)
    part.putalpha(Image.fromarray(a.clip(0, 255).astype("uint8")))
    return part


def banks(hall):
    left = [(-2, 551), (724, 554), (728, 558), (771, 563), (770, 584), (764, 604), (757, 632), (751, 660), (751, 690), (743, 740), (741, 822), (-2, 822)]
    right = [(1602, 549), (1240, 553), (1200, 554), (1188, 557), (1150, 558), (1151, 574), (1160, 590), (1164, 625), (1169, 660), (1170, 744), (1175, 760), (1175, 822), (1602, 822)]
    m = Image.new("L", (hall.width * 4, hall.height * 4), 0)
    d = ImageDraw.Draw(m)
    for p in (left, right):
        d.polygon([(x * 4, y * 4) for x, y in p], fill=255)
    m = m.resize(hall.size, Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.6))
    out = hall.convert("RGBA")
    out.putalpha(m)
    return out.crop((0, 540, hall.width, hall.height))


def small_dial(hall):
    r = 184
    face = hall.crop((965 - r, 516 - r, 965 + r, 516 + r)).convert("RGBA")
    m = Image.new("L", (r * 8, r * 8), 0)
    ImageDraw.Draw(m).ellipse([8, 8, r * 8 - 8, r * 8 - 8], fill=255)
    face.putalpha(m.resize(face.size, Image.LANCZOS))
    return face.resize((168, 168), Image.LANCZOS)


if __name__ == "__main__":
    deck = Image.open(NAVE / "elevator_deck_gothic.png").convert("RGBA")
    hall = Image.open(NAVE / "second_hand_aligned.jpg").convert("RGB")
    made = {"great_minute_hand": long_hand(), "great_hour_hand": short_hand(rose_cut(deck)), "hand_footplate": footplate(deck),
            "second_hand_banks": banks(hall), "midnight_dial": small_dial(hall)}
    for name, im in made.items():
        im.save(NAVE / f"{name}.png", optimize=True)
        print(name, im.size)
