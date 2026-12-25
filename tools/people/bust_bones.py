"""Gives grown women two small bones under the front of the bodice, so that the breast can move a little with
the body (world/sway.gd). Never children: their models are left as they are.
python3 -I tools/people/bust_bones.py tools/people/specs assets/people/*.glb   (after building; a done file is marked)
"""
import json, os, sys
import numpy as np

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from cloak_drape import Glb  # noqa: E402

PARTS = ("Tunic", "TunicBinding", "Robe")


def is_grown_woman(path, specs):
    name = os.path.basename(path)[:-4]
    file = os.path.join(specs, name + ".json")
    if name.startswith("child") or not os.path.exists(file):
        return False
    spec = json.load(open(file))
    return spec.get("gender", 1.0) < 0.5 and spec.get("age", 0.5) >= 0.45


def give(path):
    glb = Glb(path)
    g = glb.g
    marks = g["asset"].setdefault("extras", {})
    if marks.get("bust"):
        return "already done"
    names = [n.get("name") for n in g["nodes"]]
    chest = names.index("Spine1")
    skin = g["skins"][0]
    ibm = glb.view(skin["inverseBindMatrices"]).copy().reshape(-1, 4, 4).transpose(0, 2, 1).astype(float)
    j_chest = skin["joints"].index(chest)
    rest = np.linalg.inv(ibm[j_chest])
    hips = np.linalg.inv(ibm[skin["joints"].index(names.index("Hips"))])
    k = hips[1, 3] / 0.976
    meshes = [(n, p) for n in g["nodes"] if "mesh" in n and n.get("name") in PARTS for p in g["meshes"][n["mesh"]]["primitives"]]
    front = np.concatenate([glb.view(p["attributes"]["POSITION"]) for n, p in meshes if n["name"] != "TunicBinding"])
    y = rest[1, 3]
    apex = []
    for s in (1.0, -1.0):
        q = front[(front[:, 0] * s > 0.045 * k) & (front[:, 0] * s < 0.13 * k) & (front[:, 1] > y - 0.16 * k) & (front[:, 1] < y + 0.04 * k)]
        top = q[np.argsort(-q[:, 2])[:40]].mean(axis=0)
        apex.append(top - np.array([0.0, 0.0, 0.035 * k]))
    new = []
    for at, name in zip(apex, ("BustL", "BustR")):
        local = np.linalg.inv(rest) @ np.append(at, 1.0)
        g["nodes"].append({"name": name, "translation": [float(c) for c in local[:3]]})
        node = len(g["nodes"]) - 1
        g["nodes"][chest].setdefault("children", []).append(node)
        for s in g["skins"]:
            s["joints"].append(node)
        shift = np.eye(4)
        shift[:3, 3] = -local[:3]
        new.append(shift @ ibm[j_chest])
    for s in g["skins"]:      # (one longer table of resting places for each skin)
        old = glb.view(s["inverseBindMatrices"]).astype("<f4").tobytes()
        data = old + b"".join(m.T.astype("<f4").tobytes() for m in new)
        glb.bin += b"\0" * (-len(glb.bin) % 4)
        g["bufferViews"].append({"buffer": 0, "byteOffset": len(glb.bin), "byteLength": len(data)})
        g["accessors"].append({"bufferView": len(g["bufferViews"]) - 1, "componentType": 5126, "count": len(data) // 64, "type": "MAT4"})
        glb.bin += data
        s["inverseBindMatrices"] = len(g["accessors"]) - 1
    g["buffers"][0]["byteLength"] = len(glb.bin)
    first = len(skin["joints"]) - 2
    done = 0
    for n, p in meshes:
        at = p["attributes"]
        pos = glb.view(at["POSITION"]).astype(float)
        jo, wv = glb.view(at["JOINTS_0"]), glb.view(at["WEIGHTS_0"])
        full = 1.0 if wv.dtype.kind == "f" else float(np.iinfo(wv.dtype).max)
        for i, c in enumerate(apex):
            d = np.linalg.norm((pos - c) / np.array([1.0, 1.05, 1.0]), axis=1) / (0.105 * k)
            much = 0.92 * np.clip(1.0 - d * d, 0.0, 1.0) ** 1.4
            for v in np.nonzero(much > 0.01)[0]:
                w = wv[v].astype(float) / full
                w /= max(w.sum(), 1e-6)
                least = int(np.argmin(w))
                w *= 1.0 - much[v]
                lost = w[least]
                w[least] = 0.0
                w *= (1.0 - much[v]) / max(1.0 - much[v] - lost, 1e-6) if lost > 0 else 1.0
                w[least] = much[v]
                jo[v, least] = first + i
                w /= w.sum()
                wv[v] = w if full == 1.0 else np.round(w * full)
                done += 1
    marks["bust"] = "soft"
    glb.save()
    return f"{done} points"


if __name__ == "__main__":
    for path in sys.argv[2:]:
        if is_grown_woman(path, sys.argv[1]):
            print(os.path.basename(path), give(path))
