## Carries a horse's tail as a cob does: from the dock out and down, and hanging. The model's own arches
## up over its croup in every clip, which looked startled at a walk, and at a gallop it stood up through
## its rider's cloak (seen riding, 25 Dec 2026). Runs after the clip, so the tail still swings with it.
class_name TailCarriage
extends SkeletonModifier3D

const DOCK := -0.87            # radians: the dock let down
const HANG := 0.45             # and further along turned back again, so that it does not curl in under it

var _dock := -1
var _hang := -1

func _ready() -> void:
	var sk := get_skeleton()
	_dock = sk.find_bone("tail_01")
	_hang = sk.find_bone("tail2")

func _process_modification() -> void:
	settle(get_skeleton())

func settle(sk: Skeleton3D) -> void:
	for b: Array in [[_dock, DOCK], [_hang, HANG]]:
		if b[0] < 0:
			continue
		var at := sk.get_bone_global_pose(b[0])
		at.basis = Basis(Vector3.RIGHT, b[1]) * at.basis
		sk.set_bone_global_pose(b[0], at)
