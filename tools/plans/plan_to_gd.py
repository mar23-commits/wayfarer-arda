#!/usr/bin/env python3
"""Reads one of Marcus's town plans (docs/town_plans/plans/<town>.svg, metres, x east, y south) and
writes it as a GDScript data file the game builds from. Usage:
    python3 tools/plans/plan_to_gd.py docs/town_plans/plans/bree.svg core/bree_sketch.gd BreeSketch
"""
import math
import re
import sys

src, dst, cls = sys.argv[1:4]
svg = open(src).read()
els = re.findall(r"<(path|rect|circle)\b([^>]*)>", svg)


def attr(a, k):
    m = re.search(r'(?<![\w-])' + k + r'="([^"]*)"', a)
    return m.group(1) if m else None


def pts(d):
    n = [float(v) for v in re.findall(r"-?\d+\.?\d*", d)]
    return list(zip(n[::2], n[1::2]))


def thin(p, tol):
    """Ramer-Douglas-Peucker: the same line with fewer points."""
    if len(p) < 3:
        return p
    (ax, ay), (bx, by) = p[0], p[-1]
    dx, dy = bx - ax, by - ay
    ll = dx * dx + dy * dy
    worst, at = 0.0, 0
    for i in range(1, len(p) - 1):
        t = 0 if ll == 0 else max(0, min(1, ((p[i][0] - ax) * dx + (p[i][1] - ay) * dy) / ll))
        d = math.hypot(p[i][0] - ax - t * dx, p[i][1] - ay - t * dy)
        if d > worst:
            worst, at = d, i
    if worst <= tol:
        return [p[0], p[-1]]
    return thin(p[: at + 1], tol)[:-1] + thin(p[at:], tol)


lines, areas, buildings, plots, holes, gates = [], [], [], [], [], []
LINE = {"road", "street", "lane", "path", "dike", "hedge", "palisade", "water"}
MARKS = {"causeway", "well", "bridge"}
for tag, a in els:
    kind = attr(a, "data-kind")
    if tag == "path" and kind:
        p = pts(attr(a, "d"))
        if kind in LINE and attr(a, "fill") == "none":
            lines.append((kind, attr(a, "data-id") or "", float(attr(a, "stroke-width")), thin(p, 0.35)))
        else:
            areas.append((kind, thin(p, 0.8)))
    elif tag == "rect" and attr(a, "transform"):
        m = re.match(r"translate\((-?[\d.]+),(-?[\d.]+)\) rotate\((-?[\d.]+)\)", attr(a, "transform"))
        if not m:
            continue
        x, y, rot = map(float, m.groups())
        w, d = float(attr(a, "width")), float(attr(a, "height"))
        if kind is None:
            if w > 6 and d > 10 or d > 6 and w > 10:
                plots.append((x, y, w, d, rot))
        elif kind == "gate":
            gates.append((x, y))
        else:
            buildings.append((kind, attr(a, "data-id") or "", x, y, w, d, rot))
    elif tag == "circle" and kind == "smial":
        holes.append((float(attr(a, "cx")), float(attr(a, "cy"))))

ways = [l[3] for l in lines if l[0] in ("road", "street", "lane", "path")]


def nearest(x, y):
    best = (1e9, 0, 0)
    for p in ways:
        for (ax, ay), (bx, by) in zip(p, p[1:]):
            dx, dy = bx - ax, by - ay
            t = max(0, min(1, ((x - ax) * dx + (y - ay) * dy) / max(dx * dx + dy * dy, 1e-9)))
            cx, cy = ax + t * dx, ay + t * dy
            best = min(best, (math.hypot(x - cx, y - cy), cx, cy))
    return best


def facing(x, y, rot):
    """The way the front looks (radians about +Y, 0 = south): the long side nearest a street."""
    r = math.radians(rot)
    vx, vy = -math.sin(r), math.cos(r)
    _, cx, cy = nearest(x, y)
    if (cx - x) * vx + (cy - y) * vy < 0:
        vx, vy = -vx, -vy
    return math.atan2(vx, vy)


def v(p):
    return "Vector2(%.1f, %.1f)" % p


out = ["## Made by tools/plans/plan_to_gd.py from %s; do not edit by hand." % src,
       "## The town as Marcus's plan draws it: metres from the plan's origin, x east, y south.",
       "class_name %s" % cls, "extends RefCounted", "",
       "## [kind, id, width, points]", "const LINES := ["]
out += ['\t["%s", "%s", %.1f, [%s]],' % (k, i, w, ", ".join(v(q) for q in p)) for k, i, w, p in lines]
out += ["]", "", "## [kind, outline]", "const AREAS := ["]
out += ['\t["%s", [%s]],' % (k, ", ".join(v(q) for q in p)) for k, p in areas]
out += ["]", "", "## [kind, id, centre, size (width along the street, depth), facing]", "const BUILDINGS := ["]
out += ['\t["%s", "%s", %s, %s, %.3f],' % (k, i, v((x, y)), v((w, d)), facing(x, y, r)) for k, i, x, y, w, d, r in buildings]
out += ["]", "", "## The plots behind the houses: [centre, size, facing]", "const PLOTS := ["]
out += ["\t[%s, %s, %.3f]," % (v((x, y)), v((w, d)), facing(x, y, r)) for x, y, w, d, r in plots]
out += ["]", "", "## The doors of the hobbit-holes.", "const HOLES := [%s]" % ", ".join(v(h) for h in holes),
        "", "const GATES := [%s]" % ", ".join(v(g) for g in gates), ""]
open(dst, "w").write("\n".join(out))
print(len(lines), "lines", len(areas), "areas", len(buildings), "buildings", len(plots), "plots", len(holes), "holes")
