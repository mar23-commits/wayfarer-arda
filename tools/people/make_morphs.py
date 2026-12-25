"""How a face and a body change under every slider of "Make your hero" (world/creator.gd).

A built person (make_person.py) is one fixed shape. MakeHuman knows how every point of its base body moves
for each of its face and body targets (all CC0). Here each of those is carried over to every point of the
finished model: the skin through the same smoothing, eyes and lashes as MakeHuman fits them, clothes with the
nearest place on the body. Heads of hair, beards and brows (make_pieces.py) learn where on a head they grow.

Run with Blender's Python (as make_person.py, docs/STATUS.md), once for each body, then lay the result into
the game with tools/bake_looks.gd:
  make_morphs.py -- tools/people/specs/hero.json assets/people/hero.glb out/man
  make_morphs.py -- tools/people/specs/heroine.json assets/people/heroine.glb out/woman
  the same for bare_man and bare_woman (specs/bare_*.json built by make_person.py: skin and breeches of one who
  goes barefoot; the skin's pictures are taken out of the file, the game lays the hero's own on)
  make_morphs.py -- tools/people/specs/hero.json pieces assets/people/pieces out/pieces
"""
import ast, bpy, glob, gzip, importlib, json, os, sys
import numpy as np
from mathutils import Vector
from mathutils.bvhtree import BVHTree
from mathutils.kdtree import KDTree

HERE = os.path.dirname(os.path.abspath(__file__))
sys.path.insert(0, HERE)
from cloak_drape import Glb  # noqa: E402

# (the lists only: that script writes everyone's specs when it runs)
for line in ast.parse(open(os.path.join(HERE, "make_townsfolk.py")).read()).body:
    if isinstance(line, ast.Assign) and getattr(line.targets[0], "id", "") in ("FACE_AXES", "HEAD_SHAPES"):
        globals()[line.targets[0].id] = ast.literal_eval(line.value)

bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")


def imp(path, key):
    for m in list(sys.modules):
        if m.endswith(path):
            return getattr(importlib.import_module(m), key)
    raise ImportError(path)


HumanService = imp("mpfb.services.humanservice", "HumanService")
AssetService = imp("mpfb.services.assetservice", "AssetService")
TargetService = imp("mpfb.services.targetservice", "TargetService")
HOP = imp("mpfb.entities.objectproperties", "HumanObjectProperties")
TARGETS = os.path.join(os.path.dirname(imp("mpfb.services.locationservice", "LocationService").get_mpfb_data("targets")), "targets")

# Axes that would move the skull off the neck, or that a hero is not offered.
LEFT_OUT = {"neck/measure-neck-height-decr"}
BODY = [
    ("torso/measure-shoulder-dist-decr", "torso/measure-shoulder-dist-incr"),
    ("torso/torso-vshape-decr", "torso/torso-vshape-incr"),
    ("torso/torso-scale-depth-decr", "torso/torso-scale-depth-incr"),
    ("hip/hip-scale-horiz-decr", "hip/hip-scale-horiz-incr"),
    ("stomach/stomach-pregnant-decr", "stomach/stomach-pregnant-incr"),
    ("buttocks/buttocks-volume-decr", "buttocks/buttocks-volume-incr"),
]
# The whole body's own sliders: [name, MakeHuman's setting, its least and most].
# The tips of the ears, for hobbits and Elves (not among the axes the townsfolk are drawn on).
TIPS = [("ears/{s}-ear-shape-round", "ears/{s}-ear-shape-pointed")]
WHOLE = [("weight", "weight", 0.12, 1.0), ("muscle", "muscle", 0.15, 1.0), ("age", "age", 0.5, 0.97), ("bust", "cupsize", 0.15, 0.85)]
JOINTS = {"LeftArm": "l-shoulder", "LeftForeArm": "l-elbow", "LeftHand": "l-hand", "LeftUpLeg": "l-upper-leg", "LeftLeg": "l-knee",
          "LeftFoot": "l-ankle", "LeftToeBase": "l-toe-3-1", "LThumb": "l-finger-1-1", "LeftFingerBase": "l-hand-3", "LeftHandFinger1": "l-finger-2-1",
          "Head": "head", "Neck1": "neck", "Neck": "neck"}
JOINTS.update({k.replace("Left", "Right").replace("LThumb", "RThumb"): v.replace("l-", "r-", 1) for k, v in JOINTS.items() if v.startswith("l-")})
MOVED = ["LeftArm", "RightArm", "LeftUpLeg", "RightUpLeg"]      # bones the game moves with the body
RIGID = ("Buckle", "Clasp", "KnifeHilt", "Pouch", "Sheath")
LEAST = 0.00006                                                # metres


def whole_shape(o):
    keys = o.data.shape_keys.key_blocks
    n = len(o.data.vertices)
    base = np.zeros(n * 3)
    keys[0].data.foreach_get("co", base)
    out = base.copy()
    for k in keys[1:]:
        if k.value != 0.0 and not k.mute:
            co = np.zeros(n * 3)
            k.data.foreach_get("co", co)
            out += (co - base) * k.value
    return out.reshape(-1, 3)


def make(spec, **other):
    for o in list(bpy.data.objects):
        bpy.data.objects.remove(o)
    o = HumanService.create_human()
    for key in ["gender", "age", "muscle", "weight", "height", "proportions", "caucasian", "african", "asian", "cupsize"]:
        if key in spec or key in other:
            HOP.set_value(key, float(other.get(key, spec.get(key))), entity_reference=o)
    TargetService.reapply_macro_details(o)
    for rel, w in spec.get("targets", {}).items():
        TargetService.load_target(o, os.path.join(TARGETS, rel), weight=float(w))
    return o


def target(rel, n):
    """One MakeHuman target, as how far each point of the base moves (metres, Blender's axes)."""
    d = np.zeros((n, 3))
    with gzip.open(os.path.join(TARGETS, rel + ".target.gz"), "rt") as f:
        for line in f:
            b = line.split()
            if len(b) == 4 and not line.startswith("#"):
                x, y, z = float(b[1]), float(b[2]), float(b[3])
                d[int(b[0])] = (x * 0.1, -z * 0.1, y * 0.1)
    return d


def game(v):
    """Blender's axes to the model file's."""
    return np.stack([v[..., 0], v[..., 2], -v[..., 1]], axis=-1)


class Body:
    def __init__(self, spec):
        self.spec = spec
        o = self.o = make(spec)
        self.base = whole_shape(o)
        self.first = np.zeros(self.base.size)      # MakeHuman's own shape, the same for everyone
        o.data.shape_keys.key_blocks[0].data.foreach_get("co", self.first)
        self.first = self.first.reshape(-1, 3)
        self.n = len(self.base)
        self.groups = {g.name: g.index for g in o.vertex_groups}
        self.member = {}
        for v in o.data.vertices:
            for g in v.groups:
                if g.weight > 0.01:
                    self.member.setdefault(g.group, []).append(v.index)
        self.faces = [tuple(p.vertices) for p in o.data.polygons]

    def ids(self, name):
        return np.array(self.member[self.groups[name]])

    def tris(self, names):
        keep = np.zeros(self.n, bool)
        for m in names:
            keep[self.ids(m)] = True
        out = []
        for f in self.faces:
            if all(keep[i] for i in f):
                for k in range(1, len(f) - 1):
                    out.append((f[0], f[k], f[k + 1]))
        return np.array(out)

    def joint(self, field, name):
        return field[self.ids("joint-" + name)].mean(axis=0)


def ends(body):
    """Every slider's two ends: {name: how each point of the base moves}."""
    out = {}
    for neg, pos in FACE_AXES + TIPS + BODY:
        if neg in LEFT_OUT:
            continue
        for rel in (neg, pos):
            name = rel.split("/")[1].replace("{s}-", "")
            if "{s}" in rel:
                out[name] = target(rel.format(s="l"), body.n) + target(rel.format(s="r"), body.n)
            else:
                out[name] = target(rel, body.n)
    for s in HEAD_SHAPES:
        out["head-" + s] = target("head/head-" + s, body.n)
    for name, key, low, high in WHOLE:
        if name == "bust" and body.spec["gender"] > 0.5:
            continue
        now = float(body.spec.get(key, 0.5))
        for end, v in (("-", low), ("+", high)):
            if abs(v - now) < 0.03:
                continue
            out[name + end] = whole_shape(make(body.spec, **{key: v})) - body.base
    return out


def near(tris, base, pts):
    """For each point: the three points of the base round the nearest place on it, and their shares."""
    tree = BVHTree.FromPolygons([Vector(p) for p in base], [tuple(int(i) for i in t) for t in tris])
    idx, w, far = np.zeros((len(pts), 3), int), np.zeros((len(pts), 3)), np.zeros(len(pts))
    for i, p in enumerate(pts):
        loc, _, f, d = tree.find_nearest(Vector(p))
        a, b, c = (base[k] for k in tris[f])
        l = np.array(loc)
        m = np.stack([b - a, c - a], axis=1)
        uv = np.linalg.lstsq(m, l - a, rcond=None)[0]
        s = np.clip([1 - uv[0] - uv[1], uv[0], uv[1]], 0, 1)
        idx[i], w[i], far[i] = tris[f], s / s.sum(), d
    return idx, w, far


def proxy(kind, name):
    """Eyes, lashes and teeth: how MakeHuman hangs each of their points on the base."""
    path = AssetService.find_asset_absolute_path(name + ".mhclo", asset_subdir=kind)
    scale, rows, on = {}, [], False
    for line in open(path, encoding="utf-8"):
        b = line.split()
        if not b or b[0].startswith("#"):
            continue
        if b[0].endswith("_scale"):
            scale[b[0][0]] = (int(b[1]), int(b[2]), float(b[3]))
        elif b[0] == "verts":
            on = True
        elif on:
            try:
                rows.append([float(x) for x in b])
            except ValueError:
                on = False
            else:
                if len(b) == 1:
                    rows[-1] = [float(b[0])] * 3 + [1, 0, 0, 0, 0, 0]
    a = np.array(rows)
    return a[:, :3].astype(int), a[:, 3:6], a[:, 6:9], scale


def fit(p, base):
    idx, w, off, scale = p
    out = (base[idx] * w[..., None]).sum(axis=1)
    k = []
    for axis, col in (("x", 0), ("y", 2), ("z", 1)):      # (MakeHuman's axes in Blender's)
        a, b, whole = scale[axis]
        k.append(abs(base[a][col] - base[b][col]) / whole)
    return out + np.stack([off[:, 0] * k[0], -off[:, 2] * k[2], off[:, 1] * k[1]], axis=1)


class Smoothed:
    """The skin as make_person.py smooths it."""

    def __init__(self, body):
        keep = np.zeros(body.n, bool)
        keep[body.ids("body")] = True
        self.ids = np.nonzero(keep)[0]
        back = np.full(body.n, -1)
        back[self.ids] = np.arange(len(self.ids))
        faces = [tuple(int(back[i]) for i in f) for f in body.faces if all(keep[i] for i in f)]
        self.me = bpy.data.meshes.new("Smoothed")
        self.me.from_pydata([Vector(v) for v in body.base[self.ids]], [], faces)
        o = self.o = bpy.data.objects.new("Smoothed", self.me)
        bpy.context.collection.objects.link(o)
        m = o.modifiers.new("Smooth", "SUBSURF")
        m.levels = m.render_levels = 1
        m.boundary_smooth = "PRESERVE_CORNERS"

    def at(self, field):
        self.me.vertices.foreach_set("co", field[self.ids].astype(np.float32).ravel())
        self.me.update()
        self.o.update_tag()
        dg = bpy.context.evaluated_depsgraph_get()
        dg.update()
        e = self.o.evaluated_get(dg)
        out = np.zeros(len(e.data.vertices) * 3)
        e.data.vertices.foreach_get("co", out)
        return out.reshape(-1, 3)


def weld(pts):
    """Points in the same place (split for the pictures' seams) share one number."""
    _, one = np.unique(np.round(pts, 5), axis=0, return_inverse=True)
    return one.ravel()


def turned(p, tris, one):
    n = np.cross(p[tris[:, 1]] - p[tris[:, 0]], p[tris[:, 2]] - p[tris[:, 0]])
    s = np.zeros((one.max() + 1, 3))
    for k in range(3):
        np.add.at(s, one[tris[:, k]], n)
    s /= np.maximum(np.linalg.norm(s, axis=1), 1e-12)[:, None]
    return s[one]


def write(path, head, blocks):
    """A small file the game can read: one line of JSON, then the numbers (tools/bake_looks.gd)."""
    with open(path, "wb") as f:
        at = 0
        for b in blocks:
            b["at"] = at
            at += b["data"].nbytes
        head["blocks"] = [{k: v for k, v in b.items() if k != "data"} for b in blocks]
        js = json.dumps(head).encode()
        f.write(len(js).to_bytes(4, "little") + js)
        for b in blocks:
            f.write(b["data"].tobytes())
    print("WROTE", path, at // 1000, "kB")


def block(name, data, kind):
    return {"name": name, "count": len(data), "data": np.ascontiguousarray(data).astype("<f4" if kind == "f" else "<i4"), "kind": kind}


def head_of(body):
    """The points of the head and neck: the same ones on every body."""
    ids = np.sort(body.ids("body"))
    return ids[body.first[ids][:, 2] > body.joint(body.first, "neck")[2] - 0.02]


def people(spec, glb_path, out):
    body = Body(spec)
    n_all = ends(body)
    body.o = None
    print("ENDS", len(n_all))
    joints = {b: j for b, j in JOINTS.items()}
    glb = Glb(glb_path)
    g = glb.g
    smooth = Smoothed(body)
    fine = smooth.at(body.base)
    kd = KDTree(len(fine))
    for i, p in enumerate(fine):
        kd.insert(Vector(p), i)
    kd.balance()
    clothes = body.tris(["body", "helper-tights", "helper-skirt"])
    skin = body.tris(["body"])
    shift = {e: {b: game(body.joint(d, j)) for b, j in joints.items()} for e, d in n_all.items()}
    whole = {e for e in n_all if e[-1] in "+-" or any(e == r.split("/")[1] for pair in BODY for r in pair)}
    for e in shift:
        if e not in whole:      # a face moves on a head that stays where it is
            shift[e] = {}
    blocks = []
    parts = []
    fine_ends = {e: smooth.at(body.base + d) - fine for e, d in n_all.items()}
    for node in g["nodes"]:
        if "mesh" not in node or "skin" not in node:
            continue
        joint_names = [g["nodes"][j]["name"] for j in g["skins"][node["skin"]]["joints"]]
        for prim in g["meshes"][node["mesh"]]["primitives"]:
            name = node["name"]
            mat = g["materials"][prim["material"]]["name"]
            at = prim["attributes"]
            pos = glb.view(at["POSITION"]).astype(float)
            tris = glb.view(prim["indices"]).astype(int).reshape(-1, 3)
            jo = glb.view(at["JOINTS_0"]).astype(int)
            we = glb.view(at["WEIGHTS_0"]).astype(float)
            we /= np.maximum(we.sum(axis=1, keepdims=True), 1e-9)
            here = np.stack([pos[:, 0], -pos[:, 2], pos[:, 1]], axis=1)
            low = mat.lower()
            if "eyebrow" in low or low.startswith("hair") or any(s in low for s in ("human.short", "human.long", "human.bob", "human.pony", "human.braid", "human.afro")) or "beard" in low:
                continue      # (the pieces do these)
            if low.endswith(".body"):
                found = [kd.find(Vector(p)) for p in here]
                pick = np.array([f[1] for f in found])
                print(name, mat, "off by at most %.5f" % max(f[2] for f in found))
                move = {e: f[pick] for e, f in fine_ends.items()}
            elif "high-poly" in low or "eyelash" in low or "teeth" in low:
                p = proxy(*(("eyes", "high-poly") if "high-poly" in low else ("eyelashes", "eyelashes01") if "lash" in low else ("teeth", "teeth_base")))
                fitted = fit(p, body.base)
                k2 = KDTree(len(fitted))
                for i, q in enumerate(fitted):
                    k2.insert(Vector(q), i)
                k2.balance()
                found = [k2.find(Vector(q)) for q in here]
                pick = np.array([f[1] for f in found])
                print(name, mat, "off by at most %.5f" % max(f[2] for f in found))
                move = {e: (fit(p, body.base + d) - fitted)[pick] for e, d in n_all.items()}
                if "high-poly" in low:      # an eyeball is round: it moves and grows, and is never bent
                    for e, d in move.items():
                        for side in (here[:, 0] > 0, here[:, 0] <= 0):
                            c = here[side].mean(axis=0)
                            q = here[side] - c
                            grow = ((d[side] - d[side].mean(axis=0)) * q).sum() / (q * q).sum()
                            d[side] = d[side].mean(axis=0) + q * grow
            else:
                idx, w, far = near(clothes, body.base, here)
                print(name, mat, "lies %.3f off the body at most" % far.max())
                move = {e: (d[idx] * w[..., None]).sum(axis=1) for e, d in n_all.items()}
                if name.split(".")[0] in RIGID:
                    move = {e: np.repeat(d.mean(axis=0)[None], len(d), axis=0) for e, d in move.items()}
            one = weld(pos)
            before = turned(pos, tris, one)
            parts.append({"name": name, "material": mat, "points": len(pos)})
            tag = "part/%d/" % (len(parts) - 1)
            blocks.append(block(tag + "at", pos, "f"))
            blocks.append(block(tag + "nor", glb.view(at["NORMAL"]).astype(float), "f"))
            for e, d in move.items():
                d = game(d)
                for b, j in shift[e].items():
                    if b in joint_names:
                        w = np.where(jo == joint_names.index(b), we, 0.0).sum(axis=1)
                        d = d - w[:, None] * j
                turn = turned(pos + d, tris, one) - before
                some = np.nonzero((np.abs(d).max(axis=1) > LEAST) | (np.abs(turn).max(axis=1) > 0.012))[0]
                if len(some) == 0:
                    continue
                blocks.append(block(tag + e + "/i", some[:, None], "i"))
                blocks.append(block(tag + e + "/p", np.round(d[some], 5), "f"))
                blocks.append(block(tag + e + "/n", np.round(turn[some], 3), "f"))
    # The head itself, for what grows on it.
    ids = head_of(body)
    blocks.append(block("head/at", game(body.base[ids]), "f"))
    for e, d in n_all.items():
        q = game(d[ids])
        if e in whole:
            q = q - shift[e]["Head"]
        some = np.nonzero(np.abs(q).max(axis=1) > LEAST)[0]
        if len(some):
            blocks.append(block("head/" + e + "/i", some[:, None], "i"))
            blocks.append(block("head/" + e + "/p", np.round(q[some], 5), "f"))
    bones = {e: {b: [round(float(x), 5) for x in (shift[e][b] if "Arm" in b else shift[e][b] * [1, 0, 0])] for b in MOVED} for e in whole if e in shift and shift[e]}
    now = {}
    for rel, w in spec.get("targets", {}).items():
        n = rel.split("/")[1].replace(".target.gz", "").replace("l-", "", 1) if "/l-" in rel else rel.split("/")[1].replace(".target.gz", "")
        if not n.startswith("r-") and n in n_all:
            now[n] = w
    write(out, {"parts": parts, "ends": sorted(n_all), "bones": bones, "now": now,
                "whole": {name: [low, float(spec.get(key, 0.5)), high] for name, key, low, high in WHOLE}}, blocks)


def pieces(spec, folder, out):
    body = Body(spec)
    ids = head_of(body)
    back = np.full(body.n, -1)
    back[ids] = np.arange(len(ids))
    tris = np.array([t for t in body.tris(["body"]) if all(back[i] >= 0 for i in t)])
    blocks = [block("head/at", game(body.base[ids]), "f")]
    names = []
    for path in sorted(glob.glob(os.path.join(folder, "*.glb"))):
        glb = Glb(path)
        name = os.path.basename(path)[:-4]
        meshes = []
        for node in glb.g["nodes"]:
            if "mesh" not in node:
                continue
            m = glb.g["meshes"][node["mesh"]]
            pos = glb.view(m["primitives"][0]["attributes"]["POSITION"]).astype(float)
            idx, w, far = near(tris, body.base, np.stack([pos[:, 0], -pos[:, 2], pos[:, 1]], axis=1))
            tag = "%s/%d/" % (name, len(meshes))
            meshes.append(node["name"])
            blocks += [block(tag + "at", pos, "f"), block(tag + "on", back[idx], "i"), block(tag + "w", np.round(w, 4), "f")]
        names.append({"name": name, "meshes": meshes})
        print(name, meshes)
    write(out, {"pieces": names}, blocks)


if __name__ == "__main__":
    args = sys.argv[sys.argv.index("--") + 1:]
    spec = json.load(open(args[0]))
    if args[1] == "pieces":
        pieces(spec, args[2], args[3])
    else:
        people(spec, args[1], args[2])
