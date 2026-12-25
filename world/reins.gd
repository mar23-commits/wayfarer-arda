## The reins: two leather lines from the bit to the rider's hands, or lying on the horse's neck when
## nobody is in the saddle. Drawn afresh each frame, since both ends move.
class_name Reins
extends MeshInstance3D

const BIT := Vector3(0.045, 0.0, 0.0)
const HALF := 0.006
const OUT := 0.15              # round the neck, not through it

var horse: Pony
var rider: Person:
	set(p):      # (whose cloak then lies over the horse: world/cloak_room.gd)
		if is_instance_valid(rider):
			rider.astride = null
		rider = p
		if rider:
			rider.astride = horse
var _line := ImmediateMesh.new()
var _skel: Skeleton3D
var _head := -1
var _neck := -1

static func on(the_horse: Pony, the_rider: Person = null) -> Reins:
	var r := Reins.new()
	r.horse = the_horse
	r.rider = the_rider
	the_horse.add_child(r)
	return r

func _ready() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	top_level = true
	global_transform = Transform3D()
	mesh = _line
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visibility_range_end = 60.0
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.17, 0.095, 0.05)
	m.roughness = 0.6
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	material_override = m
	_skel = horse._model.find_children("*", "Skeleton3D", true, false)[0]
	_head = _skel.find_bone("head")
	_neck = _skel.find_bone("neck_01")

## A corner of the horse's mouth in the world (side -1 or 1), on its own skeleton.
func _mouth(side: float) -> Vector3:
	var rest := _skel.get_bone_global_rest(_head).affine_inverse() * (Saddle.to_skeleton(_skel) * (Saddle.MOUTH * Vector3(side, 1, 1)))
	return _skel.get_global_transform_interpolated() * (_skel.get_bone_global_pose(_head) * rest)

func _process(_dt: float) -> void:
	_line.clear_surfaces()
	if not is_visible_in_tree():
		return
	_line.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for side: float in [-1.0, 1.0]:
		var from := _mouth(side)
		var to: Vector3
		var sag := 0.05
		var out := -1.0 if horse.global_basis.x.normalized().dot(from - horse.global_position) * side < 0.0 else 1.0
		if rider and is_instance_valid(rider) and rider._skel:
			var hand := rider._skel.find_bone("LeftHand" if side > 0.0 or rider.is_drawn() else "RightHand")
			to = rider._skel.get_global_transform_interpolated() * (rider._skel.get_bone_global_pose(hand) * Vector3(0, 0.07, 0))
		else:
			to = _skel.get_global_transform_interpolated() * (_skel.get_bone_global_pose(_neck).origin + (Saddle.to_skeleton(_skel).basis * Vector3(side * 0.02, 0.17, -0.02)))
			sag = 0.1
		var was := from
		for i in range(1, 9):
			var t := i / 8.0
			var p := from.lerp(to, t) + (Vector3.DOWN * sag + horse.global_basis.x.normalized() * side * OUT * out) * 4.0 * t * (1.0 - t)
			var up := Vector3.UP * HALF
			for q: Vector3 in [was + up, p + up, p - up, was + up, p - up, was - up]:
				_line.surface_set_normal(horse.global_basis.x * side)
				_line.surface_add_vertex(q)
			was = p
	_line.surface_end()
	custom_aabb = AABB(horse.global_position - Vector3(3, 1, 3), Vector3(6, 5, 6))      # (never a box as wide as the land)
