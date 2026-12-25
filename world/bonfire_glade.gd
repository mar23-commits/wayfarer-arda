## The Bonfire Glade (core/old_forest.gd): a wide clearing inside the Old Forest, a little way in
## from the gate in the High Hay, where the Bucklanders once burned the trees that came at the
## Hedge. Dark old burnt ground in patches, charred logs and black stumps at its edge, the land's own
## grass over the rest. Built once at start.
class_name BonfireGlade
extends Node3D

var hm: HeightMap
var _mats := {}

func setup(heights: HeightMap) -> void:
	hm = heights
	var ash := StandardMaterial3D.new()
	ash.albedo_color = Color(0.09, 0.08, 0.07)
	ash.roughness = 1.0
	ash.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats["ash"] = ash
	_mats["burnt"] = _tex_mat("bark_brown_02", 0.8, Color(0.16, 0.13, 0.11))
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

func _ground(p: Vector2) -> float:
	return hm.height(p.x, p.y)

func _build() -> void:
	# The old burnt places: low dark patches, following the ground.
	for b: Array in OldForest.burns():
		var c: Vector2 = b[0]
		var r: float = b[1]
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		st.set_normal(Vector3.UP)
		var n := 18
		var mid := Vector3(c.x, _ground(c) + 0.1, c.y)
		for i in n:
			var a0 := TAU * i / n
			var a1 := TAU * (i + 1) / n
			var r0 := r * (0.8 + 0.2 * sin(a0 * 3.0 + c.x))
			var r1 := r * (0.8 + 0.2 * sin(a1 * 3.0 + c.x))
			var p0 := c + Vector2(cos(a0), sin(a0)) * r0
			var p1 := c + Vector2(cos(a1), sin(a1)) * r1
			st.add_vertex(mid)
			st.add_vertex(Vector3(p1.x, _ground(p1) + 0.08, p1.y))
			st.add_vertex(Vector3(p0.x, _ground(p0) + 0.08, p0.y))
		var mi := MeshInstance3D.new()
		mi.mesh = MeshKit.finish(st)
		mi.material_override = _mats["ash"]
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)
	var rng := RandomNumberGenerator.new()
	rng.seed = 1019
	var g := OldForest.glade()
	# Charred logs lying where they were dragged and burned, never on the path.
	var logs := 0
	for tries in 40:
		if logs >= 5:
			break
		var a := rng.randf() * TAU
		var p := g + Vector2(cos(a), sin(a)) * rng.randf_range(4.0, OldForest.GLADE_RADIUS - 3.0)
		if OldForest.path_distance(p) < OldForest.PATH_HALF + 2.0:
			continue
		var length := rng.randf_range(2.5, 5.0)
		_cylinder(Vector3(p.x, _ground(p) + 0.22, p.y), rng.randf_range(0.2, 0.3), length, Basis(Vector3.UP, rng.randf() * PI) * Basis(Vector3.RIGHT, PI * 0.5), "burnt", true)
		logs += 1
	# Black stumps round the edge, where the burned trees stood.
	for i in 9:
		var a := TAU * i / 9.0 + rng.randf_range(-0.2, 0.2)
		var p := g + Vector2(cos(a), sin(a)) * (OldForest.GLADE_RADIUS - rng.randf_range(0.5, 2.5))
		if OldForest.path_distance(p) < OldForest.PATH_HALF + 1.0:
			continue
		var high := rng.randf_range(0.4, 1.1)
		_cylinder(Vector3(p.x, _ground(p) + high * 0.5 - 0.05, p.y), rng.randf_range(0.3, 0.5), high, Basis(), "burnt", true)

func _cylinder(at: Vector3, r: float, length: float, basis: Basis, mat: String, solid: bool) -> void:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r * 0.85
	cm.bottom_radius = r
	cm.height = length
	cm.radial_segments = 10
	mi.mesh = cm
	mi.material_override = _mats[mat]
	mi.transform = Transform3D(basis, at)
	add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := CylinderShape3D.new()
		shape.radius = r
		shape.height = length
		cs.shape = shape
		body.add_child(cs)
		mi.add_child(body)
