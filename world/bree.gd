## Bree as seen from outside: stone houses with thatch or slate, the inn on the Road,
## the hedge and dike round the town, the West-gate and South-gate, chimney smoke and
## windows that light at dusk.
class_name Bree
extends Node3D

var hm: HeightMap
var window_mat: StandardMaterial3D
var _mats := {}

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
	var smoke_points: Array = []
	var used := {}    # roof surfaces that got any roof (an empty surface cannot be committed)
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
		# Hobbits build lower than Men: the Shire's cottages (they carry a village) have low
		# storeys, small doors and low windows.
		var hob: bool = h.has("village")
		var storey_h := 2.4 if hob else 3.0
		var wall_h: float = storey_h * h.storeys
		var xf := Transform3D(Basis(Vector3.UP, h.facing), Vector3(h.pos.x, floor_y, h.pos.y))
		var w: float = h.size.x
		var d: float = h.size.y
		var wall_st := plaster if (h.kind == "house" and rng.randf() < 0.25) else walls
		# Plinth down to the lowest ground, then the walls.
		_box(walls, xf, Vector3(0, -(floor_y - base + 0.6) * 0.5, 0), Vector3(w + 0.3, floor_y - base + 0.6, d + 0.3), 0.5)
		_box(wall_st, xf, Vector3(0, wall_h * 0.5, 0), Vector3(w, wall_h, d), 0.33)
		if h.kind == "inn":
			# Two wings running back into the hill, with an arch between them to the yard.
			_box(walls, xf, Vector3(-w * 0.5 + 4.0, wall_h * 0.5, -d * 0.5 - 9.0), Vector3(8.0, wall_h, 18.0), 0.33)
			_box(walls, xf, Vector3(w * 0.5 - 4.0, wall_h * 0.5, -d * 0.5 - 9.0), Vector3(8.0, wall_h, 18.0), 0.33)
			_gable_roof(slate, xf, Vector3(-w * 0.5 + 4.0, wall_h, -d * 0.5 - 9.0), Vector3(8.0, 0, 18.0), 3.2, true)
			_gable_roof(slate, xf, Vector3(w * 0.5 - 4.0, wall_h, -d * 0.5 - 9.0), Vector3(8.0, 0, 18.0), 3.2, true)
			# The lamp over the door and the sign on its bracket.
			_box(wood, xf, Vector3(3.0, 3.6, d * 0.5 + 0.9), Vector3(0.12, 0.12, 1.8), 1.0)
			_box(wood, xf, Vector3(3.0, 2.7, d * 0.5 + 1.6), Vector3(1.3, 1.0, 0.08), 1.0)
		if h.kind == "inn_small":
			# A Shire inn's sign, hanging from a bracket by the door.
			_box(wood, xf, Vector3(2.4, 2.9, d * 0.5 + 0.8), Vector3(0.1, 0.1, 1.6), 1.0)
			_box(wood, xf, Vector3(2.4, 2.2, d * 0.5 + 1.4), Vector3(1.1, 0.9, 0.08), 1.0)
		var roof_st := (straw if hob else thatch) if h.roof == "thatch" else slate
		used[roof_st] = true
		var pitch := (3.4 if hob else 4.2) if h.roof == "thatch" else 3.4
		_gable_roof(roof_st, xf, Vector3(0, wall_h, 0), Vector3(w, 0, d), pitch, false)
		# Chimney on one gable end.
		var cx := w * 0.5 - 1.0
		_box(walls, xf, Vector3(cx, wall_h + pitch * 0.6, -d * 0.15), Vector3(1.0, pitch * 1.3 + 1.2, 1.0), 0.5)
		if rng.randf() < 0.6 or h.kind != "house":
			smoke_points.append(xf * Vector3(cx, wall_h + pitch * 1.25 + 0.6, -d * 0.15))
		# Door and windows on the front (+Z), windows on the back too.
		var door_h := 1.75 if hob else 2.1
		_box(wood, xf, Vector3(w * TownPlan.DOOR_X, door_h * 0.5, d * 0.5 + 0.03), Vector3(1.0 if hob else 1.1, door_h, 0.08), 1.0)
		# Steps down from the door where the ground falls away in front of it.
		for st: Array in TownPlan.door_steps(hm, h):
			_box(walls, xf, st[0], st[1], 0.5)
		for s in range(h.storeys):
			var y := (1.3 if hob else 1.6) + s * storey_h
			var n := maxi(2, int(w / 3.2))
			for k in range(n):
				var x := -w * 0.5 + (k + 0.5) * w / n
				if s == 0 and absf(x + w * 0.2) < 1.2:
					continue
				_box(glass, xf, Vector3(x, y, d * 0.5 + 0.02), Vector3(0.8, 1.0, 0.06), 1.0)
				_box(wood, xf, Vector3(x, y - 0.56, d * 0.5 + 0.08), Vector3(1.0, 0.1, 0.16), 1.0)
				var back := xf * Vector3(x, y - 0.5, -d * 0.5 - 0.3)
				if k % 2 == 0 and hm.height(back.x, back.z) < back.y:   # no windows under the hill
					_box(glass, xf, Vector3(x, y, -d * 0.5 - 0.02), Vector3(0.8, 1.0, 0.06), 1.0)
	if town:
		_hedge_and_gates(wood, walls)
	var mesh := ArrayMesh.new()
	for pair in [[walls, "stone"], [plaster, "plaster"], [thatch, "thatch"], [straw, "straw"], [slate, "slate"], [wood, "wood"], [glass, "glass"]]:
		var st: SurfaceTool = pair[0]
		if st in [thatch, straw, slate] and not used.has(st) and not (town and st == slate):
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
	_mats["straw"] = _tex_mat("thatch_roof_angled", 0.3)
	(_mats["straw"] as StandardMaterial3D).albedo_color = Color(1.0, 0.86, 0.55)
	_mats["slate"] = _tex_mat("roof_slates_02", 0.4)
	_mats["wood"] = _tex_mat("oak_wood_planks", 0.6)
	window_mat = StandardMaterial3D.new()
	window_mat.albedo_color = Color(0.05, 0.05, 0.06)
	window_mat.roughness = 0.15
	window_mat.metallic_specular = 0.8
	window_mat.emission_enabled = true
	window_mat.emission = Color(1.0, 0.62, 0.28)
	window_mat.emission_energy_multiplier = 0.0
	_mats["glass"] = window_mat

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
func _gable_roof(st: SurfaceTool, xf: Transform3D, base: Vector3, size: Vector3, pitch: float, along_z: bool) -> void:
	var w := size.z if along_z else size.x
	var d := size.x if along_z else size.z
	var over := 0.5
	var hw := w * 0.5 + over
	var hd := d * 0.5 + over
	var rot := Basis(Vector3.UP, PI * 0.5) if along_z else Basis()
	var lx := Transform3D(xf.basis * rot, xf * base)
	var ridge_l := Vector3(-hw, pitch, 0)
	var ridge_r := Vector3(hw, pitch, 0)
	var drop := over * pitch / (d * 0.5)
	for side: float in [-1.0, 1.0]:
		var eave_l := Vector3(-hw, -drop, hd * side)
		var eave_r := Vector3(hw, -drop, hd * side)
		var n := (ridge_r - ridge_l).cross(eave_l - ridge_l).normalized() * -side
		var slope_len := Vector2(hd, pitch + drop).length()
		var q := [eave_l, eave_r, ridge_r, ridge_l]
		var uv := [Vector2(0, slope_len), Vector2(w, slope_len), Vector2(w, 0), Vector2(0, 0)]
		var order := [0, 2, 1, 0, 3, 2] if side > 0 else [0, 1, 2, 0, 2, 3]
		for i in order:
			st.set_normal(lx.basis * n)
			st.set_uv(uv[i] * 0.4)
			st.add_vertex(lx * q[i])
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
