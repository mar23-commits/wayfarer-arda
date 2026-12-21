## The hobbit-holes of the Shire and Buckland (core/shire_plan.gd): each a turfed bank with a round
## door and round windows in its face, a chimney pot poking up through the grass; Bag End at the top
## of the Hill, Brandy Hall's long front under Buck Hill. Also the mill-wheel on the Water, the Party
## Tree, and the Bucklebury Ferry's raft and landing stages. The cottages are built with Bree's
## houses (world/bree.gd). Windows glow at night.
class_name Shire
extends Node3D

var hm: HeightMap
var window_mat: StandardMaterial3D
var _mats := {}
var on_ferry: Callable          # (by: Node3D, to: Vector2) -> void: carries the hero over

func setup(heights: HeightMap) -> void:
	hm = heights
	_mats["turf"] = _tex_mat("leafy_grass", 0.25, Color(0.78, 0.86, 0.62))
	_mats["earth"] = _tex_mat("brown_mud_02", 0.3, Color(0.8, 0.72, 0.6))
	_mats["stone"] = _tex_mat("stacked_stone_wall", 0.45, Color(0.85, 0.8, 0.72))
	_mats["wood"] = _tex_mat("oak_wood_planks", 0.6, Color(0.6, 0.48, 0.36))
	_mats["brass"] = _plain(Color(0.78, 0.62, 0.28), 0.8, 0.3)
	_mats["pot"] = _plain(Color(0.55, 0.32, 0.22), 0.0, 0.8)
	window_mat = StandardMaterial3D.new()
	window_mat.albedo_color = Color(0.12, 0.12, 0.1)
	window_mat.emission_enabled = true
	window_mat.emission = Color(1.0, 0.72, 0.4)
	window_mat.emission_energy_multiplier = 0.0
	for h: Dictionary in ShirePlan.holes():
		_build_hole(h)
	_build_mill_wheel()
	_build_party_tree()
	_build_ferry()

func set_night(amount: float) -> void:
	window_mat.emission_energy_multiplier = amount * 2.2

func _tex_mat(n: String, scale: float, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var p := "res://assets/textures/%s/%s" % [n, n]
	m.albedo_texture = load(p + "_diff.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(p + "_nor.jpg")
	m.roughness_texture = load(p + "_rough.jpg")
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return m

func _plain(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m

func _mesh(mesh: Mesh, mat: Material, xf: Transform3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	add_child(mi)
	return mi

func _solid(xf: Transform3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	body.transform = xf
	add_child(body)

## A disc facing +z in the frame `xf`, at `at`, radius r, thickness t.
func _disc(xf: Transform3D, at: Vector3, r: float, t: float, mat: Material) -> void:
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = t
	cm.radial_segments = 28
	_mesh(cm, mat, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at))

## One hole: the bank (the back half of a low dome, turfed), its face (earth and stone, a half
## ellipse), the round door with its frame and knob, round windows, and a chimney pot on top.
func _build_hole(h: Dictionary) -> void:
	var p: Vector2 = h.pos
	var w: float = h.width
	var big := String(h.kind) in ["brandy_hall", "town_hole"]
	var rx := w * 0.62
	var ry := 7.0 if h.kind == "brandy_hall" else (4.2 if big else 3.4)
	var rz := w * (0.55 if big else 0.95)
	var floor_y := hm.height(p.x, p.y)
	var xf := Transform3D(Basis(Vector3.UP, float(h.facing)), Vector3(p.x, floor_y - 0.15, p.y))
	# The bank: back half of an ellipsoid, sunk a little so it meets the ground everywhere.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var nt := 20
	var np := 8
	for i in nt:
		for j in np:
			var t0 := PI * i / nt
			var t1 := PI * (i + 1) / nt
			var p0 := (PI * 0.5) * j / np
			var p1 := (PI * 0.5) * (j + 1) / np
			var a := _dome(t0, p0, rx, ry, rz)
			var b := _dome(t1, p0, rx, ry, rz)
			var c := _dome(t1, p1, rx, ry, rz)
			var d := _dome(t0, p1, rx, ry, rz)
			for v in [a, b, c, a, c, d]:
				st.add_vertex(v - Vector3(0, 0.9, 0))
	st.generate_normals()
	_mesh(st.commit(), _mats["turf"], xf)
	# The face: a half ellipse of earth, with a stone front round the door.
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	face.set_normal(Vector3(0, 0, 1))
	for i in nt:
		var a0 := PI * i / nt
		var a1 := PI * (i + 1) / nt
		for v in [Vector3(0, -0.9, 0.01), Vector3(cos(a0) * rx, sin(a0) * ry - 0.9, 0.01), Vector3(cos(a1) * rx, sin(a1) * ry - 0.9, 0.01)]:
			face.add_vertex(v)
	_mesh(face.commit(), _mats["earth"], xf)
	var front_w := minf(w * 0.86, rx * 1.5)
	var front_h := minf(2.7, ry - 0.6) if not big else ry * 0.55
	var front := BoxMesh.new()
	front.size = Vector3(front_w, front_h, 0.5)
	_mesh(front, _mats["stone"], xf * Transform3D(Basis(), Vector3(0, front_h * 0.5, 0.2)))
	_solid(xf * Transform3D(Basis(), Vector3(0, ry * 0.4, -rz * 0.45)), Vector3(rx * 1.6, ry * 0.8 + 1.0, rz * 0.9))
	# Doors: round, painted, in a dark wooden frame; a brass knob (Bag End's in the very middle).
	var doors := int(h.doors)
	var door_r := 1.05 if h.kind == "bag_end" else 0.95
	for k in doors:
		var dx := 0.0 if doors == 1 else lerpf(-front_w * 0.32, front_w * 0.32, float(k) / (doors - 1))
		var dc := door_r + 0.05
		_disc(xf, Vector3(dx, dc, 0.47), door_r + 0.14, 0.08, _mats["wood"])
		_disc(xf, Vector3(dx, dc, 0.52), door_r, 0.06, _plain(h.door, 0.0, 0.55))
		var knob := SphereMesh.new()
		knob.radius = 0.08
		knob.height = 0.16
		var kx := dx if h.kind == "bag_end" else dx + door_r * 0.6
		_mesh(knob, _mats["brass"], xf * Transform3D(Basis(), Vector3(kx, dc, 0.6)))
		# A step and a little path out from the door.
		var step := BoxMesh.new()
		step.size = Vector3(1.6, 0.18, 0.8)
		_mesh(step, _mats["stone"], xf * Transform3D(Basis(), Vector3(dx, 0.1, 0.85)))
	# Round windows either side of the doors, in one row (two rows at Brandy Hall).
	var n := int(h.windows)
	var rows := 2 if h.kind == "brandy_hall" else 1
	var per := int(ceil(float(n) / rows))
	for row in rows:
		var y := 1.55 + row * 2.4
		for k in per:
			var x := lerpf(-front_w * 0.44, front_w * 0.44, (k + 0.5) / per)
			if row == 0 and doors > 0:
				var clash := false
				for dk in doors:
					var dx2 := 0.0 if doors == 1 else lerpf(-front_w * 0.32, front_w * 0.32, float(dk) / (doors - 1))
					clash = clash or absf(x - dx2) < door_r + 0.75
				if clash:
					continue
			if absf(x) > rx * 0.95 * sqrt(maxf(0.0, 1.0 - pow((y + 0.9) / ry, 2.0))):
				continue
			_disc(xf, Vector3(x, y, 0.47), 0.5, 0.06, _mats["wood"])
			_disc(xf, Vector3(x, y, 0.5), 0.42, 0.06, window_mat)
	# Chimney pots poking up through the turf.
	for k in (3 if big else 1):
		var cx := lerpf(-rx * 0.4, rx * 0.4, 0.5 if k == 0 and not big else float(k) / 2.0)
		var top := ry * sqrt(maxf(0.0, 1.0 - pow(cx / rx, 2.0) - 0.16)) - 0.9
		var pot := CylinderMesh.new()
		pot.top_radius = 0.22
		pot.bottom_radius = 0.28
		pot.height = 1.4
		_mesh(pot, _mats["pot"], xf * Transform3D(Basis(), Vector3(cx, top + 0.5, -rz * 0.4)))

static func _dome(t: float, ph: float, rx: float, ry: float, rz: float) -> Vector3:
	return Vector3(rx * cos(t) * cos(ph), ry * sin(ph), -rz * sin(t) * cos(ph))

## The mill-wheel on the Water beside Hobbiton's mill.
func _build_mill_wheel() -> void:
	for c: Dictionary in ShirePlan.cottages(hm, "hobbiton"):
		if c.kind != "mill":
			continue
		var p: Vector2 = c.pos
		var w := ShirePlan._water_bank(p, 0.0)
		var dir := (w - p).normalized()
		var at := p + dir * (float(c.size.y) * 0.5 + 0.6)
		var y := hm.height(at.x, at.y)
		var wheel := CylinderMesh.new()
		wheel.top_radius = 2.4
		wheel.bottom_radius = 2.4
		wheel.height = 0.9
		wheel.radial_segments = 20
		var side := Vector2(-dir.y, dir.x)
		var yaw := atan2(side.x, side.y)
		_mesh(wheel, _mats["wood"], Transform3D(Basis(Vector3.UP, yaw) * Basis(Vector3.RIGHT, PI * 0.5), Vector3(at.x + side.x * 2.0, y + 1.6, at.y + side.y * 2.0)))

## The Party Tree: a great old tree alone in the Party Field.
func _build_party_tree() -> void:
	var p := ShirePlan.party_tree()
	var mi := MeshInstance3D.new()
	mi.mesh = TreeFactory.build(TreeFactory.Kind.OAK, 3018, 2)
	mi.scale = Vector3.ONE * 1.7
	mi.position = Vector3(p.x, hm.height(p.x, p.y) - 0.2, p.y)
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.9
	cyl.height = 6.0
	cs.shape = cyl
	body.add_child(cs)
	body.position = mi.position + Vector3(0, 3.0, 0)
	add_child(body)

## The Bucklebury Ferry: landing stages on both banks and a flat raft at the east stage; using it
## carries the hero over to the other side.
func _build_ferry() -> void:
	var e := ShirePlan.ferry_east()
	var w := ShirePlan.ferry_west()
	var lvl := WorldLayout.BRANDYWINE_LEVEL
	for s: Vector2 in [e, w]:
		var out := (Vector2(WorldLayout.brandywine_x(s.y), s.y) - s).normalized()
		var stage := BoxMesh.new()
		stage.size = Vector3(6.0, 0.3, 3.2)
		var at := s + out * 1.5
		var y := maxf(hm.height(s.x, s.y), lvl + 0.6)
		var xf := Transform3D(Basis(Vector3.UP, atan2(out.x, out.y) + PI * 0.5), Vector3(at.x, y, at.y))
		_mesh(stage, _mats["wood"], xf)
		_solid(xf, stage.size)
		for k in [-1.0, 1.0]:
			var post := BoxMesh.new()
			post.size = Vector3(0.25, 2.2, 0.25)
			_mesh(post, _mats["wood"], xf * Transform3D(Basis(), Vector3(2.6 * k, -0.6, 1.4)))
	var raft := BoxMesh.new()
	raft.size = Vector3(4.0, 0.35, 6.5)
	var re := e + (Vector2(WorldLayout.brandywine_x(e.y), e.y) - e).normalized() * 6.0
	_mesh(raft, _mats["wood"], Transform3D(Basis(), Vector3(re.x, lvl - 0.05, re.y)))
	# A usable at each landing stage: the ferry carries the hero over to the other one.
	for s: Vector2 in [e, w]:
		var u := Usable.new()
		u.verb = "Cross"
		u.label = "on the Bucklebury Ferry"
		u.reach = 4.0
		add_child(u)
		u.global_position = Vector3(s.x, maxf(hm.height(s.x, s.y), lvl + 0.6) + 1.2, s.y)
		var to: Vector2 = w if s == e else e
		u.on_use = func(by: Node3D) -> void:
			if on_ferry.is_valid():
				on_ferry.call(by, to)
