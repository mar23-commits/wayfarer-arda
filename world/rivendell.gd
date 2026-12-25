## Rivendell: the house of Elrond on its shelf above the Loudwater's east bank, in the hidden
## valley (core: WorldLayout.RIVENDELL_*, core/rivendell_plan.gd). A long hall with a pillared porch
## facing the river, ranges and wings either side of it and behind, a second porch looking down the
## valley, stables, a smithy and a guest-house, terraces with low walls, a narrow bridge without a
## parapet over the stream, and streams falling down the valley's sides. Windows glow at night. Built in code from CC0 textures.
class_name Rivendell
extends Node3D

var hm: HeightMap
var sky: SkyRig
var _mats := {}
var _windows: Array[StandardMaterial3D] = []
var _falls: Array[StandardMaterial3D] = []
var _lamps: Array[OmniLight3D] = []

const FLOOR_Y := WorldLayout.RIVENDELL_FLOOR

func setup(heights: HeightMap, the_sky: SkyRig) -> void:
	hm = heights
	sky = the_sky
	_mats["stone"] = _tex("plastered_wall_02", 0.35, Color(0.84, 0.8, 0.72))
	_mats["dark_stone"] = _tex("stacked_stone_wall", 0.3, Color(0.92, 0.9, 0.84))
	_mats["roof"] = _tex("roof_slates_02", 0.4, Color(0.4, 0.44, 0.4))
	_mats["wood"] = _tex("oak_wood_planks", 0.5, Color(0.85, 0.78, 0.68))
	_build_house()
	_build_wings()
	_merge()
	_build_bridge()
	_build_falls()

func _tex(n: String, scale: float, tint: Color) -> StandardMaterial3D:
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

## The house's own frame: x along its front (south to north), z out toward the river (west).
static func frame() -> Transform3D:
	var h := WorldLayout.RIVENDELL_HOUSE
	var rx := WorldLayout.loudwater_x(h.y)
	var to_river := Vector2(rx - h.x, 0.0).normalized()
	var yaw := atan2(to_river.x, to_river.y)       # local +Z faces the river
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(h.x, FLOOR_Y, h.y))

func _box(local: Vector3, size: Vector3, mat: String, solid := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mats[mat] if _mats.has(mat) else null
	mi.transform = frame() * Transform3D(Basis(), local)
	add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		mi.add_child(body)
	return mi

## A pitched roof: a prism along local x, `w` long, `d` deep, rising `rise` over the walls' top.
func _roof(local: Vector3, w: float, d: float, rise: float) -> void:
	_gabled(Transform3D(Basis(Vector3.UP, PI * 0.5), local), d, w, rise)

## A roof of two slopes of slate reaching past the walls, over gables of the walls' own plaster with a
## round-headed window high in each; `at` stands at the walls' top, the ridge along its z.
func _gabled(at: Transform3D, across: float, long: float, rise: float) -> void:
	var put := func(mesh: Mesh, mat: Material, local: Transform3D) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = mat
		mi.transform = frame() * at * local
		add_child(mi)
	var gable := PrismMesh.new()
	gable.size = Vector3(across, rise, long)
	put.call(gable, _mats["stone"], Transform3D(Basis(), Vector3(0, rise * 0.5, 0)))
	var pitch := atan2(rise, across * 0.5)
	var slope := Vector2(rise, across * 0.5).length() + 0.8
	for side: float in [-1.0, 1.0]:
		var slab := BoxMesh.new()
		slab.size = Vector3(slope, 0.22, long + 1.3)
		var turn := Basis(Vector3.BACK, -side * pitch)
		put.call(slab, _mats["roof"], Transform3D(turn, Vector3(side * cos(pitch) * (slope * 0.5), rise - sin(pitch) * slope * 0.5 + 0.12, 0)))
		if rise >= 4.5:      # a carved board along the eaves, and a window in the gable
			var pane := CylinderMesh.new()
			for r: Array in [[0.75, 0.1, "dark_stone"], [0.55, 0.16, ""]]:
				pane = CylinderMesh.new()
				pane.top_radius = r[0]
				pane.bottom_radius = r[0]
				pane.height = r[1]
				pane.radial_segments = 24
				put.call(pane, _glass() if r[2] == "" else _mats[r[2]], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, rise * 0.36, side * (long * 0.5 + 0.02))))
		for end: float in [-1.0, 1.0]:      # the barge-boards
			var board := BoxMesh.new()
			board.size = Vector3(slope, 0.36, 0.12)
			put.call(board, _mats["wood"], Transform3D(turn, Vector3(side * cos(pitch) * (slope * 0.5), rise - sin(pitch) * slope * 0.5, end * (long * 0.5 + 0.66))))

var _pane: StandardMaterial3D
## The windows' glass, one for the whole house: lit at dusk.
func _glass() -> StandardMaterial3D:
	if _pane == null:
		_pane = StandardMaterial3D.new()
		_pane.albedo_color = Color(0.08, 0.07, 0.06)
		_pane.emission_enabled = true
		_pane.emission = Color(1.0, 0.72, 0.4)
		_pane.emission_energy_multiplier = 0.0
		_windows.append(_pane)
	return _pane

## Tall, narrow arched windows: dark by day, warm lamplight at night.
func _windows_on(local: Vector3, w: float, count: int, face_z: float, height: float) -> void:
	var m := _glass()
	var out := signf(face_z)
	for k in count:
		var x := -w * 0.5 + w * (k + 0.5) / count
		if RivendellPlan.DOORS.any(func(q): return absf(q[0].y - local.z - face_z) < 0.6 and absf(q[0].x - local.x - x) < 1.6):
			continue
		var c := local + Vector3(x, height, face_z)
		var mi := _box(c, Vector3(0.9, 2.2, 0.12), "", false)
		mi.material_override = m
		# The arch over it, a pale stone surround, and a sill.
		var arch := _disc(c + Vector3(0, 1.1, 0), 0.45, 0.12)
		arch.material_override = m
		var ring := _disc(c + Vector3(0, 1.1, -out * 0.02), 0.62, 0.1)
		ring.material_override = _mats["dark_stone"]
		for side: float in [-1.0, 1.0]:
			_box(c + Vector3(side * 0.56, 0, -out * 0.02), Vector3(0.22, 2.2, 0.1), "dark_stone", false)
		_box(c + Vector3(0, -1.18, out * 0.05), Vector3(1.3, 0.12, 0.26), "dark_stone", false)

## A thin disc facing along local z (an arch's round head, a ring of stone), in the house's frame.
func _disc(local: Vector3, r: float, t: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = t
	cm.radial_segments = 24
	mi.mesh = cm
	mi.transform = frame() * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), local)
	add_child(mi)
	return mi

## Dressed work on a block of walls (centre `c`, size `size`): a plinth at the foot, a string
## course at `courses` heights, and slim pilasters at the corners.
func _dress(c: Vector3, size: Vector3, courses: Array) -> void:
	var foot := c.y - size.y * 0.5
	_box(Vector3(c.x, foot + 0.3, c.z), Vector3(size.x + 0.3, 0.6, size.z + 0.3), "dark_stone", false)
	for y: float in courses:
		_box(Vector3(c.x, foot + y, c.z), Vector3(size.x + 0.16, 0.18, size.z + 0.16), "dark_stone", false)
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			_box(Vector3(c.x + cx * size.x * 0.5, c.y, c.z + cz * size.z * 0.5), Vector3(0.5, size.y, 0.5), "dark_stone", false)

func _build_house() -> void:
	# The great hall: long and high, its front to the river.
	_box(Vector3(0, 3.5, 0), Vector3(24, 7, 12), "stone")
	_dress(Vector3(0, 3.5, 0), Vector3(24, 7, 12), [6.9])
	_roof(Vector3(0, 7, 0), 24, 12, 8.0)
	# A gallery along the hall's front, over the porch: a walk with a carved rail.
	_box(Vector3(0, 6.0, 6.9), Vector3(24, 0.25, 1.8), "wood", false)
	for k in 25:
		_box(Vector3(-12.0 + k, 6.55, 7.7), Vector3(0.08, 0.85, 0.08), "wood", false)
	_box(Vector3(0, 7.0, 7.7), Vector3(24, 0.1, 0.12), "wood", false)
	# Steep gables over the porch's two ends and its middle.
	for x in [-8.0, 0.0, 8.0]:
		_roof(Vector3(x, 5.8, 8.6), 3.0, 5.4, 3.0)
	_windows_on(Vector3(0, 0, 0), 22, 7, 6.02, 3.6)
	_windows_on(Vector3(0, 0, 0), 22, 7, -6.02, 3.6)
	# The porch along its front, slender pillars under a flat roof, and the steps down.
	_box(Vector3(0, 0.15, 8.5), Vector3(24, 0.3, 5), "dark_stone")
	_box(Vector3(0, 5.6, 8.6), Vector3(24.6, 0.4, 5.4), "wood", false)
	for k in 8:
		var x := -11.0 + k * 22.0 / 7.0
		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.22
		cm.bottom_radius = 0.26
		cm.height = 5.4
		col.mesh = cm
		col.material_override = _mats["stone"]
		col.transform = frame() * Transform3D(Basis(), Vector3(x, 2.85, 10.6))
		add_child(col)
		# A carved base and a capital where it meets the porch roof.
		_box(Vector3(x, 0.45, 10.6), Vector3(0.7, 0.3, 0.7), "dark_stone", false)
		_box(Vector3(x, 5.3, 10.6), Vector3(0.62, 0.22, 0.62), "dark_stone", false)
	# A tower between the ranges at the back, slim, with a high roof: a look-out over the valley.
	_box(Vector3(27.0, 6.5, -9.0), Vector3(5, 13, 5), "stone")
	_dress(Vector3(27.0, 6.5, -9.0), Vector3(5, 13, 5), [6.5, 12.9])
	_roof(Vector3(27.0, 13.0, -9.0), 5, 5, 7.0)
	_windows_on(Vector3(27.0, 0, -9.0), 3, 2, 2.52, 9.5)
	# Terraces: a paved walk before the porch, and low walls round the shelf's river side.
	_box(Vector3(0, 0.05, 16), Vector3(40, 0.1, 10), "dark_stone", false)
	_box(Vector3(0, 0.45, 21.2), Vector3(40, 0.9, 0.5), "dark_stone")
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 20.2, 0.45, 11.5), Vector3(0.5, 0.9, 19), "dark_stone")
	# Lamps in the porch.
	for k in 3:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.75, 0.45)
		l.omni_range = 12.0
		l.light_energy = 0.0
		l.transform = frame() * Transform3D(Basis(), Vector3(-8.0 + k * 8.0, 4.6, 8.5))
		add_child(l)
		_lamps.append(l)

## The ranges, the wings and the outbuildings (RivendellPlan.HOUSE, OUTBUILDINGS), their doors, the
## porch at the south end that looks down the valley, and the low walls at the lawn's edge.
func _build_wings() -> void:
	for b: Array in RivendellPlan.HOUSE + RivendellPlan.OUTBUILDINGS:
		var at := RivendellPlan.laid(b[1])
		var size := Vector3(b[2].x, b[3], b[2].y)
		var c := Vector3(at.x, size.y * 0.5, at.y)
		var plain: bool = b[0] in ["stable", "smithy", "store"]
		_box(c - Vector3(0, 0.5, 0), size + Vector3(0, 1.0, 0), "wood" if b[0] == "stable" else "dark_stone" if plain else "stone")
		if not plain:
			_dress(c, size, [size.y - 0.1])
		var long_way := size.z > size.x      # the ridge runs along the longer side
		_ridge_roof(Vector3(at.x, size.y, at.y), size.x, size.z, float(b[4]), long_way)
		if int(b[5]) > 0:
			_windows_on(Vector3(at.x, 0, at.y), size.x - 2.0, int(b[5]), size.z * 0.5 + 0.02, 3.2)
			_windows_on(Vector3(at.x, 0, at.y), size.x - 2.0, int(b[5]), -size.z * 0.5 - 0.02, 3.2)
		if long_way:
			for side: float in [-1.0, 1.0]:
				for k in 6:
					if RivendellPlan.DOORS.any(func(q): return absf(q[0].x - at.x - side * size.x * 0.5) < 0.6 and absf(q[0].y - at.y - lerpf(-0.42, 0.42, k / 5.0) * size.z) < 2.2):
						continue
					_side_window(Vector3(at.x + side * (size.x * 0.5 + 0.02), 3.2, at.y + lerpf(-0.42, 0.42, k / 5.0) * size.z), side)
			# Dormers in the long roofs of the wings.
			for side: float in [-1.0, 1.0]:
				for k in 3:
					var z := at.y + lerpf(-0.27, 0.27, k / 2.0) * size.z
					var x := at.x + side * size.x * 0.3
					_box(Vector3(x, size.y + 1.9, z), Vector3(3.0, 2.0, 1.7), "stone", false)
					_gabled(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(x, size.y + 2.9, z)), 1.7, 3.0, 1.1)
					_side_window_small(Vector3(x + side * 1.52, size.y + 1.95, z))
		# A chimney at the ridge's end.
		if b[0] != "stable" and b[0] != "store":
			_box(Vector3(at.x + (0.0 if long_way else size.x * 0.33), size.y + float(b[4]) * 0.75, at.y + (size.z * 0.33 if long_way else 0.0)), Vector3(1.1, float(b[4]) + 1.4, 1.1), "dark_stone", false)
	for d: Array in RivendellPlan.DOORS:
		_door(_front(d[0]), float(d[1]))
	for b: Array in RivendellPlan.OUTBUILDINGS:      # (the guest-house's is one of DOORS)
		var front := _front(b[1] + Vector2(0.0, float(b[2].y) * 0.5))
		if b[0] == "stable":
			front.z = RivendellPlan.laid(b[1]).y + float(b[2].y) * 0.5
			for k in 3:
				_door(front + Vector3((k - 1) * 6.0, 0, 0), 0.0, Vector2(2.4, 2.3))
		elif b[0] != "guest-house":
			_door(front, 0.0, Vector2(2.2, 2.0) if b[0] == "smithy" else Vector2(1.3, 2.0))
	# The south porch: a floor, slim pillars and a low roof.
	var p := Vector3(RivendellPlan.PORCH[0].x, 0, RivendellPlan.PORCH[0].y)
	var s: Vector2 = RivendellPlan.PORCH[1]
	_box(p + Vector3(0, -0.1, 0), Vector3(s.x, 0.5, s.y), "dark_stone")
	_box(p + Vector3(0, 4.3, 0), Vector3(s.x + 0.6, 0.35, s.y + 0.6), "wood", false)
	_ridge_roof(p + Vector3(0, 4.45, 0), s.x, s.y, 2.2, true)
	for k in 6:
		var z := lerpf(-0.46, 0.46, k / 5.0) * s.y
		_box(p + Vector3(s.x * 0.5 - 0.35, 2.2, z), Vector3(0.34, 4.0, 0.34), "stone")
		_box(p + Vector3(s.x * 0.5 - 0.35, 0.35, z), Vector3(0.6, 0.3, 0.6), "dark_stone", false)
		_box(p + Vector3(s.x * 0.5 - 0.35, 4.05, z), Vector3(0.56, 0.2, 0.56), "dark_stone", false)
	# Low walls where the lawn ends above the river, open where the way comes up from the bridge.
	for w: Vector2 in [Vector2(-62.0, -12.0), Vector2(36.0, 64.0)]:
		# In short lengths, so the wall bends with the lawn's edge as the river does.
		var n := ceili((w.y - w.x) / 4.0)
		for k in n:
			var from := RivendellPlan.laid(Vector2(lerpf(w.x, w.y, float(k) / n), 24.6))
			var to := RivendellPlan.laid(Vector2(lerpf(w.x, w.y, (k + 1.0) / n), 24.6))
			var mid := (from + to) * 0.5
			var turn := Transform3D(Basis(Vector3.UP, -(to - from).angle()), Vector3(mid.x, 0.0, mid.y))
			var stones := _box(Vector3.ZERO, Vector3(from.distance_to(to) + 0.1, 2.1, 0.5), "dark_stone")
			stones.transform = frame() * turn * Transform3D(Basis(), Vector3(0, -0.35, 0))
			var coping := _box(Vector3.ZERO, Vector3(from.distance_to(to) + 0.2, 0.14, 0.7), "stone", false)
			coping.transform = frame() * turn * Transform3D(Basis(), Vector3(0, 0.74, 0))

func _front(p: Vector2) -> Vector3:
	var q := RivendellPlan.laid(p)
	return Vector3(q.x, 0, q.y)

## A pitched roof whose ridge runs along the front, or back from it (`deep`).
func _ridge_roof(local: Vector3, w: float, d: float, rise: float, deep: bool) -> void:
	if not deep:
		_roof(local, w, d, rise)
		return
	_gabled(Transform3D(Basis(), local), w, d, rise)

## An arched window in a wing's side wall, which faces along x.
func _side_window(c: Vector3, out: float) -> void:
	_box(c, Vector3(0.12, 2.0, 0.9), "", false).material_override = _glass()
	for q: Array in [[0.45, 0.12, 0.0, null], [0.62, 0.1, -0.02, "dark_stone"]]:
		var mi := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = q[0]
		cm.bottom_radius = q[0]
		cm.height = q[1]
		cm.radial_segments = 24
		mi.mesh = cm
		mi.material_override = _glass() if q[3] == null else _mats[q[3]]
		mi.transform = frame() * Transform3D(Basis(Vector3.BACK, PI * 0.5), c + Vector3(out * float(q[2]), 1.0, 0))
		add_child(mi)
	for side: float in [-1.0, 1.0]:
		_box(c + Vector3(-out * 0.02, 0, side * 0.56), Vector3(0.1, 2.0, 0.22), "dark_stone", false)
	_box(c + Vector3(out * 0.05, -1.08, 0), Vector3(0.26, 0.12, 1.3), "dark_stone", false)

func _side_window_small(c: Vector3) -> void:
	_box(c, Vector3(0.08, 1.2, 0.8), "", false).material_override = _glass()
	for side: float in [-1.0, 1.0]:
		_box(c + Vector3(0, 0, side * 0.46), Vector3(0.12, 1.3, 0.12), "wood", false)
		_box(c + Vector3(0, side * 0.62, 0), Vector3(0.12, 0.12, 1.0), "wood", false)

## A door of oak in a frame of dressed stone, with an arched head; `yaw` turns it from facing the river.
func _door(at: Vector3, yaw: float, size := Vector2(1.3, 2.2)) -> void:
	var turn := Transform3D(Basis(Vector3.UP, yaw), at)
	var put := func(mesh: Mesh, mat: String, local: Transform3D) -> void:
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.material_override = _mats[mat]
		mi.transform = frame() * turn * local
		add_child(mi)
	for q: Array in [["wood", size, 0.05], ["dark_stone", size + Vector2(0.5, 0.0), 0.0]]:
		var bm := BoxMesh.new()
		bm.size = Vector3(q[1].x, q[1].y, 0.1)
		put.call(bm, q[0], Transform3D(Basis(), Vector3(0, q[1].y * 0.5, q[2])))
		var cm := CylinderMesh.new()
		cm.top_radius = q[1].x * 0.5
		cm.bottom_radius = q[1].x * 0.5
		cm.height = 0.1
		cm.radial_segments = 24
		put.call(cm, q[0], Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(0, q[1].y, q[2])))
	var step := BoxMesh.new()
	step.size = Vector3(size.x + 0.8, 0.16, 0.9)
	put.call(step, "dark_stone", Transform3D(Basis(), Vector3(0, 0.04, 0.5)))

## Everything of the same stuff drawn as one mesh, so a house of hundreds of stones costs little.
func _merge() -> void:
	var by := {}
	for n: Node in get_children():
		if n is MeshInstance3D and n.material_override != null:
			if not by.has(n.material_override):
				by[n.material_override] = SurfaceTool.new()
				by[n.material_override].begin(Mesh.PRIMITIVE_TRIANGLES)
			by[n.material_override].append_from(n.mesh, 0, n.transform)
			for body: Node in n.get_children():
				n.remove_child(body)
				body.transform = n.transform
				add_child(body)
			n.free()
	for m: Material in by:
		var mi := MeshInstance3D.new()
		mi.mesh = by[m].commit()
		mi.material_override = m
		add_child(mi)

## The narrow bridge over the stream below the house: one span of stone, no parapet.
func _build_bridge() -> void:
	var z := WorldLayout.RIVENDELL_HOUSE.y + 30.0
	var rx := WorldLayout.loudwater_x(z)
	var half := WorldLayout.LOUDWATER_WIDTH * 0.5 + 6.0
	var w := Vector2(rx - half, z)
	var e := Vector2(rx + half, z)
	var y := maxf(hm.height(w.x, w.y), hm.height(e.x, e.y)) + 0.1
	var deck := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(half * 2.0 + 2.0, 0.5, 1.6)
	deck.mesh = bm
	deck.material_override = _mats["dark_stone"]
	deck.position = Vector3(rx, y - 0.25, z)
	add_child(deck)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = bm.size
	cs.shape = bs
	body.add_child(cs)
	deck.add_child(body)
	# A slender arch of stone under the deck, built from short stones along a curve.
	var n := 14
	var rise := 2.4
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var a := Vector3(rx - half + t0 * half * 2.0, y - 0.5 - rise * pow(2.0 * t0 - 1.0, 2.0), z)
		var b := Vector3(rx - half + t1 * half * 2.0, y - 0.5 - rise * pow(2.0 * t1 - 1.0, 2.0), z)
		var seg := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(a.distance_to(b) + 0.15, 0.55, 1.3)
		seg.mesh = sm
		seg.material_override = _mats["dark_stone"]
		var mid := (a + b) * 0.5
		seg.position = mid
		seg.rotation = Vector3(0.0, 0.0, atan2(b.y - a.y, b.x - a.x))
		add_child(seg)

## Streams falling down the valley's sides, white over the rock.
func _build_falls() -> void:
	for spot: Vector2 in RivendellPlan.FALLS:
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.92, 0.95, 1.0, 0.75)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(0.5, 0.55, 0.6)
		m.emission_energy_multiplier = 0.15
		m.albedo_texture = load("res://assets/textures/rocky_terrain_02/rocky_terrain_02_rough.jpg")
		m.uv1_scale = Vector3(1.0, 4.0, 1.0)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_falls.append(m)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var course := RivendellPlan.fall(hm, spot)
		var n := course.size() - 1
		var line: Array = []
		for k in n + 1:
			line.append([course[k], Vector3(0, 0, lerpf(0.8, 2.0, float(k) / n))])
		for k in n:
			var quad := [line[k][0] - line[k][1], line[k][0] + line[k][1], line[k + 1][0] + line[k + 1][1], line[k][0] - line[k][1], line[k + 1][0] + line[k + 1][1], line[k + 1][0] - line[k + 1][1]]
			var v0 := k * 0.12
			var uvs := [Vector2(0, v0), Vector2(1, v0), Vector2(1, v0 + 0.12), Vector2(0, v0), Vector2(1, v0 + 0.12), Vector2(0, v0 + 0.12)]
			for c in 6:
				st.set_uv(uvs[c])
				st.add_vertex(quad[c])
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = MeshKit.finish(st)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _process(dt: float) -> void:
	for m in _falls:
		m.uv1_offset.y -= dt * 1.2
	var hour := sky.clock.hour if sky else 12.0
	var night := 1.0 - smoothstep(6.0, 8.0, hour) + smoothstep(17.5, 19.5, hour)
	night = clampf(night, 0.0, 1.0)
	for m in _windows:
		m.emission_energy_multiplier = 2.5 * night
	for l in _lamps:
		l.light_energy = 2.2 * night
