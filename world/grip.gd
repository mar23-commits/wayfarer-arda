## Fingers closed round what a hand holds: the blade in the right, the bow or the shield's strap in the left. The
## captured moves have the hands open. After the animation, for anyone who bears arms (world/person.gd).
class_name Grip
extends SkeletonModifier3D

var holds := {"L": false, "R": false}
var _bones := {}          # side -> [[bone, the turn that closes it]]

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	for s: String in holds:
		if not holds[s]:
			continue
		if not _bones.has(s):
			_bones[s] = []
			for part: String in WorkMoves.CURLS:
				var i := sk.find_bone((s if part == "Thumb" else "Left" if s == "L" else "Right") + part)
				if i >= 0:
					_bones[s].append([i, (sk.get_bone_rest(i).basis * Basis(Vector3.RIGHT, deg_to_rad(WorkMoves.CURLS[part].y))).get_rotation_quaternion()])
		for b: Array in _bones[s]:
			sk.set_bone_pose_rotation(b[0], b[1])
