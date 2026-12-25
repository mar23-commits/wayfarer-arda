## The Midgewater, made to be walked through (core/marsh.gd): reed beds round its pools, the old
## plank way across it, Cobb Fenn's hut on stilts at its south-west edge, his three lamps on posts
## beside the planks, and midges that find the hero anywhere in the marsh off the lamps' smoke.
## Reeds and planks are made in code; wood and thatch are Poly Haven textures (CC0).
class_name Midgewater
extends Node3D

const REED_CELL := 128.0       # reed beds are drawn in squares this big, each faded out with distance
const REED_FAR := 230.0
const REED_STEP := 2.3         # one clump tried every this many metres
const PLANK := 2.4             # plank length along the way

var hm: HeightMap
var hero: Node3D
var state: QuestState
var level := 0.0
var lamps: Array[Node3D] = []
var _lights: Array[OmniLight3D] = []
var _flames: Array[MeshInstance3D] = []
var _use: Array[Usable] = []
var _midges: GPUParticles3D
var _mats := {}
var _check := 0.0
var rng := RandomNumberGenerator.new()

func setup(heights: HeightMap, the_hero: Node3D, quests: QuestState) -> void:
	hm = heights
	hero = the_hero
	state = quests
	rng.seed = 2210
	level = TerrainHeight.new().marsh_level()
	_mats["wood"] = _tex_mat("oak_wood_planks", 0.6, Color(0.82, 0.76, 0.68))
	_mats["old_wood"] = _tex_mat("oak_wood_planks", 0.6, Color(0.62, 0.58, 0.52))
	_mats["thatch"] = Roofing.thatch(Roofing.REED, 0.4)
	_mats["wall"] = _tex_mat("plastered_wall_02", 0.5, Color(0.72, 0.68, 0.6))
	_build_reeds()
	_build_way()
	_build_hut()
	for i in Marsh.lamp_count():
		_build_lamp(i)
	_build_midges()
	_refresh()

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

func _box(parent: Node3D, centre: Vector3, size: Vector3, mat: String, yaw := 0.0, solid := true, tilt := 0.0) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x * rng.randf_range(0.95, 1.0), 0.07, PLANK / 7.0 - 0.03)
	mi.mesh = bm
	mi.material_override = _mats[mat]
	mi.position = centre
	mi.rotation = Vector3(tilt, yaw, 0)
	parent.add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		mi.add_child(body)
	return mi

# ---------------------------------------------------------------- reeds
## One clump: a dozen tall blades from one root, leaning out a little, in green going to straw;
## some carry a brown seed head.
static func reed_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var r := RandomNumberGenerator.new()
	r.seed = 77
	for b in 12:
		var ang := r.randf() * TAU
		var lean := r.randf_range(0.04, 0.22)
		var h := r.randf_range(1.2, 2.1)
		var w := r.randf_range(0.012, 0.022)
		var base := Vector3(cos(ang), 0, sin(ang)) * r.randf_range(0.0, 0.12)
		var out := Vector3(cos(ang), 0, sin(ang))
		var face := Vector3(-out.z, 0, out.x)
		var segs := 4
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		for k in segs + 1:
			var t := float(k) / segs
			var c := base + out * lean * h * t * t + Vector3(0, h * t, 0)
			var half := w * (1.0 - t * 0.85)
			var l := c - face * half
			var rr := c + face * half
			if k > 0:
				var col_a := Color(0.33, 0.42, 0.2).lerp(Color(0.62, 0.56, 0.36), float(k - 1) / segs)
				var col_b := Color(0.33, 0.42, 0.2).lerp(Color(0.62, 0.56, 0.36), t)
				var n := face.cross(Vector3.UP).normalized()
				for v in [[prev_l, col_a], [prev_r, col_a], [rr, col_b], [prev_l, col_a], [rr, col_b], [l, col_b]]:
					st.set_color(v[1])
					st.set_normal(n)
					st.add_vertex(v[0])
			prev_l = l
			prev_r = rr
		if b % 3 == 0:   # a seed head: a slim brown spindle at the tip
			var tip := base + out * lean * h + Vector3(0, h, 0)
			var hc := Color(0.27, 0.18, 0.11)
			var a := tip + Vector3(0, -0.16, 0)
			for s in 4:
				var a0 := s * TAU / 4.0
				var a1 := (s + 1) * TAU / 4.0
				var p0 := a + Vector3(cos(a0) * 0.014, 0.05, sin(a0) * 0.014)
				var p1 := a + Vector3(cos(a1) * 0.014, 0.05, sin(a1) * 0.014)
				for v in [a, p0, p1, p0, tip, p1]:
					st.set_color(hc)
					st.set_normal(Vector3(cos(a0), 0, sin(a0)))
					st.add_vertex(v)
	return MeshKit.finish(st)

## Where reeds grow: in the marsh, round the edges of the pools (ground near the water's level),
## never on the plank way. Returns the clumps in one square (x, y = corner): [position, yaw, scale].
func reed_spots(corner: Vector2) -> Array:
	var out := []
	var r := RandomNumberGenerator.new()
	r.seed = hash(corner)
	var x := corner.x
	while x < corner.x + REED_CELL:
		var z := corner.y
		while z < corner.y + REED_CELL:
			var p := Vector2(x + r.randf() * REED_STEP, z + r.randf() * REED_STEP)
			z += REED_STEP
			if WorldLayout.marsh(p) < 0.12 or Marsh.way_distance(p) < Marsh.FIRM + 0.6 or p.distance_to(Marsh.hut()) < 9.0:
				continue
			var h := _ground(p)
			var d := h - level
			if d < -0.55 or d > 0.5 or r.randf() > 0.8:
				continue
			out.append([Vector3(p.x, h - 0.05, p.y), r.randf() * TAU, r.randf_range(0.75, 1.25)])
		x += REED_STEP
	return out

func _build_reeds() -> void:
	var mesh := reed_mesh()
	var mat := StandardMaterial3D.new()
	mat.vertex_color_use_as_albedo = true
	mat.vertex_color_is_srgb = true   # the colours above are picked by eye (sRGB), not linear
	mat.cull_mode = BaseMaterial3D.CULL_DISABLED
	mat.roughness = 0.85
	mesh.surface_set_material(0, mat)
	var c := WorldLayout.MIDGEWATER
	var rad := WorldLayout.MIDGEWATER_RADII
	var x0 := floorf((c.x - rad.x) / REED_CELL) * REED_CELL
	var z0 := floorf((c.y - rad.y) / REED_CELL) * REED_CELL
	var x := x0
	while x < c.x + rad.x:
		var z := z0
		while z < c.y + rad.y:
			var spots := reed_spots(Vector2(x, z))
			if not spots.is_empty():
				var mm := MultiMesh.new()
				mm.transform_format = MultiMesh.TRANSFORM_3D
				mm.mesh = mesh
				mm.instance_count = spots.size()
				for i in spots.size():
					var s: Array = spots[i]
					var b := Basis(Vector3.UP, s[1]).scaled(Vector3.ONE * float(s[2]))
					mm.set_instance_transform(i, Transform3D(b, s[0]))
				var mmi := MultiMeshInstance3D.new()
				mmi.multimesh = mm
				mmi.visibility_range_end = REED_FAR
				mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
				mmi.name = "Reeds"
				add_child(mmi)
			z += REED_CELL
		x += REED_CELL

# ---------------------------------------------------------------- the plank way
## Planks laid over the wet stretches (where the ground is near or under the water); on firmer
## tussocks the way is trodden earth. Each plank is solid, so the hero walks on it.
func _build_way() -> void:
	var w := Marsh.way()
	var body := StaticBody3D.new()
	body.name = "PlankWay"
	add_child(body)
	var mm_xf: Array[Transform3D] = []
	var size := Vector3(Marsh.WAY_HALF * 2.0, 0.08, PLANK * 0.96)
	for i in w.size() - 1:
		var a := w[i]
		var b := w[i + 1]
		var n := int(ceil(a.distance_to(b) / PLANK))
		for k in n:
			var p := a.lerp(b, (k + 0.5) / n)
			var g := _ground(p)
			if g > level + 0.25:
				continue
			var y := maxf(level + 0.14, g + 0.06)
			var yaw := atan2(b.x - a.x, b.y - a.y)
			var wob := rng.randf_range(-0.04, 0.04)
			var xf := Transform3D(Basis(Vector3.UP, yaw + wob).rotated(Vector3(cos(yaw), 0, -sin(yaw)), rng.randf_range(-0.02, 0.02)), Vector3(p.x, y, p.y))
			for j in 7:   # the cross planks the hero sees, laid side by side, none quite straight
				var off := (j - 3) * PLANK / 7.0
				var pj: Vector2 = p + Vector2(sin(yaw), cos(yaw)) * off
				var bj := Basis(Vector3.UP, yaw + rng.randf_range(-0.05, 0.05)).rotated(Vector3(cos(yaw), 0, -sin(yaw)), rng.randf_range(-0.03, 0.03))
				mm_xf.append(Transform3D(bj, Vector3(pj.x, y + rng.randf_range(-0.015, 0.015), pj.y)))
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = size
			cs.shape = bs
			cs.transform = xf
			body.add_child(cs)
			if k % 2 == 0:   # stakes driven in beside it
				for s in [-1.0, 1.0]:
					var side: Vector2 = Vector2(cos(yaw), -sin(yaw)) * (Marsh.WAY_HALF + 0.08) * s
					var sp: Vector2 = p + side
					var sg := _ground(sp)
					_box(self, Vector3(sp.x, (sg + y + 0.25) * 0.5, sp.y), Vector3(0.09, y + 0.25 - sg + 0.4, 0.09), "old_wood", yaw, false)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	var bm := BoxMesh.new()
	bm.size = Vector3(size.x * rng.randf_range(0.95, 1.0), 0.07, PLANK / 7.0 - 0.03)
	bm.material = _mats["wood"]
	mm.mesh = bm
	mm.instance_count = mm_xf.size()
	for i in mm_xf.size():
		mm.set_instance_transform(i, mm_xf[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.name = "Planks"
	add_child(mmi)

# ---------------------------------------------------------------- Cobb Fenn's hut
func _build_hut() -> void:
	var c := Marsh.hut()
	var hut := Node3D.new()
	hut.name = "FennHut"
	add_child(hut)
	var g := minf(minf(_ground(c + Vector2(-2.5, -2)), _ground(c + Vector2(2.5, -2))), minf(_ground(c + Vector2(-2.5, 2)), _ground(c + Vector2(2.5, 2))))
	var floor_y := maxf(g, level) + 0.9
	hut.position = Vector3(c.x, 0, c.y)
	var face := (Marsh.hut_faces() - c).angle()   # door toward the plank way
	hut.rotation.y = -face + PI * 0.5
	for sx in [-2.1, 2.1]:   # stilts
		for sz in [-1.7, 1.7]:
			var top := floor_y
			var bot := _ground(c + Vector2(sx, sz)) - 0.3
			_box(hut, Vector3(sx, (top + bot) * 0.5, sz), Vector3(0.16, top - bot, 0.16), "old_wood", 0.0, false)
	_box(hut, Vector3(0, floor_y, 0), Vector3(4.6, 0.14, 3.8), "wood")
	_box(hut, Vector3(0, floor_y, 2.6), Vector3(1.6, 0.1, 1.4), "wood")   # the step out front
	var wall_h := 2.1
	_box(hut, Vector3(0, floor_y + wall_h * 0.5, -1.75), Vector3(4.4, wall_h, 0.14), "wall")
	_box(hut, Vector3(-2.15, floor_y + wall_h * 0.5, 0), Vector3(0.14, wall_h, 3.6), "wall")
	_box(hut, Vector3(2.15, floor_y + wall_h * 0.5, 0), Vector3(0.14, wall_h, 3.6), "wall")
	_box(hut, Vector3(-1.4, floor_y + wall_h * 0.5, 1.75), Vector3(1.6, wall_h, 0.14), "wall")
	_box(hut, Vector3(1.4, floor_y + wall_h * 0.5, 1.75), Vector3(1.6, wall_h, 0.14), "wall")
	_box(hut, Vector3(0, floor_y + wall_h - 0.25, 1.75), Vector3(1.2, 0.5, 0.14), "wall")
	_box(hut, Vector3(0, floor_y + 0.85, 1.72), Vector3(1.0, 1.7, 0.06), "old_wood", 0.0, false)   # the door
	for s in [-1.0, 1.0]:   # thatch, steep and deep-eaved
		_box(hut, Vector3(s * 1.25, floor_y + wall_h + 0.75, 0), Vector3(3.0, 0.3, 4.6), "thatch", 0.0, true).rotation = Vector3(0, 0, s * -0.72)

## Where Cobb Fenn stands: on the step of his hut, looking out at the way.
func keeper_spot() -> Vector3:
	var c := Marsh.hut()
	var to_way := (Marsh.hut_faces() - c).normalized()
	var p := c + to_way * 3.6
	return Vector3(p.x, maxf(_ground(p), level + 0.1), p.y)

# ---------------------------------------------------------------- the lamps
func _build_lamp(i: int) -> void:
	var p := Marsh.lamp(i)
	var g := _ground(p)
	var post := Node3D.new()
	post.name = "Lamp%d" % i
	post.position = Vector3(p.x, g, p.y)
	add_child(post)
	var h := 2.6
	_box(post, Vector3(0, h * 0.5 - 0.4, 0), Vector3(0.14, h + 0.8, 0.14), "old_wood")
	_box(post, Vector3(0.3, h, 0), Vector3(0.7, 0.08, 0.08), "old_wood", 0.0, false)   # the arm
	# The lantern: an iron frame round a horn pane.
	var lantern := Node3D.new()
	lantern.position = Vector3(0.58, h - 0.3, 0)
	post.add_child(lantern)
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.2, 0.19, 0.18)
	iron.metallic = 0.8
	iron.roughness = 0.5
	_mats["iron"] = iron
	_box(lantern, Vector3(0, 0.17, 0), Vector3(0.22, 0.04, 0.22), "iron", 0.0, false)
	_box(lantern, Vector3(0, -0.17, 0), Vector3(0.22, 0.04, 0.22), "iron", 0.0, false)
	var pane := MeshInstance3D.new()
	var pb := BoxMesh.new()
	pb.size = Vector3(0.18, 0.3, 0.18)
	pane.mesh = pb
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(0.55, 0.45, 0.3, 0.75)
	glow.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.62, 0.25)
	glow.emission_energy_multiplier = 0.0
	pane.material_override = glow
	lantern.add_child(pane)
	_flames.append(pane)
	var light := OmniLight3D.new()
	light.light_color = Color(1.0, 0.7, 0.4)
	light.omni_range = 14.0
	light.light_energy = 0.0
	light.shadow_enabled = false
	lantern.add_child(light)
	_lights.append(light)
	lamps.append(post)
	var u := Usable.new()
	u.verb = "Light"
	u.label = "Cobb Fenn's lamp"
	u.position = Vector3(0.3, 1.5, 0)
	u.on_use = func(_by: Node3D) -> void:
		light_lamp(i)
	_use.append(u)

## Lights lamp i (from the keeper's tallow): its flag, and when all three burn, back to Cobb.
func light_lamp(i: int) -> void:
	if state.flags.has("lamp_%d" % i):
		return
	var effects: Array = [{"setFlag": "lamp_%d" % i}]
	var lit := Marsh.lit_from(state.flags)
	lit[i] = true
	if Marsh.next_unlit(lit) < 0:
		effects.append({"quest": "marsh_lamps", "stage": "back"})
		effects.append({"msg": "The third lamp takes, and a thin sweet smoke drifts off it over the reeds. Behind you two more lights burn along the way."})
	else:
		effects.append({"msg": "The tallow catches, and a sweet, resinous smoke curls out of the lantern. The midges thin out round you."})
	state.apply(effects)
	_refresh()

func _refresh() -> void:
	var lit := Marsh.lit_from(state.flags)
	var can_light := state.check({"quest": "marsh_lamps", "stage": "lamps"})
	for i in lamps.size():
		_lights[i].light_energy = 1.6 if lit[i] else 0.0
		(_flames[i].material_override as StandardMaterial3D).emission_energy_multiplier = 3.0 if lit[i] else 0.0
		var want: bool = can_light and not lit[i]
		if want and _use[i].get_parent() == null:
			lamps[i].add_child(_use[i])
		elif not want and _use[i].get_parent() != null:
			lamps[i].remove_child(_use[i])

# ---------------------------------------------------------------- midges
func _build_midges() -> void:
	var p := GPUParticles3D.new()
	p.amount = 240
	p.lifetime = 2.5
	p.local_coords = false
	var pm := ParticleProcessMaterial.new()
	pm.emission_shape = ParticleProcessMaterial.EMISSION_SHAPE_SPHERE
	pm.emission_sphere_radius = 1.6
	pm.gravity = Vector3.ZERO
	pm.initial_velocity_min = 0.1
	pm.initial_velocity_max = 0.6
	pm.spread = 180.0
	pm.turbulence_enabled = true
	pm.turbulence_noise_strength = 3.0
	pm.turbulence_noise_scale = 1.2
	pm.turbulence_influence_min = 0.4
	pm.turbulence_influence_max = 0.9
	pm.scale_min = 0.6
	pm.scale_max = 1.2
	p.process_material = pm
	var quad := QuadMesh.new()
	quad.size = Vector2(0.007, 0.007)
	var m := StandardMaterial3D.new()
	m.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	m.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	m.albedo_color = Color(0.06, 0.06, 0.05)
	quad.material = m
	p.draw_pass_1 = quad
	p.emitting = false
	p.name = "Midges"
	_midges = p
	add_child(p)

func _process(dt: float) -> void:
	if hero == null:
		return
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	var inside := Marsh.in_marsh(hp)
	if inside:
		state.flags["in_marsh"] = true
	else:
		state.flags.erase("in_marsh")
	var lit := Marsh.lit_from(state.flags)
	var factor := Marsh.breath_factor(hp, lit, false)
	if "fighter" in hero:
		hero.fighter.breath_env = factor
	if "ground_factor" in hero:
		hero.ground_factor = Marsh.speed_factor(hp)
	_midges.global_position = hero.global_position + Vector3(0, 1.3, 0)
	_midges.emitting = factor < 1.0
	_check -= dt
	if _check <= 0.0:
		_check = 0.5
		_refresh()
