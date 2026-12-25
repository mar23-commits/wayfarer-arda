## The outside of the barrow with the fallen door-stone (core/fallen_barrow.gd): two standing stones
## and a lintel at the foot of the mound, great capstones and heaped turf over them, the dark of the
## passage behind, and the door-stone that shut it lying fallen in the grass in front.
class_name FallenBarrowDoor
extends Node3D

var hm: HeightMap
var _mats := {}

func setup(heights: HeightMap) -> void:
	hm = heights
	# Weathered grey stone: the rock picture, greyed (its moss alone reads too dark in shadow).
	var stone := _tex_mat("dressed_stone", 0.6, Color(0.7, 0.71, 0.67))
	_mats["stone"] = stone
	_mats["turf"] = _tex_mat("leafy_grass", 0.6, Color(0.46, 0.57, 0.45))
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.01, 0.01, 0.01)
	dark.roughness = 1.0
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_mats["dark"] = dark
	_build()

func _tex_mat(n: String, scale: float, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var p := "res://assets/textures/%s/%s" % [n, n]
	m.albedo_texture = load(p + "_diff.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(p + "_nor.jpg")
	m.roughness_texture = load(p + "_rough.jpg")
	m.metallic_specular = 0.2   # earth, stone, wood and thatch do not glare against the sun
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return m

## The doorway's own frame: origin on the ground at the middle of the gap, +Z out of the door.
func frame() -> Transform3D:
	var d := FallenBarrow.door()
	return Transform3D(Basis(Vector3.UP, FallenBarrow.FACING), Vector3(d.x, hm.height(d.x, d.y), d.y))

func _block(local: Vector3, size: Vector3, mat: String, tilt := Vector3.ZERO, solid := true) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mats[mat]
	add_child(mi)
	mi.transform = frame() * Transform3D(Basis.from_euler(tilt), local)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		mi.add_child(body)

func _build() -> void:
	var gap := FallenBarrow.GAP
	var high := FallenBarrow.GAP_HIGH
	# The standing stones, rough and a little out of true, sunk into the ground.
	_block(Vector3(-(gap * 0.5 + 0.35), high * 0.5 - 0.1, 0.0), Vector3(0.7, high + 0.4, 0.75), "stone", Vector3(0.0, 0.05, 0.03))
	_block(Vector3(gap * 0.5 + 0.35, high * 0.5 - 0.1, 0.0), Vector3(0.7, high + 0.4, 0.75), "stone", Vector3(0.0, -0.04, -0.02))
	# The lintel across them, and the passage's capstones going back into the mound.
	_block(Vector3(0.0, high + 0.25, 0.0), Vector3(gap + 1.7, 0.5, 0.9), "stone", Vector3(0.0, 0.0, 0.02))
	_block(Vector3(0.1, high + 0.3, -1.1), Vector3(gap + 1.9, 0.45, 1.3), "stone", Vector3(0.03, 0.0, -0.02))
	# Drystone cheeks either side of the door, holding back the turf.
	for side in [-1.0, 1.0]:
		_block(Vector3(side * (gap * 0.5 + 1.15), 0.55, -0.4), Vector3(1.0, 1.3, 1.4), "stone", Vector3(0.0, side * 0.2, 0.0))
	# The dark of the passage, a little in from the stones.
	_block(Vector3(0.0, high * 0.5, -0.5), Vector3(gap, high, 0.1), "dark", Vector3.ZERO, false)
	_block(Vector3(0.0, high * 0.5, -0.25), Vector3(gap + 0.05, high, 0.5), "dark", Vector3.ZERO, true)
	# Heaped turf over the passage: a low dome carried up into the mound behind.
	var turf := MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 3.1
	sm.height = (high + 0.9) * 2.0
	sm.radial_segments = 24
	sm.rings = 12
	turf.mesh = sm
	turf.material_override = _mats["turf"]
	add_child(turf)
	turf.transform = frame() * Transform3D(Basis(), Vector3(0.0, 0.0, -3.3))
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	cs.shape = sm.create_convex_shape()
	body.add_child(cs)
	turf.add_child(body)
	_crown_stones()
	# The door-stone that shut it, fallen outward long ago, half sunk in the grass.
	var fs := FallenBarrow.fallen_stone()
	var f := frame()
	var local := f.affine_inverse() * Vector3(fs.x, hm.height(fs.x, fs.y), fs.y)
	_block(Vector3(local.x, 0.12, local.z), Vector3(gap + 0.3, 0.32, high + 0.2), "stone", Vector3(0.12, 0.35, 0.06))

## A ground point (x, z) in the doorway's own frame.
func f_local(p: Vector2) -> Vector3:
	return frame().affine_inverse() * Vector3(p.x, hm.height(p.x, p.y), p.y)

## A standing stone on the crown of every barrow on the downs (this one's included).
func _crown_stones() -> void:
	for crown: Dictionary in FallenBarrow.crown_stones():
		var at: Vector2 = crown.at
		var tall: float = crown.high
		var mi := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(0.8, tall, 0.55)
		mi.mesh = bm
		mi.material_override = _mats["stone"]
		mi.name = "CrownStone"
		add_child(mi)
		var lean: Vector2 = crown.lean
		mi.transform = Transform3D(Basis.from_euler(Vector3(lean.x, float(crown.yaw), lean.y)), Vector3(at.x, hm.height(at.x, at.y) + tall * 0.5 - 0.4, at.y))
		var body := StaticBody3D.new()
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = bm.size
		shape.shape = box
		body.add_child(shape)
		mi.add_child(body)
