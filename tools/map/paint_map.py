"""Paints the picture of the map page (world/map_page.gd) from what tools/map/dump_land.gd wrote: our own
land, drawn by our own hand as an old map would be, in ink and thin washes on parchment. No other map is
copied or looked at. Names are written by the game, since the hero only knows the places they have found.

  godot --headless --path . --script res://tools/map/dump_land.gd -- <folder>
  python3 -I tools/map/paint_map.py <folder> assets/textures/map/arda_map.jpg
"""
import json, math, random, sys
import numpy as np
from PIL import Image, ImageDraw, ImageFilter

folder, out = sys.argv[1], sys.argv[2]
land = json.load(open(folder + "/lines.json"))
w, h = land["size"]
step, (x0, z0) = land["step"], land["min"]
F = 2                                  # painted pixels a sample
W, H = w * F, h * F
INK = (74, 50, 30)
rng = random.Random(1420)


def px(p):
    return ((p[0] - x0) / step * F, (p[1] - z0) / step * F)


def blur(a, r):
    """Two passes of a box as wide as 2r + 1 samples."""
    a = a.astype(np.float32)
    for _ in range(2):
        for axis in (0, 1):
            pad = [(0, 0), (0, 0)]
            pad[axis] = (r + 1, r)
            c = np.cumsum(np.pad(a, pad, mode="edge").astype(np.float64), axis=axis)
            n = c.shape[axis]
            a = ((np.take(c, range(2 * r + 1, n), axis) - np.take(c, range(0, n - 2 * r - 1), axis)) / (2 * r + 1)).astype(np.float32)
    return a


def noise(cell, seed):
    r = np.random.default_rng(seed)
    a = r.random((H // cell + 2, W // cell + 2)).astype(np.float32)
    return np.asarray(Image.fromarray(a, "F").resize((W, H), Image.BICUBIC))


ground = np.fromfile(folder + "/height.raw", dtype=np.float32).reshape(h, w)
wood = np.asarray(Image.open(folder + "/mask.png").convert("RGBA"))[:, :, 2].astype(np.float32) / 255

# Parchment, uneven and a little stained.
stain = noise(420, 1) * 0.6 + noise(120, 2) * 0.3 + noise(9, 3) * 0.1
paper = np.empty((H, W, 3), np.float32)
for c, (a, b) in enumerate(((222, 238), (202, 222), (160, 184))):
    paper[:, :, c] = a + (b - a) * stain

# The hills: shaded from the north-west, softly, as a wash.
soft = blur(ground, 5)
gz, gx = np.gradient(soft, step)
shade = np.clip(-(gx + gz) * 2.6, -1, 1)           # slopes facing south-east lie in shade
shade = np.asarray(Image.fromarray(shade.astype(np.float32), "F").resize((W, H), Image.BICUBIC))
dark = np.clip(shade, 0, 1)[:, :, None]
light = np.clip(-shade, 0, 1)[:, :, None]
paper = paper * (1 - dark * np.array([0.34, 0.40, 0.46])) + light * np.array([14, 13, 10])

# Woods: a green-brown wash under the trees.
wash = blur(np.clip((wood - 0.25) * 2.2, 0, 1), 3)
wash = np.asarray(Image.fromarray(wash.astype(np.float32), "F").resize((W, H), Image.BICUBIC))[:, :, None]
paper = paper * (1 - wash * np.array([0.27, 0.19, 0.33]))

# The sea, with lines along the shore.
sea = np.clip(0.0 - ground, 0, 1)
sea[:, int((-9000 - x0) / step):] = 0
s2 = np.asarray(Image.fromarray(blur(sea, 1).astype(np.float32), "F").resize((W, H), Image.BICUBIC))
sm = np.clip(s2 * 1.6, 0, 1)[:, :, None]
paper = paper * (1 - sm) + sm * (np.array([158, 172, 160]) + (stain[:, :, None] - 0.5) * 18)
wide = Image.fromarray(((s2 > 0.5) * 255).astype(np.uint8))
for k, r in enumerate((0, 7, 15, 25)):
    m = wide if r == 0 else wide.filter(ImageFilter.GaussianBlur(r))
    a = np.asarray(m).astype(np.float32) / 255
    if r == 0:
        edge = np.asarray(wide.filter(ImageFilter.FIND_EDGES).filter(ImageFilter.GaussianBlur(1))).astype(np.float32) / 255 * 1.6
    else:                                          # the water's own lines, fainter further out
        edge = np.clip(1 - np.abs(a - 0.97) * 45, 0, 1) * (s2 > 0.5) * (0.55 - k * 0.12)
    edge = np.clip(edge, 0, 1)[:, :, None]
    paper = paper * (1 - edge) + edge * np.array(INK)
im = Image.fromarray(np.clip(paper, 0, 255).astype(np.uint8))
d = ImageDraw.Draw(im, "RGBA")

# Rivers: a blue-grey wash between two ink banks.
for width, pts in land["rivers"]:
    line = [px(p) for p in pts]
    if len(line) < 20:                             # a stream given by few points: round its bends
        for _ in range(3):
            line = [line[0]] + [q for a, b in zip(line, line[1:]) for q in
                    ((a[0] * .75 + b[0] * .25, a[1] * .75 + b[1] * .25), (a[0] * .25 + b[0] * .75, a[1] * .25 + b[1] * .75))] + [line[-1]]
    r = max(width / step * F * 0.5, 2.2)
    line = [p for p in line if ground[min(max(int(p[1] / F), 0), h - 1), min(max(int(p[0] / F), 0), w - 1)] < 400]
    for rr, col in ((r + 1.8, INK), (r, (146, 164, 156))):
        d.line(line, fill=col, width=int(round(rr * 2)), joint="curve")

# Roads and lanes.
for pts in land["paths"]:
    d.line([px(p) for p in pts], fill=(120, 84, 50, 190), width=2, joint="curve")
for pts in land["roads"]:
    d.line([px(p) for p in pts], fill=(96, 58, 34), width=9, joint="curve")
    d.line([px(p) for p in pts], fill=(226, 200, 150), width=4, joint="curve")

# Houses and hobbit-holes, as small as they are.
for pts in land["houses"]:
    q = [px(p) for p in pts]
    d.polygon(q, fill=(146, 62, 44), outline=INK)
for p in land["holes"]:
    x, y = px(p)
    d.pieslice((x - 5, y - 5, x + 5, y + 5), 180, 360, fill=(104, 116, 66), outline=INK)

# Little hills in ink where the land stands high over what lies round it, and trees in the woods, each a
# few strokes, drawn from the north down so that the nearer stand before the further.
around = blur(ground, 60)
rise = soft - around
marks = []
taken = {}


def free(x, y, r):
    c = (int(x // 40), int(y // 40))
    for i in (-2, -1, 0, 1, 2):
        for j in (-2, -1, 0, 1, 2):
            for (a, b, s) in taken.get((c[0] + i, c[1] + j), ()):
                if (a - x) ** 2 + (b - y) ** 2 < (r + s) ** 2:
                    return False
    taken.setdefault(c, []).append((x, y, r))
    return True


busy = Image.new("L", (W, H), 0)
b = ImageDraw.Draw(busy)
for group, wide_ in (("paths", 12), ("roads", 22)):
    for pts in land[group]:
        b.line([px(p) for p in pts], fill=255, width=wide_)
for width, pts in land["rivers"]:
    b.line([px(p) for p in pts], fill=255, width=int(width / step * F) + 14)
for pts in land["houses"]:
    x, y = px(pts[0])
    b.ellipse((x - 16, y - 16, x + 16, y + 16), fill=255)
for p in land["holes"]:
    x, y = px(p)
    b.ellipse((x - 16, y - 16, x + 16, y + 16), fill=255)
busy = np.asarray(busy)
for _ in range(60000):
    x, y = rng.uniform(20, W - 20), rng.uniform(40, H - 20)
    i, j = int(x / F), int(y / F)
    if rise[j, i] > 13 and ground[j, i] > 5 and wood[j, i] < 0.45:
        s = min(12 + rise[j, i] * 0.75, 58)
        if busy[int(y), int(x)] == 0 and free(x, y, s * 0.72):
            marks.append((y, x, s, "hill"))
for _ in range(260000):
    x, y = rng.uniform(8, W - 8), rng.uniform(12, H - 8)
    i, j = int(x / F), int(y / F)
    if wood[j, i] > 0.42 and ground[j, i] > 1 and busy[int(y), int(x)] == 0 and free(x, y, 6.2):
        marks.append((y, x, rng.uniform(9, 13), "tree"))
marks.sort()
for y, x, s, what in marks:
    if what == "hill":
        n = 9
        top = [(x - s + 2 * s * k / n, y - s * 0.62 * math.sin(math.pi * k / n) ** 1.25 * (1 + rng.uniform(-.06, .06))) for k in range(n + 1)]
        col = tuple(int(v) for v in np.asarray(im.getpixel((int(x), int(min(y, H - 1))))))
        d.polygon(top, fill=col + (150,))
        d.line(top, fill=INK + (215,), width=2, joint="curve")
        for k in range(4):                        # strokes down the shaded side
            t = 0.55 + k * 0.1
            sx, sy = x - s + 2 * s * t, y - s * 0.62 * math.sin(math.pi * t) ** 1.25
            d.line([(sx, sy + 3), (sx + s * 0.10, sy + (y - sy) * 0.6)], fill=INK + (120,), width=1)
    else:
        r = s * 0.46
        g = rng.randint(-8, 8)
        d.line([(x, y), (x, y - s * 0.4)], fill=INK + (230,), width=2)
        d.ellipse((x - r, y - s * 1.05, x + r, y - s * 0.28), fill=(118 + g, 128 + g, 78 + g), outline=INK + (230,))
        d.arc((x - r * .5, y - s * .85, x + r * .7, y - s * .4), 20, 110, fill=INK + (130,), width=1)

# The marsh: tufts of reeds over short lines of water.
mx, mz = px(land["marsh"][0])
rx, rz = (v / step * F for v in land["marsh"][1])
for _ in range(900):
    a, r = rng.uniform(0, 2 * math.pi), math.sqrt(rng.random())
    x, y = mx + math.cos(a) * r * rx, mz + math.sin(a) * r * rz
    if busy[int(y), int(x)] == 0 and free(x, y, 11):
        d.line([(x - 9, y), (x + 9, y)], fill=(96, 122, 122, 200), width=2)
        for k in (-4, 0, 4):
            d.line([(x + k * 0.5, y), (x + k, y - 9 + abs(k) * 0.5)], fill=INK + (200,), width=1)

# The edge of the sheet, browned.
yy, xx = np.mgrid[0:H, 0:W].astype(np.float32)
edge = np.minimum(np.minimum(xx, W - xx), np.minimum(yy, H - yy))
burn = np.clip(1 - edge / (70 + 60 * stain), 0, 1)[:, :, None] ** 1.6
a = np.asarray(im).astype(np.float32)
a = a * (1 - burn * np.array([0.35, 0.45, 0.6]))
Image.fromarray(np.clip(a, 0, 255).astype(np.uint8)).save(out, quality=88)
print("painted", out, W, "x", H, len(marks), "marks")
