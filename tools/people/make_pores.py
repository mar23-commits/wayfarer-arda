"""Makes assets/people/skin_pores_nor.png: a seamless tile of skin pores and fine grain as a normal
map (OpenGL, +Y up). The game lays it over every person's skin as a detail map through a second UV
set (make_person.py: "detail"), so pores stay sharp however close the camera comes.
Run: python3 tools/people/make_pores.py   (our own work, CC0)"""
import os
import numpy as np
from PIL import Image

S = 1024           # pixels
TILE = 0.025       # metres the tile spans on a face (make_person.py sets the UV scale to match)
rng = np.random.default_rng(7)


def periodic_voronoi(cells, edges=False):
    pts = rng.random((cells * cells, 2))
    yy, xx = np.mgrid[0:S, 0:S] / S * cells
    best = np.full((S, S), 9.0)
    second = np.full((S, S), 9.0)
    gx, gy = np.floor(xx).astype(int), np.floor(yy).astype(int)
    for dy in (-1, 0, 1):
        for dx in (-1, 0, 1):
            cx, cy = gx + dx, gy + dy
            p = pts[(cy % cells) * cells + (cx % cells)]
            d = np.hypot(xx - (cx + p[..., 0]), yy - (cy + p[..., 1]))
            second = np.where(d < best, best, np.minimum(second, d))
            best = np.minimum(best, d)
    if edges:
        return (second - best) / cells * TILE   # distance-ish to the nearest cell wall
    return best / cells * TILE     # metres


def periodic_noise(cells, octaves=3):
    out = np.zeros((S, S))
    amp = 1.0
    for o in range(octaves):
        c = cells * 2 ** o
        g = rng.standard_normal((c, c))
        g = np.fft.ifft2(np.fft.fft2(g)).real
        # Bilinear upsample with wrap-around, so the tile stays seamless.
        yy, xx = np.mgrid[0:S, 0:S] / S * c
        x0, y0 = np.floor(xx).astype(int), np.floor(yy).astype(int)
        fx, fy = xx - x0, yy - y0
        fx, fy = fx * fx * (3 - 2 * fx), fy * fy * (3 - 2 * fy)
        a = g[y0 % c, x0 % c] * (1 - fx) + g[y0 % c, (x0 + 1) % c] * fx
        b = g[(y0 + 1) % c, x0 % c] * (1 - fx) + g[(y0 + 1) % c, (x0 + 1) % c] * fx
        out += amp * (a * (1 - fy) + b * fy)
        amp *= 0.5
    return out / np.abs(out).max()


TEX = TILE / S
# Pores about 1 mm apart, 0.12 to 0.2 mm wide; fine crossing lines; a little grain.
h = -0.00004 * np.exp(-(periodic_voronoi(25) / 0.00016) ** 2)
h += -0.000025 * np.exp(-(periodic_voronoi(40) / 0.0001) ** 2)
h += 0.000012 * periodic_noise(48, 3)
# The fine net of furrows skin has everywhere, cells of a millimetre or two.
h += -0.000014 * np.exp(-(periodic_voronoi(16, edges=True) / 0.00006) ** 2)
gx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * 0.5 / TEX
gy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * 0.5 / TEX
# Image rows run downwards; +Y of the normal map points up the picture (OpenGL).
n = np.stack([-gx, gy, np.ones_like(gx)], axis=2)
n /= np.linalg.norm(n, axis=2, keepdims=True)
img = ((n * 0.5 + 0.5) * 255).round().astype(np.uint8)
out = os.path.join(os.path.dirname(__file__), "..", "..", "assets", "people", "skin_pores_nor.png")
Image.fromarray(img).save(out)
print("wrote", os.path.normpath(out), "mean tilt deg", float(np.degrees(np.arccos(n[..., 2])).mean()))
