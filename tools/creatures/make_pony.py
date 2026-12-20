"""Builds the pony from Grab3D's rigged Arabian horse (CC0, https://grab3d.com/models/animals/arabian-horse/).

Run: blender -b --factory-startup --python tools/creatures/make_pony.py -- horse-rigged.glb out.glb

The source is a full-size horse of 300k faces with its own skeleton and moves (idle, walk, run,
canter, jump). Here it is thinned to about 30k triangles, its pictures made 1024 px, the stray
helper sphere dropped, and the moves kept as they are. The game scales it down to a Bree pony
(world/pony.gd) and checks its joints with the anatomy rules (core/anatomy.gd, HORSE_*).
Blender frame: Z up, the horse faces -Y.
"""
import bpy, sys

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT = argv[0], argv[1]
TRIANGLES = 30000

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
for o in list(bpy.data.objects):
    if o.type == "MESH" and o.parent is None:
        bpy.data.objects.remove(o)      # the stray helper sphere
body = [o for o in bpy.data.objects if o.type == "MESH"][0]
tris = sum(len(p.vertices) - 2 for p in body.data.polygons)
d = body.modifiers.new("thin", "DECIMATE")
d.ratio = TRIANGLES / tris
d.use_collapse_triangulate = True
bpy.context.view_layer.objects.active = body
# The decimate must come before the armature, so the bones still move the thinned body.
while body.modifiers[0].name != "thin":
    bpy.ops.object.modifier_move_up(modifier="thin")
bpy.ops.object.modifier_apply(modifier="thin")
body.name = "Pony"
for img in bpy.data.images:
    if img.size[0] > 1024:
        img.scale(1024, 1024)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_animations=True,
                          export_image_format="JPEG", export_jpeg_quality=88)
print("pony written:", OUT, "triangles", sum(len(p.vertices) - 2 for p in body.data.polygons))
