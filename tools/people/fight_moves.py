"""Sword moves posed by hand (the free swordplay captures are crouched fencing drills, wrong for
a hero). Each move is a few key poses; a pose says which way the arms, legs and spine point in
the character's own frame, and Blender eases between them. Right-handed, sword in the right hand.

Character frame (Blender, MakeHuman faces -Y): F forward, B back, L the character's left (+X),
R right, U up, D down.
"""
import bpy
import limbs, math
from mathutils import Quaternion, Vector, Matrix

F, B = Vector((0, -1, 0)), Vector((0, 1, 0))
L, R = Vector((1, 0, 0)), Vector((-1, 0, 0))
U, D = Vector((0, 0, 1)), Vector((0, 0, -1))

def n(*parts):
    v = Vector()
    for w, d in parts:
        v += d * w
    return v.normalized()

# Stance shared by fighting poses: knees a little bent, left foot leading.
STANCE = {
    "LeftUpLeg": n((1, D), (0.16, F), (0.08, L)), "LeftLeg": n((1, D), (0.1, B)),
    "RightUpLeg": n((1, D), (0.12, B), (0.08, R)), "RightLeg": n((1, D), (0.2, B)),
    "LeftArm": n((1, D), (0.25, L), (0.25, F)), "LeftForeArm": n((0.7, D), (0.6, F), (0.2, R)),
    "hips_drop": 0.04,
}

def pose(base=STANCE, **kw):
    p = dict(base)
    p.update(kw)
    return p

GUARD = pose(twist=15, bend=6, blade=n((0.7, F), (0.6, U), (0.2, L)),
             RightArm=n((0.8, D), (0.45, F), (0.15, R)), RightForeArm=n((0.75, F), (0.35, U), (0.25, L)))
WIND_QUICK = pose(twist=38, bend=2, blade=n((0.7, B), (0.5, U), (0.3, R)),
                  RightArm=n((0.55, U), (0.6, R), (0.35, B)), RightForeArm=n((0.75, U), (0.35, L), (0.2, B)))
STRIKE_QUICK = pose(twist=-8, bend=10, blade=n((0.7, F), (0.7, L)),
                    RightArm=n((0.95, F), (0.15, R), (0.12, D)), RightForeArm=n((0.75, F), (0.6, L)))
FOLLOW_QUICK = pose(twist=-35, bend=14, blade=n((0.6, L), (0.5, D), (0.4, B)),
                    RightArm=n((0.55, F), (0.5, L), (0.5, D)), RightForeArm=n((0.6, L), (0.6, D), (0.25, B)))
WIND_POWER = pose(twist=22, bend=-10, blade=n((0.8, B), (0.3, D)),
                  RightArm=n((0.9, U), (0.25, R), (0.25, B)), RightForeArm=n((0.6, B), (0.5, U), (0.25, L)),
                  LeftArm=n((0.6, U), (0.5, F), (0.2, R)), LeftForeArm=n((0.6, U), (0.5, R)))
# Between wind-up and strike the sword comes over the head with the elbow still bent (a straight
# blend of the two would push the elbow past straight).
LIFT_POWER = pose(twist=8, bend=4, hips_drop=0.06, blade=n((0.3, B), (0.9, U)),
                  RightArm=n((0.75, U), (0.65, F)), RightForeArm=n((0.9, U), (0.35, B)),
                  LeftArm=n((0.7, U), (0.7, F), (0.1, R)), LeftForeArm=n((0.8, U), (0.4, R)))
STRIKE_POWER = pose(twist=-4, bend=24, hips_drop=0.09, blade=n((0.9, F), (0.2, U)),
                    RightArm=n((0.8, F), (0.35, D)), RightForeArm=n((0.6, F), (0.65, D)),
                    LeftArm=n((0.7, F), (0.5, D), (0.15, R)), LeftForeArm=n((0.6, F), (0.6, D), (0.3, R)))
FOLLOW_POWER = pose(twist=-20, bend=30, hips_drop=0.1, blade=n((0.7, D), (0.5, F)),
                    RightArm=n((0.8, D), (0.4, F), (0.2, L)), RightForeArm=n((0.9, D), (0.3, L), (0.15, B)))
BLOCK = pose(twist=5, bend=4, blade=n((0.85, L), (0.3, U), (0.25, F)),
             RightArm=n((0.9, F), (0.12, U), (0.4, R)), RightForeArm=n((0.6, L), (0.5, F), (0.25, U)),
             LeftArm=n((0.5, F), (0.55, D), (0.25, L)), LeftForeArm=n((0.45, F), (0.6, U), (0.4, R)))
FLINCH = pose(twist=-12, bend=-12, hips_drop=0.06, blade=n((0.6, U), (0.5, R)),
              RightArm=n((0.7, D), (0.5, R), (0.3, B)), RightForeArm=n((0.6, D), (0.6, F)),
              LeftArm=n((0.6, D), (0.6, L)), LeftForeArm=n((0.5, F), (0.6, U)))

CROUCH = pose(twist=0, bend=28, hips_drop=0.28, blade=n((0.6, F), (0.6, U)),
              LeftUpLeg=n((0.7, D), (0.7, F)), LeftLeg=n((1, D), (0.5, B)),
              RightUpLeg=n((0.7, D), (0.6, F)), RightLeg=n((1, D), (0.6, B)),
              RightArm=n((0.7, D), (0.5, F), (0.3, R)), RightForeArm=n((0.7, F), (0.5, U)))

# Crouching still while sneaking: low on bent knees, the back bent forward, hands loose before the
# knees, so the eyes come down well below a standing man's (the first-person view goes with them).
SNEAK_HOLD = pose(twist=0, bend=30, hips_drop=0.3, blade=n((0.6, F), (0.6, U)),
                  LeftUpLeg=n((0.5, D), (0.85, F), (0.08, L)), LeftLeg=n((1, D), (0.32, B)),
                  RightUpLeg=n((0.55, D), (0.75, F), (0.08, R)), RightLeg=n((1, D), (0.4, B)),
                  LeftArm=n((0.8, D), (0.5, F), (0.15, L)), LeftForeArm=n((0.6, D), (0.75, F), (0.1, R)),
                  RightArm=n((0.8, D), (0.5, F), (0.15, R)), RightForeArm=n((0.6, D), (0.75, F), (0.1, L)))

# Sitting a horse at the gallop: thighs forward and apart round the horse's barrel, knees bent
# with the shins hanging down and a little back (the knee only flexes), hands low in front on
# the reins, the body rocking a little with the stride. The game sets the rider on the saddle.
RIDE = pose(twist=0, bend=6, hips_drop=0.0,
            LeftUpLeg=n((0.55, F), (0.75, D), (0.35, L)), LeftLeg=n((1, D), (0.3, B), (0.08, L)),
            RightUpLeg=n((0.55, F), (0.75, D), (0.35, R)), RightLeg=n((1, D), (0.3, B), (0.08, R)),
            LeftArm=n((0.9, D), (0.35, F), (0.1, L)), LeftForeArm=n((0.45, D), (0.9, F), (0.15, R)),
            RightArm=n((0.9, D), (0.35, F), (0.1, R)), RightForeArm=n((0.45, D), (0.9, F), (0.15, L)))

# A brigand's front kick with the rear (right) leg to break a guard: the knee comes up first
# (chamber), then the shin snaps out until the leg is nearly straight; the body leans back to
# balance on the bent left leg. The knee only ever flexes (the shin stays below the thigh's line).
KICK_CHAMBER = pose(GUARD, twist=4, bend=-8, hips_drop=0.06,
                    LeftUpLeg=n((1, D), (0.12, F)), LeftLeg=n((1, D), (0.18, B)),
                    RightUpLeg=n((0.8, F), (0.55, D)), RightLeg=n((1, D), (0.35, B)))
KICK_OUT = pose(GUARD, twist=-2, bend=-14, hips_drop=0.08,
                LeftUpLeg=n((1, D), (0.1, F)), LeftLeg=n((1, D), (0.2, B)),
                RightUpLeg=n((0.9, F), (0.4, D)), RightLeg=n((0.82, F), (0.55, D)))

# The bow, held in the left hand. Hold: bow low and forward, ready. Aim: side-on to the mark, the
# bow arm straight out at shoulder height, the string hand drawn back to the cheek, elbow high.
BOW_HOLD = pose(twist=12, bend=2,
                LeftArm=n((0.9, D), (0.4, F), (0.12, L)), LeftForeArm=n((0.5, D), (0.85, F), (0.1, R)),
                RightArm=n((1, D), (0.12, F), (0.15, R)), RightForeArm=n((0.8, D), (0.55, F), (0.1, L)))
BOW_AIM = pose(twist=48, bend=-2,
               LeftArm=n((1, F), (0.1, U), (0.18, L)), LeftForeArm=n((1, F), (0.08, U), (0.05, R)),
               RightArm=n((0.75, R), (0.5, B), (0.12, U)), RightForeArm=n((0.75, L), (0.6, F), (0.12, U)))

# name: ([(seconds, pose)], loop)
MOVES = {
    "guard": ([(0.0, GUARD), (1.0, pose(GUARD, twist=13, bend=7, hips_drop=0.05)), (2.0, GUARD)], True),
    "attack_quick": ([(0.0, GUARD), (0.2, WIND_QUICK), (0.3, STRIKE_QUICK), (0.42, FOLLOW_QUICK), (0.8, GUARD)], False),
    "attack_power": ([(0.0, GUARD), (0.42, WIND_POWER), (0.52, LIFT_POWER), (0.6, STRIKE_POWER), (0.78, FOLLOW_POWER), (1.4, GUARD)], False),
    "block": ([(0.0, BLOCK), (1.0, pose(BLOCK, twist=7)), (2.0, BLOCK)], True),
    "hit": ([(0.0, GUARD), (0.12, FLINCH), (0.5, GUARD)], False),
    "dodge": ([(0.0, GUARD), (0.1, CROUCH), (0.42, CROUCH), (0.6, GUARD)], False),
    "kick": ([(0.0, GUARD), (0.3, KICK_CHAMBER), (0.42, KICK_OUT), (0.56, KICK_CHAMBER), (0.9, GUARD)], False),
    "sneak_still": ([(0.0, SNEAK_HOLD), (1.6, pose(SNEAK_HOLD, bend=33, hips_drop=0.31)), (3.2, SNEAK_HOLD)], True),
    "ride": ([(0.0, RIDE), (0.3, pose(RIDE, bend=12)), (0.6, RIDE)], True),
    "bow_hold": ([(0.0, BOW_HOLD), (1.5, pose(BOW_HOLD, twist=16, bend=3)), (3.0, BOW_HOLD)], True),
    "bow_draw": ([(0.0, BOW_HOLD), (0.35, pose(BOW_AIM, RightForeArm=n((0.3, L), (0.9, F), (0.2, U)), RightArm=n((0.6, R), (0.6, F), (0.3, D)))), (0.9, BOW_AIM)], False),
    "bow_aim": ([(0.0, BOW_AIM), (1.5, pose(BOW_AIM, twist=47, bend=-1)), (3.0, BOW_AIM)], True),
}
BLADE_AXIS = Vector((1, 0, 0))   # the sword lies along the hand's X axis (see WeaponFactory)
SPINE_SHARE = {"LowerBack": 0.25, "Spine": 0.35, "Spine1": 0.4}
FPS = 30

def _solve(tgt, p, memory=None):
    """Armature-space rotations for every bone for pose p."""
    arm_inv = tgt.matrix_world.to_quaternion().inverted()
    want = {}
    twist = math.radians(p.get("twist", 0.0))
    bend = math.radians(p.get("bend", 0.0))
    for bone in tgt.data.bones:   # parents first
        nm = bone.name
        rest = bone.matrix_local.to_quaternion()
        if bone.parent:
            rel = bone.parent.matrix_local.to_quaternion().inverted() @ rest
            q = want[bone.parent.name] @ rel
        else:
            q = rest
        if nm in SPINE_SHARE:
            k = SPINE_SHARE[nm]
            turn = Quaternion(arm_inv @ U, twist * k) @ Quaternion(arm_inv @ R, -bend * k)
            q = turn @ q
        elif nm in ("Neck", "Head"):
            # Keep the eyes on the foe: undo most of the body's turn and lean.
            k = 0.5
            q = Quaternion(arm_inv @ U, -twist * k) @ Quaternion(arm_inv @ R, bend * k) @ q
        elif nm == "RightHand" and "blade" in p:
            # Turn the sword hand so the blade (along the hand's X axis) points where the pose says.
            x_cur = q @ BLADE_AXIS
            q = x_cur.rotation_difference(arm_inv @ p["blade"]) @ q
        elif nm in p:
            d_cur = q @ Vector((0, 1, 0))
            q = d_cur.rotation_difference(arm_inv @ p[nm]) @ q
        want[nm] = q
    return limbs.fix(tgt, want, arm_inv @ F, memory=memory)

def _blend(a, b, k):
    out = {}
    for key in set(a) | set(b):
        va, vb = a.get(key, b.get(key)), b.get(key, a.get(key))
        if isinstance(va, Vector):
            v = va.lerp(vb, k)
            out[key] = v.normalized() if v.length > 1e-6 else vb
        else:
            out[key] = va + (vb - va) * k
    return out

def _blend_at(keys, t):
    """The pose at time t: an eased blend between the key poses either side."""
    for (t0, p0), (t1, p1) in zip(keys, keys[1:]):
        if t <= t1:
            k = (t - t0) / max(1e-6, t1 - t0)
            k = k * k * (3 - 2 * k)
            return _blend(p0, p1, k)
    return keys[-1][1]

def _key(tgt, p, frame, fist, memory=None):
    want = _solve(tgt, p, memory)
    for bone in tgt.data.bones:
        pb = tgt.pose.bones[bone.name]
        pb.rotation_mode = "QUATERNION"
        rest = bone.matrix_local.to_quaternion()
        if bone.parent:
            rel = bone.parent.matrix_local.to_quaternion().inverted() @ rest
            basis = rel.inverted() @ want[bone.parent.name].inverted() @ want[bone.name]
        else:
            basis = rest.inverted() @ want[bone.name]
        if bone.name in fist:
            basis = Quaternion(Vector((1, 0, 0)), math.radians(fist[bone.name]))
        pb.rotation_quaternion = basis
        pb.keyframe_insert("rotation_quaternion", frame=frame)
    hips = tgt.pose.bones["Hips"]
    rest_inv = tgt.data.bones["Hips"].matrix_local.to_3x3().inverted()
    hips.location = rest_inv @ (tgt.matrix_world.to_3x3().inverted() @ Vector((0, 0, -p.get("hips_drop", 0.0))))
    hips.keyframe_insert("location", frame=frame)

# The sword hand closes round the grip; the left hand relaxes.
FIST = {"RightFingerBase": 55, "RightHandFinger1": 80, "RThumb": 30,
        "LeftFingerBase": 18, "LeftHandFinger1": 30, "LThumb": 10}
# With the bow the left hand closes round the grip and the right fingers hook the string.
BOW_FIST = {"LeftFingerBase": 55, "LeftHandFinger1": 80, "LThumb": 30,
            "RightFingerBase": 30, "RightHandFinger1": 50, "RThumb": 15}

def add_all(tgt):
    out = {}
    for name, (keys, loop) in MOVES.items():
        action = bpy.data.actions.new(name)
        tgt.animation_data.action = action
        # Key every frame from blended pose directions, so every in-between frame is solved
        # (and checked by the joint rules) too, not left to blending of bone rotations.
        last = round(keys[-1][0] * FPS)
        memory = {}
        for fr in range(last + 1):
            _key(tgt, _blend_at(keys, fr / FPS), 1 + fr, BOW_FIST if name.startswith("bow") else FIST, memory)
        action["speed"] = 0.0
        action["loop"] = loop
        track = tgt.animation_data.nla_tracks.new()
        track.name = name
        track.strips.new(name, 1, action)
        tgt.animation_data.action = None
        out[name] = (keys[-1][0], loop)
        print(f"MOVE {name}: {keys[-1][0]:.2f}s")
    return out
