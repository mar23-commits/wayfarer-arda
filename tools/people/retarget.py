"""Retargets CMU motion capture (MotionBuilder-friendly BVH, public use) onto a MakeHuman cmu_mb rig.

Method: both skeletons are brought to the same reference pose (the BVH's frame-one T-pose; the
MakeHuman bones are swung to point the same way), then every frame each target bone gets the
source bone's world rotation change from that reference. The hips keep their height changes but
not their travel, so the game moves the body and the clip plays in place.
"""
import bpy, math, os
from mathutils import Matrix, Quaternion, Vector

# name: (file, first frame, last frame or 0 for auto loop search, loop?)
CLIPS = {
    "idle":  ("82_08.bvh", 20, 260, True),
    "walk":  ("35_01.bvh", 30, 0, True),
    "jog":   ("02_03.bvh", 20, 0, True),
    "run":   ("09_01.bvh", 20, 0, True),
    "sneak": ("136_09.bvh", 200, 0, True),
    "jump":  ("13_11.bvh", 120, 300, False),
}
# Plausible cycle lengths in capture frames (120 fps): two steps.
CYCLE = {
    "walk": (110, 170), "jog": (75, 120), "run": (65, 110), "sneak": (110, 220),
}
STEP = 4   # 120 fps capture -> 30 fps keys

def _world_rot(arm, pb):
    return (arm.matrix_world @ pb.matrix).to_quaternion()

def _bone_dir_world(arm, pb):
    m = arm.matrix_world @ pb.matrix
    return (m.to_3x3() @ Vector((0, 1, 0))).normalized()

def import_bvh(path):
    before = set(bpy.data.objects)
    bpy.ops.import_anim.bvh(filepath=path, axis_forward="-Z", axis_up="Y", rotate_mode="NATIVE", global_scale=0.056444)
    new = [o for o in bpy.data.objects if o not in before]
    return new[0]

def find_loop(src, first, length_guess=(80, 200)):
    """Find the end frame whose pose best matches the first frame, for a seamless loop."""
    names = ["LeftUpLeg", "RightUpLeg", "LeftLeg", "RightLeg", "LeftArm", "RightArm"]
    scene = bpy.context.scene
    scene.frame_set(first)
    ref = [src.pose.bones[n].matrix.to_quaternion() for n in names]
    best, best_f = 1e9, first + length_guess[0]
    last = int(src.animation_data.action.frame_range[1])
    for f in range(first + length_guess[0], min(last, first + length_guess[1]), 1):
        scene.frame_set(f)
        d = sum(ref[i].rotation_difference(src.pose.bones[n].matrix.to_quaternion()).angle for i, n in enumerate(names))
        if d < best:
            best, best_f = d, f
    return best_f

def retarget(tgt, src, name, first, last, loop):
    scene = bpy.context.scene
    tb = tgt.pose.bones
    sb = src.pose.bones
    common = [b.name for b in tgt.data.bones if b.name in sb]
    # Turn the capture so it faces the same way as the target (compare the hip-to-hip line).
    scene.frame_set(1)
    for pb in tb:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    bpy.context.view_layer.update()
    def side_axis(arm, bones):
        l = arm.matrix_world @ bones["LeftUpLeg"].head
        r = arm.matrix_world @ bones["RightUpLeg"].head
        v = l - r
        return Vector((v.x, v.y)).normalized()
    a_s = side_axis(src, sb)
    a_t = side_axis(tgt, tb)
    yaw = math.atan2(a_t.y, a_t.x) - math.atan2(a_s.y, a_s.x)
    src.rotation_mode = "XYZ"
    src.rotation_euler.z += yaw
    bpy.context.view_layer.update()
    print(f"  turned capture by {math.degrees(yaw):.0f} degrees to face the same way")
    # Reference: source frame 1 (T-pose); target bones swung to point the same way.
    src_ref = {n: _world_rot(src, sb[n]) for n in common}
    src_dir = {n: _bone_dir_world(src, sb[n]) for n in common}
    for pb in tb:
        pb.rotation_mode = "QUATERNION"
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    bpy.context.view_layer.update()
    tgt_ref = {}
    for n in common:
        rest = _world_rot(tgt, tb[n])
        d_t = _bone_dir_world(tgt, tb[n])
        tgt_ref[n] = d_t.rotation_difference(src_dir[n]) @ rest
    # Hips height scale.
    hips_src0 = (src.matrix_world @ sb["Hips"].head)
    hips_tgt0 = (tgt.matrix_world @ tb["Hips"].head)
    scale = hips_tgt0.z / max(0.01, hips_src0.z)
    if last <= 0:
        last = find_loop(src, first, CYCLE.get(name, (80, 200)))
    action = bpy.data.actions.new(name)
    if not tgt.animation_data:
        tgt.animation_data_create()
    tgt.animation_data.action = action
    arm_inv = tgt.matrix_world.to_quaternion().inverted()
    order = [b.name for b in tgt.data.bones]   # parents come before children
    scene.frame_set(first)
    start_hips = src.matrix_world @ sb["Hips"].head
    end_hips = None
    steps = []
    prev = None
    key = 1
    frames = list(range(first, last + 1, STEP))
    for f in frames:
        scene.frame_set(f)
        want = {}   # armature-space rotations
        for n in order:
            if n in common:
                r = _world_rot(src, sb[n]) @ src_ref[n].inverted() @ tgt_ref[n]
                want[n] = arm_inv @ r
        for n in order:
            if n not in want:
                continue
            bone = tgt.data.bones[n]
            pb = tb[n]
            rest = bone.matrix_local.to_quaternion()
            if bone.parent and bone.parent.name in want:
                prest = bone.parent.matrix_local.to_quaternion()
                rel = prest.inverted() @ rest
                basis = rel.inverted() @ want[bone.parent.name].inverted() @ want[n]
            else:
                basis = rest.inverted() @ want[n]
            pb.rotation_quaternion = basis
            pb.keyframe_insert("rotation_quaternion", frame=key)
        if os.environ.get("RT_DEBUG") and key in (1, 12):
            bpy.context.view_layer.update()
            for n in ["Hips", "LeftUpLeg", "LeftLeg", "Spine1", "LeftShoulder", "LeftArm", "LeftForeArm", "LeftHand"]:
                dt = _bone_dir_world(tgt, tb[n]); ds = _bone_dir_world(src, sb[n])
                print("DBG", name, key, n, round(math.degrees(dt.angle(ds)), 1), [round(x, 2) for x in dt], [round(x, 2) for x in ds])
        # Hips: keep the up-and-down, drop the travel (the game moves the body).
        h = src.matrix_world @ sb["Hips"].head
        dz = (h.z - start_hips.z) * scale
        rest_inv = tgt.data.bones["Hips"].matrix_local.to_3x3().inverted()
        tb["Hips"].location = rest_inv @ (tgt.matrix_world.to_3x3().inverted() @ Vector((0, 0, dz)))
        tb["Hips"].keyframe_insert("location", frame=key)
        if prev is not None:
            steps.append(Vector((h.x - prev.x, h.y - prev.y, 0)).length * scale)
        prev = h
        end_hips = h
        key += 1
    secs = (frames[-1] - frames[0]) / 120.0
    steps.sort()
    med = steps[len(steps) // 2] if steps else 0.0
    speed = med * 120.0 / STEP   # metres per second from the typical step between keys
    action["speed"] = speed
    action["loop"] = loop
    # Keep it for export as its own animation.
    track = tgt.animation_data.nla_tracks.new()
    track.name = name
    track.strips.new(name, 1, action)
    tgt.animation_data.action = None
    print(f"CLIP {name}: frames {first}-{last}, {secs:.2f}s, natural speed {speed:.2f} m/s")
    return speed

def add_all(tgt, mocap_dir):
    speeds = {}
    for name, (fname, first, last, loop) in CLIPS.items():
        src = import_bvh(mocap_dir + "/" + fname)
        speeds[name] = retarget(tgt, src, name, first, last, loop)
        bpy.data.objects.remove(src)
    for pb in tgt.pose.bones:
        pb.rotation_quaternion = Quaternion()
        pb.location = Vector()
    return speeds
