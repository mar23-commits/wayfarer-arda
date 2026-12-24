"""Draws tools/plan_dump.gd's JSON from above: python3 tools/plan_map.py plan.json out.png x0 z0 x1 z1 [pixels a metre]"""
import json, math, sys
from PIL import Image, ImageDraw

d = json.load(open(sys.argv[1]))
x0, z0, x1, z1 = map(float, sys.argv[3:7])
s = float(sys.argv[7]) if len(sys.argv) > 7 else 2.0
im = Image.new("RGB", (int((x1 - x0) * s), int((z1 - z0) * s)), (150, 170, 110))
g = ImageDraw.Draw(im)
at = lambda p: ((p[0] - x0) * s, (p[1] - z0) * s)
COLOUR = {"green": (165, 195, 115), "orchard": (135, 165, 95), "pasture": (170, 185, 110), "field": (195, 185, 115)}
for kind, ring in d["areas"]:
    g.polygon([at(p) for p in ring], fill=COLOUR[kind])
for k, line in enumerate(d["water"]):
    g.line([at(p) for p in line], fill=(80, 120, 150), width=int((8 if k == 0 else 46) * s))
for p, r in d["round"]:
    x, y = at(p)
    g.ellipse([x - r * s, y - r * s, x + r * s, y + r * s], fill=(80, 120, 150))
for kind, half, line in d["ways"]:
    g.line([at(p) for p in line], fill=(205, 190, 150) if kind != "path" else (190, 175, 130), width=max(1, int(half * 2 * s)))
BOX = {"bed": (90, 70, 45), "plot": (145, 175, 100), "work": (110, 85, 60), "story": (220, 120, 200), "hole": (60, 110, 60), "inn_small": (170, 50, 40), "mill": (60, 60, 160), "bridge": (90, 90, 90), "house": (150, 95, 60)}
for kind, p, size, f in sorted(d["boxes"], key=lambda b: b[0] != "plot"):
    fx, fz = math.sin(f), math.cos(f)
    pts = []
    for a, b in ((-1, -1), (1, -1), (1, 1), (-1, 1)):
        pts.append(at((p[0] + fz * a * size[0] / 2 + fx * b * size[1] / 2, p[1] - fx * a * size[0] / 2 + fz * b * size[1] / 2)))
    g.polygon(pts, fill=BOX.get(kind, (200, 60, 60)), outline=(70, 60, 40))
    if kind not in ("plot", "story"):
        g.line([pts[2], pts[3]], fill=(240, 230, 120), width=2)
for kind, a, b in d["fences"]:
    g.line([at(a), at(b)], fill=(40, 90, 40) if kind == "hedge" else (110, 90, 70), width=2)
for p, size in d["trees"]:
    x, y = at(p)
    r = size * 0.35 * s
    g.ellipse([x - r, y - r, x + r, y + r], outline=(30, 80, 30))
im.save(sys.argv[2])
