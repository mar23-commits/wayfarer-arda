"""Lets the lower part of every cloak hang on the cloak's own folds.

The hem of the cloaks built by make_person.py was tied to the chest: when the folds swung out, the last
hand's breadth stayed behind and stuck out like a shelf. This gives it to the nearest folds instead:
python3 -I tools/people/cloak_weights.py assets/people/*.glb   (after building; once is enough, a mended file is marked)
"""
import json, math, struct, sys
from array import array

SIZE = {5121: ("B", 255.0), 5123: ("H", 65535.0), 5126: ("f", 1.0)}


def view(g, base, a):
    acc = g["accessors"][a]
    bv = g["bufferViews"][acc["bufferView"]]
    t, most = SIZE[acc["componentType"]]
    n = {"VEC3": 3, "VEC4": 4, "MAT4": 16}[acc["type"]]
    return base + bv.get("byteOffset", 0) + acc.get("byteOffset", 0), bv.get("byteStride", n * array(t).itemsize), t, most


def origin(m):
    """Where a joint stands, from its inverse bind matrix (column by column, no shear)."""
    r = [m[0:3], m[4:7], m[8:11]]
    t = m[12:15]
    s = sum(c * c for c in r[0])
    return [-(r[i][0] * t[0] + r[i][1] * t[1] + r[i][2] * t[2]) / s for i in range(3)]


def own(p, chains):
    """The folds' share of a point: the two nearest folds, and in each the joints at its height."""
    near = []
    for joints in chains:
        at = joints[-1][1]
        for a, b in zip(joints, joints[1:]):
            if p[1] > b[1][1]:
                f = min(max((a[1][1] - p[1]) / max(a[1][1] - b[1][1], 1e-6), 0.0), 1.0)
                at = [x + (y - x) * f for x, y in zip(a[1], b[1])]
                break
        near.append((math.hypot(p[0] - at[0], p[2] - at[2]), joints))
    near.sort(key=lambda q: q[0])
    d0, d1 = near[0][0], near[1][0]
    out = {}
    for w, (_, joints) in ((d1 / (d0 + d1), near[0]), (d0 / (d0 + d1), near[1])):
        k = 0
        while k + 1 < len(joints) and p[1] < joints[k + 1][1][1]:
            k += 1
        out[joints[k][0]] = out.get(joints[k][0], 0.0) + w
    return out


def mend(path):
    data = bytearray(open(path, "rb").read())
    n_json = struct.unpack_from("<I", data, 12)[0]
    g = json.loads(data[20:20 + n_json])
    if g["asset"].get("extras", {}).get("cloak_hem"):
        return "already mended"
    base = 20 + n_json + 8
    done = 0
    for node in g["nodes"]:
        if "mesh" not in node or "skin" not in node or not (node["name"] + g["meshes"][node["mesh"]]["name"]).count("Cloak"):
            continue
        skin = g["skins"][node["skin"]]
        names = [g["nodes"][j]["name"] for j in skin["joints"]]
        io, istep, _, _ = view(g, base, skin["inverseBindMatrices"])
        where = [origin(struct.unpack_from("<16f", data, io + i * istep)) for i in range(len(names))]
        chains = {}
        for i, n in enumerate(names):
            if n.startswith("Cloak") and len(n) == 7:
                chains.setdefault(n[:6], []).append((i, where[i]))
        chains = [sorted(c, key=lambda q: -q[1][1]) for c in chains.values()]
        if len(chains) < 2:
            continue
        fold = {i for c in chains for i, _ in c}
        k = where[names.index("Hips")][1] / 0.976
        for prim in g["meshes"][node["mesh"]]["primitives"]:
            po, ps, _, _ = view(g, base, prim["attributes"]["POSITION"])
            sets = [[view(g, base, prim["attributes"][f"{what}_{n}"]) for what in ("JOINTS", "WEIGHTS")] for n in (0, 1) if f"JOINTS_{n}" in prim["attributes"]]
            for v in range(g["accessors"][prim["attributes"]["JOINTS_0"]]["count"]):
                p = struct.unpack_from("<3f", data, po + v * ps)
                free = min(max((1.4 * k - p[1]) / (0.22 * k), 0.0), 1.0)      # wholly on the folds from the hips down
                if free <= 0.0:
                    continue
                row = {}
                for (jo, js, jt, _), (wo, ws, wt, wm) in sets:
                    for j, w in zip(struct.unpack_from("<4" + jt, data, jo + v * js), struct.unpack_from("<4" + wt, data, wo + v * ws)):
                        if w > 0:
                            row[j] = row.get(j, 0.0) + w / wm
                total = sum(row.values())
                loose = 0.0
                for j in row:
                    row[j] /= total
                    if j not in fold:
                        loose += row[j] * free
                        row[j] *= 1.0 - free
                if loose < 0.004:
                    continue
                for j, w in own(p, chains).items():
                    row[j] = row.get(j, 0.0) + w * loose
                best = sorted(row.items(), key=lambda q: -q[1])[:4 * len(sets)]
                total = sum(w for _, w in best)
                best = [(j, w / total) for j, w in best] + [(0, 0.0)] * (4 * len(sets) - len(best))
                for n, ((jo, js, jt, _), (wo, ws, wt, wm)) in enumerate(sets):
                    part = best[n * 4:n * 4 + 4]
                    struct.pack_into("<4" + jt, data, jo + v * js, *[j for j, _ in part])
                    struct.pack_into("<4" + wt, data, wo + v * ws, *[w * wm if wt == "f" else int(round(w * wm)) for _, w in part])
                done += 1
    if not done:
        return "no cloak"
    g["asset"].setdefault("extras", {})["cloak_hem"] = "folds"
    js = json.dumps(g, separators=(",", ":"), ensure_ascii=False).encode()
    js += b" " * (-len(js) % 4)
    rest = data[20 + n_json:]
    open(path, "wb").write(b"glTF" + struct.pack("<II", 2, 20 + len(js) + len(rest)) + struct.pack("<I4s", len(js), b"JSON") + js + rest)
    return f"{done} vertices"


for p in sys.argv[1:]:
    print(p.split("/")[-1], mend(p))
