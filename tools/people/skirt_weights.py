"""Lets the skirts of already-built people hang wholly on their own chains of bones.

make_person.py used to leave 40% of each skirt on the legs, so with one leg forward and one back the
cloth between was held back and the leg came through it. New people are made right; this mends the old:
python3 -I tools/people/skirt_weights.py assets/people/*.glb   (once is enough: a mended file is marked)
"""
import json, struct, sys
from array import array

SHARE = 0.6      # what make_person.py gave the chains
SIZE = {5121: ("B", 255.0), 5123: ("H", 65535.0), 5126: ("f", 1.0)}


def mend(path):
    data = bytearray(open(path, "rb").read())
    n_json = struct.unpack_from("<I", data, 12)[0]
    g = json.loads(data[20:20 + n_json])
    if g["asset"].get("extras", {}).get("skirts"):
        return "already mended"
    base = 20 + n_json + 8
    done = 0
    for node in g["nodes"]:
        if "mesh" not in node or "skin" not in node:
            continue
        joints = g["skins"][node["skin"]]["joints"]
        skirt = {i for i, j in enumerate(joints) if g["nodes"][j]["name"].startswith("Skirt")}
        if not skirt or not any(w in g["meshes"][node["mesh"]]["name"] + node["name"] for w in ("TunicSkirt", "Apron")):
            continue
        for prim in g["meshes"][node["mesh"]]["primitives"]:
            sets = []
            for k in (0, 1):
                if f"JOINTS_{k}" in prim["attributes"]:
                    sets.append([view(g, base, prim["attributes"][f"{what}_{k}"]) for what in ("JOINTS", "WEIGHTS")])
            count = g["accessors"][prim["attributes"]["JOINTS_0"]]["count"]
            for v in range(count):
                row = []
                for (jo, js, jt, _), (wo, ws, wt, wm) in sets:
                    j = struct.unpack_from("<4" + jt, data, jo + v * js)
                    w = struct.unpack_from("<4" + wt, data, wo + v * ws)
                    row += [[a, b / wm] for a, b in zip(j, w)]
                total = sum(w for _, w in row)
                hung = sum(w for j, w in row if j in skirt) / max(total, 1e-9)
                if hung <= 0.0:
                    continue
                want = min(1.0, hung / SHARE)
                for r in row:
                    r[1] = r[1] / total * (want / hung if r[0] in skirt else (1.0 - want) / max(1.0 - hung, 1e-9))
                for k, (_, (wo, ws, wt, wm)) in enumerate(sets):
                    w = [r[1] * wm for r in row[k * 4:k * 4 + 4]]
                    struct.pack_into("<4" + wt, data, wo + v * ws, *(w if wt == "f" else [int(round(x)) for x in w]))
                done += 1
    g["asset"].setdefault("extras", {})["skirts"] = "chains"
    js = json.dumps(g, separators=(",", ":"), ensure_ascii=False).encode()
    js += b" " * (-len(js) % 4)
    rest = data[20 + n_json:]
    open(path, "wb").write(b"glTF" + struct.pack("<II", 2, 20 + len(js) + len(rest)) + struct.pack("<I4s", len(js), b"JSON") + js + rest)
    return f"{done} vertices"


def view(g, base, a):
    acc = g["accessors"][a]
    bv = g["bufferViews"][acc["bufferView"]]
    t, most = SIZE[acc["componentType"]]
    return base + bv.get("byteOffset", 0) + acc.get("byteOffset", 0), bv.get("byteStride", 4 * array(t).itemsize), t, most


for p in sys.argv[1:]:
    print(p.split("/")[-1], mend(p))
