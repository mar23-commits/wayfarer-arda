"""The stuff of armour, made in code (no pictures from elsewhere): riveted mail rings and quilted linen, as
colour, bump and roughness pictures that repeat. python3 tools/textures/make_armour.py assets/textures
Then `godot --import`."""
import os, sys
import numpy as np
from PIL import Image

N = 512


def normal(h, strength):
    dx = (np.roll(h, -1, 1) - np.roll(h, 1, 1)) * strength
    dy = (np.roll(h, -1, 0) - np.roll(h, 1, 0)) * strength
    n = np.stack([-dx, dy, np.ones_like(h)], -1)      # (OpenGL: green is up)
    n /= np.linalg.norm(n, axis=-1, keepdims=True)
    return ((n * 0.5 + 0.5) * 255).round().astype(np.uint8)


def save(folder, name, diff, nor, rough):
    d = os.path.join(folder, name)
    os.makedirs(d, exist_ok=True)
    Image.fromarray(diff).save("%s/%s_diff.jpg" % (d, name), quality=92)
    Image.fromarray(nor).save("%s/%s_nor.jpg" % (d, name), quality=94)
    Image.fromarray(np.repeat(rough[..., None], 3, -1)).save("%s/%s_rough.jpg" % (d, name), quality=90)


def noise(seed, cells):
    r = np.random.default_rng(seed)
    out = np.zeros((N, N))
    for k, c in enumerate(cells):
        g = r.random((c, c))
        x = np.arange(N) / N * c
        i = x.astype(int)
        f = x - i
        f = f * f * (3 - 2 * f)
        a = g[i][:, i] * (1 - f) + g[i][:, (i + 1) % c] * f
        b = g[(i + 1) % c][:, i] * (1 - f) + g[(i + 1) % c][:, (i + 1) % c] * f
        out += (a * (1 - f[:, None]) + b * f[:, None]) * 0.5 ** k
    return (out - out.min()) / (out.max() - out.min())


def mail(rows):
    """Rows of rings, each row leaning the other way and over the row before."""
    y, x = np.mgrid[0:N, 0:N] / N
    h = np.zeros((N, N))
    p = 1.0 / rows
    for row in range(-1, rows + 1):
        lean = 1 if row % 2 else -1
        for col in range(-1, rows + 1):
            cx, cy = (col + (0.5 if row % 2 else 0.0)) * p, row * p
            dx, dy = (x - cx + 0.5) % 1.0 - 0.5, (y - cy + 0.5) % 1.0 - 0.5
            near = (abs(dx) < p) & (abs(dy) < p)
            r = np.hypot(dx[near], dy[near]) / p
            wire = np.clip(1.0 - ((r - 0.62) / 0.15) ** 2, 0.0, 1.0) ** 0.5
            tilt = 0.55 + 0.3 * lean * dx[near] / p + 0.25 * dy[near] / p
            h[near] = np.maximum(h[near], wire * tilt)
    return h


def main(folder):
    h = mail(16)
    n = noise(3, (8, 32, 128))
    shade = np.clip(0.1 + h * 1.05, 0.0, 1.0) * (0.75 + 0.25 * n)
    diff = (np.stack([shade * 0.62, shade * 0.62, shade * 0.63], -1) * 255).astype(np.uint8)
    save(folder, "mail_rings", diff, normal(h, 7.0), ((0.34 + 0.25 * n + 0.3 * (h < 0.1)) * 255).clip(0, 255).astype(np.uint8))
    y, x = np.mgrid[0:N, 0:N] / N
    u, v = (x + y) * 4, (x - y) * 4      # diamonds, stitched along their edges
    a, b = abs((u % 1.0) - 0.5) * 2, abs((v % 1.0) - 0.5) * 2
    puff = np.sqrt(np.clip(1 - a ** 4, 0, 1)) * np.sqrt(np.clip(1 - b ** 4, 0, 1))
    weave = 0.5 + 0.25 * np.sin(x * N * np.pi / 2) + 0.25 * np.sin(y * N * np.pi / 2)
    n = noise(5, (6, 24, 96))
    q = puff + weave * 0.02
    c = (0.62 + 0.3 * puff) * (0.85 + 0.15 * n)
    diff = (np.stack([c * 0.86, c * 0.8, c * 0.68], -1) * 255).clip(0, 255).astype(np.uint8)
    save(folder, "quilted_linen", diff, normal(q, 5.0), ((0.82 + 0.12 * n) * 255).astype(np.uint8))


main(sys.argv[1])
