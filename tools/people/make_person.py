"""Builds one realistic person with MakeHuman (MPFB2, CC0) in Blender and exports a .glb.

Run headless:
  blender -b --factory-startup --python tools/people/make_person.py -- spec.json out.glb

The spec (JSON) sets the body (sex, age, build, height, face), skin, hair and clothes.
Clothes are made from MakeHuman's own helper geometry (the 'tights' and 'skirt' helpers that
follow the body), so they fit every body shape: a tunic with sleeves, breeches, boots and a belt.
Fabric textures are CC0 from Poly Haven; colours are applied in the game per person.
"""
import bpy, bmesh, sys, os, json, importlib, math
from mathutils import Vector, noise

ROOT = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
TEX = os.path.join(ROOT, "assets", "textures")

bpy.ops.preferences.addon_enable(module="bl_ext.user_default.mpfb")

def imp(path, key):
    for m in list(sys.modules):
        if m.endswith(path):
            return getattr(importlib.import_module(m), key)
    raise ImportError(path)

HumanService = imp("mpfb.services.humanservice", "HumanService")
AssetService = imp("mpfb.services.assetservice", "AssetService")
ExportService = imp("mpfb.services.exportservice", "ExportService")
ObjectService = imp("mpfb.services.objectservice", "ObjectService")
TargetService = imp("mpfb.services.targetservice", "TargetService")
HOP = imp("mpfb.entities.objectproperties", "HumanObjectProperties")

argv = sys.argv[sys.argv.index("--") + 1:]
spec = json.load(open(argv[0]))
out_path = argv[1]

for o in list(bpy.data.objects):
    bpy.data.objects.remove(o)

# ---------------------------------------------------------------- body
basemesh = HumanService.create_human()
for key in ["gender", "age", "muscle", "weight", "height", "proportions", "caucasian", "african", "asian"]:
    if key in spec:
        HOP.set_value(key, float(spec[key]), entity_reference=basemesh)
TargetService.reapply_macro_details(basemesh)
TARGETS = os.path.join(os.path.dirname(imp("mpfb.services.locationservice", "LocationService").get_mpfb_data("targets")), "targets")
for rel, w in spec.get("targets", {}).items():
    p = os.path.join(TARGETS, rel)
    if os.path.exists(p):
        TargetService.load_target(basemesh, p, weight=float(w))
    else:
        print("missing target", rel)

skin = AssetService.find_asset_absolute_path(spec.get("skin", "young_caucasian_male") + ".mhmat", asset_subdir="skins")
HumanService.set_character_skin(skin, basemesh, skin_type="GAMEENGINE")
rig = HumanService.add_builtin_rig(basemesh, "cmu_mb")
for subdir, fname, atype in [
        ("eyes", "high-poly.mhclo", "Eyes"),
        ("eyebrows", spec.get("eyebrows", "eyebrow001") + ".mhclo", "Eyebrows"),
        ("eyelashes", "eyelashes01.mhclo", "Eyelashes"),
        ("teeth", "teeth_base.mhclo", "Teeth"),
        ("hair", spec.get("hair", "short02") + ".mhclo", "Hair")]:
    p = AssetService.find_asset_absolute_path(fname, asset_subdir=subdir)
    if p:
        HumanService.add_mhclo_asset(p, basemesh, asset_type=atype, material_type="GAMEENGINE")

# Eye colour: swap the iris picture on the eyes' material (MakeHuman ships several, all CC0).
# MakeHuman's "brown" iris is a dark wine-red that reads as red eyes in the game: brown eyes use
# its "brownlight" picture.
_eye = {"brown": "brownlight"}.get(spec.get("eye_color", "brownlight"), spec.get("eye_color", "brownlight"))
eye_png = os.path.join(os.path.dirname(AssetService.find_asset_absolute_path("brown.mhmat", asset_subdir="eyes/materials") or ""),
                       _eye + "_eye.png")
if os.path.exists(eye_png):
    for o in list(bpy.data.objects):
        if "high-poly" in o.name and o.active_material and o.active_material.node_tree:
            for nd in o.active_material.node_tree.nodes:
                if nd.type == "TEX_IMAGE" and nd.image:
                    nd.image = bpy.data.images.load(eye_png)
else:
    print("missing eye colour", eye_png)

# ---------------------------------------------------------------- helpers
def smooth01(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)

def group_index(obj, name):
    return obj.vertex_groups[name].index

def verts_in(obj, name, minw=0.5):
    gi = group_index(obj, name)
    return {v.index for v in obj.data.vertices if any(g.group == gi and g.weight >= minw for g in v.groups)}

def centre(obj, name):
    ids = verts_in(obj, name, 0.01)
    s = Vector()
    for i in ids:
        s += obj.data.vertices[i].co
    return s / max(1, len(ids))

def frozen_copy(src, name):
    """A copy of the body with its shape keys baked in and the helper mask removed."""
    o = src.copy()
    o.data = src.data.copy()
    o.name = name
    bpy.context.collection.objects.link(o)
    for m in list(o.modifiers):
        if m.type == "MASK":
            o.modifiers.remove(m)
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    if o.data.shape_keys:
        bpy.ops.object.shape_key_remove(all=True, apply_mix=True)
    return o

ref = frozen_copy(basemesh, "Reference")
J = {n: centre(ref, "joint-" + n) for n in ["neck", "pelvis", "l-knee", "l-ankle", "r-ankle", "l-shoulder", "l-hand", "r-shoulder", "r-hand", "l-elbow", "head"]}

def arm_t(co, side):
    """0 at the shoulder, 1 at the wrist, along that arm."""
    s = J[side + "-shoulder"]
    h = J[side + "-hand"]
    d = h - s
    return (co - s).dot(d) / d.length_squared

def on_arm(co):
    side = "l" if co.x > 0 else "r"
    t = arm_t(co, side)
    # Close to the shoulder-hand line and past the armpit.
    s = J[side + "-shoulder"]
    h = J[side + "-hand"]
    p = s + (h - s) * max(0.0, min(1.0, t))
    return t > 0.12 and (co - p).length < 0.11, t

z_neck = J["neck"].z
z_pelvis = J["pelvis"].z
z_knee = J["l-knee"].z
z_ankle = (J["l-ankle"].z + J["r-ankle"].z) * 0.5
z_boot = z_ankle + (z_knee - z_ankle) * 0.62
z_waist = z_pelvis + 0.07

# ---------------------------------------------------------------- export copy of the body
export_root = ExportService.create_character_copy(basemesh, name_suffix="_export")
export_body = ObjectService.find_object_of_type_amongst_nearest_relatives(export_root, "Basemesh")

# ---------------------------------------------------------------- garments
def material(name, tex, scale=1.0, plain=False):
    """A fabric, by name only: "garment_tunic~rough_linen". The game lays the shared fabric pictures
    (assets/textures/<fabric>) on it (world/person_look.gd), so no model carries its own copy.
    `plain`: no colour picture, only the weave's bumps, so the game's tint is the colour."""
    full = name + "~" + tex + ("~plain" if plain else "")
    if full in bpy.data.materials:   # one of each: Blender would call a second one "....001"
        return bpy.data.materials[full]
    m = bpy.data.materials.new(full)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (0.9, 0.9, 0.9, 1.0) if plain else (1, 1, 1, 1)
    bsdf.inputs["Roughness"].default_value = 1.0
    return m

def metal(name):
    """Iron and brass fittings: buckles, clasps, rings ("metal_buckle")."""
    m = bpy.data.materials.new("metal_" + name)
    m.use_nodes = True
    bsdf = m.node_tree.nodes.get("Principled BSDF")
    bsdf.inputs["Base Color"].default_value = (0.42, 0.4, 0.37, 1.0)
    bsdf.inputs["Metallic"].default_value = 1.0
    bsdf.inputs["Roughness"].default_value = 0.45
    return m

def smooth_edges(bm, rounds=6):
    """Every cut edge (neckline, cuffs, hems, belt) follows whole faces, so it comes out stepped.
    Relax each open edge loop along itself so it becomes a smooth curve."""
    rim = [v for v in bm.verts if v.is_boundary]
    for _ in range(rounds):
        new = {}
        for v in rim:
            nb = [e.other_vert(v) for e in v.link_edges if e.is_boundary]
            if len(nb) == 2:
                new[v] = v.co * 0.5 + (nb[0].co + nb[1].co) * 0.25
        for v, co in new.items():
            v.co = co

def crumple(c, f):
    """Smooth, uneven noise from -1 to 1, so no two folds are alike."""
    return noise.noise(Vector((c.x * f, c.y * f, c.z * f)))

def ridge(q):
    """Folds as cloth makes them, 0 to 1: rounded ridges with narrower valleys between."""
    return (1.0 - min(1.0, abs(noise.noise(q)) * 2.4)) ** 1.5

def fold_offset(kind, c):
    """How far cloth stands out from its shell here (metres): the folds cloth falls into.
    Skirts hang in deep upright folds that open toward the hem; a tunic gathers in small folds
    under the belt and bunches in rings at the elbows and above the cuffs; breeches crumple at
    the knees and over the boot tops."""
    pel = J["pelvis"]
    ang = math.atan2(c.y - pel.y, c.x - pel.x)
    wob = 0.6 * math.sin(ang * 3.0 + c.z * 9.0)
    if kind == "skirt":
        k = max(0.0, min(1.0, (z_waist - c.z) / max(0.1, z_waist - z_ankle)))
        return (0.004 + 0.016 * k) * (0.5 + 0.5 * math.sin(ang * 13.0 + 1.5 * wob + 1.2 * crumple(c, 5.0))) * (0.75 + 0.5 * crumple(c, 4.0))
    arm, t = on_arm(c)
    if kind == "torso":
        if arm:
            # Sleeves: soft folds running down from the shoulder, rings that bunch in the elbow's
            # crook and above the cuff, never quite even.
            elbow = math.exp(-((t - 0.5) / 0.1) ** 2)
            cuff = smooth01((t - 0.7) / 0.14)
            ring = 0.5 + 0.5 * math.sin(t * 62.0 + 2.2 * crumple(c, 9.0) + wob)
            long_ = ridge(Vector((c.x * 5.0, c.y * 22.0, c.z * 14.0)))
            seam = math.exp(-((t - 0.17) / 0.012) ** 2)       # the sleeve is set in with a seam
            return (0.0085 * elbow + 0.007 * cuff) * ring + 0.008 * long_ * (1.0 - 0.6 * cuff) - 0.003 * seam
        # The body of the tunic: long folds hanging from the shoulders and chest, slanting in
        # toward the belt, where the cloth is gathered and blouses out a little above it.
        up = max(0.0, c.z - z_waist)
        hang = smooth01((z_neck - 0.06 - c.z) / 0.16)
        slant = (c.x - pel.x) * (1.0 + 1.1 * up)
        long_ = ridge(Vector((slant * 15.0, c.y * 9.0, c.z * 2.6)))
        near = math.exp(-(up / 0.085) ** 2)
        gather = 0.5 + 0.5 * math.sin(ang * 24.0 + 1.6 * wob + 2.0 * crumple(c, 7.0))
        blouse = 0.010 * math.exp(-((up - 0.055) / 0.04) ** 2)
        side = 0.0035 * math.exp(-((c.y - pel.y) / 0.006) ** 2) * smooth01((J["l-shoulder"].z - 0.1 - c.z) / 0.05)
        free = smooth01((up - 0.03) / 0.04)      # held flat under the belt, so nothing pokes through it
        return free * (0.015 * hang * long_ * (1.0 - 0.5 * near) + 0.010 * near * gather + blouse - side)
    if kind == "legs":
        knee = math.exp(-((c.z - z_knee) / 0.07) ** 2)
        low = smooth01(((z_boot + 0.1) - c.z) / 0.1)
        ring = 0.5 + 0.5 * math.sin(c.z * 160.0 + 2.0 * wob)
        long_ = ridge(Vector((c.x * 16.0, c.y * 16.0, c.z * 4.0)))
        return (0.006 * knee + 0.0055 * low) * ring + 0.004 * long_
    return 0.0

def garment(name, group, keep, offset, thickness, mat, uv_size=0.35, rim_z=None, flare=0.0, folds=None):
    """Cut a garment out of a helper group: `keep(co)` decides which faces stay. `folds`: "skirt",
    "torso" or "legs" shapes the cloth into the folds it falls into there (fold_offset)."""
    g = frozen_copy(basemesh, name)
    ids = verts_in(g, group)
    bm = bmesh.new()
    bm.from_mesh(g.data)
    bm.verts.ensure_lookup_table()
    dead = [f for f in bm.faces if not all(v.index in ids for v in f.verts) or not keep(sum((v.co for v in f.verts), Vector()) / len(f.verts))]
    bmesh.ops.delete(bm, geom=dead, context="FACES")
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
    if not bm.faces:   # nothing of the helper falls inside (this body's rows lie elsewhere)
        bm.free()
        bpy.data.objects.remove(g)
        print("GARMENT", name, "empty")
        return None
    smooth_edges(bm)
    if flare > 0 and bm.verts:   # skirts widen toward the hem, so legs stay inside when walking
        zt = max(v.co.z for v in bm.verts)
        zl = min(v.co.z for v in bm.verts)
        cen = J["pelvis"]
        for v in bm.verts:
            k = (zt - v.co.z) / max(0.01, zt - zl)
            d = Vector((v.co.x - cen.x, v.co.y - cen.y))
            d *= 1.0 + flare * k * k
            v.co.x = cen.x + d.x
            v.co.y = cen.y + d.y
    if rim_z:   # a straight band (belt): put its top and bottom edges level
        mid = (rim_z[0] + rim_z[1]) / 2
        for v in bm.verts:
            if v.is_boundary:
                v.co.z = rim_z[1] if v.co.z > mid else rim_z[0]
    if folds:   # finer, so folds are round (weights are carried over by the subdivision)
        bmesh.ops.subdivide_edges(bm, edges=bm.edges[:], cuts=1, use_grid_fill=True)
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * (offset + (fold_offset(folds, v.co) if folds else 0.0))
    bm.normal_update()
    bm.to_mesh(g.data)
    bm.free()
    g.data.materials.clear()
    g.data.materials.append(mat)
    # Fresh UVs so the fabric keeps its real size.
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = g
    g.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=uv_size)
    bpy.ops.object.mode_set(mode="OBJECT")
    if thickness > 0:
        s = g.modifiers.new("Solidify", "SOLIDIFY")
        s.thickness = thickness
        s.offset = 1.0
        g.modifiers.move(len(g.modifiers) - 1, 0)
    # Follow the export rig.
    for m in g.modifiers:
        if m.type == "ARMATURE":
            m.object = export_root
    g.parent = export_root
    g.matrix_parent_inverse.identity()
    bpy.ops.object.shade_smooth()
    return g

clothes = spec.get("clothes", {})
tunic_mat = material("garment_tunic", clothes.get("tunic", "rough_linen"))
breeches_mat = material("garment_breeches", clothes.get("breeches", "poly_wool_herringbone"))
boots_mat = material("garment_boots", clothes.get("boots", "brown_leather"))
belt_mat = material("garment_belt", clothes.get("belt", "fabric_leather_02"))

def tunic_keep(c):
    arm, t = on_arm(c)
    if arm:
        return t < 0.93
    # Cut close round the neck, a little lower in front, so no bare shoulder shows.
    d = Vector((c.x - J["neck"].x, c.y - J["neck"].y))
    if c.z > z_neck - 0.12 and d.length < (0.088 if d.y < 0 else 0.075):
        return False
    return z_pelvis - 0.02 < c.z < z_neck + 0.03

barefoot = clothes.get("boots", "brown_leather") == "none"   # hobbits go barefoot
z_breech_end = z_ankle + (z_knee - z_ankle) * 0.45 if barefoot else z_boot - 0.04

def breeches_keep(c):
    arm, _ = on_arm(c)
    return (not arm) and z_breech_end < c.z < z_waist + 0.02

def boots_keep(c):
    return c.z < z_boot

def belt_keep(c):
    arm, _ = on_arm(c)
    return (not arm) and abs(c.z - z_waist) < 0.028

belt_out = 0.037 if clothes.get("apron") else 0.028   # over the apron's band, where there is one
parts = [
    garment("Tunic", "helper-tights", tunic_keep, 0.010, 0.004, tunic_mat, folds="torso"),
    garment("Breeches", "helper-tights", breeches_keep, 0.006, 0.003, breeches_mat, folds="legs"),
    garment("Belt", "helper-tights", belt_keep, belt_out, 0.006, belt_mat, 0.15, (z_waist - 0.024, z_waist + 0.024)),
]
if not barefoot:
    parts.append(garment("Boots", "helper-tights", boots_keep, 0.012, 0.006, boots_mat, 0.2))
hem = clothes.get("hem", "thigh")   # tunic skirt to the thigh or knee, or a dress to the ankle
hem_z = None
if hem != "none":
    hem_z = {"thigh": z_knee + 0.16, "knee": z_knee + 0.02, "ankle": z_ankle + 0.06}.get(hem, z_knee + 0.16)
    flare = 0.45 if hem == "ankle" else 0.2
    parts.append(garment("TunicSkirt", "helper-skirt", lambda c: hem_z < c.z < z_waist - 0.012, 0.016, 0.004, tunic_mat, flare=flare, folds="skirt"))   # starts under the belt
    # A woven band along the hem, in its own colour ("trim").
    # The helper's rows lie further apart on some bodies: widen the band until it holds a row.
    trim_mat = material("garment_trim", clothes.get("trim", clothes.get("tunic", "rough_linen")))
    for band in (0.045, 0.07, 0.1, 0.14):
        trim = garment("TunicSkirtTrim", "helper-skirt", lambda c: hem_z < c.z < hem_z + band, 0.019, 0.004,
                       trim_mat, flare=flare, folds="skirt")
        if trim is not None:
            parts.append(trim)
            break

# ---------------------------------------------------------------- layers: the shirt under the tunic, an apron
# A linen shirt shows at the neck and the wrists, under the tunic ("shirt").
shirt_mat = material("garment_shirt", clothes.get("shirt", "rough_linen"))
def cuff_keep(c):
    arm, t = on_arm(c)
    return bool(arm) and 0.86 < t < 0.955
parts.append(garment("ShirtCuffs", "helper-tights", cuff_keep, 0.014, 0.003, shirt_mat))

def bindings(name, src, mat, radius, where):
    """A turned and stitched edge: a round cord of cloth along each open edge of `src` for which
    `where(centre)` holds. It takes its weights from the garment, so it stays on the edge."""
    bm = bmesh.new()
    bm.from_mesh(src.data)
    bm.normal_update()
    left = {e for e in bm.edges if e.is_boundary}
    loops = []
    while left:
        e = left.pop()
        loop, end = [e.verts[0], e.verts[1]], e.verts[1]
        while True:
            nxt = next((q for q in end.link_edges if q in left), None)
            if nxt is None:
                break
            left.discard(nxt)
            end = nxt.other_vert(end)
            if end is loop[0]:
                break
            loop.append(end)
        if len(loop) > 8 and where(sum((v.co for v in loop), Vector()) / len(loop)):
            loops.append([(v.co.copy(), v.normal.copy()) for v in loop])
    bm.free()
    if not loops:
        return None
    out = bmesh.new()
    for loop in loops:
        n = len(loop)
        rows = []
        for i, (co, nrm) in enumerate(loop):
            along = (loop[(i + 1) % n][0] - loop[i - 1][0]).normalized()
            across = along.cross(nrm).normalized()
            rows.append([out.verts.new(co + nrm * (0.003 + radius * math.cos(a)) + across * radius * 1.5 * math.sin(a))
                         for a in [k * math.tau / 6 for k in range(6)]])
        for i in range(n):
            for k in range(6):
                out.faces.new((rows[i][k], rows[i][(k + 1) % 6], rows[(i + 1) % n][(k + 1) % 6], rows[(i + 1) % n][k]))
    o = finish(name, out, mat, "Spine1", 0.2)
    o.vertex_groups.clear()
    weights_from_body(o, src)
    return o

def shirt_collar():
    """The shirt's collar: a soft standing band round the neck, open in a small notch in front.
    Measured on the neck itself, ring by ring, so it fits every neck."""
    # (the arms and hands are far below, and the jaw above is kept out by the narrow search)
    neck_vs = [ref.matrix_world @ v.co for v in ref.data.vertices if v.index in verts_body]
    rows = []
    N = 40
    for i in range(9):
        u = i / 8.0
        gap = 0.1 * smooth01((u - 0.5) / 0.25)      # closed below, under the tunic's edge; the notch above
        z = z_neck - 0.11 + 0.12 * u
        band = [v for v in neck_vs if abs(v.z - z) < 0.012 and abs(v.x - J["neck"].x) < 0.1]
        mid = [v for v in band if abs(v.x - J["neck"].x) < 0.025]
        if not mid:
            continue
        cy = (min(v.y for v in mid) + max(v.y for v in mid)) * 0.5
        rs = []
        for k in range(N):
            a = gap + (math.tau - 2 * gap) * k / (N - 1)          # 0 is straight ahead: the notch
            d = Vector((math.sin(a), -math.cos(a)))
            near = [q.dot(d) for q in (Vector((v.x - J["neck"].x, v.y - cy)) for v in band) if q.length > 1e-4 and q.normalized().dot(d) > 0.94]
            rs.append((a, d, min(max(near), 0.076 + 0.018 * max(0.0, math.cos(a))) if near else 0.06))
        for _ in range(3):
            rs = [(a, d, (rs[max(0, k - 1)][2] + 2 * r + rs[min(N - 1, k + 1)][2]) / 4) for k, (a, d, r) in enumerate(rs)]
        row = []
        for a, d, r in rs:
            out_ = r + 0.001 + 0.007 * smooth01(u / 0.45) + 0.003 * u + 0.002 * math.sin(a * 11.0 + 3.0 * u)
            front = max(0.0, math.cos(a)) ** 3
            row.append(Vector((J["neck"].x + d.x * out_, cy + d.y * out_, z - 0.028 * front * u)))
        rows.append(row)
    # The top edge is turned over: a rounded rim, not a cut one.
    rows.append([Vector((p.x, p.y, p.z)) + Vector((J["neck"].x - p.x, J["neck"].y - p.y, 0)).normalized() * 0.005 + Vector((0, 0, -0.004)) for p in rows[-1]])
    o = accessory("ShirtCollar", rows, shirt_mat, closed=False, bone="Neck", uv=0.2)
    o.vertex_groups.clear()
    weights_from_body(o)
    keep_groups(o, {"Spine", "Spine1", "Neck", "Neck1", "LeftShoulder", "RightShoulder"}, "Neck")
    return o

if clothes.get("apron"):   # innkeepers, ostlers, smiths and housewives: a broad apron tied at the waist
    pel_y = J["pelvis"].y
    apron_low = max(z_knee - 0.12, (hem_z or z_knee) - 0.1) if hem != "ankle" else z_ankle + 0.12
    parts.append(garment("Apron", "helper-skirt", lambda c: c.y < pel_y - 0.035 and apron_low < c.z < z_waist + 0.01, 0.024, 0.003,
                         material("garment_apron", clothes["apron"]), flare=0.25, folds="skirt"))

parts = [p for p in parts if p is not None]   # garments that came out empty on this body

# ---------------------------------------------------------------- a beard and a tall hat (spec "beard", "hat")
# Built from simple lofts round the head, riding the head bone: MakeHuman ships neither.
def head_bone():
    names = [b.name for b in export_root.data.bones]
    for n in names:
        if n.lower() == "head":
            return n
    return next((n for n in names if "head" in n.lower()), names[0])

def accessory(name, rings, mat, cap_bottom=True, closed=True, bone=None, uv=0.12, cap_top=True):
    """A loft through rings of points (each ring a list of Vectors), riding one bone (the head
    unless `bone` is given). `closed=False`: each ring is an open arc (a cloak, a hood)."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in ring] for ring in rings]
    n = len(rings[0])
    for r in range(len(vs) - 1):
        for k in range(n if closed else n - 1):
            bm.faces.new((vs[r][k], vs[r][(k + 1) % n], vs[r + 1][(k + 1) % n], vs[r + 1][k]))
    if closed and cap_top:
        bm.faces.new(list(reversed(vs[0])))
    if closed and cap_bottom:
        bm.faces.new(vs[-1])
    return finish(name, bm, mat, bone or head_bone(), uv)

def finish(name, bm, mat, bone, uv=0.12, normals=None):
    """Turns a bmesh into a part of the person that rides `bone`. `normals`: one per vertex, used
    as they are (hair cards are lit like the head they lie on, not each like a flat strip)."""
    if normals is None:
        bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    me.materials.append(mat)
    vg = o.vertex_groups.new(name=bone)
    vg.add(list(range(len(me.vertices))), 1.0, "REPLACE")
    o.parent = export_root
    o.matrix_parent_inverse.identity()
    o.modifiers.new("Armature", "ARMATURE").object = export_root
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    if uv:
        bpy.ops.object.mode_set(mode="EDIT")
        bpy.ops.mesh.select_all(action="SELECT")
        bpy.ops.uv.cube_project(cube_size=uv)
        bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.shade_smooth()
    if normals is not None:
        me.normals_split_custom_set_from_vertices(normals)
    return o

def box(name, centre, size, mat, bone, round_=0.004):
    """A rounded block: a buckle, a pouch, a sheath."""
    bm = bmesh.new()
    bmesh.ops.create_cube(bm, size=1.0)
    for v in bm.verts:
        v.co = Vector((v.co.x * size[0], v.co.y * size[1], v.co.z * size[2])) + centre
    bmesh.ops.bevel(bm, geom=bm.verts[:] + bm.edges[:], offset=round_, segments=3, affect="EDGES", profile=0.5)
    return finish(name, bm, mat, bone, 0.08)

ref_body = verts_body = verts_in(ref, "body")
head_vs = [ref.matrix_world @ v.co for v in ref.data.vertices if v.index in ref_body and v.co.z > z_neck + 0.02 and abs(v.co.x) < 0.11 and abs(v.co.y - J["neck"].y) < 0.16]
if head_vs and (spec.get("beard") or spec.get("moustache") or spec.get("hat")):
    head_top = max(v.z for v in head_vs)
    head_cy = sum(v.y for v in head_vs) / len(head_vs)
    # Face landmarks below the crown (measured on the base head's centre line): nose tip 0.155,
    # lips 0.195, chin 0.245.
    nose_z = head_top - 0.158
    mouth_z = head_top - 0.195
    chin_z = head_top - 0.245
    # Faces differ (make_townsfolk.py's face targets), so the face's own profile says where the
    # nose tip and lips are: down the centre line, the nose tip is the furthest-forward point
    # below the eyes, and the lips the furthest-forward point below the nose.
    prof = sorted([v for v in head_vs if abs(v.x) < 0.006], key=lambda v: v.z)
    tip = [v for v in prof if head_top - 0.2 < v.z < head_top - 0.11]
    if tip:
        nose_v = min(tip, key=lambda v: v.y)
        nose_z = nose_v.z
        lips = [v for v in prof if nose_z - 0.065 < v.z < nose_z - 0.022]
        if lips:
            mouth_z = min(lips, key=lambda v: v.y).z - 0.012   # the lips' meeting, under the upper lip's fullest point
        chin_z = mouth_z - 0.05
        print("FACE marks nose %.3f mouth %.3f (crown %.3f)" % (nose_z, mouth_z, head_top))
    lip = [v for v in head_vs if abs(v.z - mouth_z) < 0.006 and abs(v.x) < 0.012]
    front_y = min(v.y for v in lip) if lip else head_cy - 0.1
    beard_mat = material("garment_beard", "wool_boucle", plain=True)
    if spec.get("beard"):
        length = float(spec["beard"])
        all_vs = [ref.matrix_world @ v.co for v in ref.data.vertices if v.index in ref_body]
        def chest_front(z):
            row = [v.y for v in all_vs if abs(v.z - z) < 0.02 and abs(v.x) < 0.05]
            return min(row) if row else head_cy - 0.12
        def face_r(z, ang):
            # How far the face reaches from the head's axis in this direction (0 = straight ahead).
            d = Vector((math.sin(ang), -math.cos(ang)))
            best = None
            for v in head_vs:
                if abs(v.z - z) > 0.007:
                    continue
                q = Vector((v.x, v.y - head_cy))
                if q.length < 1e-4:
                    continue
                if q.normalized().dot(d) > 0.985:
                    r = q.dot(d)
                    best = r if best is None or r > best else best
            return best
        N = 28
        angs = [k * math.tau / N - math.pi for k in range(N)]   # from straight behind, round the front
        rings = []
        # 1) A shell over the jaw: from under the lower lip down to the chin, hugging the face,
        #    reaching back along the jaw to in front of the ears, hidden inside behind that.
        shell = 8
        prev = [0.05] * N
        for i in range(shell):
            t = i / (shell - 1)
            ring = []
            for k, ang in enumerate(angs):
                side = abs(ang)
                # The top edge: under the lower lip in front, rising along the cheeks to the
                # sideburns, where it meets the hair.
                top = (mouth_z - 0.024) + (0.075 if length >= 0.2 else 0.045) * smooth01((side - 0.35) / 0.9)   # under the lower lip in front
                z = top + t * ((chin_z - 0.012) - top)
                fr = face_r(z, ang)
                fr = prev[k] if fr is None else fr
                prev[k] = fr
                cover = smooth01((1.75 - side) / 0.35)          # jaw to the ears; none behind
                th = ((0.004 if length < 0.05 else -0.003) + 0.014 * smooth01(t * 1.6) + 0.004 * smooth01((side - 0.4) / 0.6) * t) * min(1.0, 0.35 + length * 6.0)
                lock = 1.0 + 0.25 * math.sin(11 * ang + i * 1.7)
                r = fr + (th * lock) * cover - 0.012 * (1.0 - cover)
                ring.append(Vector((math.sin(ang) * r, head_cy - math.cos(ang) * r, z)))
            rings.append(ring)
        # 2) Below the chin it gathers and hangs, in front of the throat and chest, thinning
        #    to an uneven, forked end.
        last = rings[-1]
        hang = 12
        z0 = rings[-1][0].z
        for i in range(1, hang + 1):
            t = i / hang
            z = z0 - t * (length + 0.02)
            body = (1.0 - t ** 1.5 * 0.8)
            rx = 0.062 * body
            depth = 0.044 * (1.0 - t * 0.6)
            back = front_y + 0.055 if length < 0.05 else min(chest_front(z) - 0.008, front_y + 0.07)   # a short beard keeps to the chin
            fy = back - depth
            cy = (fy + back) * 0.5
            ry = depth * 0.5
            ring = []
            for k, ang in enumerate(angs):
                # Locks: deeper clefts further down; the end splits in two points.
                lock = 1.0 + (0.06 + 0.12 * t) * math.sin(7 * ang + t * 5.0) + 0.05 * math.sin(17 * ang - t * 9.0)
                tip = -0.035 * t ** 3 * (1.0 - abs(math.sin(ang))) * (0.5 + 0.5 * math.cos(2 * ang)) \
                      - 0.03 * t ** 3 * abs(math.sin(2 * ang))
                p = Vector((math.sin(ang) * rx * lock, cy - math.cos(ang) * ry * lock, z + tip))
                w = smooth01(1.0 - t * 2.5)       # the first rings bend smoothly out of the shell
                ring.append(last[k].lerp(Vector((p.x, p.y, p.z)), 1.0 - w * 0.5) if i < 3 else p)
            rings.append(ring)
        parts.append(accessory("Beard", rings, beard_mat))
    if spec.get("beard") or spec.get("moustache"):
        # The moustache: from under the nose, drooping over the lip corners (into the beard).
        def face_r2(z, ang):
            d = Vector((math.sin(ang), -math.cos(ang)))
            best = None
            for v in head_vs:
                if abs(v.z - z) > 0.007:
                    continue
                q = Vector((v.x, v.y - head_cy))
                if q.length > 1e-4 and q.normalized().dot(d) > 0.985:
                    r = q.dot(d)
                    best = r if best is None or r > best else best
            return best
        droop = float(spec.get("moustache_droop", 0.045))
        mrings = []
        mz = nose_z - 0.019   # just under the nose, over the upper lip
        for i in range(13):
            u = (i / 12.0) * 2.0 - 1.0
            x = u * 0.05
            z = mz - abs(u) ** 1.5 * droop
            fr = face_r2(z, math.asin(max(-0.95, min(0.95, x / 0.07)))) or (head_cy - front_y)
            y = head_cy - math.sqrt(max(0.0, fr * fr - x * x)) + 0.002
            r = 0.008 * (1.0 - 0.5 * abs(u)) + 0.002
            mrings.append([Vector((x, y + math.cos(a) * r * 0.9, z + math.sin(a) * r * 0.7)) for a in [k * math.tau / 10 for k in range(10)]])
        parts.append(accessory("Moustache", mrings, beard_mat))
    if spec.get("hat"):
        brim_z = head_top - 0.065
        rings = []
        # The brim: a broad flat ring, then the crown rising to a bent-back point.
        for (r, dz, back) in [(0.22, -0.006, 0.0), (0.22, 0.006, 0.0), (0.112, 0.012, 0.0), (0.108, 0.09, 0.004), (0.09, 0.18, 0.012),
                              (0.068, 0.27, 0.025), (0.045, 0.35, 0.045), (0.022, 0.42, 0.07), (0.004, 0.47, 0.1)]:
            rings.append([Vector((math.sin(a) * r, head_cy + back + math.cos(a) * r, brim_z + dz)) for a in [k * math.tau / 20 for k in range(20)]])
        rings.reverse()   # from the tip down, capped under the brim
        parts.append(accessory("Hat", rings, material("garment_hat", "wool_boucle", plain=True)))

# ---------------------------------------------------------------- gear: a cloak and hood, fittings on the belt
# (spec clothes "cloak", "hood": "down" or "up", "cloak_len": "knee" or "ankle", "pouch", "knife").
all_body = [ref.matrix_world @ v.co for v in ref.data.vertices if v.index in ref_body and not on_arm(ref.matrix_world @ v.co)[0]]
all_body = [v for v in all_body if abs(v.x - J["neck"].x) < 0.24]   # the hands hang beside the hips in the rest pose

def body_reach(z, ang, cx, cy, band=0.012):
    """How far the body (arms left out) reaches from (cx, cy) in direction `ang` (0 = straight back)."""
    d = Vector((math.sin(ang), math.cos(ang)))
    best = 0.0
    for v in all_body:
        if abs(v.z - z) > band:
            continue
        q = Vector((v.x - cx, v.y - cy))
        if q.length > 1e-4 and q.normalized().dot(d) > 0.96:
            best = max(best, q.dot(d))
    return best

def keep_groups(obj, allowed, fallback):
    """Drops every weight but those on `allowed` bones (a cloak must not follow the arms or legs)."""
    for g in list(obj.vertex_groups):
        if g.name not in allowed:
            obj.vertex_groups.remove(g)
    fb = obj.vertex_groups.get(fallback) or obj.vertex_groups.new(name=fallback)
    for v in obj.data.vertices:
        if sum(g.weight for g in v.groups) < 0.05:
            fb.add([v.index], 1.0, "REPLACE")

def weights_from_body(obj, src=None):
    dt = obj.modifiers.new("Weights", "DATA_TRANSFER")
    dt.object = src or export_body
    dt.use_vert_data = True
    dt.data_types_verts = {"VGROUP_WEIGHTS"}
    dt.vert_mapping = "POLYINTERP_NEAREST"
    dt.layers_vgroup_select_src = "ALL"
    dt.layers_vgroup_select_dst = "NAME"
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = obj
    obj.select_set(True)
    bpy.ops.object.datalayout_transfer(modifier="Weights")
    bpy.ops.object.modifier_apply(modifier="Weights")

parts.append(shirt_collar())
trim_edge = material("garment_trim", clothes.get("trim", clothes.get("tunic", "rough_linen")))
for nm, src, where in (("TunicBinding", parts[0], lambda c: on_arm(c)[0] or c.z > z_neck - 0.2),):   # neckline and cuffs
    edge = bindings(nm, src, trim_edge, 0.0035, where)
    if edge is not None:
        parts.append(edge)

TORSO_BONES = {"Hips", "LowerBack", "Spine", "Spine1", "Neck", "Neck1", "LeftShoulder", "RightShoulder"}
cloak_obj = None
if clothes.get("cloak"):
    neck, pel = J["neck"], J["pelvis"]
    z_sh = (J["l-shoulder"].z + J["r-shoulder"].z) * 0.5
    z_top = z_neck - 0.015
    z_hem = z_ankle + 0.12 if clothes.get("cloak_len") == "ankle" else z_knee - 0.1
    N_A, N_R = 64, 20
    rings, prev = [], None
    for i in range(N_R):
        t = i / (N_R - 1)
        z = z_top - (z_top - z_hem) * (t ** 1.15)
        k = max(0.0, min(1.0, (z_top - z) / max(0.01, z_top - z_hem)))
        cx = neck.x
        cy = neck.y + (pel.y - neck.y) * smooth01((z_top - z) / max(0.01, z_top - z_pelvis))
        open_ = 0.28 + 0.32 * smooth01(k * 1.6)
        angs = [-math.pi + open_ + (2 * math.pi - 2 * open_) * j / (N_A - 1) for j in range(N_A)]
        ring = []
        for j, a in enumerate(angs):
            r = body_reach(z, a, cx, cy)
            if prev is not None:
                r = max(r, prev[j] - 0.003)          # below the shoulders it hangs, it does not hug
            side = abs(math.sin(a))
            r_out = r + 0.038 + 0.008 * k + 0.035 * side * smooth01((z_sh - z) / 0.12) + (0.13 if hem == "ankle" else 0.06) * k ** 1.5
            # Upright folds, uneven, deepening toward the hem, and small ones gathered at the neck.
            q = Vector((math.sin(a) * 2.2, math.cos(a) * 2.2, z * 1.1))
            r_out += (0.005 + 0.024 * k) * (0.75 + math.sin(a * 9.0 + 2.2 * noise.noise(q))) * (0.8 + 0.6 * noise.noise(q * 1.7))   # outward only, so the belt never shows through
            r_out += 0.004 * (1.0 - smooth01(k * 3.0)) * math.sin(a * 23.0 + 2.0 * noise.noise(q * 2.0))
            ring.append((r, r_out, a, cx, cy))
        prev = [q[0] for q in ring]
        rings.append([Vector((q[3] + math.sin(q[2]) * q[1], q[4] + math.cos(q[2]) * q[1], z)) for q in ring])
    hood = clothes.get("hood", "down")
    if hood == "down":   # the hood lies folded on the shoulders, behind the neck
        # It rises a little off the neck, rolls over and falls back on the shoulders in soft folds,
        # full behind the neck and running out to nothing at the throat.
        top = rings[0]
        roll = []
        for i in range(9):
            u = i / 8.0
            th = math.pi * 1.2 * u                       # round the roll, from its outer lower edge
            row = []
            for j, p in enumerate(top):
                a = -math.pi + 0.28 + (2 * math.pi - 0.56) * j / (N_A - 1)
                w = smooth01((2.75 - abs(a)) / 1.7)
                fold = 1.0 + 0.22 * noise.noise(Vector((a * 2.6, u * 1.6, 3.0))) + 0.08 * math.sin(a * 14.0 + 4.0 * u)
                out = (0.034 + 0.036 * math.cos(th * 0.9)) * w * fold
                lift = (-0.022 + 0.052 * math.sin(th * 0.83 + 0.1)) * w * fold
                q = p + Vector((math.sin(a), math.cos(a), 0.0)) * out
                q.z += lift
                row.append(q)
            roll.append(row)
        rings = roll + rings
    cloak_mat = material("garment_cloak", clothes["cloak"], plain=True)   # plain wool: the weave, in its own dye
    cloak_obj = accessory("Cloak", rings, cloak_mat, closed=False, bone="Spine1", uv=0.35)
    s_ = cloak_obj.modifiers.new("Solidify", "SOLIDIFY")
    s_.thickness = 0.005
    s_.offset = -1.0
    cloak_obj.modifiers.move(len(cloak_obj.modifiers) - 1, 0)
    cloak_obj.vertex_groups.clear()
    weights_from_body(cloak_obj)
    keep_groups(cloak_obj, TORSO_BONES, "Spine1")
    parts.append(cloak_obj)
    # A clasp holds it at the throat.
    front = rings[len(rings) - N_R][0]
    parts.append(box("Clasp", Vector((neck.x, (front.y + rings[len(rings) - N_R][-1].y) * 0.5 - 0.004, z_top - 0.025)), (0.032, 0.01, 0.032), metal("clasp"), "Spine1", 0.008))
    if hood == "up":   # the hood drawn over the head, open in front of the face
        hc = J["head"]
        hvs = [v for v in all_body if v.z > z_neck + 0.02 and abs(v.x - hc.x) < 0.12]
        h_top = max(v.z for v in hvs)
        h_cy = sum(v.y for v in hvs) / len(hvs)
        hrings = []
        for i in range(12):
            u = i / 11
            z = z_neck - 0.04 + (h_top + 0.035 - (z_neck - 0.04)) * u
            r = 0.155 - 0.03 * smooth01(u / 0.35)
            if u > 0.72:
                r *= math.sqrt(max(0.0, 1.0 - ((u - 0.72) / 0.28) ** 2)) * 0.85 + 0.15
            open_ = 0.55 + 0.45 * smooth01((u - 0.12) / 0.2) - 0.97 * smooth01((u - 0.8) / 0.18)
            open_ = max(0.02, open_)
            back = 0.025 * smooth01((u - 0.6) / 0.4)
            ring = []
            for j in range(N_A):
                a = -math.pi + open_ + (2 * math.pi - 2 * open_) * j / (N_A - 1)
                ring.append(Vector((hc.x + math.sin(a) * r, h_cy + back + 0.012 + math.cos(a) * r * (1.12 + 0.1 * max(0.0, math.cos(a))), z)))
            hrings.append(ring)
        hood_obj = accessory("Hood", hrings, cloak_mat, closed=False, uv=0.3)
        hs = hood_obj.modifiers.new("Solidify", "SOLIDIFY")
        hs.thickness = 0.005
        hs.offset = 1.0
        hood_obj.modifiers.move(len(hood_obj.modifiers) - 1, 0)
        # The lower edge lies on the shoulders and moves with the neck; the rest with the head.
        hood_obj.vertex_groups.clear()
        gh, gn = hood_obj.vertex_groups.new(name=head_bone()), hood_obj.vertex_groups.new(name="Neck")
        for v in hood_obj.data.vertices:
            w = smooth01((v.co.z - (z_neck - 0.04)) / 0.1)
            gh.add([v.index], w, "REPLACE")
            gn.add([v.index], 1.0 - w, "REPLACE")
        parts.append(hood_obj)

# The belt's fittings: a buckle in front; a pouch at the hip; a knife in its sheath.
waist = [v for v in all_body if abs(v.z - z_waist) < 0.015]
if waist:
    w_front = min(v.y for v in waist if abs(v.x) < 0.04) - belt_out - 0.008
    w_side = max(abs(v.x) for v in waist) + belt_out + 0.008
    pel = J["pelvis"]
    parts.append(box("Buckle", Vector((pel.x, w_front - 0.004, z_waist)), (0.05, 0.012, 0.042), metal("buckle"), "Hips", 0.006))
    gear_leather = material("garment_pouch", clothes.get("pouch_leather", "brown_leather"))
    if clothes.get("pouch"):
        parts.append(box("Pouch", Vector((pel.x - w_side - 0.01, pel.y - 0.03, z_waist - 0.085)), (0.045, 0.11, 0.12), gear_leather, "Hips", 0.018))
    if clothes.get("knife"):
        parts.append(box("Sheath", Vector((pel.x + w_side + 0.005, pel.y - 0.02, z_waist - 0.12)), (0.022, 0.045, 0.2), gear_leather, "Hips", 0.008))
        parts.append(box("KnifeHilt", Vector((pel.x + w_side + 0.005, pel.y - 0.02, z_waist + 0.01)), (0.02, 0.028, 0.07), metal("hilt"), "Hips", 0.006))

# ---------------------------------------------------------------- the body: helpers out, and the parts under the clothes
for m in list(export_body.modifiers):
    if m.type == "MASK":
        export_body.modifiers.remove(m)
bpy.ops.object.select_all(action="DESELECT")
bpy.context.view_layer.objects.active = export_body
export_body.select_set(True)
if export_body.data.shape_keys:
    bpy.ops.object.shape_key_remove(all=True, apply_mix=True)
body_ids = verts_in(export_body, "body")
bm = bmesh.new()
bm.from_mesh(export_body.data)
def covered(c):
    # Hands and fingers always show (the fingers reach past the arm line, so test them first).
    side = "l" if c.x > 0 else "r"
    if arm_t(c, side) > 0.9 and (c - J[side + "-hand"]).length < 0.25:
        return False
    arm, t = on_arm(c)
    if arm:
        return t < 0.88
    if barefoot and c.z < z_breech_end + 0.02:
        return False
    return c.z < z_neck - 0.07
dead = [f for f in bm.faces if not all(v.index in body_ids for v in f.verts) or covered(sum((v.co for v in f.verts), Vector()) / len(f.verts))]
bmesh.ops.delete(bm, geom=dead, context="FACES")
bmesh.ops.delete(bm, geom=[v for v in bm.verts if not v.link_faces], context="VERTS")
bm.to_mesh(export_body.data)
bm.free()

# ---------------------------------------------------------------- bones for hair and skirts to swing
# Long hair and skirts get chains of extra bones; the game hangs them on springs (they bounce,
# sway and trail behind when running). Vertices blend from their own bones onto the chains,
# more so the further down they hang.
def add_chains(prefix, parent, chains):
    """chains: list of point lists (world). Makes bones <prefix><letter><n>. Returns bone names per chain."""
    inv = export_root.matrix_world.inverted()
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = export_root
    export_root.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    eb = export_root.data.edit_bones
    names = []
    for ci, pts in enumerate(chains):
        prev = eb[parent]
        row = []
        for k in range(len(pts) - 1):
            b = eb.new("%s%s%d" % (prefix, "ABCDEFGHIJ"[ci], k + 1))
            b.head = inv @ pts[k]
            b.tail = inv @ pts[k + 1]
            b.parent = prev
            b.use_connect = k > 0
            b.use_deform = True
            prev = b
            row.append(b.name)
        names.append(row)
    bpy.ops.object.mode_set(mode="OBJECT")
    return names

def weight_to_chains(obj, chains, names, z_top, z_bottom, centre_xy, start=0.0, full=0.35, most=1.0):
    """Blend each vertex below z_top onto the chain(s) nearest round the centre, by height."""
    groups = {n: (obj.vertex_groups.get(n) or obj.vertex_groups.new(name=n)) for row in names for n in row}
    angles = [math.atan2(c[-1].y - centre_xy.y, c[-1].x - centre_xy.x) for c in chains]
    mw = obj.matrix_world
    for v in obj.data.vertices:
        w = mw @ v.co
        s = (z_top - w.z) / max(0.01, z_top - z_bottom)
        amount = smooth01((s - start) / max(0.01, full - start)) * most
        if amount <= 0.0:
            continue
        a = math.atan2(w.y - centre_xy.y, w.x - centre_xy.x)
        near = []
        for ci, ca in enumerate(angles):
            d = abs((a - ca + math.pi) % (2 * math.pi) - math.pi)
            near.append((d, ci))
        near.sort()
        if len(near) > 1:
            d0, c0 = near[0]
            d1, c1 = near[1]
            f = d0 / max(1e-4, d0 + d1)
            picks = [(c0, 1.0 - f), (c1, f)]
        else:
            picks = [(near[0][1], 1.0)]
        # Scale the vertex's own weights down, then add the chain weights.
        for g in v.groups:
            g.weight *= (1.0 - amount)
        n = len(names[0])
        pos = max(0.0, min(n - 1e-3, s * n))
        k = int(pos)
        frac = pos - k
        for ci, cw in picks:
            row = names[ci]
            groups[row[k]].add([v.index], amount * cw * (1.0 - frac), "ADD")
            if k + 1 < n:
                groups[row[k + 1]].add([v.index], amount * cw * frac, "ADD")

swing = {"hair": 0, "skirt": 0}
head_c = J["head"]
hair_objs = [o for o in ObjectService.get_list_of_children(export_root) if o.type == "MESH" and spec.get("hair", "short02") in o.name]
for hair in hair_objs:
    zs = [(hair.matrix_world @ v.co).z for v in hair.data.vertices]
    z_low = min(zs)
    if z_low > head_c.z - 0.06:
        continue   # short hair: it moves with the head
    z_top = head_c.z + 0.02
    dirs = [Vector((0, 1, 0))] if spec.get("hair") in ("ponytail01", "braid01") else [Vector((0.8, 0.6, 0)).normalized(), Vector((0, 1, 0)), Vector((-0.8, 0.6, 0)).normalized()]
    chains = []
    for d in dirs:
        top = head_c + d * 0.07 + Vector((0, 0, 0.02))
        bottom = Vector((head_c.x + d.x * 0.09, head_c.y + d.y * 0.11, z_low))
        chains.append([top.lerp(bottom, k / 3) for k in range(4)])
    names = add_chains("Hair", "Head", chains)
    weight_to_chains(hair, chains, names, z_top, z_low, head_c.xy, start=0.15, full=0.5)
    swing["hair"] = len(chains)

skirts = [p for p in parts if p.name == "TunicSkirt"]
if skirts:
    sk = skirts[0]
    zs = [(sk.matrix_world @ v.co).z for v in sk.data.vertices]
    z_top, z_low = max(zs), min(zs)
    pel = J["pelvis"]
    chains = []
    for i in range(8):
        a = i * math.tau / 8
        d = Vector((math.cos(a), math.sin(a), 0))
        top = Vector((pel.x, pel.y, z_top)) + d * 0.16
        bottom = Vector((pel.x, pel.y, z_low)) + d * (0.2 + 0.1 * (z_top - z_low))
        chains.append([top.lerp(bottom, k / 3) for k in range(4)])
    names = add_chains("Skirt", "Hips", chains)
    # Below the hips the chains carry it wholly: the game lifts them over the legs (world/skirt_room.gd).
    # The hem band and an apron swing with the skirt.
    for o in [p for p in parts if p.name in ("TunicSkirt", "TunicSkirtTrim", "Apron")]:
        weight_to_chains(o, chains, names, z_top, z_low, pel.xy, start=0.1, full=0.7)
    swing["skirt"] = len(chains)
# ---------------------------------------------------------------- hair and beards of strands (hair cards)
# Over MakeHuman's solid hair shell (kept beneath as the darker under-layer) lie hundreds of thin
# cards, each a lock of fine strands (assets/people/shared/strands.png, make_strands.py). Each card
# starts at a random point on the shell and is traced over its surface, away from the crown and
# down with gravity, until the shell ends; it lies a little above the surface, in three layers,
# and narrows toward its tip. Curly hair gets short cards that turn as they go. The cards take
# their weights from the shell, so they move with the head and swing on the same springs.
from mathutils.bvhtree import BVHTree
import random as _random

_hv = [v for v in all_body if v.z > z_neck + 0.02]
_h_top = max(v.z for v in _hv)
_h_front = min(v.y for v in _hv if abs(v.x - J["head"].x) < 0.02)

def in_face(q):
    return (_h_top - 0.265 < q.z < _h_top - 0.095 and abs(q.x - J["head"].x) < 0.07 and q.y < _h_front + 0.09)

def hair_cards(name, shell, mat, count, max_len, width, curly=False, crown=None, seed=1, face_ok=False, brow=False):
    rnd = _random.Random(seed)
    mw = shell.matrix_world
    bm = bmesh.new()
    bm.from_mesh(shell.data)
    bm.transform(mw)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    bm.faces.ensure_lookup_table()
    bvh = BVHTree.FromBMesh(bm)
    faces = list(bm.faces)
    areas = [f.calc_area() for f in faces]
    total = sum(areas)
    acc, run = [], 0.0
    for a in areas:
        run += a
        acc.append(run)
    hc = J["head"]
    crown = crown or Vector((hc.x, hc.y + 0.02, hc.z + 0.12))
    out = bmesh.new()
    uv_layer = out.loops.layers.uv.new()
    import bisect
    made = 0
    card_nrs = []
    def lock(pts, nrs, wide, v0=0.0):
        """One card along the points; `v0` starts it part way down the strands' picture (thin tips)."""
        nonlocal made, card_nrs
        col = rnd.randrange(4)
        n = len(pts)
        row = []
        for k in range(n):
            t = k / (n - 1)
            along = (pts[min(n - 1, k + 1)] - pts[max(0, k - 1)]).normalized()
            side = nrs[k].cross(along).normalized() * wide * 0.5 * (1.0 - 0.7 * t * t)
            # The lock is slightly round: its two edges sink toward the head and look a little aside.
            sink = nrs[k] * wide * 0.12
            row.append((out.verts.new(pts[k] - side - sink), out.verts.new(pts[k] + side - sink), t))
            lean_ = side.normalized() * 0.45 if side.length > 1e-6 else Vector()
            card_nrs += [(nrs[k] - lean_).normalized(), (nrs[k] + lean_).normalized()]
        for k in range(n - 1):
            a0, a1, ta = row[k]
            b0, b1, tb = row[k + 1]
            face = out.faces.new((a0, b0, b1, a1))   # facing out from the head
            for loop, (u, v) in zip(face.loops, ((0, ta), (0, tb), (1, tb), (1, ta))):
                loop[uv_layer].uv = ((col + 0.06 + 0.88 * u) / 4.0, v0 + (1.0 - v0) * v)
        made += 1

    for i in range(count):
        f = faces[min(len(faces) - 1, bisect.bisect_left(acc, rnd.random() * total))]
        a, b = rnd.random(), rnd.random()
        if a + b > 1:
            a, b = 1 - a, 1 - b
        vs = [v.co for v in f.verts]
        p = vs[0] + (vs[1] - vs[0]) * a + (vs[2] - vs[0]) * b
        layer = rnd.choice((0.002, 0.005, 0.008, 0.011))
        wide = width * rnd.uniform(0.6, 1.25)
        length = max_len * rnd.uniform(0.45, 1.0)
        steps = 6 if curly else 8
        step = length / steps
        pts, nrs, prev_d = [], [], None
        turn = rnd.uniform(-1, 1)
        for k in range(steps + 1):
            loc, nrm, _, _ = bvh.find_nearest(p)
            if loc is None:
                break
            axis = Vector((hc.x, hc.y, min(loc.z, hc.z + 0.05)))
            if nrm.dot(loc - axis) < 0:
                nrm = -nrm
            pts.append(loc + nrm * (layer + 0.002 * k / steps))
            nrs.append(nrm)
            g = (loc - crown).normalized() * 0.6 + Vector((0, 0, -1.0))
            if curly:
                g = g.normalized() + nrm.cross(g.normalized()) * (1.4 * turn + 0.8 * math.sin(k * 1.7))
            d = g - nrm * g.dot(nrm)
            if d.length < 1e-4:
                break
            d.normalize()
            if prev_d is not None:
                d = (d + prev_d * 1.2).normalized()
            prev_d = d
            nxt, _, _, off_ = bvh.find_nearest(loc + d * step)
            if nxt is None or off_ > 0.012 or (nxt - loc).length < step * 0.35:   # the shell ends here
                break
            p = nxt
        if len(pts) < 3 or (not face_ok and any(in_face(q) for q in pts)):   # never across the face
            continue
        lock(pts, nrs, wide)
    # The hair shell ends over the brow in one clean cut, like a cap. Thin locks of uneven length
    # start in the hair and run a little past that edge, close to the skin.
    if brow:
        skin = BVHTree.FromPolygons([ref.matrix_world @ v.co for v in ref.data.vertices], [p.vertices[:] for p in ref.data.polygons])
        before, low, high = made, _h_top - 0.09, _h_top + 0.01
        for i in range(420):
            turn = rnd.uniform(-1.15, 1.15)
            away = Vector((math.sin(turn), -math.cos(turn), 0.0))
            def out_at(z, tree):
                return tree.ray_cast(Vector((hc.x, hc.y, z)) + away * 0.25, -away, 0.25)
            edge, z = None, high
            under = False
            while z > low:
                hit = out_at(z, bvh)[0] is not None
                if under and not hit:
                    edge = z
                    break
                under = under or hit
                z -= 0.002
            if edge is None:      # the hair hangs down past the brow here (the sides of long hair)
                continue
            start, end = edge + rnd.uniform(0.012, 0.03), edge - rnd.uniform(0.0, 0.019) * rnd.uniform(0.3, 1.0)
            drift = rnd.uniform(-0.12, 0.12)
            pts, nrs = [], []
            for k in range(5):
                z = start + (end - start) * k / 4
                away = Vector((math.sin(turn + drift * k / 4), -math.cos(turn + drift * k / 4), 0.0))
                loc, nrm = out_at(z, bvh)[:2]
                if loc is None:
                    loc, nrm = out_at(z, skin)[:2]
                if loc is None:
                    break
                if nrm.dot(away) < 0:
                    nrm = -nrm
                pts.append(loc + nrm * 0.003)
                nrs.append(nrm)
            if len(pts) == 5 and all((pts[k + 1] - pts[k]).length < 0.02 for k in range(4)):
                lock(pts, nrs, rnd.uniform(0.004, 0.008), 0.35)
        print("BROW", made - before, "locks past the edge")
    # A curly shell is folded over itself above the brow, and locks laid on its inner folds do not
    # show: there more are laid on what is seen from in front.
    if curly:
        before = made
        for i in range(700):
            turn, z = rnd.uniform(-1.0, 1.0), rnd.uniform(_h_top - 0.1, _h_top + 0.05)
            bend, lift = rnd.uniform(-1.0, 1.0), rnd.choice((0.002, 0.004, 0.007))
            pts, nrs = [], []
            for k in range(6):
                away = Vector((math.sin(turn), -math.cos(turn), 0.0))
                loc, nrm = bvh.ray_cast(Vector((hc.x, hc.y, z)) + away * 0.25, -away, 0.25)[:2]
                if loc is None:
                    break
                nrm = (away * 0.7 + (nrm if nrm.dot(away) > 0 else -nrm) * 0.3).normalized()
                pts.append(loc + nrm * lift)
                nrs.append(nrm)
                turn += (0.5 * bend + 0.35 * math.sin(k * 1.7)) * 0.07
                z -= rnd.uniform(0.003, 0.006)
            if len(pts) >= 4 and all((pts[k + 1] - pts[k]).length < 0.015 for k in range(len(pts) - 1)):
                lock(pts, nrs, width * rnd.uniform(0.6, 1.25))
        print("CURLS", made - before, "locks over the brow")
    bm.free()
    print("CARDS", name, made)
    o = finish(name, out, mat, head_bone(), None, card_nrs)   # keeps the cards' own UVs
    o.vertex_groups.clear()
    dt = o.modifiers.new("Weights", "DATA_TRANSFER")
    dt.object = shell
    dt.use_vert_data = True
    dt.data_types_verts = {"VGROUP_WEIGHTS"}
    dt.vert_mapping = "POLYINTERP_NEAREST"
    dt.layers_vgroup_select_src = "ALL"
    dt.layers_vgroup_select_dst = "NAME"
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.datalayout_transfer(modifier="Weights")
    bpy.ops.object.modifier_apply(modifier="Weights")
    if not o.vertex_groups:
        o.vertex_groups.new(name=head_bone()).add(list(range(len(o.data.vertices))), 1.0, "REPLACE")
    parts.append(o)
    return o

# Baldness (spec "bald"): "crown" leaves the ring of hair round the back and sides below the
# crown; "receding" takes the hair back from the brow and thins the top. Faces of the shell go,
# so the strands, grown over what is left, go with them.
# Hair never hangs over the eyes (a fringe fitted to MakeHuman's average face can, on a face of
# its own): shell points in front of the face below the brows are drawn up toward the brows and
# back into the forehead, by a weight that fades out smoothly to the sides and toward the back,
# so the shell bends in one piece (no folds, tears or holes) and the fringe ends above the eyes.
if hair_objs and head_vs:
    _top = max(v.z for v in head_vs)
    _cy = sum(v.y for v in head_vs) / len(head_vs)
    _prof = [v for v in head_vs if abs(v.x) < 0.006 and _top - 0.2 < v.z < _top - 0.11]
    if _prof:
        _nose = min(_prof, key=lambda v: v.y)
        _eye_z = _nose.z + 0.045   # the eyes sit about this far above the nose tip
        _brow = _eye_z + 0.035
        def _smooth(a, b, x):
            t = min(1.0, max(0.0, (x - a) / (b - a)))
            return t * t * (3.0 - 2.0 * t)
        import bmesh
        for shell in hair_objs:
            mw = shell.matrix_world
            inv = mw.inverted()
            # Long faces of the shell can cross the eyes with no point near them: cut the edges in
            # front of the face finer first, so there are points there to move.
            bm = bmesh.new()
            bm.from_mesh(shell.data)
            for _ in range(3):
                near = [e for e in bm.edges if e.calc_length() > 0.012 and any(
                    abs((mw @ v.co).x) < 0.13 and (mw @ v.co).y < _nose.y + 0.08 and _brow - 0.16 < (mw @ v.co).z < _brow + 0.06 for v in e.verts)]
                if not near:
                    break
                bmesh.ops.subdivide_edges(bm, edges=near, cuts=1, use_grid_fill=True)
            bm.to_mesh(shell.data)
            bm.free()
            moved = 0
            for v in shell.data.vertices:
                w = mw @ v.co
                if w.z >= _brow:
                    continue
                k = (1.0 - _smooth(0.07, 0.11, abs(w.x))) * _smooth(_nose.y + 0.075, _nose.y + 0.04, w.y)   # in front of the face
                if k <= 0.0:
                    continue
                below = _brow - w.z
                # dz'/dz = 1 - 0.85k > 0: points keep their order, so the shell never folds.
                w = Vector((w.x, w.y + k * min(below, 0.1) * 0.5, w.z + k * 0.85 * below))
                v.co = inv @ w
                moved += 1
            if moved:
                print("FRINGE", moved, "points lifted off the eyes")

bald = spec.get("bald")
if bald and hair_objs and head_vs:
    top_z = max(v.z for v in head_vs)
    cy = sum(v.y for v in head_vs) / len(head_vs)
    for shell in hair_objs:
        bm = bmesh.new()
        bm.from_mesh(shell.data)
        mw = shell.matrix_world
        gone = []
        for f in bm.faces:
            c = mw @ f.calc_center_median()
            fore = min((mw @ v.co).y for v in f.verts) - cy
            if bald == "crown" and (c.z > top_z - 0.075 or fore < (-0.01 if c.z > top_z - 0.105 else -0.045)):   # bare brow and temples
                gone.append(f)
            elif bald == "receding" and c.z > top_z - 0.05 and c.y < cy - 0.03:
                gone.append(f)
        bmesh.ops.delete(bm, geom=gone, context="FACES")
        bm.to_mesh(shell.data)
        bm.free()
        print("BALD", bald, len(gone), "faces off", shell.name)

# Under a raised hood only the hair round the face shows: what lies behind goes, or it would come
# out through the hood and the cloak as the head turns.
if clothes.get("cloak") and clothes.get("hood") == "up":
    for shell in hair_objs:
        bm = bmesh.new()
        bm.from_mesh(shell.data)
        mw = shell.matrix_world
        behind = [f for f in bm.faces if (mw @ f.calc_center_median()).y > J["head"].y + 0.025]
        if len(behind) < len(bm.faces):
            bmesh.ops.delete(bm, geom=behind, context="FACES")
        bm.to_mesh(shell.data)
        bm.free()

card_mat = bpy.data.materials.new("hair_cards~strands")
card_mat.use_nodes = True
style = spec.get("hair", "short02")
for shell in hair_objs:
    long_ = style in ("long01", "ponytail01", "braid01", "bob01", "bob02")
    curly = style == "afro01"
    curly = spec.get("hair_curl", curly)
    k_len = float(spec.get("hair_len", 1.0))   # longer or shorter locks than the style's own
    hair_cards("HairCards", shell, card_mat, int((2400 if long_ else 2000) * float(spec.get("hair_density", 1.0))),
               (0.3 if long_ else (0.035 if curly else 0.08)) * k_len,
               0.012 if long_ else (0.008 if curly else 0.009), curly=curly, seed=int(spec.get("seed", 7)), brow=not curly and bald != "crown")
for o in [p for p in parts if p.name in ("Beard", "Moustache")]:
    short_beard = float(spec.get("beard", 0.0)) < 0.05
    hair_cards(o.name + "Cards", o, card_mat, (1500 if short_beard else 1500) if o.name == "Beard" else 260,
               ((0.022 + float(spec.get("beard", 0.0)) * 0.5) if short_beard else min(0.14, 0.05 + float(spec.get("beard", 0.0)))) if o.name == "Beard" else 0.03,
               0.006 if (short_beard or o.name != "Beard") else 0.009,
               crown=Vector((J["head"].x, J["head"].y - 0.05, J["head"].z + 0.02)), seed=11, face_ok=True)

if cloak_obj is not None:   # a cloak hangs from the shoulders on its own springs, round the back and sides
    mw = cloak_obj.matrix_world
    cv = [mw @ v.co for v in cloak_obj.data.vertices]
    z_top_c, z_low_c = J["l-shoulder"].z - 0.04, min(v.z for v in cv)
    cxy = J["pelvis"].xy
    chains = []
    for a in (-2.2, -1.3, -0.45, 0.45, 1.3, 2.2):
        d = Vector((math.sin(a), math.cos(a), 0.0))
        def reach(z):
            near = [v for v in cv if abs(v.z - z) < 0.04 and Vector((v.x - cxy.x, v.y - cxy.y)).normalized().dot(d.xy) > 0.95]
            return max((Vector((v.x - cxy.x, v.y - cxy.y)).length for v in near), default=0.2) - 0.01
        top = Vector((cxy.x, cxy.y, z_top_c)) + d * reach(z_top_c)
        bottom = Vector((cxy.x, cxy.y, z_low_c + 0.02)) + d * reach(z_low_c + 0.03)
        chains.append([top.lerp(bottom, k / 3) for k in range(4)])
    names = add_chains("Cloak", "Spine1", chains)
    weight_to_chains(cloak_obj, chains, names, z_top_c, z_low_c, cxy, start=0.05, full=0.5, most=0.9)
    swing["cloak"] = len(chains)
print("SWING", swing)

# ---------------------------------------------------------------- animations (CMU motion capture)
# ---------------------------------------------------------------- smoother skin, pores and lines
# One level of subdivision on the body (rounder face, hands and fingers; Godot makes lighter
# versions for distance), then the skin maps (tools/people/skin_detail.py).
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
import skin_detail
if spec.get("smooth", True):
    sub = export_body.modifiers.new("Smooth", "SUBSURF")
    sub.levels = 1
    sub.render_levels = 1
    sub.boundary_smooth = "PRESERVE_CORNERS"
    bpy.context.view_layer.objects.active = export_body
    bpy.ops.object.modifier_move_to_index(modifier="Smooth", index=0)
if spec.get("skin_detail", True):
    kids = ObjectService.get_list_of_children(export_root)
    eyes_o = next(o for o in kids if o.type == "MESH" and "high-poly" in o.name)
    teeth_o = next(o for o in kids if o.type == "MESH" and "teeth" in o.name)
    skin_detail.add(export_body, eyes_o, teeth_o, z_neck, float(spec.get("age", 0.5)), int(spec.get("skin_size", 2048)),
                    spec.get("complexion", {}))

speeds = {}
if spec.get("animations", True):
    sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
    import retarget
    speeds = retarget.add_all(export_root, os.path.join(ROOT, "assets", "mocap"))
    json.dump(speeds, open(os.path.splitext(out_path)[0] + ".anim.json", "w"), indent=1)

# ---------------------------------------------------------------- optional check render (DEBUG_RENDER=action:key)
if os.environ.get("DEBUG_RENDER"):
    act, k = os.environ["DEBUG_RENDER"].split(":")
    for tr in export_root.animation_data.nla_tracks:
        tr.mute = True
    export_root.animation_data.action = bpy.data.actions[act] if act != "rest" else None
    bpy.context.scene.frame_set(int(k))
    import json as _j
    _j.dump({k: [[list(export_root.matrix_world @ pb.head), list(export_root.matrix_world @ pb.tail), pb.name] for pb in export_root.pose.bones]}, open("/tmp/dbg/stick.json", "w"))
    _bn = set(b.name for b in export_root.data.bones)
    for o in {*ObjectService.get_list_of_children(export_root), *parts}:
        if o.type == "MESH":
            vg = [g.name for g in o.vertex_groups]
            print("MESHDBG", o.name, "parent", o.parent and o.parent.name, [(m.type, getattr(m, "object", None) and m.object.name) for m in o.modifiers], "groups", len(vg), "in-rig", sum(1 for g in vg if g in _bn), "nverts", len(o.data.vertices), "shapekeys", bool(o.data.shape_keys))
    keep = {export_root, *ObjectService.get_list_of_children(export_root), *parts}
    for o in bpy.data.objects:
        if o not in keep or o.name.startswith("Reference"):
            o.hide_render = True
    cam = bpy.data.objects.new("Cam", bpy.data.cameras.new("Cam"))
    bpy.context.collection.objects.link(cam)
    cy = math.radians(float(os.environ.get("DEBUG_YAW", "45")))
    cam.location = (4.0 * math.sin(cy), -4.0 * math.cos(cy), 0.95)
    cam.rotation_euler = (math.radians(90), 0, cy)
    cam.data.lens = 70
    bpy.context.scene.camera = cam
    sun = bpy.data.objects.new("Sun", bpy.data.lights.new("Sun", "SUN"))
    bpy.context.collection.objects.link(sun)
    sc = bpy.context.scene
    sc.render.engine = "CYCLES"
    sc.cycles.device = "CPU"
    sc.cycles.samples = 8
    sc.render.resolution_x = 500
    sc.render.resolution_y = 500
    sc.render.filepath = "/tmp/blender_check.png"
    bpy.ops.render.render(write_still=True)
    export_root.animation_data.action = None
    for tr in export_root.animation_data.nla_tracks:
        tr.mute = False

# ---------------------------------------------------------------- texture size (crowds use smaller pictures)
tex_max = int(spec.get("texture_size", 0))
if tex_max:
    for im in bpy.data.images:
        w, h = im.size[:]
        n = im.name.lower()
        small = 512 if n.startswith("skin_rough") else 1024 if n.startswith("skin_") else tex_max * 2 if spec.get("hair", "short02") in n else tex_max // 4 if ("teeth" in n or "eye" in n) else tex_max // 2 if any(k in n for k in ("_diff", "_nor", "_rough")) else tex_max
        if w > 0 and max(w, h) > small:
            k = small / max(w, h)
            im.scale(max(1, int(w * k)), max(1, int(h * k)))

# ---------------------------------------------------------------- shared pictures
# MakeHuman's hair, brows, lashes, teeth and eye pictures are the same for many people: the game
# loads one copy from assets/people/shared (world/person_look.gd) by the name after "~", so no
# model carries its own. Only the skin, made for each body, stays inside the model.
import shutil
SHARED = os.path.join(ROOT, "assets", "people", "shared")
os.makedirs(SHARED, exist_ok=True)
for m in list(bpy.data.materials):
    if not m.use_nodes or "~" in m.name or m.name.endswith(".body") or m.name.startswith(("garment_", "metal_")):
        continue
    imgs = [n for n in m.node_tree.nodes if n.type == "TEX_IMAGE" and n.image]
    if not imgs:
        continue
    diff = next((n for n in imgs if "normal" not in n.image.name.lower()), imgs[0])
    src = bpy.path.abspath(diff.image.filepath)
    stem = os.path.splitext(os.path.basename(src))[0]
    dst = os.path.join(SHARED, stem + ".png")
    if not os.path.exists(dst) and os.path.exists(src):
        shutil.copy(src, dst)
    for n in imgs:
        m.node_tree.nodes.remove(n)
    m.name = m.name + "~" + stem

# ---------------------------------------------------------------- export
for o in list(bpy.data.objects):
    if o.name.startswith("Reference"):
        bpy.data.objects.remove(o)
bpy.ops.object.select_all(action="DESELECT")
export_root.select_set(True)
for c in ObjectService.get_list_of_children(export_root):
    c.select_set(True)
for p in parts:
    p.select_set(True)
if spec.get("only"):      # a part to put on another body: a head of hair, a beard (tools/people/make_pieces.py)
    for o in [*ObjectService.get_list_of_children(export_root), *parts]:
        o.select_set(o.type != "MESH" or any(o.name.startswith(p) for p in spec["only"]))
bpy.context.view_layer.objects.active = export_root
bpy.ops.export_scene.gltf(filepath=out_path, use_selection=True, export_format="GLB", export_skins=True,
                          export_apply=True, export_animations=bool(speeds), export_animation_mode="NLA_TRACKS", export_tangents=True, export_image_format="JPEG", export_jpeg_quality=85)
print("WROTE", out_path)
