"""Paints out the hard-edged strip of masonry at the bottom of the Weighed Door's pit: the wall runs on down into
the mist instead. python3 tools/level_art/clean_pit.py   (works on depth/front.webp, once)"""
import os, numpy as np
from PIL import Image
P = os.path.dirname(os.path.abspath(__file__)) + '/../../art/weighed_door/depth/front.webp'
im = np.array(Image.open(P).convert('RGBA')).astype(np.float32); x0, x1, y0, y1 = 1120, 1612, 1116, 1196
def soft(a, n):                                                  # running mean along x, for the tones only
    p = np.pad(a, ((n, n), (0, 0)), 'edge'); c = np.cumsum(np.vstack([np.zeros((1, 3)), p]), 0); return (c[2 * n + 1:] - c[:-2 * n - 1]) / (2 * n + 1)
top, low = (soft(im[y - 6:y + 6, x0:x1, :3].mean(0), 40) for y in (y0 - 6, y1 + 8)); n = y1 - y0
src = im[y0 - n:y0, x0:x1, :3][::-1]; tone = np.stack([soft(r, 40) for r in src]); grain = src - tone               # brushwork of the wall above, mirrored
t = np.linspace(0, 1, n)[:, None, None]; t = t * t * (3 - 2 * t); new = top * (1 - t) + low * t + grain * (1 - .5 * t)
m = np.ones((n, x1 - x0, 1)); e = np.linspace(0, 1, 18); m[:, :18, 0] *= e; m[:, -18:, 0] *= e[::-1]; m[:5, :, 0] *= np.linspace(0, 1, 5)[:, None]; m[-8:, :, 0] *= np.linspace(1, 0, 8)[:, None]
im[y0:y1, x0:x1, :3] = im[y0:y1, x0:x1, :3] * (1 - m) + new * m
Image.fromarray(np.clip(im, 0, 255).astype(np.uint8), 'RGBA').save(P, quality=92, method=6)
