"""Builds one realistic person with MakeHuman (MPFB2, CC0) in Blender and exports a .glb.

Run headless:
  blender -b --factory-startup --python tools/people/make_person.py -- spec.json out.glb

The spec (JSON) sets the body (sex, age, build, height, face), skin, hair and clothes.
Clothes are made from MakeHuman's own helper geometry (the 'tights' and 'skirt' helpers that
follow the body), so they fit every body shape: a tunic with sleeves, breeches, boots and a belt.
Fabric textures are CC0 from Poly Haven; colours are applied in the game per person.
"""
import bpy, bmesh, sys, os, json, importlib, math
from mathutils import Vector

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
eye_png = os.path.join(os.path.dirname(AssetService.find_asset_absolute_path("brown.mhmat", asset_subdir="eyes/materials") or ""),
                       spec.get("eye_color", "brownlight") + "_eye.png")
if os.path.exists(eye_png):
    for o in list(bpy.data.objects):
        if "high-poly" in o.name and o.active_material and o.active_material.node_tree:
            for nd in o.active_material.node_tree.nodes:
                if nd.type == "TEX_IMAGE" and nd.image:
                    nd.image = bpy.data.images.load(eye_png)
else:
    print("missing eye colour", eye_png)

# ---------------------------------------------------------------- helpers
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
    """A fabric. `plain`: no colour picture, only the weave's bumps, so the game's tint is the colour."""
    m = bpy.data.materials.new(name)
    m.use_nodes = True
    nt = m.node_tree
    bsdf = nt.nodes.get("Principled BSDF")
    if plain:
        bsdf.inputs["Base Color"].default_value = (0.9, 0.9, 0.9, 1.0)
    for kind, sock in [("diff", "Base Color"), ("rough", "Roughness"), ("nor", None)]:
        if plain and kind == "diff":
            continue
        path = os.path.join(TEX, tex, f"{tex}_{kind}.jpg")
        if not os.path.exists(path):
            continue
        img = nt.nodes.new("ShaderNodeTexImage")
        img.image = bpy.data.images.load(path)
        if kind != "diff":
            img.image.colorspace_settings.name = "Non-Color"
        if sock:
            nt.links.new(img.outputs["Color"], bsdf.inputs[sock])
        else:
            nm = nt.nodes.new("ShaderNodeNormalMap")
            nt.links.new(img.outputs["Color"], nm.inputs["Color"])
            nt.links.new(nm.outputs["Normal"], bsdf.inputs["Normal"])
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

def garment(name, group, keep, offset, thickness, mat, uv_size=0.35, rim_z=None, flare=0.0):
    """Cut a garment out of a helper group: `keep(co)` decides which faces stay."""
    g = frozen_copy(basemesh, name)
    ids = verts_in(g, group)
    bm = bmesh.new()
    bm.from_mesh(g.data)
    bm.verts.ensure_lookup_table()
    dead = [f for f in bm.faces if not all(v.index in ids for v in f.verts) or not keep(sum((v.co for v in f.verts), Vector()) / len(f.verts))]
    bmesh.ops.delete(bm, geom=dead, context="FACES")
    loose = [v for v in bm.verts if not v.link_faces]
    bmesh.ops.delete(bm, geom=loose, context="VERTS")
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
    bm.normal_update()
    for v in bm.verts:
        v.co += v.normal * offset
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
    return z_pelvis - 0.02 < c.z < z_neck - 0.035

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

parts = [
    garment("Tunic", "helper-tights", tunic_keep, 0.010, 0.004, tunic_mat),
    garment("Breeches", "helper-tights", breeches_keep, 0.006, 0.003, breeches_mat),
    garment("Belt", "helper-tights", belt_keep, 0.034, 0.006, belt_mat, 0.15, (z_waist - 0.024, z_waist + 0.024)),
]
if not barefoot:
    parts.append(garment("Boots", "helper-tights", boots_keep, 0.012, 0.006, boots_mat, 0.2))
hem = clothes.get("hem", "thigh")   # tunic skirt to the thigh or knee, or a dress to the ankle
if hem != "none":
    hem_z = {"thigh": z_knee + 0.16, "knee": z_knee + 0.02, "ankle": z_ankle + 0.06}.get(hem, z_knee + 0.16)
    parts.append(garment("TunicSkirt", "helper-skirt", lambda c: hem_z < c.z < z_waist - 0.012, 0.016, 0.004, tunic_mat, flare=0.45 if hem == "ankle" else 0.2))   # starts under the belt

# ---------------------------------------------------------------- a beard and a tall hat (spec "beard", "hat")
# Built from simple lofts round the head, riding the head bone: MakeHuman ships neither.
def head_bone():
    names = [b.name for b in export_root.data.bones]
    for n in names:
        if n.lower() == "head":
            return n
    return next((n for n in names if "head" in n.lower()), names[0])

def accessory(name, rings, mat, cap_bottom=True):
    """A closed loft through rings of points (each ring a list of Vectors), riding the head."""
    bm = bmesh.new()
    vs = [[bm.verts.new(p) for p in ring] for ring in rings]
    n = len(rings[0])
    for r in range(len(vs) - 1):
        for k in range(n):
            bm.faces.new((vs[r][k], vs[r][(k + 1) % n], vs[r + 1][(k + 1) % n], vs[r + 1][k]))
    bm.faces.new(list(reversed(vs[0])))
    if cap_bottom:
        bm.faces.new(vs[-1])
    bmesh.ops.recalc_face_normals(bm, faces=bm.faces)
    bmesh.ops.triangulate(bm, faces=bm.faces[:])
    me = bpy.data.meshes.new(name)
    bm.to_mesh(me)
    bm.free()
    o = bpy.data.objects.new(name, me)
    bpy.context.collection.objects.link(o)
    me.materials.append(mat)
    vg = o.vertex_groups.new(name=head_bone())
    vg.add(list(range(len(me.vertices))), 1.0, "REPLACE")
    o.parent = export_root
    o.matrix_parent_inverse.identity()
    o.modifiers.new("Armature", "ARMATURE").object = export_root
    bpy.ops.object.select_all(action="DESELECT")
    bpy.context.view_layer.objects.active = o
    o.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.uv.cube_project(cube_size=0.12)
    bpy.ops.object.mode_set(mode="OBJECT")
    bpy.ops.object.shade_smooth()
    return o

def smooth01(x):
    x = max(0.0, min(1.0, x))
    return x * x * (3 - 2 * x)

ref_body = verts_in(ref, "body")
head_vs = [ref.matrix_world @ v.co for v in ref.data.vertices if v.index in ref_body and v.co.z > z_neck + 0.02 and abs(v.co.x) < 0.11 and abs(v.co.y - J["neck"].y) < 0.16]
if head_vs and (spec.get("beard") or spec.get("hat")):
    head_top = max(v.z for v in head_vs)
    head_cy = sum(v.y for v in head_vs) / len(head_vs)
    # Face landmarks below the crown (measured on the base head's centre line): nose tip 0.155,
    # lips 0.195, chin 0.245.
    nose_z = head_top - 0.158
    mouth_z = head_top - 0.195
    chin_z = head_top - 0.245
    lip = [v for v in head_vs if abs(v.z - mouth_z) < 0.006 and abs(v.x) < 0.012]
    front_y = min(v.y for v in lip) if lip else head_cy - 0.1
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
                top = (mouth_z - 0.01) + 0.075 * smooth01((side - 0.35) / 0.9)
                z = top + t * ((chin_z - 0.012) - top)
                fr = face_r(z, ang)
                fr = prev[k] if fr is None else fr
                prev[k] = fr
                cover = smooth01((1.75 - side) / 0.35)          # jaw to the ears; none behind
                th = -0.002 + 0.022 * smooth01(t * 1.6) + 0.006 * smooth01((side - 0.4) / 0.6) * t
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
            rx = 0.075 * body
            depth = 0.055 * (1.0 - t * 0.6)
            back = min(chest_front(z) - 0.008, front_y + 0.07)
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
        beard_mat = material("garment_beard", "wool_boucle", plain=True)
        parts.append(accessory("Beard", rings, beard_mat))
        # The moustache: from under the nose, drooping over the lip corners into the beard.
        mrings = []
        mz = nose_z * 0.4 + mouth_z * 0.6
        for i in range(13):
            u = (i / 12.0) * 2.0 - 1.0
            x = u * 0.05
            z = mz - abs(u) ** 1.5 * 0.045
            fr = face_r(z, math.asin(max(-0.95, min(0.95, x / 0.07)))) or (head_cy - front_y)
            y = head_cy - math.sqrt(max(0.0, fr * fr - x * x)) + 0.002
            r = 0.012 * (1.0 - 0.4 * abs(u)) + 0.003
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
    # Skirts keep part of their own leg weights, so the legs carry them and the springs add sway.
    weight_to_chains(sk, chains, names, z_top, z_low, pel.xy, start=0.1, full=0.7, most=0.6)
    swing["skirt"] = len(chains)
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
    skin_detail.add(export_body, eyes_o, teeth_o, z_neck, float(spec.get("age", 0.5)), int(spec.get("skin_size", 2048)))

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
bpy.context.view_layer.objects.active = export_root
bpy.ops.export_scene.gltf(filepath=out_path, use_selection=True, export_format="GLB", export_skins=True,
                          export_apply=True, export_animations=bool(speeds), export_animation_mode="NLA_TRACKS", export_tangents=True, export_image_format="JPEG", export_jpeg_quality=85)
print("WROTE", out_path)
