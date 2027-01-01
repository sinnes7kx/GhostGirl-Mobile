"""Paints the Moon Garden backdrop layers into art/moon_garden/.
Run: py -3.14 tools/paint_moon_garden.py [layer ...]"""
import sys, math, random
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
OUT = "art/moon_garden/"

def noise(w, h, cells, seed, octaves=5, aspect=1.0):
    """Cloudy noise in 0..1 that tiles left to right."""
    r = np.random.default_rng(seed); out = np.zeros((h, w)); amp = 1.0; total = 0.0
    for o in range(octaves):
        cx = cells * 2 ** o; cy = max(2, int(cx * h / w * aspect))
        g = r.random((cy + 2, cx)); x = np.arange(w) / w * cx; y = np.arange(h) / h * cy
        xi = x.astype(int); yi = y.astype(int); fx = x - xi; fy = (y - yi)[:, None]
        fx = fx * fx * (3 - 2 * fx); fy = fy * fy * (3 - 2 * fy)
        a = g[yi][:, xi % cx] * (1 - fx) + g[yi][:, (xi + 1) % cx] * fx
        b = g[yi + 1][:, xi % cx] * (1 - fx) + g[yi + 1][:, (xi + 1) % cx] * fx
        out += (a * (1 - fy) + b * fy) * amp; total += amp; amp *= 0.5
    return out / total

def ramp(t, stops):
    t = np.clip(t, 0, 1); p = [s[0] for s in stops]
    return np.stack([np.interp(t, p, [s[1][i] for s in stops]) for i in range(3)], -1)

def smooth(a, b, x):
    t = np.clip((x - a) / (b - a), 0, 1); return t * t * (3 - 2 * t)

def save(rgb, name, alpha=None, quality=90):
    a = np.clip(rgb, 0, 255).astype(np.uint8)
    if alpha is not None:
        a = np.dstack([a, np.clip(alpha * 255, 0, 255).astype(np.uint8)])
    Image.fromarray(a).save(OUT + name + ".webp", quality=quality, method=6)

def sky():
    w, h = 1600, 900; y = np.repeat(np.linspace(0, 1, h)[:, None], w, 1); x = np.repeat(np.arange(w)[None] / w, h, 0)
    c = ramp(y + (noise(w, h, 3, 4) - .5) * .16, [(0, (15, 13, 44)), (.3, (40, 30, 84)), (.58, (92, 62, 132)), (.8, (172, 104, 158)), (1, (232, 156, 178))])
    band = np.exp(-((y - .30 - .22 * (x - .5)) / .12) ** 2) * noise(w, h, 5, 9, 6)
    c += band[..., None] * np.array([70, 48, 92])
    mx, my = .66 * w, .30 * h; d = np.hypot(np.arange(w)[None] - mx, np.arange(h)[:, None] - my)
    c += (np.exp(-d / 210) * 95)[..., None] * np.array([1, .86, 1.0]) + (np.exp(-(d / 130) ** 2) * 60)[..., None]
    r = np.random.default_rng(3); stars = np.zeros((h, w))
    for _ in range(900):
        sx, sy = r.integers(2, w - 2), int(r.random() ** 1.6 * h * .75); stars[sy, sx] += r.random() ** 3 * 1.2 + .1
    for _ in range(26):
        sx, sy = r.integers(6, w - 6), int(r.random() * h * .5)
        for k in range(-5, 6):
            v = 1 - abs(k) / 6; stars[sy, sx + k] += v * v * .8; stars[sy + (k if 0 <= sy + k < h else 0), sx] += v * v * .8
    c += np.clip(stars, 0, 1)[..., None] * np.array([235, 225, 255]) * (d > 92)[..., None]
    # the moon: pearl, with soft seas and a darker limb
    disc = smooth(90, 87, d); seas = noise(w, h, 22, 12, 4); lit = .84 + .16 * smooth(0, 1, 1 - d / 88)
    shade = 1 - .24 * smooth(.48, .66, seas) - .10 * smooth(-40, 80, (np.arange(w)[None] - mx) * .7 + (np.arange(h)[:, None] - my) * .7)
    c = c * (1 - disc[..., None]) + disc[..., None] * (np.array([255, 244, 250]) * (lit * shade)[..., None])
    save(c, "sky", quality=92)

def clouds():
    w, h = 1536, 420; n = noise(w, h, 6, 21, 6, 2.0); y = np.linspace(0, 1, h)[:, None]
    body = smooth(.50, .72, n * (.55 + .6 * np.sin(np.pi * y) ** .8))
    up = np.roll(n, 9, 0); rim = np.clip((n - up) * 9, 0, 1)
    c = ramp(.25 + .55 * (1 - y) + rim * .5, [(0, (92, 62, 124)), (.5, (176, 128, 184)), (1, (255, 224, 238))])
    save(np.broadcast_to(c, (h, w, 3)), "clouds", body * .72 * smooth(0, .16, y) * smooth(1, .7, y), 86)

def ridge(w, seed, base, height, cells):
    return base - noise(w, 8, cells, seed, 5)[3] * height

def far():
    """Mist, hills and a far city of spires with lit windows."""
    k = 2; w, h = 1536, 640; im = Image.new("L", (w * k, h * k)); d = ImageDraw.Draw(im); win = Image.new("L", im.size); wd = ImageDraw.Draw(win); r = random.Random(8)
    top = ridge(w, 31, 470, 190, 3)
    d.polygon([(0, h * k)] + [(x * k, top[x] * k) for x in range(w)] + [(w * k, h * k)], fill=255)
    for i in range(34):
        cx = r.randrange(40, w - 40); g = top[cx] + 20; s = r.choice([.5, .7, .7, 1, 1.5]); tw = 9 * s; th = 120 * s * r.uniform(.7, 1.15)
        d.rectangle([(cx - tw) * k, (g - th) * k, (cx + tw) * k, (g + 60) * k], fill=255)
        d.polygon([((cx - tw * 1.35) * k, (g - th) * k), (cx * k, (g - th - 62 * s) * k), ((cx + tw * 1.35) * k, (g - th) * k)], fill=255)
        for side in (-1, 1):
            d.rectangle([(cx + side * tw * 1.9 - tw * .5) * k, (g - th * .62) * k, (cx + side * tw * 1.9 + tw * .5) * k, (g + 60) * k], fill=255)
            d.polygon([((cx + side * tw * 1.9 - tw * .8) * k, (g - th * .62) * k), ((cx + side * tw * 1.9) * k, (g - th * .62 - 26 * s) * k), ((cx + side * tw * 1.9 + tw * .8) * k, (g - th * .62) * k)], fill=255)
        for q in range(int(th // 20)):
            if r.random() < .5:
                yy = g - th + 12 + q * 18; wd.rounded_rectangle([(cx - 1.6 * s) * k, yy * k, (cx + 1.6 * s) * k, (yy + 6 * s) * k], 2, fill=255)
    a = np.asarray(im.resize((w, h), Image.LANCZOS)) / 255.; g = np.asarray(win.resize((w, h), Image.LANCZOS)) / 255.
    glow = np.asarray(win.filter(ImageFilter.GaussianBlur(9)).resize((w, h), Image.LANCZOS)) / 255.
    y = np.repeat(np.linspace(0, 1, h)[:, None], w, 1); mist = np.clip(smooth(.45, .95, y + (noise(w, h, 5, 40) - .5) * .25), 0, 1)
    c = ramp(mist, [(0, (84, 62, 122)), (.5, (134, 92, 150)), (1, (206, 142, 176))]); edge = np.clip(a - np.roll(np.roll(a, 1, 1), 1, 0), 0, 1)
    c += edge[..., None] * 34; c = c + g[..., None] * np.array([150, 118, 40]) + np.clip(glow * 2.4, 0, 1)[..., None] * np.array([80, 50, 20])
    save(c, "spires", a, 90)

def blossom(d, hi, x, y, r, rng, k, wrap):
    """A crown of leaves built from many small dabs, lit from the upper right."""
    for _ in range(int(r * r * .42)):
        t = rng.random() * math.tau; q = math.sqrt(rng.random()); px = x + math.cos(t) * q * r; py = y + math.sin(t) * q * r * .72; s = rng.uniform(1.7, 4.2)
        light = .40 + .40 * (math.cos(t + .8) * q) + rng.uniform(-.16, .16); light = max(0, min(1, light))
        col = tuple(int(a + (b - a) * light) for a, b in zip((62, 34, 90), (232, 146, 192)))
        for o in (-wrap, 0, wrap):
            d.ellipse([(px + o - s) * k, (py - s * .7) * k, (px + o + s) * k, (py + s * .7) * k], fill=col + (255,))

def garden():
    """Blossoming trees over a hedge, close behind the arcade."""
    k = 2; w, h = 1536, 720; im = Image.new("RGBA", (w * k, h * k)); d = ImageDraw.Draw(im); r = random.Random(17)
    top = ridge(w, 61, 640, 90, 4)
    d.polygon([(0, h * k)] + [(x * k, top[x] * k) for x in range(w)] + [(w * k, h * k)], fill=(44, 30, 72, 255))
    trees = [(130, 1.0), (420, .72), (700, 1.12), (1010, .8), (1310, 1.05)]
    def limb(x, y, ang, length, thick, depth, tips):
        bend = r.uniform(-.28, .28); px, py = x, y
        for i in range(28):
            ang += bend / 28 + r.uniform(-.03, .03); nx = px + math.cos(ang) * length / 28; ny = py + math.sin(ang) * length / 28; t = thick * (1 - i / 28 * .38)
            for o in (-w, 0, w):
                d.line([((px + o) * k, py * k), ((nx + o) * k, ny * k)], fill=(50, 30, 66, 255), width=max(2, int(t * k)))
                d.ellipse([(nx + o - t / 2) * k, (ny - t / 2) * k, (nx + o + t / 2) * k, (ny + t / 2) * k], fill=(50, 30, 66, 255))
                d.line([((px + o + t * .3) * k, py * k), ((nx + o + t * .3) * k, ny * k)], fill=(122, 82, 128, 255), width=max(1, int(t * .18 * k)))
            px, py = nx, ny
        if depth == 0: tips.append((px, py)); return
        for s in (-1, 1): limb(px, py, ang + s * r.uniform(.32, .62), length * r.uniform(.66, .8), thick * .6, depth - 1, tips)
        if r.random() < .6: tips.append((px, py))
    for x, s in trees:
        tips = []; limb(x, top[x] + 30, -math.pi / 2 + r.uniform(-.12, .12), 190 * s, 26 * s, 3, tips)
        tips.sort(key=lambda p: p[1])
        tufts = []
        for px, py in tips:
            for _ in range(11):
                t = r.random() * math.tau; q = r.random() ** .7 * 62 * s; tufts.append((px + math.cos(t) * q * 1.25, py + math.sin(t) * q * .62 + q * .12, r.uniform(11, 27) * s))
        tufts.sort(key=lambda q: -q[1])
        for px, py, q in tufts: blossom(d, None, px, py, q, r, k, w)
    for x in range(0, w, 26): blossom(d, None, x, top[x] + 12, r.uniform(20, 34), r, k, w)
    a = np.asarray(im.resize((w, h), Image.LANCZOS)).astype(float); y = np.linspace(0, 1, h)[:, None, None]
    c = a[..., :3]; mist = smooth(.62, 1.0, y); c = c * (1 - .5 * mist) + np.array([120, 78, 134]) * .5 * mist
    save(c * .86 + np.array([24, 12, 34]), "garden", a[..., 3] / 255., 90)

def arch_mask(k, w, h, inset, spring, peak):
    """An opening with a pointed head, as a polygon."""
    half = w / 2 - inset; cx = w / 2; pts = []; rise = spring - peak; R = (half * half + rise * rise) / (2 * half)
    for side in (1, -1):
        arc = []; c0 = cx + side * (half - R); end = math.atan2(rise, (R - half))
        for i in range(41):
            t = end * i / 40; arc.append(((c0 + side * R * math.cos(t)) * k, (spring - R * math.sin(t)) * k))
        pts += arc if side == 1 else arc[::-1]
    return [((w - inset) * k, h * k)] + pts + [(inset * k, h * k)]

def arcade():
    """One bay of open stone arcade: 'head' is the pointed arch, 'shaft' repeats below it."""
    k = 3; w, h = 384, 300; stone = noise(w * k, h * k, 40, 71, 3); big = noise(w * k, h * k, 5, 72, 4)
    shade = .5 + .28 * (big - .5) * 2 + .22 * (stone - .5) * 2
    c = ramp(shade, [(0, (40, 30, 60)), (.5, (66, 52, 92)), (1, (102, 84, 128))])
    solid = Image.new("L", (w * k, h * k), 255); ImageDraw.Draw(solid).polygon(arch_mask(k, w, h, 34, 214, 30), fill=0)
    for cx in (62, w - 62):  # quatrefoils pierced through the spandrels
        d = ImageDraw.Draw(solid)
        for dx, dy in ((-9, 0), (9, 0), (0, -9), (0, 9)): d.ellipse([(cx + dx - 10) * k, (62 + dy - 10) * k, (cx + dx + 10) * k, (62 + dy + 10) * k], fill=0)
    m = np.asarray(solid) / 255.
    def moulding(off, wide, lift):
        nonlocal c
        inner = np.asarray(solid.filter(ImageFilter.MinFilter(3)).filter(ImageFilter.GaussianBlur(wide * k))) / 255.
        ring = np.exp(-((inner - off) / .07) ** 2); c = c + ring[..., None] * np.array(lift)
    gx = np.gradient(np.asarray(solid.filter(ImageFilter.GaussianBlur(5 * k))) / 255.); rim = -(gx[0] * .6 - gx[1] * .8) * 60
    c = c + np.clip(rim, -1, 1)[..., None] * np.array([64, 52, 74]); moulding(.80, 4, (50, 38, 62)); moulding(.93, 7, (-26, -22, -30)); moulding(.985, 9, (34, 26, 46))
    yy = np.arange(h * k)[:, None] / k; xx = np.arange(w * k)[None] / k
    for r0 in range(0, h, 30):  # courses of stone, away from the mouldings
        off = 32 if (r0 // 30) % 2 else 0; line = np.exp(-((yy - r0) / .9) ** 2) + (np.abs(yy - r0 - 15) < 15) * np.exp(-((((xx + off) % 64) - 32) / .9) ** 2); c -= (line * smooth(.97, 1, np.asarray(solid.filter(ImageFilter.GaussianBlur(7 * k))) / 255.))[..., None] * 13
    c = c * (1 - .35 * smooth(40, 0, yy))[..., None]
    a = Image.fromarray(np.dstack([np.clip(c, 0, 255), m * 255]).astype(np.uint8)).resize((w, h), Image.LANCZOS); a.save(OUT + "arch_head.webp", quality=94, method=6)
    # The shaft carries the last row of the arch straight down, with a slim column before the pier.
    head = a.copy(); d = ImageDraw.Draw(head)
    for x0 in (0, w):  # a ringed capital where the column meets the pier
        for y0, y1, r0, col in ((268, 300, 15, (92, 74, 120)), (262, 274, 21, (150, 124, 174)), (274, 278, 18, (60, 46, 84)), (254, 262, 25, (118, 96, 146)), (291, 297, 18, (132, 108, 158))):
            d.rounded_rectangle([x0 - r0, y0, x0 + r0, y1], 3, fill=col + (255,))
    head.save(OUT + "arch_head.webp", quality=95, method=6)
    hs = 64; row = np.asarray(a.resize((w * k, h * k), Image.LANCZOS)).astype(float)[-6 * k:-2 * k].mean(0); c = np.repeat(row[None, :, :3], hs * k, 0); al = row[:, 3] / 255.
    x = np.arange(w * k) / k; X = np.minimum(x, w - x); n = noise(w * k, hs * k, 40, 75, 3); n = n * .5 + n[::-1] * .5
    col = np.sqrt(np.clip(1 - (X / 15) ** 2, 0, 1)); lit = np.where(x < w / 2, .62 + .38 * col, .42 + .30 * col)
    pier = ramp(lit[None] + (n - .5) * .14, [(0, (34, 26, 54)), (.5, (78, 62, 106)), (1, (142, 118, 168))]); on = (X < 15)[None, :, None]
    c = np.where(on, pier, c + (n[..., None] - .5) * 22); c -= (np.exp(-((X - 16.5) / 1.6) ** 2) * 34)[None, :, None]
    Image.fromarray(np.dstack([np.clip(c, 0, 255), np.repeat(al[None] * 255, hs * k, 0)]).astype(np.uint8)).resize((w, hs), Image.LANCZOS).save(OUT + "arch_shaft.webp", quality=95, method=6)

def wisteria():
    """Hanging racemes, several to a strip; the shader lets them sway."""
    k = 3; w, h = 384, 220; im = Image.new("RGBA", (w * k, h * k)); d = ImageDraw.Draw(im); r = random.Random(5)
    def dab(x, y, s, col):
        for o in (-w, 0, w): d.ellipse([(x + o - s) * k, (y - s) * k, (x + o + s) * k, (y + s) * k], fill=col)
    for x in range(0, w, 4):
        for _ in range(4):
            g = r.random(); dab(x + r.uniform(-4, 4), 6 + r.random() ** 2 * 26, r.uniform(2.5, 5), (int(40 + 46 * g), int(48 + 62 * g), int(70 + 40 * g), 255))
    for i in range(17):
        x = (i + r.uniform(.15, .85)) * w / 17; length = r.uniform(70, 196); hue = r.random()
        d.line([(x * k, 10 * k), (x * k, length * k)], fill=(70, 62, 88, 255), width=3)
        for q in range(int(length * 1.5)):
            t = r.random(); y = 20 + t * (length - 20); wide = 11 * (1 - t) ** .7 + 1.5; sx = r.uniform(-1, 1); lit = max(0, min(1, .45 + .35 * sx + r.uniform(-.25, .25) + .2 * t))
            a = (112, 66, 160); b = (236, 186, 246) if hue < .6 else (255, 186, 216); dab(x + sx * wide, y, r.uniform(1.7, 3.3) * (1.1 - .45 * t), tuple(int(p + (o - p) * lit) for p, o in zip(a, b)) + (255,))
    im.resize((w, h), Image.LANCZOS).save(OUT + "wisteria.webp", quality=93, method=6)

def petal():
    k = 8; im = Image.new("RGBA", (24 * k, 24 * k)); d = ImageDraw.Draw(im); d.polygon([(12 * k + math.sin(t / 40 * math.tau) * 7 * k * (1 - .35 * math.cos(t / 40 * math.tau)), 12 * k - math.cos(t / 40 * math.tau) * 10 * k) for t in range(40)], fill=(255, 196, 220, 255))
    d.line([(12 * k, 6 * k), (12 * k, 20 * k)], fill=(226, 138, 178, 255), width=k); im.resize((24, 24), Image.LANCZOS).save(OUT + "petal.png")

LAYERS = dict(sky=sky, clouds=clouds, spires=far, garden=garden, arcade=arcade, wisteria=wisteria, petal=petal)
for name in sys.argv[1:] or LAYERS: LAYERS[name]()
