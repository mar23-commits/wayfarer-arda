## First person: shrinks the head bone to nothing after the animation, so the camera sits where
## the eyes are and you see your own shoulders, arms, body and legs, but never the inside of
## your own head (hair, eyes and teeth follow the head bone, so they vanish too).
class_name HeadHider
extends SkeletonModifier3D

const TINY := Vector3(0.001, 0.001, 0.001)

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	var i := sk.find_bone("Head")
	if i >= 0:
		sk.set_bone_pose_scale(i, TINY)
