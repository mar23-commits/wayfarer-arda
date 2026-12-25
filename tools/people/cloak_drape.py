"""Hangs the cloaks of built people from their shoulders as they stand.

make_person.py cuts a cloak round the body as it is modelled, with the arms held out, so once the arms were
lowered it stood round square, empty shoulders like a board (Marcus asked about the hero's look, 25 Dec 2026).
Here each cloak is drawn in, by angle and height, to the reach of the body standing
and walking (tools/people/dump_poses.gd writes those poses):
python3 -I tools/people/cloak_drape.py poses.json assets/people/*.glb   (a draped file is marked; once is enough)
"""
import json, struct, sys
import numpy as np

ANGLES, STEP = 72, 0.02
TYPES = {5120: "i1", 5121: "u1", 5122: "<i2", 5123: "<u2", 5125: "<u4", 5126: "<f4"}
WIDTH = {"SCALAR": 1, "VEC2": 2, "VEC3": 3, "VEC4": 4, "MAT4": 16}
CLOAK = "Cloak"
ROOM = 0.056        # between the body and the outermost of the folds


class Glb:
    def __init__(self, path):
        self.path = path
        d = open(path, "rb").read()
        n = struct.unpack_from("<I", d, 12)[0]
        self.g = json.loads(d[20:20 + n])
        self.bin = bytearray(d[28 + n:])

    def view(self, i):
        a = self.g["accessors"][i]
        v = self.g["bufferViews"][a["bufferView"]]
        w, t = WIDTH[a["type"]], np.dtype(TYPES[a["componentType"]])
        stride = v.get("byteStride", w * t.itemsize)
        return np.ndarray((a["count"], w), t, self.bin, v.get("byteOffset", 0) + a.get("byteOffset", 0), (stride, t.itemsize))

    def save(self):
        js = json.dumps(self.g, separators=(",", ":"), ensure_ascii=False).encode()
        js += b" " * (-len(js) % 4)
        with open(self.path, "wb") as f:
            f.write(b"glTF" + struct.pack("<II", 2, 28 + len(js) + len(self.bin)) + struct.pack("<I4s", len(js), b"JSON") + js + struct.pack("<I4s", len(self.bin), b"BIN\0") + self.bin)


def mat(row):
    return np.vstack([np.array(row).reshape(3, 4), [0, 0, 0, 1]])


def posed(glb, pose, rest, skin_too=True):
    """Every point of the body and its clothes (but the cloak) in this pose, set back on the resting chest."""
    back = mat(rest["Spine1"]) @ np.linalg.inv(mat(pose["Spine1"]))
    out = []
    for node in glb.g["nodes"]:
        if "mesh" not in node or "skin" not in node:
            continue
        skin = glb.g["skins"][node["skin"]]
        names = [glb.g["nodes"][j]["name"] for j in skin["joints"]]
        turn = np.array([back @ mat(pose[n]) @ np.linalg.inv(mat(rest[n])) if n in pose else np.eye(4) for n in names])
        for prim in glb.g["meshes"][node["mesh"]]["primitives"]:
            kind = glb.g["materials"][prim["material"]]["name"].lower()
            if not (skin_too and kind.endswith(".body") or kind.startswith("garment_tunic")):
                continue
            at = prim["attributes"]
            p = np.c_[glb.view(at["POSITION"]).astype(float), np.ones(glb.view(at["POSITION"]).shape[0])]
            moved = np.zeros((len(p), 3))
            for k in (0, 1):
                if f"JOINTS_{k}" not in at:
                    continue
                w = glb.view(at[f"WEIGHTS_{k}"])
                w = w.astype(float) / (1.0 if w.dtype.kind == "f" else np.iinfo(w.dtype).max)
                j = glb.view(at[f"JOINTS_{k}"])
                for c in range(4):
                    moved += w[:, c:c + 1] * np.einsum("nab,nb->na", turn[j[:, c]], p)[:, :3]
            out.append(moved)
    return np.concatenate(out)


def smooth(e, times):
    for _ in range(times):
        e = (np.roll(e, 1, 1) + 2 * e + np.roll(e, -1, 1)) / 4
        e[1:-1] = (e[:-2] + 2 * e[1:-1] + e[2:]) / 4
    return e


def reach(points, axis, top, rows):
    """How far out the body comes at each height (from `top` down) and angle; cloth hangs from the widest above."""
    x, z = points[:, 0] - axis(points[:, 1])[0], points[:, 2] - axis(points[:, 1])[1]
    r = np.hypot(x, z)
    a = ((np.arctan2(x, z) / (2 * np.pi) + 0.5) * ANGLES).astype(int) % ANGLES
    y = np.floor((top - points[:, 1]) / STEP).astype(int)
    e = np.zeros((rows, ANGLES))
    ok = (y >= 0) & (y < rows)
    for da in (-1, 0, 1):
        np.maximum.at(e, (y[ok], (a[ok] + da) % ANGLES), r[ok])
    for i in range(1, rows):
        e[i] = np.maximum(e[i], e[i - 1] - 0.002)
    return smooth(np.maximum(smooth(e, 4), e), 1)      # (no lower than the body's own bumps)


def look_up(e, a, row):
    """Between the rows and the angles."""
    a = (a / (2 * np.pi) + 0.5) * ANGLES - 0.5
    row = np.clip(row - 0.5, 0, e.shape[0] - 1.001)
    a0, r0 = np.floor(a).astype(int), np.floor(row).astype(int)
    fa, fr = a - a0, row - r0
    at = lambda i, j: e[r0 + i, (a0 + j) % ANGLES]
    return (at(0, 0) * (1 - fa) + at(0, 1) * fa) * (1 - fr) + (at(1, 0) * (1 - fa) + at(1, 1) * fa) * fr


def height(points, axis, neck):
    """How high the shoulders come, by angle and by how far out (rows of STEP)."""
    points = points[points[:, 1] < neck[1] + 0.05]
    cx, cz = axis(points[:, 1])
    x, z = points[:, 0] - cx, points[:, 2] - cz
    a = ((np.arctan2(x, z) / (2 * np.pi) + 0.5) * ANGLES).astype(int) % ANGLES
    i = np.minimum((np.hypot(x, z) / STEP).astype(int), 24)
    e = np.full((25, ANGLES), neck[1] - 0.4)
    for da in (-1, 0, 1):
        np.maximum.at(e, (i, (a + da) % ANGLES), points[:, 1])
    e[:4] = e[4]                 # (the neck itself stands up through the collar)
    return np.maximum(smooth(e, 2), e)


def normals(p, tri):
    same, back = np.unique(np.round(p, 5), axis=0, return_inverse=True)
    back = back.ravel()
    f = np.cross(p[tri[:, 1]] - p[tri[:, 0]], p[tri[:, 2]] - p[tri[:, 0]])
    n = np.zeros_like(same)
    for k in range(3):
        np.add.at(n, back[tri[:, k]], f)
    return (n / np.maximum(np.linalg.norm(n, axis=1, keepdims=True), 1e-12))[back]


def drape(path, poses):
    glb = Glb(path)
    marks = glb.g["asset"].setdefault("extras", {})
    if marks.get("cloak"):
        return "already draped"
    rest = poses["rest"]
    prims = [q for m in glb.g["meshes"] if m["name"].startswith(CLOAK) for q in m["primitives"]]
    if not prims:
        return "no cloak"
    neck, hips = np.array(rest["Neck"])[[3, 7, 11]], np.array(rest["Hips"])[[3, 7, 11]]

    def axis(y):
        t = np.clip((neck[1] - y) / (neck[1] - hips[1]), 0, 1)
        t = t * t * (3 - 2 * t)
        return neck[0] + 0 * t, neck[2] + (hips[2] - neck[2]) * t

    cloth = np.concatenate([glb.view(q["attributes"]["POSITION"]) for q in prims])
    top = cloth[:, 1].max() + STEP
    rows = int((top - cloth[:, 1].min()) / STEP) + 3
    old = reach(cloth, axis, top, rows)
    new = np.max([reach(posed(glb, p, rest), axis, top, rows) for k, p in poses.items() if k != "rest"], axis=0)
    change = smooth(np.minimum(new + ROOM - old, 0.0), 3)
    high = np.max([height(posed(glb, p, rest, False), axis, neck) for k, p in poses.items() if k != "rest"], axis=0)
    drawn = 0.0
    for q in prims:
        p = glb.view(q["attributes"]["POSITION"])
        v = p.astype(float)
        cx, cz = axis(v[:, 1])
        x, z = v[:, 0] - cx, v[:, 2] - cz
        r = np.hypot(x, z)
        d = look_up(change, np.arctan2(x, z), (top - v[:, 1]) / STEP)
        # The collar comes in towards the neck, and lies on the shoulders as they slope away from it.
        out = np.maximum(r + d, 0.07)
        near = np.clip((v[:, 1] - neck[1] + 0.1) / 0.1, 0, 1)
        out = np.where(out > 0.1, 0.1 + (out - 0.1) * (1 - 0.5 * near * near * (3 - 2 * near)), out)
        k = out / np.maximum(r, 1e-6)
        v[:, 0], v[:, 2] = cx + x * k, cz + z * k
        lies = look_up(high, np.arctan2(x, z), out / STEP) + 0.034 + 0.3 * np.maximum(0, v[:, 1] - neck[1] + 0.01)
        v[:, 1] += np.maximum(0, lies - v[:, 1]) * np.clip(near * 1.6, 0, 1)
        drawn = min(drawn, d.min())
        n = glb.view(q["attributes"]["NORMAL"])
        tri = glb.view(q["indices"]).astype(int).reshape(-1, 3)
        was, now = normals(p.astype(float), tri), normals(v, tri)
        flip = np.sign(np.sum(was * n, axis=1, keepdims=True))      # (the file's own winding)
        flip[flip == 0] = 1
        n[:] = now * flip
        p[:] = v
        a = glb.g["accessors"][q["attributes"]["POSITION"]]
        a["min"], a["max"] = [float(c) for c in p.min(0)], [float(c) for c in p.max(0)]
    marks["cloak"] = "draped"
    glb.save()
    return "drawn in by up to %.0f cm" % (-100 * drawn)


if __name__ == "__main__":
    poses = json.load(open(sys.argv[1]))
    for f in sys.argv[2:]:
        name = f.split("/")[-1]
        print(name, drape(f, poses[name]) if name in poses else "no poses")
