## An inn's hanging sign: a painted picture (tools/signs/paint_signs.py) on both faces of a board in
## an iron-bound frame, hung on two short irons. One for each inn, by its name.
class_name InnSign
extends Node3D

const SEEN_WITHIN := 160.0

static var _mats := {}

static func path_for(name_: String) -> String:
	return "res://assets/textures/signs/%s.jpg" % (name_ if name_.to_lower().begins_with("the ") else "the " + name_).to_lower().replace(" ", "_")

static func painted(path: String) -> StandardMaterial3D:
	if not _mats.has(path):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load(path)
		m.roughness = 0.82
		m.metallic_specular = 0.25
		_mats[path] = m
	return _mats[path]

## A sign `wide` metres across, its middle at the node's own place, facing along +Z and -Z.
static func make(name_: String, wide: float, wood: Material) -> InnSign:
	var s := InnSign.new()
	var high := wide * 1.25
	s._part(Vector3(wide + 0.08, high + 0.08, 0.05), Vector3.ZERO, wood)
	for side: float in [-1.0, 1.0]:
		s._picture(path_for(name_), Vector2(wide, high), Vector3(0, 0, side * 0.027), 0.0 if side > 0.0 else PI)
		s._part(Vector3(0.03, 0.26, 0.03), Vector3(side * wide * 0.4, high * 0.5 + 0.16, 0), wood)
	return s

## A painted board against a wall or a post: the notices, the name over the Pony's door.
static func board(file: String, size: Vector2, wood: Material) -> InnSign:
	var s := InnSign.new()
	s._part(Vector3(size.x + 0.08, size.y + 0.08, 0.05), Vector3.ZERO, wood)
	s._picture("res://assets/textures/signs/%s.jpg" % file, size, Vector3(0, 0, 0.027), 0.0)
	return s

func _part(size: Vector3, at: Vector3, mat: Material) -> void:
	var b := BoxMesh.new()
	b.size = size
	_add(b, at, 0.0, mat)

func _picture(path: String, size: Vector2, at: Vector3, turn: float) -> void:
	var q := QuadMesh.new()
	q.size = size
	_add(q, at, turn, painted(path))

func _add(mesh: Mesh, at: Vector3, turn: float, mat: Material) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.position = at
	mi.rotation.y = turn
	mi.visibility_range_end = SEEN_WITHIN
	add_child(mi)
