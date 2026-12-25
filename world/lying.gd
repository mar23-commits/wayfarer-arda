## Someone who has fallen lies on the ground: not in it, and flat to its slope. The falling move was
## made for another body and carries the hips a foot too low; so the whole of them is lifted until the
## lowest part of the trunk, the head and the limbs just rests, at every moment of the fall.
class_name Lying
extends RefCounted

## How thick each part is, from its bone out to the skin (metres).
const PARTS := {"Hips": 0.12, "Spine2": 0.13, "Head": 0.1, "LeftUpLeg": 0.09, "RightUpLeg": 0.09, "LeftLeg": 0.06, "RightLeg": 0.06,
	"LeftArm": 0.06, "RightArm": 0.06, "LeftForeArm": 0.04, "RightForeArm": 0.04, "LeftHand": 0.03, "RightHand": 0.03}
const TURN_TIME := 0.7         # seconds, to come flat to a slope
const RISE_TIME := 0.4
const STEEPEST := 0.75         # radians
const FEEL := 0.6              # metres from the middle that the slope is felt at

var _model: Node3D
var _skel: Skeleton3D
var _rest: Transform3D
var _to_model := Transform3D()
var _bones: Array = []         # [bone, thickness]
var _down := 0.0               # 0 standing .. 1 flat to the slope
var _lift := 0.0
var _slope := Vector3.UP

func _init(model: Node3D, skel: Skeleton3D) -> void:
	_model = model
	_skel = skel
	_rest = model.transform
	var n: Node3D = skel
	while n and n != model:
		_to_model = n.transform * _to_model
		n = n.get_parent() as Node3D
	for b: String in PARTS:
		var i := skel.find_bone(b)
		if i >= 0:
			_bones.append([i, float(PARTS[b])])

func up() -> bool:
	return _down <= 0.0

## Each frame while they lie, and after until they stand again. `fallen`: the falling move is on.
func step(dt: float, fallen: bool, who: Node3D) -> void:
	if not fallen and up():
		return
	if fallen and up():
		_slope = who.global_basis.inverse() * feel(who) if who.is_inside_tree() else Vector3.UP
		_slope = _slope.normalized()
	_down = move_toward(_down, 1.0 if fallen else 0.0, dt / (TURN_TIME if fallen else RISE_TIME))
	_lift = maxf(0.0, -lowest()) if fallen else _lift * smoothstep(0.0, 1.0, _down)
	var flat := Basis(Quaternion(Vector3.UP, _slope)) if _slope.dot(Vector3.UP) > 0.1 else Basis()
	var lean := Basis(Quaternion().slerp(flat.get_rotation_quaternion(), smoothstep(0.0, 1.0, _down)))
	_model.transform = Transform3D(lean, lean.y * _lift) * _rest

## How high the lowest part of the body is over the ground they stood on, without the lift.
func lowest() -> float:
	var least := INF
	for b: Array in _bones:
		least = minf(least, (_rest * _to_model * _pose(b[0]).origin).y - float(b[1]))
	return least if least < INF else 0.0

## Where a bone is, seen from the feet of whose it is.
func at(bone: int) -> Vector3:
	return (_model.transform * _to_model * _pose(bone)).origin

func _pose(bone: int) -> Transform3D:
	var out := Transform3D()
	while bone >= 0:
		out = _skel.get_bone_pose(bone) * out
		bone = _skel.get_bone_parent(bone)
	return out

## The slope of whatever is underfoot there, by touch.
static func feel(who: Node3D) -> Vector3:
	var space := who.get_world_3d().direct_space_state
	var at := who.global_position
	var hs: Array = []
	for d: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.BACK, Vector3.FORWARD]:
		var from := at + d * FEEL + Vector3.UP * 0.7
		var q := PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 1.6, 1)
		var own: Node = who
		while own:      # (not their own body)
			if own is CollisionObject3D:
				q.exclude = q.exclude + [own.get_rid()]
			own = own.get_parent()
		var hit := space.intersect_ray(q)
		if hit.is_empty():
			return Vector3.UP
		hs.append((hit.position as Vector3).y)
	var n := Vector3(hs[1] - hs[0], 2.0 * FEEL, hs[3] - hs[2]).normalized()
	return n if n.angle_to(Vector3.UP) < STEEPEST else Vector3.UP
