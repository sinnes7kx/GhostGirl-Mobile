"""The Long Chain: the great sheaves it runs over, the claw that can hold a bight of it, and the
bell the swinging ring is drawn into. Relief metal, as the clock hands; 2 px per unit.

    python3 tools/level_art/chain_works.py
"""
import sys
from pathlib import Path
import numpy as np
from PIL import Image, ImageDraw, ImageFilter
sys.path.insert(0, str(Path(__file__).parent))
import clock_hands as forge
from clock_hands import metal, outlined, sheet, reduce

ART = Path(__file__).resolve().parents[2] / "art"
OUT = ART / "long_chain"


def sheave():
    s = 164
    c = s / 2
    im, poly, ring, curl = sheet(s, s)
    ring(c, c, 78, 64)
    for i in range(6):
        a = i * np.pi / 3
        ux, uy = np.cos(a), np.sin(a)
        poly([(c + ux * 14 - uy * 5, c + uy * 14 + ux * 5), (c + ux * 68 - uy * 3.4, c + uy * 68 + ux * 3.4),
              (c + ux * 68 + uy * 3.4, c + uy * 68 - ux * 3.4), (c + ux * 14 + uy * 5, c + uy * 14 - ux * 5)])
        for side in (-1, 1):
            b = a + side * 0.30
            curl(c + np.cos(b) * 52, c + np.sin(b) * 52, 10, a + side * 2.2, 0.8, side, 2.6)
    base = outlined(metal(im, 6 * forge.OVER / 2))
    im, poly, ring, curl = sheet(s, s)
    ring(c, c, 71.5, 67)
    ring(c, c, 21)
    base.alpha_composite(outlined(metal(im, 8 * forge.OVER / 2)))
    return reduce(base)


def claw():
    """Fixed to the wall. The moon hook opens to the upper right; its cup is at (60, 62)."""
    w, h = 120, 190
    im, poly, ring, curl = sheet(w, h)
    poly([(52, 90), (68, 90), (66, 176), (54, 176)])
    poly([(60, 188), (46, 168), (60, 148), (74, 168)])
    curl(38, 128, 17, 0.2, 1.0, 1, 4.0)
    curl(82, 128, 17, np.pi - 0.2, 1.0, -1, 4.0)
    ring(60, 100, 13)
    base = metal(im, 8 * forge.OVER / 2)
    im, poly, ring, curl = sheet(w, h)
    for i in range(150):                                  # a crescent, thick at the bottom
        u = i / 149
        a = np.radians(-28 + 236 * u)
        ring(60 + np.cos(a) * 37, 54 + np.sin(a) * 37, 2.2 + 8.6 * np.sin(np.pi * u) ** 0.9)
    base.alpha_composite(outlined(metal(im, 8 * forge.OVER / 2)))
    return reduce(outlined(base))


def bell(hall):
    """The right-hand bell of the painting. A chain hangs before its right side there, so that part is
    the left side turned over. Two pictures: the metal, and the dark mouth the ring goes up into."""
    x0, y0, axis = 1020, 66, 1110
    part = np.asarray(hall.crop((x0, y0, 2 * axis - x0, 232)), float)
    h, w = part.shape[:2]
    turned = part[:, ::-1]
    xx = np.arange(w)[None, :, None]
    take = np.clip((xx - (1140 - x0)) / 9.0, 0, 1)
    part = part * (1 - take) + turned * take * 0.80
    side = [(1092, 72), (1075, 82), (1063, 91), (1059.5, 103), (1058, 125), (1054, 145), (1050, 159), (1044, 170), (1033, 184), (1027, 200)]
    rim = [(1027, 200), (1036, 193), (1046, 188), (1060, 183), (1080, 180), (1110, 179)]
    low = [(1027, 200), (1031, 208), (1045, 216), (1070, 222.5), (1110, 226)]

    def mask(points):
        k = 8
        both = points + [(2 * axis - x, y) for x, y in points[::-1]]
        im = Image.new("L", (w * k, h * k), 0)
        ImageDraw.Draw(im).polygon([((x - x0) * k, (y - y0) * k) for x, y in both], fill=255)
        return np.asarray(im.resize((w, h), Image.LANCZOS).filter(ImageFilter.GaussianBlur(0.5)), float)

    metal_mask = mask([(1110, 72)] + side + rim[1:])
    mouth_mask = mask([(1110, 170)] + [(1044, 176), (1033, 188)] + low)
    dark = np.repeat(part[:, 1078 - x0:1079 - x0], w, axis=1) * np.array([0.75, 0.70, 0.85])   # without the clapper
    out = []
    for rgb, m in ((part * 1.08, metal_mask), (dark, mouth_mask)):
        im = Image.fromarray(np.dstack([rgb.clip(0, 255), m]).astype("uint8"), "RGBA")
        out.append(im)
    return out


if __name__ == "__main__":
    OUT.mkdir(exist_ok=True)
    front, mouth = bell(Image.open(ART / "clockwork_nave/long_chain.jpg").convert("RGB"))
    for name, im in {"sheave": sheave(), "claw": claw(), "bell": front, "bell_mouth": mouth}.items():
        im.save(OUT / f"{name}.png", optimize=True)
        print(name, im.size)
