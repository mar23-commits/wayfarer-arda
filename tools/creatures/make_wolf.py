"""Builds the wolf: a quadruped skeleton in real grey-wolf proportions, its moves, and a body.

Run: blender -b --factory-startup --python tools/creatures/make_wolf.py -- out.glb [body.glb]

With body.glb (the CC0 wolf from https://grab3d.com/models/animals/wolf/) the model is turned
nose to -Y, scaled to a wolf's 0.8 m at the withers, thinned to about 32k triangles, and the
skeleton is moved onto it by its paws, nose and tail; a turned head is turned to the front.
Without one a simple body is shaped from the skeleton itself.

Moves are made in code, all in place (the game moves the wolf; `<out>.anim.json` gives each
clip's ground speed). Legs are placed by foot paths and solved with Blender's IK, then baked to
plain bone keys so the game needs no constraints:
  idle, walk 1.3 m/s, stalk 1.0 (low, head down: circling), trot 3.2, gallop 6.5,
  crouch (the lunge tell, held), lunge, hurt, fall.
Blender frame: Z up, the wolf faces -Y, its left is +X (as the people).
"""
import bpy, sys, os, json, math
from mathutils import Vector, Matrix

argv = sys.argv[sys.argv.index("--") + 1:]
OUT = argv[0]
BODY = argv[1] if len(argv) > 1 else ""
FPS = 30

bpy.ops.wm.read_factory_settings(use_empty=True)
scene = bpy.context.scene
scene.render.fps = FPS

# ---------------------------------------------------------------- skeleton
# (name, parent, head, tail). Grey wolf: withers 0.8 m, nose to tail root 1.25 m.
L = 1.0  # +X is the wolf's left
def legs(side):
    s = 1 if side == "L" else -1
    x = 0.105 * s
    xh = 0.115 * s
    return [
        ("Scapula." + side, "Chest", (x * 0.7, -0.22, 0.74), (x, -0.31, 0.56)),
        ("UpperArm." + side, "Scapula." + side, (x, -0.31, 0.56), (x, -0.25, 0.40)),
        ("ForeArm." + side, "UpperArm." + side, (x, -0.25, 0.40), (x, -0.27, 0.12)),
        ("Wrist." + side, "ForeArm." + side, (x, -0.27, 0.12), (x, -0.29, 0.035)),
        ("FrontPaw." + side, "Wrist." + side, (x, -0.29, 0.035), (x, -0.36, 0.02)),
        ("Thigh." + side, "Hips", (xh, 0.40, 0.66), (xh, 0.30, 0.44)),
        ("Shin." + side, "Thigh." + side, (xh, 0.30, 0.44), (xh, 0.45, 0.18)),
        ("Hock." + side, "Shin." + side, (xh, 0.45, 0.18), (xh, 0.43, 0.035)),
        ("HindPaw." + side, "Hock." + side, (xh, 0.43, 0.035), (xh, 0.36, 0.02)),
    ]

BONES = [
    ("Root", None, (0, 0, 0), (0, -0.2, 0)),
    ("Hips", "Root", (0, 0.32, 0.70), (0, 0.10, 0.71)),
    ("Spine", "Hips", (0, 0.10, 0.71), (0, -0.10, 0.72)),
    ("Chest", "Spine", (0, -0.10, 0.72), (0, -0.30, 0.74)),
    ("Neck", "Chest", (0, -0.30, 0.74), (0, -0.44, 0.86)),
    ("Head", "Neck", (0, -0.44, 0.86), (0, -0.60, 0.88)),
    ("Snout", "Head", (0, -0.60, 0.88), (0, -0.78, 0.84)),
    ("Jaw", "Head", (0, -0.52, 0.83), (0, -0.74, 0.80)),
    ("Ear.L", "Head", (0.05, -0.50, 0.93), (0.06, -0.50, 1.02)),
    ("Ear.R", "Head", (-0.05, -0.50, 0.93), (-0.06, -0.50, 1.02)),
    ("Tail1", "Hips", (0, 0.36, 0.69), (0, 0.47, 0.62)),
    ("Tail2", "Tail1", (0, 0.47, 0.62), (0, 0.56, 0.52)),
    ("Tail3", "Tail2", (0, 0.56, 0.52), (0, 0.62, 0.41)),
    ("Tail4", "Tail3", (0, 0.62, 0.41), (0, 0.65, 0.30)),
] + legs("L") + legs("R")

FEET = {  # foot target name -> (paw bone, chain top bone for IK, chain length)
    "LF": ("FrontPaw.L", "Wrist.L", 3), "RF": ("FrontPaw.R", "Wrist.R", 3),
    "LH": ("HindPaw.L", "Hock.L", 3), "RH": ("HindPaw.R", "Hock.R", 3),
}

# ---------------------------------------------------------------- body
def shaped_body():
    """A simple wolf body shaped from a skin of the skeleton (used when no model is given)."""
    me = bpy.data.meshes.new("WolfBody")
    # (point, radius x (side), radius y (up/down)) along spine, head, legs and tail.
    spine = [((0, 0.42, 0.66), 0.08, 0.09), ((0, 0.30, 0.67), 0.11, 0.13), ((0, 0.12, 0.66), 0.10, 0.13),
             ((0, -0.08, 0.62), 0.13, 0.19), ((0, -0.24, 0.62), 0.14, 0.20), ((0, -0.36, 0.74), 0.12, 0.14),
             ((0, -0.45, 0.84), 0.10, 0.11), ((0, -0.54, 0.88), 0.085, 0.08), ((0, -0.63, 0.865), 0.055, 0.055),
             ((0, -0.71, 0.85), 0.04, 0.043), ((0, -0.77, 0.845), 0.028, 0.03)]
    tail = [((0, 0.42, 0.66), 0.05, 0.05), ((0, 0.50, 0.60), 0.06, 0.07), ((0, 0.58, 0.49), 0.075, 0.08),
            ((0, 0.64, 0.36), 0.07, 0.07), ((0, 0.66, 0.27), 0.035, 0.035)]
    verts, rad, edges = [], [], []
    def chain(pts, start_from=None):
        first = len(verts)
        for i, (p, rx, ry) in enumerate(pts):
            verts.append(p)
            rad.append((rx, ry))
            if i > 0:
                edges.append((len(verts) - 2, len(verts) - 1))
        if start_from is not None:
            edges.append((start_from, first))
        return first
    s0 = chain(spine)
    chain(tail[1:], s0)
    for side in "LR":
        sx = 1 if side == "L" else -1
        fl = [((0.10 * sx, -0.30, 0.52), 0.06, 0.08), ((0.105 * sx, -0.26, 0.38), 0.045, 0.05),
              ((0.105 * sx, -0.27, 0.12), 0.025, 0.025), ((0.105 * sx, -0.30, 0.03), 0.03, 0.022),
              ((0.105 * sx, -0.35, 0.02), 0.025, 0.016)]
        hl = [((0.11 * sx, 0.36, 0.56), 0.075, 0.10), ((0.115 * sx, 0.30, 0.42), 0.055, 0.065),
              ((0.115 * sx, 0.44, 0.19), 0.03, 0.03), ((0.115 * sx, 0.43, 0.04), 0.028, 0.022),
              ((0.115 * sx, 0.37, 0.02), 0.025, 0.016)]
        chain(fl, s0 + 4)
        chain(hl, s0 + 1)
        for ear_base in [(0.045 * sx, -0.50, 0.92)]:
            chain([(ear_base, 0.032, 0.014), ((0.055 * sx, -0.50, 1.0), 0.006, 0.004)], s0 + 7)
    me.from_pydata(verts, edges, [])
    ob = bpy.data.objects.new("WolfBody", me)
    scene.collection.objects.link(ob)
    sk = ob.modifiers.new("Skin", "SKIN")
    sk.use_smooth_shade = True
    for v, (rx, ry) in zip(me.skin_vertices[0].data, rad):
        v.radius = (rx, ry)
    me.skin_vertices[0].data[0].use_root = True
    ob.modifiers.new("Sub", "SUBSURF").levels = 2
    bpy.context.view_layer.objects.active = ob
    for o in scene.objects:
        o.select_set(o == ob)
    for m in list(ob.modifiers):
        bpy.ops.object.modifier_apply(modifier=m.name)
    return ob

def fitted_body(path):
    """Imports a model, turns it nose to -Y, scales it to a wolf's 0.8 m at the withers, centres it
    between its paws, thins it to a game-sized mesh and measures where its paws, nose and tail are."""
    import numpy as np
    before = set(scene.objects)
    bpy.ops.import_scene.gltf(filepath=path)
    meshes = [o for o in scene.objects if o not in before and o.type == "MESH"]
    for o in scene.objects:
        o.select_set(o in meshes)
    bpy.context.view_layer.objects.active = meshes[0]
    if len(meshes) > 1:
        bpy.ops.object.join()
    ob = bpy.context.view_layer.objects.active
    for o in list(scene.objects):
        if o not in before and o != ob:
            bpy.data.objects.remove(o)
    ob.data.transform(ob.matrix_world)
    ob.parent = None
    ob.matrix_world = Matrix()
    # Thin the mesh to about TRIANGLES triangles.
    tris = sum(len(f.vertices) - 2 for f in ob.data.polygons)
    if tris > TRIANGLES:
        d = ob.modifiers.new("Thin", "DECIMATE")
        d.ratio = TRIANGLES / tris
        bpy.ops.object.modifier_apply(modifier=d.name)
    # Generated meshes often have faces turned inside out; make every face point outward.
    import bmesh
    bm = bmesh.new()
    bm.from_mesh(ob.data)
    bmesh.ops.remove_doubles(bm, verts=bm.verts, dist=0.0005)
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bm.to_mesh(ob.data)
    bm.free()
    co = np.array([v.co for v in ob.data.vertices])
    # The long axis of the body (seen from above) onto Y.
    xy = co[:, :2] - co[:, :2].mean(0)
    w, vec = np.linalg.eigh(np.cov(xy.T))
    ax = vec[:, np.argmax(w)]
    ang = math.atan2(ax[0], ax[1])
    ob.data.transform(Matrix.Rotation(ang, 4, "Z"))
    co = np.array([v.co for v in ob.data.vertices])
    lo10, hi10 = np.percentile(co[:, 1], 10), np.percentile(co[:, 1], 90)
    if co[co[:, 1] > hi10][:, 2].max() > co[co[:, 1] < lo10][:, 2].max():   # the head end is the higher one
        ob.data.transform(Matrix.Rotation(math.pi, 4, "Z"))
        co = np.array([v.co for v in ob.data.vertices])
    co[:, 2] -= co[:, 2].min()
    low = co[co[:, 2] < 0.03 * co[:, 2].max()]
    def paws(pts):
        out = {}
        mx, my = np.median(pts[:, 0]), np.median(pts[:, 1])
        for sx, side in ((1, "L"), (-1, "R")):
            for sy, end in ((-1, "F"), (1, "H")):
                m = pts[(np.sign(pts[:, 0] - mx) == sx) & (np.sign(pts[:, 1] - my) == sy)]
                out[side + end] = m[:, :2].mean(0)
        return out
    pw = paws(low)
    centre = np.mean(list(pw.values()), axis=0)
    fy, hy = (pw["LF"][1] + pw["RF"][1]) / 2, (pw["LH"][1] + pw["RH"][1]) / 2
    back = co[np.abs(co[:, 1] - (fy + 0.3 * (hy - fy))) < 0.03 * (hy - fy)][:, 2].max()
    k = 0.8 / back
    ob.data.transform(Matrix.Scale(k, 4) @ Matrix.Translation(Vector((-centre[0], -centre[1], -co[:, 2].min() + co[:, 2].min()))))
    co = np.array([v.co for v in ob.data.vertices])
    ob.data.transform(Matrix.Translation(Vector((0, 0, -co[:, 2].min()))))
    co = np.array([v.co for v in ob.data.vertices])
    low = co[co[:, 2] < 0.02]
    pw = paws(low)
    nose = co[np.argmin(co[:, 1])]
    tail = co[np.argmax(co[:, 1])]
    marks = {"paws": {kk: Vector((vv[0], vv[1], 0)) for kk, vv in pw.items()}, "nose": Vector(nose), "tail": Vector(tail)}
    print("FIT turn %.1f deg, scale %.3f, marks %s" % (math.degrees(ang), k, marks))
    return ob, marks

TRIANGLES = 32000

def fit_bones(bones, marks):
    """Moves the template skeleton onto the model: lengthwise through its nose, front paws, hind
    paws and tail tip; sideways to its paws; the head toward its nose, the tail toward its tip."""
    pw = marks["paws"]
    fy = (pw["LF"].y + pw["RF"].y) / 2
    hy = (pw["LH"].y + pw["RH"].y) / 2
    knots = [(-0.79, marks["nose"].y), (-0.30, fy), (0.43, hy), (0.65, marks["tail"].y)]
    def ymap(y):
        for (a, A), (b, B) in zip(knots, knots[1:]):
            if y <= b or b == knots[-1][0]:
                return A + (y - a) * (B - A) / (b - a)
    fx = (pw["LF"].x - pw["RF"].x) / 2 / 0.105
    hx = (pw["LH"].x - pw["RH"].x) / 2 / 0.115
    def m(name, p):
        x, y, z = p
        head_k = smooth((-y - 0.36) / (0.79 - 0.36)) if y < -0.36 else 0.0
        tail_k = smooth((y - 0.36) / (0.65 - 0.36)) if (name.startswith("Tail")) else 0.0
        if name.split(".")[0] in ("Scapula", "UpperArm", "ForeArm", "Wrist", "FrontPaw"):
            x *= fx
        elif name.split(".")[0] in ("Thigh", "Shin", "Hock", "HindPaw"):
            x *= hx
        nx = x + head_k * marks["nose"].x + tail_k * marks["tail"].x
        nz = z + head_k * (marks["nose"].z - 0.845) + tail_k * (marks["tail"].z - 0.30)
        return (nx, ymap(y), nz)
    return [(n, par, m(n, h), m(n, t)) for n, par, h, t in bones]

def smooth(x):
    x = min(max(x, 0.0), 1.0)
    return x * x * (3 - 2 * x)

def colour_coat(ob):
    """Grey-wolf coat as vertex colours: a darker grizzled saddle along the back, pale belly,
    throat, inner legs and muzzle, tawny legs and ears, a dark tail tip. Also UVs for the fur."""
    me = ob.data
    bpy.context.view_layer.objects.active = ob
    for o in scene.objects:
        o.select_set(o == ob)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.01)
    bpy.ops.object.mode_set(mode="OBJECT")
    attr = me.color_attributes.new("Col", "FLOAT_COLOR", "POINT")
    saddle, grey, pale, tawny, dark = (Vector(c) for c in ((0.16, 0.15, 0.14), (0.42, 0.40, 0.37),
                                                             (0.80, 0.76, 0.68), (0.52, 0.45, 0.37), (0.07, 0.07, 0.07)))
    def mix(a, b, t):
        t = min(max(t, 0.0), 1.0)
        return a.lerp(b, t)
    for v in me.vertices:
        p, n = v.co, v.normal
        c = mix(grey, saddle, (n.z - 0.35) * 2.0) if p.z > 0.5 else grey
        c = mix(c, pale, (-n.z - 0.1) * 2.5)                                   # belly, throat
        if p.z < 0.45:
            c = mix(c, tawny, (0.45 - p.z) * 4.0)                               # legs
            c = mix(c, pale, abs(n.x) < 0.5 and (0.45 - p.z) * 3.0 or 0.0)      # fronts of the legs
        if p.y < -0.6:
            c = mix(c, pale, (-0.6 - p.y) * 6.0 * (1.0 if n.z < 0.4 else 0.5))  # muzzle
            if p.y < -0.76:
                c = dark                                                        # nose
        if p.z > 0.92:
            c = mix(c, tawny, 0.6)                                              # ears
        if p.y > 0.6 and p.z < 0.42:
            c = mix(c, dark, (0.42 - p.z) * 8.0)                                # tail tip
        attr.data[v.index].color = (c.x, c.y, c.z, 1.0)
    me.color_attributes.active_color = attr

marks = None
if BODY:
    body, marks = fitted_body(BODY)
    BONES = fit_bones(BONES, marks)
else:
    body = shaped_body()
body.name = "WolfBody"
if not BODY:
    colour_coat(body)

arm_data = bpy.data.armatures.new("WolfRig")
rig = bpy.data.objects.new("Wolf", arm_data)
scene.collection.objects.link(rig)
bpy.context.view_layer.objects.active = rig
rig.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
for name, parent, head, tail in BONES:
    eb = arm_data.edit_bones.new(name)
    eb.head, eb.tail = Vector(head), Vector(tail)
    eb.roll = 0.0
    if parent:
        eb.parent = arm_data.edit_bones[parent]
        eb.use_connect = (Vector(head) - arm_data.edit_bones[parent].tail).length < 1e-4
    eb.use_deform = name != "Root"
bpy.ops.object.mode_set(mode="OBJECT")

if not body.data.materials:
    mat = bpy.data.materials.new("wolf_fur")
    mat.use_nodes = True
    mat.node_tree.nodes["Principled BSDF"].inputs["Base Color"].default_value = (0.32, 0.29, 0.25, 1)
    mat.node_tree.nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.9
    body.data.materials.append(mat)
else:
    for m in body.data.materials:
        m.name = "wolf_fur" if "fur" not in m.name else m.name

for o in scene.objects:
    o.select_set(o in (body, rig))
bpy.context.view_layer.objects.active = rig
bpy.ops.object.parent_set(type="ARMATURE_AUTO")

def straighten_head():
    """A model that stands with its head turned gets it turned to the front (and a little lower),
    and that becomes the rest pose, so the moves (made for a head held straight) look right."""
    nose = marks["nose"]
    neck = rig.data.bones["Neck"].head_local
    turn = math.atan2(nose.x - neck.x, -(nose.y - neck.y))
    bpy.context.view_layer.objects.active = rig
    bpy.ops.object.mode_set(mode="POSE")
    for name, share in (("Neck", 0.5), ("Head", 0.5)):
        pb = rig.pose.bones[name]
        h = pb.matrix.translation.copy()
        r = Matrix.Rotation(-turn * share, 4, "Z") @ Matrix.Rotation(math.radians(HEAD_DOWN) * share, 4, "X")
        pb.matrix = Matrix.Translation(h) @ r @ Matrix.Translation(-h) @ pb.matrix
        bpy.context.view_layer.update()
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.context.view_layer.objects.active = body
    for o in scene.objects:
        o.select_set(o == body)
    arm_mod = [m for m in body.modifiers if m.type == "ARMATURE"][0]
    bpy.ops.object.modifier_apply(modifier=arm_mod.name)
    bpy.context.view_layer.objects.active = rig
    for o in scene.objects:
        o.select_set(o == rig)
    bpy.ops.object.mode_set(mode="POSE")
    bpy.ops.pose.armature_apply(selected=False)
    bpy.ops.object.mode_set(mode="OBJECT")
    am = body.modifiers.new("Armature", "ARMATURE")
    am.object = rig
    print("FIT head turned %.1f deg to the front, %d deg down" % (-math.degrees(turn), HEAD_DOWN))

HEAD_DOWN = 14   # the model holds its head high and alert; a hunting wolf carries it lower

if marks:
    straighten_head()
    for img in bpy.data.images:
        if img.size[0] > 2048:
            img.scale(2048, 2048)

# ---------------------------------------------------------------- moves
pose = rig.pose
for pb in pose.bones:
    pb.rotation_mode = "QUATERNION"
class Target:
    def __init__(self, loc):
        self.location = loc.copy()

# Where each paw should be (the top of the paw bone) and how far it is folded in the air (0..1).
targets = {f: Target(rig.data.bones[paw].head_local) for f, (paw, _, _) in FEET.items()}
HOME = {f: targets[f].location.copy() for f in FEET}
FOLD = {f: 0.0 for f in FEET}
BODY_FRAME = [False]   # True: targets are given in the body's own frame (it rolls over as it falls)

# ---- legs, solved by hand so every joint bends the way a wolf's does (core/anatomy.gd):
# front: the elbow points back, the wrist folds back when the paw lifts; hind: the knee (stifle)
# points forward, and the hock keeps its angle to the thigh (a dog's hind leg works like a
# pantograph), so neither ever locks straight.
LEGS = {
    "LF": ("Scapula.L", ["UpperArm.L", "ForeArm.L", "Wrist.L", "FrontPaw.L"]),
    "RF": ("Scapula.R", ["UpperArm.R", "ForeArm.R", "Wrist.R", "FrontPaw.R"]),
    "LH": ("Hips", ["Thigh.L", "Shin.L", "Hock.L", "HindPaw.L"]),
    "RH": ("Hips", ["Thigh.R", "Shin.R", "Hock.R", "HindPaw.R"]),
}
REACH = 0.96        # a leg never stretches past this share of its full length
CARPUS_SAG = math.radians(22)   # the wrist sags this far past straight at most, under weight
FOLD_FRONT = math.radians(78)   # wrist fold at the top of a swing
FOLD_HIND = math.radians(40)    # toes curl a little at the top of a swing

def _c(v):   # rest 3D direction -> 2D (forward, up) complex number
    return complex(-v.y, v.z)

import cmath
REST2D = {}
for f, (parent, chain) in LEGS.items():
    REST2D[f] = [_c(rig.data.bones[n].tail_local - rig.data.bones[n].head_local) for n in chain]

def _two_bone(D, l1, l2, prefer_forward):
    """Angle of the first segment for a two-segment reach to D (complex), picking the bend whose
    middle joint lies forward (or back) of the line to D."""
    d = min(max(abs(D), abs(l1 - l2) + 1e-4), REACH * (l1 + l2))
    D = D / abs(D) * d if abs(D) > 1e-6 else complex(0, -d)
    cos_a = (l1 * l1 + d * d - l2 * l2) / (2 * l1 * d)
    al = math.acos(max(-1.0, min(1.0, cos_a)))
    base = cmath.phase(D)
    perp = D / abs(D) * 1j * (1 if D.imag <= 0 else -1)   # the forward side of a downward line
    best = None
    for q in (base + al, base - al):
        mid = l1 * cmath.exp(1j * q)
        score = (mid.real * perp.real + mid.imag * perp.imag) * (1 if prefer_forward else -1)
        if best is None or score > best[0]:
            best = (score, q)
    return best[1], D

def solve_legs(mats):
    """Overwrites the leg bones in `mats` (armature-space matrices) so each paw reaches its target."""
    for f, (parent, chain) in LEGS.items():
        pr = rig.data.bones[parent]
        pm = mats[parent]
        turn = pm.to_3x3() @ pr.matrix_local.to_3x3().inverted()
        fwd = (turn @ Vector((0, -1, 0))).normalized()
        up = (turn @ Vector((0, 0, 1))).normalized()
        b0 = rig.data.bones[chain[0]]
        if b0.use_connect:
            base = pm @ Vector((0, pr.length, 0))
        else:
            base = pm @ (pr.matrix_local.inverted() @ b0.head_local)
        if BODY_FRAME[0]:
            rel = turn @ (targets[f].location - b0.head_local)
        else:
            rel = targets[f].location - base
        D = complex(rel.dot(fwd), rel.dot(up))
        L = [rig.data.bones[n].length for n in chain]
        R = REST2D[f]
        fold = FOLD[f]
        if f.endswith("H"):
            delta = R[2] / R[0] / abs(R[2] / R[0])     # the hock's angle to the thigh, kept
            comp = L[0] + L[2] * delta
            q, Dc = _two_bone(D, abs(comp), L[1], True)
            u = cmath.exp(1j * (q - cmath.phase(comp)))
            v = (Dc - abs(comp) * cmath.exp(1j * q)) / L[1]
            dirs = [u, v / abs(v), u * delta, R[3] / abs(R[3]) * cmath.exp(-1j * FOLD_HIND * fold)]
        else:
            m = R[2] / abs(R[2]) * cmath.exp(-1j * FOLD_FRONT * fold)
            for _ in range(2):
                q, Dw = _two_bone(D - L[2] * m, L[0], L[1], False)
                u = cmath.exp(1j * q)
                fore = Dw - L[0] * u
                fore /= abs(fore)
                sag = cmath.phase(m / fore)        # positive: wrist bent forward past straight
                if sag <= CARPUS_SAG:
                    break
                m = fore * cmath.exp(1j * CARPUS_SAG)
            paw = R[3] / abs(R[3]) * cmath.exp(-1j * 0.4 * FOLD_FRONT * fold)
            dirs = [u, fore, m, paw]
        pos = base.copy()
        for n, d2 in zip(chain, dirs):
            bone = rig.data.bones[n]
            want = (fwd * d2.real + up * d2.imag).normalized()
            start = turn @ bone.matrix_local.to_3x3()
            rot = (start @ Vector((0, 1, 0))).rotation_difference(want).to_matrix() @ start
            m4 = rot.to_4x4()
            m4.translation = pos
            mats[n] = m4
            pos = pos + want * bone.length

def rest_rel(bone):
    return (bone.parent.matrix_local.inverted() @ bone.matrix_local) if bone.parent else bone.matrix_local

def set_rot(name, euler_deg):
    pb = pose.bones[name]
    from mathutils import Euler
    pb.rotation_quaternion = Euler([math.radians(a) for a in euler_deg], "XYZ").to_quaternion()

def clear():
    for pb in pose.bones:
        pb.rotation_quaternion = (1, 0, 0, 0)
        pb.location = (0, 0, 0)
    for f in FEET:
        targets[f].location = HOME[f].copy()
        FOLD[f] = 0.0
    BODY_FRAME[0] = False

def foot_path(p, duty, stride, lift):
    """Foot offset (dy, dz) at cycle phase p: on the ground it slides back under the moving body;
    in the air it swings forward in an arc."""
    p %= 1.0
    if p < duty:
        return stride * (p / duty - 0.5), 0.0
    s = (p - duty) / (1 - duty)
    return stride * (0.5 - smooth(s)), lift * math.sin(math.pi * s)

def swing_fold(p, duty):
    """How far a paw is folded: none on the ground, most early in the swing (the paw is picked
    up and tucked), opening again to reach forward before it lands."""
    p %= 1.0
    if p < duty:
        return 0.0
    s = (p - duty) / (1 - duty)
    return math.sin(math.pi * min(1.0, s * 1.25)) ** 0.8

GAITS = {
    # name: speed, cycle seconds, duty, lift, phase per foot, body drop, head pitch (+ lowers), spine flex
    "walk": (1.3, 0.92, 0.64, 0.07, {"LH": 0.0, "LF": 0.25, "RH": 0.5, "RF": 0.75}, 0.0, 0.0, 0.0),
    "stalk": (1.0, 1.15, 0.7, 0.05, {"LH": 0.0, "LF": 0.25, "RH": 0.5, "RF": 0.75}, 0.11, 22.0, 0.0),
    "trot": (3.2, 0.46, 0.46, 0.10, {"LH": 0.0, "RF": 0.0, "RH": 0.5, "LF": 0.5}, 0.02, 10.0, 0.0),
    "gallop": (6.5, 0.44, 0.30, 0.15, {"LH": 0.0, "RH": 0.10, "RF": 0.48, "LF": 0.58}, 0.04, 8.0, 12.0),
}

clips = []          # (name, [(frame, ...)] ) recorded world matrices per frame
speeds = {}

def record(n_frames, pose_at):
    frames = []
    for i in range(n_frames):
        clear()
        pose_at(i / FPS)
        bpy.context.view_layer.update()
        mats = {pb.name: pb.matrix.copy() for pb in pose.bones}
        solve_legs(mats)
        frames.append(mats)
    return frames

def gait_pose(name):
    v, T, duty, lift, ph, drop, head, flex = GAITS[name]
    stride = v * T
    def at(t):
        p = t / T
        bob = 0.012 + 0.01 * (v / 3.0)
        z = -drop - bob * (0.5 + 0.5 * math.cos(4 * math.pi * p))
        if name == "gallop":
            z = -drop + 0.03 * math.sin(2 * math.pi * (p - 0.15))
        rig_shift(z)
        sway = 3.0 * math.sin(2 * math.pi * p)
        flexa = flex * math.sin(2 * math.pi * (p + 0.1))
        set_rot("Spine", (flexa, 0, sway * 0.5))
        set_rot("Chest", (flexa * 0.6, 0, sway * 0.5))
        set_rot("Neck", (head + 2.0 * math.sin(4 * math.pi * p), 0, -sway))
        set_rot("Head", (-head * 0.4, 0, 0))
        set_rot("Tail1", (-8 + 4 * math.sin(2 * math.pi * p), 0, 6 * math.sin(2 * math.pi * p)))
        set_rot("Tail2", (-4, 0, 5 * math.sin(2 * math.pi * p - 0.6)))
        set_rot("Tail3", (0, 0, 4 * math.sin(2 * math.pi * p - 1.2)))
        for f in FEET:
            dy, dz = foot_path(p + 1 - ph[f], duty, stride, lift)
            targets[f].location = HOME[f] + Vector((0, dy, dz))
            FOLD[f] = swing_fold(p + 1 - ph[f], duty)
    return at

def rig_shift(z):
    """Moves the whole body (Hips) up or down; the feet stay on their targets."""
    pb = pose.bones["Hips"]
    # Hips local Y points to -Y world (forward) and Z up-ish; use the rest frame to convert.
    rest = rig.data.bones["Hips"].matrix_local.to_3x3()
    pb.location = rest.inverted() @ Vector((0, 0, z))

def body_move(name, frames_list):
    clips.append((name, frames_list))

for g in GAITS:
    v, T = GAITS[g][0], GAITS[g][1]
    n = round(T * FPS)
    body_move(g, record(n + 1, gait_pose(g)))
    speeds[g] = v

def idle_at(t):
    breathe = math.sin(2 * math.pi * t / 3.0)
    rig_shift(-0.005 + 0.004 * breathe)
    set_rot("Chest", (1.5 * breathe, 0, 0))
    look = math.sin(2 * math.pi * t / 6.0)
    set_rot("Neck", (4 + 2 * breathe, 0, 14 * smooth(abs(look)) * (1 if look > 0 else -1)))
    set_rot("Head", (-3, 0, 6 * look))
    set_rot("Ear.L", (0, 0, 8 * max(0, math.sin(2 * math.pi * t / 2.0) - 0.7) * 3))
    set_rot("Tail1", (-14, 0, 3 * math.sin(2 * math.pi * t / 2.5)))
    set_rot("Tail2", (-6, 0, 3 * math.sin(2 * math.pi * t / 2.5 - 0.6)))
body_move("idle", record(6 * FPS + 1, idle_at))
speeds["idle"] = 0.0

CROUCH_DROP = 0.17
def crouch_pose(k):
    """k 0..1: the lunge tell. Weight back, front low, hind legs bunched, head low and level."""
    rig_shift(-CROUCH_DROP * k)
    set_rot("Spine", (4 * k, 0, 0))
    set_rot("Chest", (6 * k, 0, 0))
    set_rot("Neck", (30 * k, 0, 0))
    set_rot("Head", (-20 * k, 0, 0))
    set_rot("Ear.L", (-25 * k, 0, 0))
    set_rot("Ear.R", (-25 * k, 0, 0))
    set_rot("Tail1", (-25 * k, 0, 0))
    set_rot("Jaw", (8 * k, 0, 0))
    for f in ("LH", "RH"):
        targets[f].location = HOME[f] + Vector((0, -0.08 * k, 0))
    for f in ("LF", "RF"):
        targets[f].location = HOME[f] + Vector((0, -0.05 * k, 0))

def crouch_at(t):
    k = smooth(t / 0.45)
    crouch_pose(k)
    # A small trembling sway while it holds.
    if t > 0.45:
        rig_shift(-CROUCH_DROP + 0.006 * math.sin(2 * math.pi * t * 3))
body_move("crouch", record(round(0.9 * FPS) + 1, crouch_at))
speeds["crouch"] = 0.0

LEAP = 0.3
def lunge_at(t):
    """In place: springs up and stretches (the game carries it forward), bites, lands and gathers."""
    if t < LEAP:
        s = t / LEAP
        crouch_pose(1.0 - smooth(s * 1.6))
        rig_shift(-CROUCH_DROP * (1 - smooth(s * 2)) + 0.32 * math.sin(math.pi * s))
        set_rot("Spine", (8 * math.sin(math.pi * s), 0, 0))
        set_rot("Neck", (-6, 0, 0))
        set_rot("Jaw", (32 * smooth(s * 1.4), 0, 0))
        set_rot("Ear.L", (-30, 0, 0))
        set_rot("Ear.R", (-30, 0, 0))
        set_rot("Tail1", (-30, 0, 0))
        reach = math.sin(math.pi * s)
        for f in ("LF", "RF"):
            targets[f].location = HOME[f] + Vector((0, -0.35 * reach, 0.35 * reach))
            FOLD[f] = 0.35 * reach
        for f in ("LH", "RH"):
            targets[f].location = HOME[f] + Vector((0, 0.30 * reach, 0.12 * reach))
    else:
        s = min((t - LEAP) / 0.6, 1.0)
        rig_shift(-0.06 * math.sin(math.pi * min(s * 2, 1)))
        set_rot("Jaw", (32 * (1 - smooth(s * 3)), 0, 0))
        set_rot("Neck", (-6 * (1 - s), 0, 0))
        set_rot("Tail1", (-30 * (1 - s), 0, 0))
body_move("lunge", record(round((LEAP + 0.6) * FPS) + 1, lunge_at))
speeds["lunge"] = 0.0

def hurt_at(t):
    s = math.sin(math.pi * min(t / 0.45, 1))
    rig_shift(-0.05 * s)
    set_rot("Spine", (0, 0, 10 * s))
    set_rot("Chest", (6 * s, 0, 10 * s))
    set_rot("Neck", (20 * s, 0, 25 * s))
    set_rot("Head", (10 * s, 0, 10 * s))
    set_rot("Ear.L", (-35 * s, 0, 0))
    set_rot("Ear.R", (-35 * s, 0, 0))
    set_rot("Tail1", (-35 * s, 0, 0))
    for f in ("LH", "RH"):
        targets[f].location = HOME[f] + Vector((0, 0.06 * s, 0))
body_move("hurt", record(round(0.5 * FPS) + 1, hurt_at))
speeds["hurt"] = 0.0

def fall_at(t):
    """Folds down onto its side and lies still, legs going slack."""
    s = smooth(t / 0.9)
    rig_shift(-0.52 * s)
    rb = pose.bones["Root"]
    from mathutils import Euler
    rb.rotation_quaternion = Euler((0, math.radians(-78) * smooth((t - 0.25) / 0.7), 0), "XYZ").to_quaternion()
    set_rot("Neck", (-10 * s, 0, 25 * s))
    set_rot("Tail1", (-20 * s, 0, 10 * s))
    BODY_FRAME[0] = True
    for f in FEET:
        # Slack legs: paws drawn a little up toward the body, front ones a little back.
        back = 0.06 if f.endswith("F") else -0.02
        targets[f].location = HOME[f] + Vector((0, back * s, 0.14 * s))
        FOLD[f] = 0.35 * s
body_move("fall", record(round(1.4 * FPS) + 1, fall_at))
speeds["fall"] = 0.0

LOOP = {"idle", "walk", "stalk", "trot", "gallop", "crouch"}

# ---------------------------------------------------------------- bake to plain keys
bones = rig.data.bones
rig.animation_data_create()
for name, frames in clips:
    action = bpy.data.actions.new(name)
    rig.animation_data.action = action
    for i, mats in enumerate(frames):
        for pb in pose.bones:
            b = bones[pb.name]
            m = mats[pb.name]
            if b.parent:
                local = rest_rel(b).inverted() @ (mats[b.parent.name].inverted() @ m)
            else:
                local = b.matrix_local.inverted() @ m
            loc, rot, _ = local.decompose()
            pb.rotation_quaternion = rot
            pb.keyframe_insert("rotation_quaternion", frame=1 + i)
            if pb.name in ("Root", "Hips"):
                pb.location = loc
                pb.keyframe_insert("location", frame=1 + i)
    action["speed"] = speeds[name]
    action["loop"] = name in LOOP
    track = rig.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 1, action)
    rig.animation_data.action = None

json.dump(speeds, open(os.path.splitext(OUT)[0] + ".anim.json", "w"), indent=1)
for o in scene.objects:
    o.select_set(o in (body, rig))
bpy.ops.export_scene.gltf(filepath=OUT, use_selection=True, export_format="GLB", export_skins=True,
                          export_apply=True, export_animations=True, export_animation_mode="NLA_TRACKS",
                          export_tangents=True, export_image_format="JPEG", export_jpeg_quality=85,
                          export_vertex_color="ACTIVE")
print("WROTE", OUT)
