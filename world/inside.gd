## A building's inside, built from core/inside_plan.gd deep under its house (decision: a door
## into a separate inside). Going in hides the land and lights the room by its own fire and lamps;
## going out puts you back on the step outside the front door, facing away from it.
class_name Inside
extends Node3D

signal went_in
signal went_out

var plan: Dictionary
var house: Dictionary
var hm: HeightMap
var sky: SkyRig
var outdoors: Array = []      # nodes hidden while inside (land, grass, trees, town)
var is_in := false
var _frame: Transform3D
var _mats := {}
var _fade: ColorRect

func setup(the_plan: Dictionary, the_house: Dictionary, heights: HeightMap) -> void:
	plan = the_plan
	house = the_house
	hm = heights
	_frame = InsidePlan.frame_under(house)
	transform = _frame
	_make_materials()
	_build_room()
	_build_things()
	_build_lights()
	visible = false

## A point of the room (local x, z, height y) in the world.
func world_point(local: Vector2, y := 0.0) -> Vector3:
	return _frame * Vector3(local.x, y, local.y)

## The room's facing turned into world facing (house facing convention).
func world_facing(local_facing: float) -> float:
	return local_facing + float(house.facing)

## Where you come out: on the ground a step in front of the house's door, facing away from it.
func outside_point() -> Vector3:
	if house.has("out"):
		return house.out
	var fwd := Vector2(sin(house.facing), cos(house.facing))
	var p := TownPlan.door_point(house) + fwd * 1.6
	var steps: Array = TownPlan.door_steps(hm, house)
	if not steps.is_empty():
		p += fwd * (TownPlan.STEP_TREAD * steps.size())
	return Vector3(p.x, hm.height(p.x, p.y), p.y)

func enter(hero: Hero) -> void:
	if is_in:
		return
	if not barrow():
		Sounds.play("door_open", hero.global_position + Vector3.UP)
	await _fade_to(1.0)
	set_in(true)
	var a := world_point(plan.arrive, 0.05)
	hero.global_position = a
	hero.velocity = Vector3.ZERO
	var yaw := world_facing(PI)     # facing into the room (-Z local)
	# House facing turns +Z; the hero's yaw looks along (-sin, -cos): facing f looks along +Z at yaw f + PI.
	hero.yaw = yaw + PI
	hero.body_yaw = hero.yaw
	went_in.emit()
	if not barrow():
		Sounds.play("door_close", hero.global_position + Vector3.UP)
	await _fade_to(0.0)

func leave(hero: Hero) -> void:
	if not is_in:
		return
	if not barrow():
		Sounds.play("door_open", hero.global_position + Vector3.UP)
	await _fade_to(1.0)
	set_in(false)
	hero.global_position = outside_point() + Vector3(0, 0.05, 0)
	hero.velocity = Vector3.ZERO
	hero.yaw = float(house.facing) + PI      # facing out, away from the door (house facing: +Z out)
	hero.body_yaw = hero.yaw
	went_out.emit()
	if not barrow():
		Sounds.play("door_close", hero.global_position + Vector3.UP)
	await _fade_to(0.0)

## Switches between the room and the land at once (no fade, no moving the hero).
func set_in(v: bool) -> void:
	is_in = v
	visible = v
	for n in outdoors:
		n.visible = not v
	if sky:
		sky.indoors = v
		sky.update_now()

func _fade_to(a: float) -> void:
	if _fade == null:
		var layer := CanvasLayer.new()
		layer.layer = 50
		get_tree().root.add_child(layer)
		_fade = ColorRect.new()
		_fade.color = Color(0, 0, 0, 0)
		_fade.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_fade.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(_fade)
	var tw := create_tween()
	tw.tween_property(_fade, "color:a", a, 0.35)
	await tw.finished

# ------------------------------------------------------------------ building

func _make_materials() -> void:
	_mats["floor"] = _tex_mat("oak_wood_planks", 0.5, Color(0.6, 0.55, 0.5))
	_mats["wood"] = _tex_mat("oak_wood_planks", 0.7, Color(0.55, 0.42, 0.32))
	_mats["dark"] = _tex_mat("oak_wood_planks", 0.7, Color(0.32, 0.24, 0.18))
	_mats["plaster"] = _tex_mat("plastered_wall_02", 0.33, Color(0.92, 0.86, 0.76))
	_mats["stone"] = _tex_mat("stacked_stone_wall", 0.5, Color(0.8, 0.78, 0.74))
	var soot := StandardMaterial3D.new()
	soot.albedo_color = Color(0.05, 0.04, 0.035)
	soot.roughness = 1.0
	_mats["soot"] = soot
	var glow := StandardMaterial3D.new()
	glow.albedo_color = Color(1.0, 0.75, 0.4)
	glow.emission_enabled = true
	glow.emission = Color(1.0, 0.72, 0.42)
	glow.emission_energy_multiplier = 1.6
	_mats["glow"] = glow
	if barrow():
		# Old drystone, damp and dark; the floor beaten earth; the doorway grey daylight.
		_mats["floor"] = _tex_mat("brown_mud_02", 0.5, Color(0.42, 0.38, 0.33))
		_mats["plaster"] = _tex_mat("stacked_stone_wall", 0.45, Color(0.4, 0.4, 0.38))
		_mats["stone"] = _tex_mat("rocky_terrain_02", 0.6, Color(0.46, 0.46, 0.43))
		var day := StandardMaterial3D.new()
		day.albedo_color = Color(0.75, 0.78, 0.8)
		day.emission_enabled = true
		day.emission = Color(0.78, 0.82, 0.86)
		day.emission_energy_multiplier = 1.2
		day.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		_mats["daylight"] = day
		var gold := StandardMaterial3D.new()
		gold.albedo_color = Color(0.83, 0.62, 0.24)
		gold.metallic = 1.0
		gold.roughness = 0.32
		_mats["gold"] = gold
		var cloth := StandardMaterial3D.new()
		cloth.albedo_color = Color(0.27, 0.25, 0.22)
		cloth.roughness = 1.0
		_mats["cloth"] = cloth

## A barrow, not a house: stone all round, no beams, no wooden door, no fire.
func barrow() -> bool:
	return String(plan.get("style", "")) == "barrow"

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

## A solid box in the room's space: drawn, and with collision.
func _box(centre: Vector3, size: Vector3, mat: String, solid := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mats[mat]
	mi.position = centre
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

func _build_room() -> void:
	var s: Vector3 = plan.size
	var t := 0.3     # wall thickness
	_box(Vector3(0, -t * 0.5, 0), Vector3(s.x + t * 2, t, s.z + t * 2), "floor")
	_box(Vector3(0, s.y + t * 0.5, 0), Vector3(s.x + t * 2, t, s.z + t * 2), "plaster")
	_box(Vector3(0, s.y * 0.5, -s.z * 0.5 - t * 0.5), Vector3(s.x + t * 2, s.y, t), "plaster")
	_box(Vector3(-s.x * 0.5 - t * 0.5, s.y * 0.5, 0), Vector3(t, s.y, s.z), "plaster")
	_box(Vector3(s.x * 0.5 + t * 0.5, s.y * 0.5, 0), Vector3(t, s.y, s.z), "plaster")
	# The front wall, around the door.
	var door: Vector2 = plan.door
	var ds: Vector2 = plan.door_size
	var fz := s.z * 0.5 + t * 0.5
	var left_w := door.x - ds.x * 0.5 + s.x * 0.5
	var right_w := s.x * 0.5 - (door.x + ds.x * 0.5)
	_box(Vector3(-s.x * 0.5 + left_w * 0.5 - t * 0.5, s.y * 0.5, fz), Vector3(left_w + t, s.y, t), "plaster")
	_box(Vector3(s.x * 0.5 - right_w * 0.5 + t * 0.5, s.y * 0.5, fz), Vector3(right_w + t, s.y, t), "plaster")
	_box(Vector3(door.x, (s.y + ds.y) * 0.5, fz), Vector3(ds.x, s.y - ds.y, t), "plaster")
	if barrow():
		# The doorway: grey daylight beyond the stones.
		_box(Vector3(door.x, ds.y * 0.5, fz + 0.1), Vector3(ds.x, ds.y, 0.12), "daylight")
	else:
		# The door itself, shut, in a dark oak frame; E on it goes out.
		_box(Vector3(door.x, ds.y * 0.5, fz + 0.05), Vector3(ds.x, ds.y, 0.12), "dark")
		_box(Vector3(door.x - ds.x * 0.5 - 0.08, ds.y * 0.5, fz - 0.12), Vector3(0.16, ds.y, 0.1), "wood")
		_box(Vector3(door.x + ds.x * 0.5 + 0.08, ds.y * 0.5, fz - 0.12), Vector3(0.16, ds.y, 0.1), "wood")
		_box(Vector3(door.x, ds.y + 0.08, fz - 0.12), Vector3(ds.x + 0.32, 0.16, 0.1), "wood")
	var out := Usable.new()
	out.verb = "Leave"
	out.label = plan.name
	out.position = Vector3(door.x, 1.3, fz - 0.2)
	out.reach = 2.5
	out.on_use = func(by: Node3D) -> void:
		if by is Hero:
			leave(by)
	add_child(out)
	if barrow():
		return
	# Beams across the ceiling and posts along the walls.
	var x := -s.x * 0.5 + 1.0
	while x < s.x * 0.5:
		_box(Vector3(x, s.y - 0.14, 0), Vector3(0.26, 0.28, s.z), "dark", false)
		x += 2.5
	for px in [-s.x * 0.5 + 0.12, s.x * 0.5 - 0.12]:
		for pz in [-s.z * 0.5 + 0.12, s.z * 0.5 - 0.12]:
			_box(Vector3(px, s.y * 0.5, pz), Vector3(0.24, s.y, 0.24), "dark", false)

func _build_things() -> void:
	for th: Dictionary in plan.things:
		var c := Vector3(th.at.x, float(th.size.y) * 0.5, th.at.y)
		var sz: Vector3 = th.size
		match String(th.kind):
			"hearth":
				_build_hearth(th)
			"table":
				# A heavy top on four legs (collision: the whole block, nobody walks under a table).
				_box(Vector3(c.x, sz.y - 0.04, c.z), Vector3(sz.x, 0.08, sz.z), "wood", false)
				for lx in [-1, 1]:
					for lz in [-1, 1]:
						_box(Vector3(c.x + lx * (sz.x * 0.5 - 0.1), (sz.y - 0.08) * 0.5, c.z + lz * (sz.z * 0.5 - 0.1)), Vector3(0.09, sz.y - 0.08, 0.09), "dark", false)
				_solid_only(c, sz)
			"bench":
				_box(Vector3(c.x, sz.y - 0.03, c.z), Vector3(sz.x, 0.06, sz.z), "wood", false)
				var long_x: bool = sz.x > sz.z
				for e in [-1, 1]:
					var off := Vector3(e * (sz.x * 0.5 - 0.12), 0, 0) if long_x else Vector3(0, 0, e * (sz.z * 0.5 - 0.12))
					_box(Vector3(c.x, (sz.y - 0.06) * 0.5, c.z) + off, Vector3(0.06, sz.y - 0.06, sz.z * 0.9) if long_x else Vector3(sz.x * 0.9, sz.y - 0.06, 0.06), "dark", false)
				_solid_only(c, sz)
			"barrel":
				var mi := MeshInstance3D.new()
				var cyl := CylinderMesh.new()
				cyl.top_radius = sz.x * 0.42
				cyl.bottom_radius = sz.x * 0.42
				cyl.height = sz.y
				cyl.radial_segments = 16
				mi.mesh = cyl
				mi.material_override = _mats["wood"]
				mi.position = c
				add_child(mi)
				_solid_only(c, sz)
			"bar":
				_box(c, sz, "dark")
				_box(Vector3(c.x, sz.y + 0.03, c.z), Vector3(sz.x + 0.16, 0.06, sz.z + 0.1), "wood", false)
			"shelf":
				_box(Vector3(c.x + sz.x * 0.4, sz.y * 0.5, c.z), Vector3(0.06, sz.y, sz.z), "dark")
				for i in 4:
					_box(Vector3(c.x, 0.3 + i * 0.55, c.z), Vector3(sz.x, 0.04, sz.z), "wood", false)
			"stones":
				# Great rough stones, drystone between: one block, its top uneven.
				_box(c, sz, "stone")
			"bier":
				_box(c, sz, "stone")
				# What lies on it, under rotted cloth: a long low shape. Nothing more is seen.
				_box(Vector3(c.x, sz.y + 0.12, c.z - 0.1), Vector3(sz.x * 0.62, 0.24, sz.z * 0.82), "cloth", false)
				_box(Vector3(c.x, sz.y + 0.2, c.z - sz.z * 0.36), Vector3(sz.x * 0.36, 0.22, 0.32), "cloth", false)
				if plan.has("gold"):
					_build_gold(plan.gold, sz.y)
			"chest":
				_box(c, sz, "stone")
				_box(Vector3(c.x, sz.y + 0.04, c.z), Vector3(sz.x + 0.08, 0.08, sz.z + 0.08), "stone", false)
			_:
				_box(c, sz, "wood")

## The gold on the bier: rings, a torc, a clasp, a few coins (one node, "Gold", hidden once taken).
func _build_gold(at: Vector2, top: float) -> void:
	var g := Node3D.new()
	g.name = "Gold"
	add_child(g)
	g.position = Vector3(at.x, top, at.y)
	var torc := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.09
	tm.outer_radius = 0.115
	torc.mesh = tm
	torc.material_override = _mats["gold"]
	torc.position = Vector3(0.12, 0.015, 0.05)
	g.add_child(torc)
	var rng := RandomNumberGenerator.new()
	rng.seed = 961
	for i in 9:
		var r := MeshInstance3D.new()
		if i < 4:
			var rt := TorusMesh.new()
			rt.inner_radius = 0.012
			rt.outer_radius = 0.02
			r.mesh = rt
		else:
			var cy := CylinderMesh.new()
			cy.top_radius = 0.016
			cy.bottom_radius = 0.016
			cy.height = 0.004
			r.mesh = cy
		r.material_override = _mats["gold"]
		r.position = Vector3(rng.randf_range(-0.28, 0.0), 0.006, rng.randf_range(-0.1, 0.16))
		r.rotation.y = rng.randf() * TAU
		g.add_child(r)
	var clasp := MeshInstance3D.new()
	var cm := BoxMesh.new()
	cm.size = Vector3(0.07, 0.012, 0.045)
	clasp.mesh = cm
	clasp.material_override = _mats["gold"]
	clasp.position = Vector3(-0.1, 0.006, -0.14)
	g.add_child(clasp)

func _solid_only(c: Vector3, sz: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = sz
	cs.shape = bs
	body.add_child(cs)
	body.position = c
	add_child(body)

## A great stone hearth: two cheeks, a lintel and a chimney breast to the ceiling, soot at the back.
func _build_hearth(th: Dictionary) -> void:
	var at: Vector2 = th.at
	var sz: Vector3 = th.size
	var h: float = plan.size.y
	var open_w := sz.x - 1.0
	var open_h := 1.3
	for e in [-1, 1]:
		_box(Vector3(at.x + e * (open_w * 0.5 + 0.25), open_h * 0.5, at.y), Vector3(0.5, open_h, sz.z), "stone")
	_box(Vector3(at.x, open_h + 0.2, at.y), Vector3(sz.x, 0.4, sz.z + 0.1), "stone")
	_box(Vector3(at.x, (open_h + 0.4 + h) * 0.5, at.y - 0.1), Vector3(sz.x - 0.4, h - open_h - 0.4, sz.z - 0.2), "stone")
	_box(Vector3(at.x, open_h * 0.5, at.y - sz.z * 0.5 + 0.06), Vector3(open_w, open_h, 0.1), "soot", false)
	_box(Vector3(at.x, 0.04, at.y + 0.1), Vector3(sz.x + 0.6, 0.08, sz.z + 0.6), "stone", false)
	_solid_only(Vector3(at.x, sz.y * 0.5, at.y), sz)

func _build_lights() -> void:
	if plan.has("cold"):
		# A pale cold glimmer over the bier, from nowhere, and grey day from the door.
		var cold := OmniLight3D.new()
		cold.light_color = Color(0.7, 0.8, 0.95)
		cold.light_energy = 0.55
		cold.omni_range = 5.5
		cold.position = Vector3(plan.cold.x, 1.5, plan.cold.y)
		add_child(cold)
		var day := SpotLight3D.new()
		day.light_color = Color(0.82, 0.85, 0.9)
		day.light_energy = 2.2
		day.spot_range = 10.0
		day.spot_angle = 40.0
		day.position = Vector3(plan.door.x, 1.4, plan.door.y - 0.3)
		add_child(day)       # a spot shines along its own -Z: from the door into the room
	if not plan.has("fire"):
		return
	var fire := Fire.new()
	fire.radius = 0.45
	fire.burn = 1.0e9
	fire.dps = 0.0
	add_child(fire)
	fire.position = Vector3(plan.fire.x, 0.12, plan.fire.y)
	fire._light.light_energy = 2.0       # a hearth fire in a room: softer than a fire in the open
	fire._light.omni_range = 7.0
	fire._smoke.visible = false          # the smoke goes up the chimney
	for l: Vector2 in plan.lamps:
		# A lantern hung from the beam over each table.
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.8, 0.58)
		lamp.light_energy = 1.4
		lamp.omni_range = 6.0
		lamp.omni_attenuation = 1.2
		lamp.position = Vector3(l.x, plan.size.y - 0.9, l.y)
		add_child(lamp)
		_box(lamp.position, Vector3(0.16, 0.22, 0.16), "glow", false)
		_box(lamp.position + Vector3(0, 0.45, 0), Vector3(0.02, 0.62, 0.02), "dark", false)
		# The lantern's frame: a cap and a foot, and an upright at each corner of the horn panes.
		_box(lamp.position + Vector3(0, 0.14, 0), Vector3(0.24, 0.05, 0.24), "dark", false)
		_box(lamp.position - Vector3(0, 0.13, 0), Vector3(0.22, 0.04, 0.22), "dark", false)
		for cx: float in [-1.0, 1.0]:
			for cz: float in [-1.0, 1.0]:
				_box(lamp.position + Vector3(cx * 0.095, 0, cz * 0.095), Vector3(0.025, 0.26, 0.025), "dark", false)
