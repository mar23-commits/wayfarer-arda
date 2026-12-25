## The build of the small peoples on a hero's skeleton (world/person.gd): larger heads and feet beside the body
## than a Man has; and the stoop of orcs and trolls, bent forward from the hips with the head thrust out. After the animation, before anything that hangs from the head.
class_name KinShape
extends SkeletonModifier3D

var head := 1.0
var feet := 1.0
var stoop := 0.0                 # radians the back is bent forward

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	if stoop != 0.0:
		for part: Array in [["Spine", 0.45], ["Spine1", 0.55], ["Neck", -0.35], ["Head", -0.5]]:
			var i := sk.find_bone(part[0])
			if i >= 0:
				var p := sk.get_bone_global_pose(i)
				p.basis = Basis(Vector3.RIGHT, stoop * float(part[1])) * p.basis
				sk.set_bone_global_pose(i, p)
	for part: Array in [["Head", head], ["LeftFoot", feet], ["RightFoot", feet]]:
		var i := sk.find_bone(part[0])
		if i >= 0:
			sk.set_bone_pose_scale(i, Vector3.ONE * float(part[1]))
