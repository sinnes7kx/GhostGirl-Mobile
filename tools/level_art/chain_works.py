"""The Long Chain: the great sheaves it runs over, the claw that can hold a bight of it, and the
bell the swinging ring is drawn into. Only form and colour: the light is the game's.

    python3 tools/level_art/chain_works.py
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
from scipy.ndimage import distance_transform_edt, gaussian_filter, map_coordinates
sys.path.insert(0, str(Path(__file__).parent))
import clock_hands as forge
from clock_hands import sheet

ART = Path(__file__).resolve().parents[2] / "art"
OUT = ART / "long_chain"


def dome(im, bevel):
    """Rounded metal: height 0..1 grows from the edge and levels out."""
    u = np.clip(distance_transform_edt(np.asarray(im) > 127) / (bevel * forge.OVER), 0, 1)
    return np.sqrt(1 - (1 - u) ** 2)


def relief(height, name):
    """No light in the picture: `<name>.png` is bare bronze, `<name>_shape.png` its form for
    `effects/forged_relief.gdshader`, which lights and turns it. RG slope, B height."""
    h = gaussian_filter(height, forge.OVER * 0.55)
    k = forge.OVER
    gy, gx = np.gradient(h)
    small = lambda x: np.asarray(Image.fromarray(x.astype("float32")).resize((x.shape[1] // k, x.shape[0] // k), Image.LANCZOS))
    slope = lambda g: np.clip(small(g) * k * 4.0 * 0.5 + 0.5, 0, 1)
    shape = np.dstack([slope(gx), slope(gy), np.clip(small(h), 0, 1)]) * 255
    Image.fromarray(shape.round().astype("uint8")).save(OUT / f"{name}_shape.png", optimize=True)
    H, W = shape.shape[:2]
    worn = 0.6 * forge.noise((H, W), (H // 14 + 2, W // 14 + 2)) + 0.4 * forge.noise((H, W), (H // 4 + 2, W // 4 + 2))
    rgb = np.array([152, 108, 94.0]) * (0.55 + 0.86 * worn[..., None])
    violet = np.clip((worn - 0.50) * 3.4, 0, 0.72)[..., None]
    rgb = rgb * (1 - violet) + np.array([88, 74, 108.0]) * violet
    Image.fromarray(rgb.clip(0, 255).astype("uint8")).save(OUT / f"{name}.png", optimize=True)


def sheave():
    s = 256
    c, z = s / 2, 256 / 164
    im, poly, ring, curl = sheet(s, s)
    ring(c, c, 78 * z, 63 * z)
    rim = dome(im, 7)
    im, poly, ring, curl = sheet(s, s)
    ring(c, c, 75.5 * z, 72.5 * z)                         # the groove the chain runs beside
    groove = dome(im, 2.4)
    im, poly, ring, curl = sheet(s, s)
    for i in range(6):
        a = i * np.pi / 3
        ux, uy = np.cos(a), np.sin(a)
        poly([((c + (ux * r - uy * w) * z), (c + (uy * r + ux * w) * z)) for r, w in ((14, 5.4), (66, 3.8), (66, -3.8), (14, -5.4))])
        for side in (-1, 1):
            b = a + side * 0.30
            curl(c + np.cos(b) * 52 * z, c + np.sin(b) * 52 * z, 10 * z, a + side * 2.2, 0.8, side, 2.7 * z)
    spokes = dome(im, 5)
    im, poly, ring, curl = sheet(s, s)
    ring(c, c, 21 * z)
    hub = dome(im, 21 * z)
    height = np.maximum.reduce([rim * 0.82 - groove * 0.16, spokes * 0.52, hub])
    relief(np.clip(height, 0, 1), "sheave")


def claw():
    """Fixed to the wall. The moon hook opens upwards; its cup is at (90, 93) of 180 x 285."""
    w, h, z = 180, 285, 1.5
    im, poly, ring, curl = sheet(w, h)
    P = lambda *pts: poly([(x * z, y * z) for x, y in pts])
    P((52, 90), (68, 90), (66, 176), (54, 176))
    P((60, 188), (46, 168), (60, 148), (74, 168))
    curl(38 * z, 128 * z, 17 * z, 0.2, 1.0, 1, 4 * z)
    curl(82 * z, 128 * z, 17 * z, np.pi - 0.2, 1.0, -1, 4 * z)
    ring(60 * z, 100 * z, 13 * z)
    stem = dome(im, 9)
    im, poly, ring, curl = sheet(w, h)
    for i in range(170):
        u = i / 169
        a = np.radians(-28 + 236 * u)
        ring((60 + np.cos(a) * 37) * z, (54 + np.sin(a) * 37) * z, (2.2 + 8.6 * np.sin(np.pi * u) ** 0.9) * z)
    relief(np.maximum(stem * 0.7, dome(im, 13)), "claw")


SIDE = [(72, 18), (82, 35), (91, 47), (103, 50.5), (125, 52), (145, 56), (159, 60), (170, 66), (184, 77), (200, 83)]


def bell(hall):
    """The right-hand bell of the painting, taken off its body like a label: `effects/round_bell.gdshader`
    lays it round a turned form again. A third of the way round, three times. The painted light is
    divided out; a chain hangs before the right side, so that is the left side turned over."""
    axis, below = 1110, 0.27                              # below: how far from beneath it is seen
    src = np.asarray(hall.filter(ImageFilter.GaussianBlur(0.7)), float)
    W, H = 320, 288
    turn = np.linspace(-np.pi / 3, np.pi / 3, W, endpoint=False)
    high = np.linspace(72, 200, H)
    radius = np.interp(high, [y for y, _ in SIDE], [r for _, r in SIDE])
    th, hh = np.meshgrid(turn, high)
    rr = radius[:, None]
    xs = axis + rr * np.sin(th)
    ys = hh - below * rr * np.cos(th)
    out = np.dstack([map_coordinates(src[..., i], [ys, xs], order=3, mode="nearest") for i in range(3)])
    luma = out @ np.array([0.3, 0.55, 0.15])
    glow = gaussian_filter(np.broadcast_to(np.median(luma, axis=0), luma.shape), (0, 9))
    out *= (np.median(luma) / np.clip(glow, 12, None))[..., None]
    behind = np.clip((xs - 1134) / 14, 0, 1)[..., None]
    other = np.concatenate([out[:, :1], out[:, :0:-1]], axis=1)   # the same angle on the left
    out = out * (1 - behind) + other * behind
    bronze = np.array([1.34, 0.93, 0.76])                  # the violet at its edges was moonlight
    out = out * 0.35 + (out @ np.array([0.3, 0.55, 0.15]))[..., None] * bronze * 0.65
    seam = np.clip((np.abs(turn) - np.radians(48)) / np.radians(12), 0, 1)[None, :, None]
    plain = 0.5 * (out[:, 14:15] + out[:, -15:-14])
    out = out * (1 - seam) + plain * seam                  # the bands meet themselves
    tone = out.mean(axis=2)
    relief_ = np.clip((tone - gaussian_filter(tone, 11, mode=("nearest", "wrap"))) / 90 + 0.5, 0, 1) * 255   # engraving stands out
    return Image.fromarray(np.dstack([out.clip(0, 255), gaussian_filter(relief_, 1.3, mode=("nearest", "wrap"))]).astype("uint8"), "RGBA")


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    sheave()
    claw()
    bell(Image.open(ART / "clockwork_nave/long_chain.jpg").convert("RGB")).save(OUT / "bell_skin.png", optimize=True)
