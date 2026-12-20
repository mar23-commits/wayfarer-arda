"""Builds the pony from Grab3D's rigged Arabian horse (CC0, https://grab3d.com/models/animals/arabian-horse/).

Run: blender -b --factory-startup --python tools/creatures/make_pony.py -- horse-rigged.glb out.glb

The source is a full-size horse of 300k faces with its own skeleton and moves (idle, walk, run,
canter, jump). Here it is thinned to about 30k triangles, its pictures made 1024 px, the stray
helper sphere dropped, and the moves kept as they are. The game scales it down to a Bree pony
(world/pony.gd) and checks its joints with the anatomy rules (core/anatomy.gd, HORSE_*).
Blender frame: Z up, the horse faces -Y.

The source's front knees (the carpus) bow forward through the walk, run and canter, which a
horse's knee cannot do: it locks straight under weight and folds back only. fix_front_knees()
keeps every frame within KNEE_GIVE degrees of straight, folding the knee back instead
(Marcus, 19 Dec 2026: joints must make anatomical sense).
"""
import bpy, sys, math
from mathutils import Matrix, Vector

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

KNEE_GIVE = 5.0   # degrees a front knee may give forward past straight, under weight
FOLD = 1.5        # each degree it bowed forward past that becomes this much fold back

def fix_front_knees():
    arm = [o for o in bpy.data.objects if o.type == "ARMATURE"][0]
    fwd = (arm.matrix_world.to_3x3().inverted() @ Vector((0, -1, 0))).normalized()
    if arm.animation_data is None:
        arm.animation_data_create()
    bpy.context.view_layer.objects.active = arm
    for act in bpy.data.actions:
        arm.animation_data.action = act
        if hasattr(arm.animation_data, "action_slot") and act.slots:
            arm.animation_data.action_slot = act.slots[0]
        f0, f1 = (int(math.floor(act.frame_range[0])), int(math.ceil(act.frame_range[1])))
        fixed = 0
        for frame in range(f0, f1 + 1):
            bpy.context.scene.frame_set(frame)
            for side in ("L", "R"):
                lwr = arm.pose.bones["frontLwr." + side]
                knee = arm.pose.bones["frontLeg.%s_04" % side]
                fet = arm.pose.bones["frontHorselink." + side]
                rest_l = arm.data.bones[lwr.name].matrix_local.to_3x3()
                fwd_now = (lwr.matrix.to_3x3() @ rest_l.inverted() @ fwd).normalized()
                fore = knee.head - lwr.head
                cannon = fet.head - knee.head
                axis = fore.cross(fwd_now).normalized()
                a = fore - axis * fore.dot(axis)
                c = cannon - axis * cannon.dot(axis)
                bow = math.degrees(math.atan2(axis.dot(a.cross(c)), a.dot(c)))
                if bow > KNEE_GIVE:
                    delta = math.radians(-(bow - KNEE_GIVE) * (1.0 + FOLD))
                    piv = knee.head.copy()
                    knee.matrix = Matrix.Translation(piv) @ Matrix.Rotation(delta, 4, axis) @ Matrix.Translation(-piv) @ knee.matrix
                    bpy.context.view_layer.update()
                    knee.keyframe_insert("rotation_quaternion", frame=frame)
                    fixed += 1
        print("front knees:", act.name, "frames fixed", fixed)

fix_front_knees()
for img in bpy.data.images:
    if img.size[0] > 1024:
        img.scale(1024, 1024)
bpy.ops.export_scene.gltf(filepath=OUT, export_format="GLB", export_animations=True,
                          export_image_format="JPEG", export_jpeg_quality=88)
print("pony written:", OUT, "triangles", sum(len(p.vertices) - 2 for p in body.data.polygons))
