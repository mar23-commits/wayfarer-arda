## First person with a weapon in hand (spec section 8: you see the hero's own arms and hands
## holding the real weapon, swinging with the moves). The body's own arms play the same moves as
## in third person; this raises them at the shoulders, after the animation, so the hands and the
## blade sit in the lower part of the view, and follows the look up or down so they stay there.
## Only the shoulder joint turns: elbows and wrists keep their (anatomical) bends.
class_name FirstPersonArms
extends SkeletonModifier3D

const BASE_RAISE := 34.0       # degrees of extra shoulder lift when looking straight ahead
const FOLLOW := 0.8            # share of the look up/down the arms follow
const MAX_RAISE := 100.0
const BONES := ["LeftArm", "RightArm"]

var pitch := 0.0               # the look angle in radians (negative is down)
var base_raise := BASE_RAISE   # the bow's aim already holds the arms up: no extra lift then

static func raise_for(look_pitch: float, base := BASE_RAISE) -> float:
	return clampf(base + rad_to_deg(look_pitch) * FOLLOW, -60.0, MAX_RAISE)

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null:
		return
	# The model faces +Z in skeleton space; turning about -X lifts a hanging arm forward.
	var turn := Basis(Vector3(-1, 0, 0), deg_to_rad(raise_for(pitch, base_raise)))
	for n: String in BONES:
		var i := sk.find_bone(n)
		if i < 0:
			continue
		var g := sk.get_bone_global_pose(i)
		g.basis = turn * g.basis
		sk.set_bone_global_pose(i, g)
