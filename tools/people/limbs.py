"""Keeps a person's joints anatomical (Marcus, 19 Dec 2026). Elbows and knees are hinges: the
lower bone turns about one axis across the limb, forward for an elbow and back for a knee,
within a range, never sideways. A move made from bone directions alone (mocap swing-only, or the
hand-posed sword moves) can bend an elbow sideways or backward; `fix` turns the upper bone about
its own length (as a shoulder or hip can) so the bend lies in the hinge's plane, then sets the
lower bone by the hinge alone. Wrists turn only so far. Same rules as core/anatomy.gd.

`want` maps bone names to armature-space rotations (quaternions), parents before children.
"""
import math
from mathutils import Vector, Quaternion

Y = Vector((0, 1, 0))
# upper, lower, flex direction (+1 forward, -1 back), most extension, most flexion (degrees)
HINGES = [("LeftArm", "LeftForeArm", 1, 7, 145), ("RightArm", "RightForeArm", 1, 7, 145),
          ("LeftUpLeg", "LeftLeg", -1, 5, 150), ("RightUpLeg", "RightLeg", -1, 5, 150)]
# lower bone, end bone, most bend at the wrist or ankle, most turn of the forearm about its length
# (pronation and supination; the shin hardly turns)
WRISTS = [("LeftForeArm", "LeftHand", 80, 85), ("RightForeArm", "RightHand", 80, 85),
          ("LeftLeg", "LeftFoot", 55, 0), ("RightLeg", "RightFoot", 55, 0)]
MAX_TWIST = math.radians(110)   # how far an upper arm or thigh may turn about its length to make a bend a true flexion

def _rest(tgt, n):
    return tgt.data.bones[n].matrix_local.to_quaternion()

def _signed(a, b, axis):
    """Angle from a to b about axis (both projected onto the plane across it)."""
    a = (a - axis * a.dot(axis))
    b = (b - axis * b.dot(axis))
    if a.length < 1e-6 or b.length < 1e-6:
        return 0.0
    a.normalize(); b.normalize()
    return math.atan2(axis.dot(a.cross(b)), a.dot(b))

def rest_axes(tgt, fwd):
    """Each hinge's axis in its upper bone's own frame, from the rest pose: across the limb, at right
    angles to the body's forward, signed so that turning about it is flexion."""
    out = {}
    for up, lo, fd, _, _ in HINGES:
        if up not in tgt.data.bones:
            continue
        qu = _rest(tgt, up)
        u0 = qu @ Y
        a = u0.cross(fwd) * fd
        a = (a - u0 * a.dot(u0)).normalized()
        out[up] = qu.inverted() @ a
    return out

def fix(tgt, want, fwd, axes=None):
    """Makes every elbow and knee in `want` a true hinge within its range; clamps wrists and ankles."""
    axes = axes or rest_axes(tgt, fwd)
    for up, lo, fd, ext, fl in HINGES:
        if up not in want or lo not in want:
            continue
        rel = _rest(tgt, up).inverted() @ _rest(tgt, lo)
        qu = want[up]
        u = (qu @ Y).normalized()
        v = (want[lo] @ Y).normalized()
        a_cur = (qu @ axes[up]).normalized()
        n = u.cross(v)
        bend = math.atan2(n.length, u.dot(v))
        if n.length > 1e-3:
            nh = n.normalized()
            tw_flex = _signed(a_cur, nh, u)      # twist that makes the bend a flexion
            tw_ext = _signed(a_cur, -nh, u)      # twist that makes it an extension
            if abs(tw_flex) <= MAX_TWIST:
                tw, flex = tw_flex, bend
            else:
                tw, flex = tw_ext, -bend
        else:
            tw, flex = 0.0, 0.0
        flex = max(-math.radians(ext), min(math.radians(fl), flex))
        qu = Quaternion(u, tw) @ qu
        want[up] = qu
        a = (qu @ axes[up]).normalized()
        v_t = Quaternion(a, flex) @ u
        lower_rest = qu @ rel
        want[lo] = Quaternion(a, _signed(lower_rest @ Y, v_t, a)) @ lower_rest
    for lo, end, most, roll in WRISTS:
        if lo not in want or end not in want:
            continue
        rel = _rest(tgt, lo).inverted() @ _rest(tgt, end)
        follow = want[lo] @ rel                  # the hand held straight on the forearm
        delta = follow.inverted() @ want[end]
        if roll:
            # The forearm turns about its length first (palm up or down), as far as it can.
            t = Quaternion((delta.w, 0.0, delta.y, 0.0))
            if t.magnitude > 1e-6:
                t.normalize()
                ang = 2 * math.atan2(t.y, t.w)
                ang = (ang + math.pi) % (2 * math.pi) - math.pi
                ang = max(-math.radians(roll), min(math.radians(roll), ang))
                axis = (want[lo] @ Y).normalized()
                want[lo] = Quaternion(axis, ang) @ want[lo]
                follow = want[lo] @ rel
                delta = follow.inverted() @ want[end]
        ang = delta.angle if delta.angle <= math.pi else 2 * math.pi - delta.angle
        if ang > math.radians(most):
            want[end] = follow @ Quaternion().slerp(delta, math.radians(most) / ang)
    return want
