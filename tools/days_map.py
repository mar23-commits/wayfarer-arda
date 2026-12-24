#!/usr/bin/env python3
"""Draws where a town's folk are at given hours, from tools/days_dump.gd's JSON (to check DayPlan by eye).
usage: days_map.py dump.json out.png"""
import json, sys
from PIL import Image, ImageDraw
d = json.load(open(sys.argv[1]))
x0, y0, w, h = d["box"]
s = 1100.0 / w
img = Image.new("RGB", (1100, int(h * s)), (52, 66, 40))
dr = ImageDraw.Draw(img)
P = lambda p: ((p[0] - x0) * s, (p[1] - y0) * s)
for way in d["ways"]:
    dr.line([P(p) for p in way["pts"]], fill=(120, 105, 80), width=max(1, int(way["half"] * 2 * s)))
for b in d["blocks"]:
    dr.polygon([P(p) for p in b], fill=(40, 34, 32))
for f in d["fences"]:
    dr.line([P(f[0]), P(f[1])], fill=(95, 95, 90), width=1)
for w_ in d["walks"]:
    dr.line([P(p) for p in w_], fill=(230, 180, 60), width=1)
for t in d["things"]:
    x, y = P(t); dr.rectangle([x - 2, y - 2, x + 2, y + 2], fill=(80, 170, 220))
for p in d["stops"]:
    x, y = P(p); dr.ellipse([x - 2, y - 2, x + 2, y + 2], fill=(230, 60, 40))
img.save(sys.argv[2])
