## The build of the small peoples on a hero's skeleton (world/person.gd): larger heads and feet beside the body
## than a Man has. After the animation, before anything that hangs from the head.
class_name KinShape
extends SkeletonModifier3D

var head := 1.0
var feet := 1.0

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for part: Array in [["Head", head], ["LeftFoot", feet], ["RightFoot", feet]]:
		var i := sk.find_bone(part[0])
		if i >= 0:
			sk.set_bone_pose_scale(i, Vector3.ONE * float(part[1]))
