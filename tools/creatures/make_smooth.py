"""Builds a light animal from one of Grab3D's still models (CC0, https://grab3d.com/models/animals/)
whose fur or feathers are thousands of loose tufts, which thinning alone tears to shreds. A closed
skin is drawn round the source, thinned, and the source's colours are baked onto it. Its feet stand on
the ground and it faces +Z in the game. The shader (shaders/farm_animal.gdshader) gives it its moves.

Run (bpy 4.5 from pip, see docs/STATUS.md):
  python tools/creatures/make_smooth.py src.glb out.glb triangles height [turn in degrees] [picture size] [fineness]
"""
import bpy, math, os, sys
from mathutils import Matrix, Vector

SRC, OUT, TRIANGLES, HEIGHT = sys.argv[1], sys.argv[2], int(sys.argv[3]), float(sys.argv[4])
TURN = float(sys.argv[5]) if len(sys.argv) > 5 else 0.0      # (some stand askew in their file)
PIC = int(sys.argv[6]) if len(sys.argv) > 6 else 512
FINE = float(sys.argv[7]) if len(sys.argv) > 7 else 200.0    # voxels along the longest side
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
src = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.polygons))
world = src.matrix_world.copy()
src.parent = None
src.matrix_world = Matrix()
src.data.transform(world)
for o in list(bpy.data.objects):
    if o != src:
        bpy.data.objects.remove(o)
src.data.transform(Matrix.Rotation(math.radians(TURN), 4, "Z"))
co = [v.co for v in src.data.vertices]
lo = Vector([min(c[i] for c in co) for i in range(3)])
hi = Vector([max(c[i] for c in co) for i in range(3)])
k = HEIGHT / (hi.z - lo.z)
src.data.transform(Matrix.Scale(k, 4) @ Matrix.Translation(-Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))))
size = (hi - lo) * k

skin = src.copy()
skin.data = src.data.copy()
bpy.context.collection.objects.link(skin)
skin.data.materials.clear()
bpy.ops.object.select_all(action="DESELECT")
bpy.context.view_layer.objects.active = skin
skin.select_set(True)
skin.data.remesh_voxel_size = max(size) / FINE
skin.data.remesh_voxel_adaptivity = 0.0
bpy.ops.object.voxel_remesh()
# Loose crumbs go; the body stays.
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.separate(type="LOOSE")
bpy.ops.object.mode_set(mode="OBJECT")
parts = sorted((o for o in bpy.context.selected_objects if o != src), key=lambda o: -len(o.data.polygons))
most = len(parts[0].data.polygons)
skin = parts[0]
for o in parts[1:]:
    if len(o.data.polygons) < most * 0.01:
        bpy.data.objects.remove(o)
bpy.ops.object.select_all(action="DESELECT")
for o in bpy.data.objects:
    if o != src:
        o.select_set(True)
bpy.context.view_layer.objects.active = skin
if len(bpy.context.selected_objects) > 1:
    bpy.ops.object.join()

def use(name, kind, **settings):
    m = skin.modifiers.new(name, kind)
    for key, v in settings.items():
        setattr(m, key, v)
    bpy.ops.object.modifier_apply(modifier=name)

use("smooth", "SMOOTH", factor=0.5, iterations=2)
use("thin", "DECIMATE", ratio=min(1.0, TRIANGLES / sum(len(p.vertices) - 2 for p in skin.data.polygons)))
bpy.ops.object.shade_smooth()
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.uv.smart_project(angle_limit=math.radians(66), island_margin=0.006)
bpy.ops.object.mode_set(mode="OBJECT")

# The colours, seen straight in from just outside the skin.
img = bpy.data.images.new("coat", PIC, PIC)
mat = bpy.data.materials.new("coat")
mat.use_nodes = True
nodes = mat.node_tree.nodes
tex = nodes.new("ShaderNodeTexImage")
tex.image = img
nodes.active = tex
skin.data.materials.append(mat)
for m in src.data.materials:      # (metal has no plain colour to bake)
    for n in m.node_tree.nodes:
        if n.type == "BSDF_PRINCIPLED":
            for link in list(n.inputs["Metallic"].links):
                m.node_tree.links.remove(link)
            n.inputs["Metallic"].default_value = 0.0
sc = bpy.context.scene
sc.render.engine = "CYCLES"
sc.cycles.device = "CPU"
sc.cycles.samples = 4
sc.render.bake.use_pass_direct = False
sc.render.bake.use_pass_indirect = False
sc.render.bake.use_selected_to_active = True
sc.render.bake.cage_extrusion = max(size) * 0.03
sc.render.bake.max_ray_distance = max(size) * 0.12
sc.render.bake.margin = 8
src.select_set(True)
skin.select_set(True)
bpy.context.view_layer.objects.active = skin
bpy.ops.object.bake(type="DIFFUSE", pass_filter={"COLOR"})
mat.node_tree.links.new(tex.outputs["Color"], nodes["Principled BSDF"].inputs["Base Color"])
nodes["Principled BSDF"].inputs["Metallic"].default_value = 0.0
nodes["Principled BSDF"].inputs["Roughness"].default_value = 0.85
bpy.data.objects.remove(src)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=88)
print("SMOOTH", os.path.basename(OUT), "size", [round(v, 2) for v in size], "triangles", len(skin.data.polygons), flush=True)
os._exit(0)      # (the module hangs on a normal exit)
