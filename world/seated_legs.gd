## Keeps a rider in the saddle through a move made for someone standing (a sword blow, a hit taken): the
## hips and legs stay as they last sat, and the back, arms and head do the move.
class_name SeatedLegs
extends SkeletonModifier3D

const PARTS := ["Hips", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftToeBase", "RightUpLeg", "RightLeg", "RightFoot", "RightToeBase"]

var rider: Person
var _sat := {}         # bone: [position, turn], as last seen seated

func _process_modification() -> void:
	settle(get_skeleton())

func settle(sk: Skeleton3D) -> void:
	if rider == null or not is_instance_valid(rider.astride):
		_sat.clear()
		return
	if rider.action == "":
		for part: String in PARTS:
			var b := sk.find_bone(part)
			if b >= 0:
				_sat[b] = [sk.get_bone_pose_position(b), sk.get_bone_pose_rotation(b)]
		return
	for b: int in _sat:
		sk.set_bone_pose_position(b, _sat[b][0])
		sk.set_bone_pose_rotation(b, _sat[b][1])
