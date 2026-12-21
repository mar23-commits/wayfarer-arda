## Bree as seen from outside: stone houses with thatch or slate, the inn on the Road,
## the hedge and dike round the town, the West-gate and South-gate, chimney smoke and
## windows that light at dusk.
class_name Bree
extends Node3D

var hm: HeightMap
var window_mat: StandardMaterial3D
var _mats := {}
var _filled := {}          # surfaces that got anything (an empty surface cannot be committed)
const THATCH_T := 0.38     # thatch is thick, with a rounded, heavy edge
const SLATE_T := 0.12
## Door and shutter paints, worn on old planks: oak left bare, green, red, blue, yellow.
const PAINTS := [Color(0.6, 0.46, 0.33), Color(0.36, 0.52, 0.34), Color(0.72, 0.32, 0.24), Color(0.36, 0.46, 0.62), Color(0.68, 0.58, 0.4)]

func setup(heights: HeightMap) -> void:
	hm = heights
	_make_materials()
	_build(TownPlan.houses(hm), true)
	# The villages of Bree-land (chapter 1): Archet by the Chetwood, Staddle on the hill's slope.
	for id: String in VillagePlan.VILLAGES:
		_build(VillagePlan.houses(hm, id), false)
	# The Shire's and Buckland's cottages, inns and the mill (core/shire_plan.gd).
	for id: String in ShirePlan.VILLAGES:
		_build(ShirePlan.cottages(hm, id), false)

## Builds one settlement's houses as one mesh (so each is culled on its own), solid to walk into.
func _build(house_list: Array, town: bool) -> void:
	var walls := SurfaceTool.new(); walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plaster := SurfaceTool.new(); plaster.begin(Mesh.PRIMITIVE_TRIANGLES)
	var thatch := SurfaceTool.new(); thatch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var straw := SurfaceTool.new(); straw.begin(Mesh.PRIMITIVE_TRIANGLES)   # the Shire's newer, golden thatch
	var slate := SurfaceTool.new(); slate.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := SurfaceTool.new(); wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass := SurfaceTool.new(); glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Doors and shutters are painted planks: each house picks one paint (PAINTS).
	var paints: Array = []
	for k in PAINTS.size():
		var pst := SurfaceTool.new()
		pst.begin(Mesh.PRIMITIVE_TRIANGLES)
		paints.append(pst)
	var door: SurfaceTool = paints[0]
	var pot := SurfaceTool.new(); pot.begin(Mesh.PRIMITIVE_TRIANGLES)      # chimney pots: fired clay
	var dressed := SurfaceTool.new(); dressed.begin(Mesh.PRIMITIVE_TRIANGLES)   # sills and lintels
	var dark_glass := SurfaceTool.new(); dark_glass.begin(Mesh.PRIMITIVE_TRIANGLES)   # rooms nobody is in tonight
	var smoke_points: Array = []
	_filled.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 29
	for h in house_list:
		var base := INF
		var top := -INF
		for c in TownPlan.corners(h):
			var y := hm.height(c.x, c.y)
			base = minf(base, y)
			top = maxf(top, y)
		var floor_y := TownPlan.floor_height(hm, h)
		# Hobbits build lower than Men (TownPlan.hobbit_built): low storeys, small doors, low windows.
		var hob := TownPlan.hobbit_built(h)
		var storey_h := TownPlan.storey_height(h)
		var wall_h: float = storey_h * h.storeys
		var xf := Transform3D(Basis(Vector3.UP, h.facing), Vector3(h.pos.x, floor_y, h.pos.y))
		var w: float = h.size.x
		var d: float = h.size.y
		var plastered: bool = h.kind == "house" and rng.randf() < 0.25
		door = paints[rng.randi() % PAINTS.size()]
		var wall_st := plaster if plastered else walls
		# Plinth down to the lowest ground, then the walls.
		_box(walls, xf, Vector3(0, -(floor_y - base + 0.6) * 0.5, 0), Vector3(w + 0.3, floor_y - base + 0.6, d + 0.3), 0.5)
		_box(wall_st, xf, Vector3(0, wall_h * 0.5, 0), Vector3(w, wall_h, d), 0.33)
		if plastered:
			_timber_frame(wood, xf, w, d, wall_h, storey_h, int(h.storeys))
		else:
			_quoins(walls, xf, w, d, wall_h)
		if h.kind == "inn":
			# Two wings running back into the hill, with an arch between them to the yard.
			_box(walls, xf, Vector3(-w * 0.5 + 4.0, wall_h * 0.5, -d * 0.5 - 9.0), Vector3(8.0, wall_h, 18.0), 0.33)
			_box(walls, xf, Vector3(w * 0.5 - 4.0, wall_h * 0.5, -d * 0.5 - 9.0), Vector3(8.0, wall_h, 18.0), 0.33)
			_gable_roof(slate, wood, xf, Vector3(-w * 0.5 + 4.0, wall_h, -d * 0.5 - 9.0), Vector3(8.0, 0, 18.0), 3.2, true, SLATE_T)
			_gable_roof(slate, wood, xf, Vector3(w * 0.5 - 4.0, wall_h, -d * 0.5 - 9.0), Vector3(8.0, 0, 18.0), 3.2, true, SLATE_T)
			# The lamp over the door and the sign on its bracket.
			_box(wood, xf, Vector3(3.0, 3.6, d * 0.5 + 0.9), Vector3(0.12, 0.12, 1.8), 1.0)
			_box(wood, xf, Vector3(3.0, 3.05, d * 0.5 + 0.12), Vector3(0.1, 1.2, 0.1), 1.0)
			_box(door, xf, Vector3(3.0, 2.7, d * 0.5 + 1.6), Vector3(1.3, 1.0, 0.08), 1.0)
			for k: float in [-0.55, 0.55]:
				_box(wood, xf, Vector3(3.0 + k, 3.35, d * 0.5 + 1.6), Vector3(0.03, 0.3, 0.03), 1.0)
		if h.kind == "inn_small":
			# A Shire inn's sign, hanging from a bracket by the door.
			_box(wood, xf, Vector3(2.4, 2.9, d * 0.5 + 0.8), Vector3(0.1, 0.1, 1.6), 1.0)
			_box(wood, xf, Vector3(2.4, 2.4, d * 0.5 + 0.12), Vector3(0.08, 1.1, 0.08), 1.0)   # the bracket's stay
			_box(door, xf, Vector3(2.4, 2.2, d * 0.5 + 1.4), Vector3(1.1, 0.9, 0.08), 1.0)
			for k: float in [-0.45, 0.45]:   # hung on two short chains
				_box(wood, xf, Vector3(2.4 + k, 2.75, d * 0.5 + 1.4), Vector3(0.03, 0.2, 0.03), 1.0)
		var thatched: bool = h.roof == "thatch"
		var roof_st := (straw if hob else thatch) if thatched else slate
		var pitch := (3.4 if hob else 4.2) if thatched else 3.4
		_gable_roof(roof_st, wood, xf, Vector3(0, wall_h, 0), Vector3(w, 0, d), pitch, false, THATCH_T if thatched else SLATE_T)
		# Chimney on one gable end, with a capping stone and a pot or two.
		var cx := w * 0.5 - 1.0
		var ch_h := pitch * 1.3 + 1.2
		var ch_y := wall_h + pitch * 0.6
		_box(walls, xf, Vector3(cx, ch_y, -d * 0.15), Vector3(1.0, ch_h, 1.0), 0.5)
		var ch_top := ch_y + ch_h * 0.5
		_box(walls, xf, Vector3(cx, ch_top + 0.06, -d * 0.15), Vector3(1.18, 0.12, 1.18), 0.5)
		var pots := 1 if hob or rng.randf() < 0.5 else 2
		for k in pots:
			var px := cx + (0.0 if pots == 1 else (k - 0.5) * 0.45)
			_box(pot, xf, Vector3(px, ch_top + 0.32, -d * 0.15), Vector3(0.24, 0.4, 0.24), 1.0)
		if rng.randf() < 0.6 or h.kind != "house":
			smoke_points.append(xf * Vector3(cx, ch_top + 0.8, -d * 0.15))
		# The door on the front (+Z): planks in a frame under a lintel, a stone step.
		var door_h := TownPlan.door_height(h)
		var door_w := 1.0 if hob else 1.1
		var dx := w * TownPlan.DOOR_X
		_box(door, xf, Vector3(dx, door_h * 0.5, d * 0.5 + 0.03), Vector3(door_w, door_h, 0.08), 1.0)
		for side: float in [-1.0, 1.0]:
			_box(wood, xf, Vector3(dx + side * (door_w * 0.5 + 0.06), door_h * 0.5, d * 0.5 + 0.06), Vector3(0.12, door_h, 0.14), 1.0)
		_box(dressed, xf, Vector3(dx, door_h + 0.12, d * 0.5 + 0.07), Vector3(door_w + 0.6, 0.24, 0.16), 0.5)
		_box(dressed, xf, Vector3(dx, -0.06, d * 0.5 + 0.25), Vector3(door_w + 0.4, 0.12, 0.5), 0.5)
		# Steps down from the door where the ground falls away in front of it.
		for st: Array in TownPlan.door_steps(hm, h):
			_box(walls, xf, st[0], st[1], 0.5)
		# Windows: glass behind a frame with a cross of glazing bars, a stone sill and lintel;
		# shutters on some. On the front, and on the back where the ground is below them.
		var win := Vector2(0.75, 0.9) if hob else Vector2(0.85, 1.1)
		for s in range(h.storeys):
			var y := (1.3 if hob else 1.6) + s * storey_h
			var xs := TownPlan.window_xs(h, s)
			for k in xs.size():
				var x: float = xs[k]
				_window(glass if rng.randf() < 0.65 else dark_glass, wood, dressed, door, xf, Vector3(x, y, d * 0.5), win, 1.0, rng.randf() < 0.3)
				var back := xf * Vector3(x, y - 0.5, -d * 0.5 - 0.3)
				if k % 2 == 0 and hm.height(back.x, back.z) < back.y:   # no windows under the hill
					_window(glass if rng.randf() < 0.65 else dark_glass, wood, dressed, door, xf, Vector3(x, y, -d * 0.5), win, -1.0, false)
	if town:
		_hedge_and_gates(wood, walls)
	var mesh := ArrayMesh.new()
	var pairs: Array = []
	for k in PAINTS.size():
		pairs.append([paints[k], "paint_%d" % k])
	for pair in pairs + [[walls, "stone"], [plaster, "plaster"], [thatch, "thatch"], [straw, "straw"], [slate, "slate"], [wood, "wood"], [pot, "pot"], [dressed, "dressed"], [glass, "glass"], [dark_glass, "dark_glass"]]:
		var st: SurfaceTool = pair[0]
		# An empty surface cannot be committed (nor its tangents made): skip it, whatever it is.
		if not _filled.has(st):
			continue
		st.generate_tangents()
		st.commit(mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mats[pair[1]])
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	mi.create_trimesh_collision()   # walls and roofs are solid
	Bree.add_smoke(self, smoke_points)

func _make_materials() -> void:
	_mats["stone"] = _tex_mat("stacked_stone_wall", 0.5)
	_mats["plaster"] = _tex_mat("plastered_wall_02", 0.33)
	_mats["thatch"] = _tex_mat("thatch_roof_angled", 0.3)
	(_mats["thatch"] as StandardMaterial3D).albedo_color = Color(1.05, 0.92, 0.7)   # old thatch, weathered brown, never blue-grey
	_mats["straw"] = _tex_mat("thatch_roof_angled", 0.3)
	(_mats["straw"] as StandardMaterial3D).albedo_color = Color(1.0, 0.86, 0.55)
	_mats["slate"] = _tex_mat("roof_slates_02", 0.4)
	_mats["wood"] = _tex_mat("oak_wood_planks", 0.6)
	# Old oak, dark with age (frames, beams, bargeboards); lime plaster, warm, not white.
	(_mats["wood"] as StandardMaterial3D).albedo_color = Color(0.56, 0.43, 0.31)
	(_mats["plaster"] as StandardMaterial3D).albedo_color = Color(0.93, 0.87, 0.76)
	_mats["dressed"] = _tex_mat("stacked_stone_wall", 0.5)     # sills, lintels: paler dressed stone
	(_mats["dressed"] as StandardMaterial3D).albedo_color = Color(1.25, 1.18, 1.05)
	for r: String in ["thatch", "straw", "slate"]:   # roof slabs are seen from above and below
		(_mats[r] as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	for r: String in ["thatch", "straw"]:   # straw never shines, whatever the sky
		var m := _mats[r] as StandardMaterial3D
		m.roughness_texture = null
		m.roughness = 1.0
		m.metallic_specular = 0.2
	for k in PAINTS.size():
		_mats["paint_%d" % k] = _tex_mat("oak_wood_planks", 0.6)
		(_mats["paint_%d" % k] as StandardMaterial3D).albedo_color = PAINTS[k]
	var clay := StandardMaterial3D.new()
	clay.albedo_color = Color(0.55, 0.3, 0.2)
	clay.roughness = 0.9
	_mats["pot"] = clay
	window_mat = StandardMaterial3D.new()
	window_mat.albedo_color = Color(0.05, 0.05, 0.06)
	window_mat.roughness = 0.15
	window_mat.metallic_specular = 0.8
	window_mat.emission_enabled = true
	window_mat.emission = Color(1.0, 0.62, 0.28)
	window_mat.emission_energy_multiplier = 0.0
	_mats["glass"] = window_mat
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.05, 0.06)
	dark.roughness = 0.15
	dark.metallic_specular = 0.8
	_mats["dark_glass"] = dark

func _tex_mat(n: String, _scale: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var p := "res://assets/textures/%s/%s" % [n, n]
	m.albedo_texture = load(p + "_diff.jpg")
	m.normal_enabled = true
	m.normal_texture = load(p + "_nor.jpg")
	m.roughness_texture = load(p + "_rough.jpg")
	return m

## Lit windows from dusk to dawn.
func set_night(amount: float) -> void:
	window_mat.emission_energy_multiplier = amount * 3.0

## A box in a house's local frame, UVs in metres times `uv_scale` so textures keep their size.
func _box(st: SurfaceTool, xf: Transform3D, centre: Vector3, size: Vector3, uv_scale: float) -> void:
	_filled[st] = true
	var h := size * 0.5
	var faces := [
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0), h.z, size.x, size.y],
		[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0), h.z, size.x, size.y],
		[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0), h.x, size.z, size.y],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0), h.x, size.z, size.y],
		[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1), h.y, size.x, size.z],
		[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), h.y, size.x, size.z],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var c: Vector3 = centre + n * f[3]
		var hu: float = f[4] * 0.5
		var hv: float = f[5] * 0.5
		var q := [c - u * hu - v * hv, c + u * hu - v * hv, c + u * hu + v * hv, c - u * hu + v * hv]
		var uv := [Vector2(0, f[5]), Vector2(f[4], f[5]), Vector2(f[4], 0), Vector2(0, 0)]
		for i in [0, 2, 1, 0, 3, 2]:
			st.set_normal(xf.basis * n)
			st.set_uv(uv[i] * uv_scale)
			st.add_vertex(xf * q[i])

## A pitched roof over a rectangle (ridge along local X, or along Z when `along_z`), with eaves.
## Each slope is a slab `t` thick (its edges show at the eaves and verges), a ridge runs along the
## top (a rolled ridge on thatch, ridge tiles on slate), and slate roofs get barge-boards in `trim`.
func _gable_roof(st: SurfaceTool, trim: SurfaceTool, xf: Transform3D, base: Vector3, size: Vector3, pitch: float, along_z: bool, t: float) -> void:
	_filled[st] = true
	var w := size.z if along_z else size.x
	var d := size.x if along_z else size.z
	var over := 0.5 + t * 0.5
	var hw := w * 0.5 + over * 0.6
	var hd := d * 0.5 + over
	var rot := Basis(Vector3.UP, PI * 0.5) if along_z else Basis()
	var lx := Transform3D(xf.basis * rot, xf * base)
	var drop := over * pitch / (d * 0.5)
	for side: float in [-1.0, 1.0]:
		var eave_l := Vector3(-hw, -drop, hd * side)
		var eave_r := Vector3(hw, -drop, hd * side)
		var ridge_l := Vector3(-hw, pitch, 0)
		var ridge_r := Vector3(hw, pitch, 0)
		var n := (ridge_r - ridge_l).cross(eave_l - ridge_l).normalized() * -side
		var top := [eave_l + n * t, eave_r + n * t, ridge_r + n * t, ridge_l + n * t]
		var bot := [eave_l, eave_r, ridge_r, ridge_l]
		var slope_len := Vector2(hd, pitch + drop).length()
		var uv := [Vector2(0, slope_len), Vector2(w, slope_len), Vector2(w, 0), Vector2(0, 0)]
		var up := [0, 2, 1, 0, 3, 2] if side > 0 else [0, 1, 2, 0, 2, 3]
		var down := [0, 1, 2, 0, 2, 3] if side > 0 else [0, 2, 1, 0, 3, 2]
		_quad(st, lx, top, uv, up, n, 0.4)
		_quad(st, lx, bot, uv, down, -n, 0.4)
		# The eave's edge, and the two verges.
		var out := Vector3(0, 0, side).slide(n).normalized()
		_quad(st, lx, [bot[0], bot[1], top[1], top[0]], [Vector2(0, t), Vector2(w, t), Vector2(w, 0), Vector2(0, 0)], [0, 2, 1, 0, 3, 2] if side > 0 else [0, 1, 2, 0, 2, 3], out, 0.4)
		for e: int in [0, 1]:
			var i0 := 0 if e == 0 else 1
			var i1 := 3 if e == 0 else 2
			var q := [bot[i0], bot[i1], top[i1], top[i0]]
			var en := Vector3(-1.0 if e == 0 else 1.0, 0, 0)
			var flip := (e == 0) == (side > 0)
			_quad(st, lx, q, [Vector2(0, t), Vector2(slope_len, t), Vector2(slope_len, 0), Vector2(0, 0)], [0, 1, 2, 0, 2, 3] if flip else [0, 2, 1, 0, 3, 2], en, 0.4)
	# The ridge: a square bar turned on its edge along the top.
	var rs := 0.42 if t > 0.2 else 0.22
	var ridge_xf := lx * Transform3D(Basis(Vector3.RIGHT, PI * 0.25), Vector3(0, pitch + t * 0.9, 0))
	_box(st, ridge_xf, Vector3.ZERO, Vector3(hw * 2.0 + (0.1 if t > 0.2 else 0.0), rs, rs), 0.4)
	# Barge-boards along the verges of a slate roof.
	if t < 0.2:
		for end: float in [-1.0, 1.0]:
			for side: float in [-1.0, 1.0]:
				var a := Vector3(end * (hw + 0.03), -drop - 0.12, hd * side)
				var b := Vector3(end * (hw + 0.03), pitch + t * 0.5, 0)
				var mid := (a + b) * 0.5
				var len := a.distance_to(b)
				var ang := atan2(b.y - a.y, -(b.z - a.z))
				var bxf := lx * Transform3D(Basis(Vector3.RIGHT, ang), mid)
				_box(trim, bxf, Vector3.ZERO, Vector3(0.05, 0.22, len), 1.0)
	# Gable ends, in the wall's stone.
	for end: float in [-1.0, 1.0]:
		var a := Vector3(w * 0.5 * end, 0, -d * 0.5)
		var b := Vector3(w * 0.5 * end, 0, d * 0.5)
		var c := Vector3(w * 0.5 * end, pitch, 0)
		var n := Vector3(end, 0, 0)
		var tri := [a, b, c] if end > 0 else [a, c, b]
		for v in tri:
			st.set_normal(lx.basis * n)
			st.set_uv(Vector2(v.z, -v.y) * 0.4)
			st.add_vertex(lx * v)

func _quad(st: SurfaceTool, lx: Transform3D, q: Array, uv: Array, order: Array, n: Vector3, uv_scale: float) -> void:
	for i: int in order:
		st.set_normal(lx.basis * n)
		st.set_uv((uv[i] as Vector2) * uv_scale)
		st.add_vertex(lx * (q[i] as Vector3))

## A window in a wall face at local `at` (x along the wall, y the middle, z the wall's face;
## `facing` +1 for the front, -1 for the back): dark glass set back in a wooden frame with a cross
## of glazing bars, a stone sill under it and a lintel over it, and open shutters on some.
func _window(glass: SurfaceTool, wood: SurfaceTool, stone: SurfaceTool, paint: SurfaceTool, xf: Transform3D, at: Vector3, size: Vector2, facing: float, shutters: bool) -> void:
	var z := at.z + facing * 0.02
	var fz := at.z + facing * 0.06
	_box(glass, xf, Vector3(at.x, at.y, z), Vector3(size.x, size.y, 0.04), 1.0)
	var f := 0.09
	_box(wood, xf, Vector3(at.x, at.y + size.y * 0.5 + f * 0.5, fz), Vector3(size.x + f * 2.0, f, 0.1), 1.0)
	_box(wood, xf, Vector3(at.x, at.y - size.y * 0.5 - f * 0.5, fz), Vector3(size.x + f * 2.0, f, 0.1), 1.0)
	for side: float in [-1.0, 1.0]:
		_box(wood, xf, Vector3(at.x + side * (size.x * 0.5 + f * 0.5), at.y, fz), Vector3(f, size.y, 0.1), 1.0)
	_box(wood, xf, Vector3(at.x, at.y, fz), Vector3(0.04, size.y, 0.05), 1.0)
	_box(wood, xf, Vector3(at.x, at.y + size.y * 0.1, fz), Vector3(size.x, 0.04, 0.05), 1.0)
	_box(stone, xf, Vector3(at.x, at.y - size.y * 0.5 - f - 0.05, at.z + facing * 0.1), Vector3(size.x + 0.4, 0.1, 0.22), 0.5)
	_box(stone, xf, Vector3(at.x, at.y + size.y * 0.5 + f + 0.09, at.z + facing * 0.05), Vector3(size.x + 0.5, 0.18, 0.12), 0.5)
	if shutters:
		for side: float in [-1.0, 1.0]:
			_box(paint, xf, Vector3(at.x + side * (size.x + f * 1.5) , at.y, at.z + facing * 0.05), Vector3(size.x * 0.5, size.y + f * 2.0, 0.05), 1.0)

## Timber framing on a plastered house: posts at the corners and beside the ends, a beam at the
## foot of the wall, at each floor and under the eaves, on all four sides.
func _timber_frame(wood: SurfaceTool, xf: Transform3D, w: float, d: float, wall_h: float, storey_h: float, storeys: int) -> void:
	var b := 0.2
	for face: Array in [[Vector3(0, 0, 1), w], [Vector3(0, 0, -1), w], [Vector3(1, 0, 0), d], [Vector3(-1, 0, 0), d]]:
		var n: Vector3 = face[0]
		var len: float = face[1]
		var along := Vector3(-n.z, 0, n.x)
		var off := (d if absf(n.z) > 0.5 else w) * 0.5 + 0.03
		var size_along := Vector3(absf(along.x), 0, absf(along.z))
		var thin := Vector3(absf(n.x), 0, absf(n.z)) * 0.08
		for k in storeys + 1:
			var y := clampf(k * storey_h, b * 0.5, wall_h - b * 0.5)
			_box(wood, xf, n * off + Vector3(0, y, 0), size_along * (len + 0.06) + Vector3(0, b, 0) + thin, 1.0)
		var posts := maxi(2, int(len / 2.2) + 1)
		for k in posts:
			var t := -len * 0.5 + b * 0.5 + k * (len - b) / (posts - 1)
			_box(wood, xf, n * off + along * t + Vector3(0, wall_h * 0.5, 0), size_along * b + Vector3(0, wall_h, 0) + thin, 1.0)

## Quoins: big dressed stones up the corners of a stone house, alternately long and short.
func _quoins(stone: SurfaceTool, xf: Transform3D, w: float, d: float, wall_h: float) -> void:
	var rows := int(wall_h / 0.36)
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			for r in rows:
				var long_x := r % 2 == 0
				var sx := 0.62 if long_x else 0.34
				var sz := 0.34 if long_x else 0.62
				var c := Vector3(cx * (w * 0.5 - sx * 0.5 + 0.03), r * 0.36 + 0.18, cz * (d * 0.5 - sz * 0.5 + 0.03))
				_box(stone, xf, c, Vector3(sx, 0.3, sz), 0.5)

## The thick hedge on the inner side of the dike, broken only at the two gates,
## with heavy wooden gates between stone posts.
func _hedge_and_gates(wood: SurfaceTool, stone: SurfaceTool) -> void:
	var hedge := SurfaceTool.new()
	hedge.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var steps := 900
	for k in range(steps):
		var a := TAU * k / steps
		var p := WorldLayout.TOWN_CENTRE + Vector2(cos(a), sin(a)) * WorldLayout.TOWN_RADII
		if WorldLayout.is_gate_gap(p, 6.5):
			continue
		var y := hm.height(p.x, p.y)
		for c in range(4):
			var centre := Vector3(p.x, y, p.y) + Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(0.6, 2.8), rng.randf_range(-1.0, 1.0))
			var out := Vector3(cos(a), 0.4, sin(a)).normalized()
			if rng.randf() < 0.5:
				out = -out
				out.y = -out.y
			TreeFactory._card(hedge, rng, centre, rng.randf_range(1.3, 1.9), (out + Vector3(rng.randf_range(-0.5, 0.5), 0.3, rng.randf_range(-0.5, 0.5))).normalized())
	var hm_mesh := hedge.commit()
	hm_mesh.surface_set_material(0, TreeFactory.leaf_material(TreeFactory.Kind.OAK))
	var hmi := MeshInstance3D.new()
	hmi.mesh = hm_mesh
	add_child(hmi)
	for g: Vector2 in [WorldLayout.west_gate(), WorldLayout.south_gate()]:
		var idx: int = WorldLayout.ROAD.find(g)
		var dir: Vector2 = ((WorldLayout.ROAD[idx + 1] as Vector2) - (WorldLayout.ROAD[idx - 1] as Vector2)).normalized()
		var facing := atan2(dir.x, dir.y)
		var y := hm.height(g.x, g.y)
		var xf := Transform3D(Basis(Vector3.UP, facing), Vector3(g.x, y, g.y))
		for side: float in [-1.0, 1.0]:
			_box(stone, xf, Vector3(side * 5.0, 1.8, 0), Vector3(1.2, 3.6, 1.2), 0.5)
			# Gate leaves standing open by day.
			var leaf_xf := Transform3D(xf.basis * Basis(Vector3.UP, side * 1.4), xf * Vector3(side * 4.4, 0, 0))
			_box(wood, leaf_xf, Vector3(-side * 2.1, 1.4, 0), Vector3(4.2, 2.8, 0.18), 1.0)
		_box(wood, xf, Vector3(0, 3.8, 0), Vector3(11.0, 0.4, 0.5), 1.0)

## Chimney smoke rising from each point, added under `parent` (Bree's houses, the Shire's holes).
static func add_smoke(parent: Node, points: Array) -> void:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Lit by the sun and moon like everything else, so smoke is grey by day and dark at night
	# (unshaded, it glowed white in the dark).
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var tex := NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	var fn := FastNoiseLite.new()
	fn.frequency = 0.05
	tex.noise = fn
	var grad := GradientTexture2D.new()
	grad.fill = GradientTexture2D.FILL_RADIAL
	grad.fill_from = Vector2(0.5, 0.5)
	grad.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	grad.gradient = g
	mat.albedo_texture = grad
	mat.albedo_color = Color(0.75, 0.75, 0.78, 0.35)
	var quad := QuadMesh.new()
	quad.size = Vector2(1.4, 1.4)
	quad.material = mat
	for p in points:
		var gp := GPUParticles3D.new()
		gp.amount = 14
		gp.lifetime = 7.0
		gp.preprocess = 7.0
		gp.draw_pass_1 = quad
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0.3, 1, 0.1)
		pm.spread = 8.0
		pm.initial_velocity_min = 0.5
		pm.initial_velocity_max = 0.9
		pm.gravity = Vector3(0.25, 0.08, 0.05)
		pm.scale_min = 0.8
		pm.scale_max = 1.4
		var sc := Curve.new()
		sc.add_point(Vector2(0, 0.5))
		sc.add_point(Vector2(1, 3.0))
		var sct := CurveTexture.new()
		sct.curve = sc
		pm.scale_curve = sct
		var cr := Gradient.new()
		cr.set_color(0, Color(1, 1, 1, 0.0))
		cr.add_point(0.15, Color(1, 1, 1, 0.8))
		cr.set_color(cr.get_point_count() - 1, Color(1, 1, 1, 0.0))
		var crt := GradientTexture1D.new()
		crt.gradient = cr
		pm.color_ramp = crt
		gp.process_material = pm
		gp.position = p
		gp.visibility_aabb = AABB(Vector3(-10, -2, -10), Vector3(20, 40, 20))
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(gp)
