"""Builds a game beast from one of Grab3D's rigged animals (CC0, https://grab3d.com/models/animals/).

Run: blender -b --factory-startup --python tools/creatures/make_beast.py -- src.glb out.glb [triangles] [drop,clips] [weld]

  deer: red-deer-stag-rigged.glb deer.glb 24000 jump,look-around   (the leap folds a hind fetlock 92
        degrees past straight; looking round turns the head 100 degrees on one joint)
  boar: wild-boar-rigged.glb boar.glb 24000 death      (its fall bends a stifle 57 degrees sideways; the game
        lays a dead beast on its side instead, see world/beast.gd)

  dog: labrador-retriever-rigged.glb dog.glb 9000 none weld
  cat: maine-coon-cat-rigged.glb cat.glb 7000 act-cute weld

The sources are 300k faces with their own skeleton and moves. Here each is thinned (default 24k
triangles), its pictures made 1024 px, the stray helper sphere dropped and the moves kept. Joints
are checked in the game's tests with the anatomy rules (core/anatomy.gd); if a move breaks them,
fix it here, by rule, as make_pony.py does for the pony's knees.
"""
import bpy, sys

argv = sys.argv[sys.argv.index("--") + 1:]
SRC, OUT = argv[0], argv[1]
TRIANGLES = int(argv[2]) if len(argv) > 2 else 24000
DROP = argv[3].split(",") if len(argv) > 3 else []
WELD = len(argv) > 4 and argv[4] == "weld"

bpy.ops.wm.read_factory_settings(use_empty=True)
bpy.ops.import_scene.gltf(filepath=SRC)
for o in list(bpy.data.objects):
    if o.type == "MESH" and o.parent is None:
        bpy.data.objects.remove(o)      # the stray helper sphere
body = [o for o in bpy.data.objects if o.type == "MESH"][0]
if WELD:
    # The source's faces are cut apart where its picture is: sewn together, thinning opens no cracks.
    bpy.context.view_layer.objects.active = body
    body.select_set(True)
    bpy.ops.object.mode_set(mode="EDIT")
    bpy.ops.mesh.select_all(action="SELECT")
    bpy.ops.mesh.remove_doubles(threshold=0.0001 * max(body.dimensions))
    bpy.ops.object.mode_set(mode="OBJECT")
tris = sum(len(p.vertices) - 2 for p in body.data.polygons)
d = body.modifiers.new("thin", "DECIMATE")
d.ratio = TRIANGLES / tris
d.use_collapse_triangulate = True
bpy.context.view_layer.objects.active = body
while body.modifiers[0].name != "thin":
    bpy.ops.object.modifier_move_up(modifier="thin")
bpy.ops.object.modifier_apply(modifier="thin")
for a in list(bpy.data.actions):
    if a.name in DROP:
        bpy.data.actions.remove(a)
for img in bpy.data.images:
    if img.size[0] > 1024:
        img.scale(1024, 1024)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_animations=True,
                          export_image_format="JPEG", export_jpeg_quality=88)
print("beast written:", OUT, "triangles", sum(len(p.vertices) - 2 for p in body.data.polygons))
