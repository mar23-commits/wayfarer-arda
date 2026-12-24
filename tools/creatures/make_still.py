"""Builds a farm animal that has no moves of its own from one of Grab3D's still models (CC0,
https://grab3d.com/models/animals/): thinned, its feet on the ground, facing +Z, a given height tall.
The shader (shaders/farm_animal.gdshader) bends its neck to feed.

Run: blender -b --factory-startup --python tools/creatures/make_still.py -- src.glb out.glb triangles height [picture size] [sewing width]
  chicken-light.glb hen.glb 5000 0.42 512 0.006 | sheep-light.glb sheep.glb 5000 0.95 512 | cow-light.glb cow.glb 6000 1.45 1024
"""
import bpy, sys
from mathutils import Matrix, Vector

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT, TRIANGLES, HEIGHT = argv[0], argv[1], int(argv[2]), float(argv[3])
PIC = int(argv[4]) if len(argv) > 4 else 512
SEW = float(argv[5]) if len(argv) > 5 else 0.0001      # (a hen's feathers are loose cards: sewn wider)
bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
body = max((o for o in bpy.data.objects if o.type == "MESH"), key=lambda o: len(o.data.polygons))
world = body.matrix_world.copy()
body.parent = None
body.matrix_world = Matrix()
body.data.transform(world)
for o in list(bpy.data.objects):
    if o != body:
        bpy.data.objects.remove(o)
# The source's faces are cut apart where its picture is: sewn together, thinning opens no cracks.
bpy.context.view_layer.objects.active = body
body.select_set(True)
bpy.ops.object.mode_set(mode="EDIT")
bpy.ops.mesh.select_all(action="SELECT")
bpy.ops.mesh.remove_doubles(threshold=SEW * max(body.dimensions))
bpy.ops.object.mode_set(mode="OBJECT")
tris = sum(len(p.vertices) - 2 for p in body.data.polygons)
bpy.context.view_layer.objects.active = body
if tris > TRIANGLES:
    d = body.modifiers.new("thin", "DECIMATE")
    d.ratio = TRIANGLES / tris
    bpy.ops.object.modifier_apply(modifier="thin")
co = [v.co for v in body.data.vertices]
lo = Vector([min(c[i] for c in co) for i in range(3)])
hi = Vector([max(c[i] for c in co) for i in range(3)])
k = HEIGHT / (hi.z - lo.z)
body.data.transform(Matrix.Scale(k, 4) @ Matrix.Translation(-Vector(((lo.x + hi.x) / 2, (lo.y + hi.y) / 2, lo.z))))
for img in bpy.data.images:
    if img.size[0] > PIC:
        img.scale(PIC, PIC)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_image_format="JPEG", export_jpeg_quality=85)
print("STILL", OUT, "size", [round(v * k, 2) for v in (hi - lo)], "triangles", sum(len(p.vertices) - 2 for p in body.data.polygons))
