## A building's inside, built from core/inside_plan.gd deep under its house (decision: a door
## into a separate inside). Going in hides the land and lights the room by its own fire and lamps;
## going out puts you back on the step outside the front door, facing away from it.
class_name Inside
extends Node3D

const LIVED_IN := ["home", "hole", "inn"]      # built by _build_home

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
var _day_lights: Array[Light3D] = []

func setup(the_plan: Dictionary, the_house: Dictionary, heights: HeightMap) -> void:
	plan = the_plan
	house = the_house
	hm = heights
	_frame = InsidePlan.frame_under(house)
	transform = _frame
	_make_materials()
	if String(plan.get("style", "")) in LIVED_IN:
		_build_home()
	else:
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
	_set_day()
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
	_mats["ceiling"] = _tex_mat("oak_wood_planks", 0.6, Color(0.62, 0.5, 0.4))
	if String(plan.get("style", "")) in LIVED_IN:
		_mats["floor"] = _tex_mat("oak_wood_planks", 0.5, Color(0.7, 0.54, 0.41))
		_mats["ceiling"] = _tex_mat("oak_wood_planks", 0.6, Color(0.8, 0.6, 0.44))
		var tone := RandomNumberGenerator.new()
		tone.seed = int(plan.seed)
		var paint: Color = [Color(0.92, 0.87, 0.77), Color(0.9, 0.82, 0.66), Color(0.86, 0.85, 0.79), Color(0.88, 0.78, 0.68)][tone.randi() % 4]
		_mats["plaster"] = _tex_mat("plastered_wall_02", 0.33, paint)
		var pane := StandardMaterial3D.new()
		pane.emission_enabled = true
		pane.roughness = 0.25
		_mats["pane"] = pane
		_mats["curtain"] = Furniture.cloth(Furniture.DYES[tone.randi() % Furniture.DYES.size()]).duplicate()
		(_mats["curtain"] as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
		if plan.style == "hole":
			_mats["door"] = _tex_mat("oak_wood_planks", 0.7, [Color(0.4, 0.72, 0.36), Color(0.9, 0.62, 0.22), Color(0.34, 0.52, 0.72), Color(0.8, 0.3, 0.2)][tone.randi() % 4])
			var brass := StandardMaterial3D.new()
			brass.albedo_color = Color(0.78, 0.58, 0.28)
			brass.metallic = 1.0
			brass.roughness = 0.35
			_mats["brass"] = brass
	if barrow():
		# Old drystone, damp and dark; the floor beaten earth; the doorway grey daylight.
		_mats["floor"] = _tex_mat("brown_mud_02", 0.5, Color(0.42, 0.38, 0.33))
		_mats["plaster"] = _tex_mat("stacked_stone_wall", 0.45, Color(0.4, 0.4, 0.38))
		_mats["stone"] = _tex_mat("dressed_stone", 0.6, Color(0.5, 0.5, 0.47))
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
	m.metallic_specular = 0.2   # earth, stone, wood and thatch do not glare against the sun
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return m

## A solid box in the room's space: drawn, and with collision.
func _box(centre: Vector3, size: Vector3, mat: String, solid := true, on: Node3D = self) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mats[mat]
	mi.position = centre
	on.add_child(mi)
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
			"bar":
				_box(c, sz, "dark")
				_box(Vector3(c.x, sz.y + 0.03, c.z), Vector3(sz.x + 0.16, 0.06, sz.z + 0.1), "wood", false)
				# Its front in panels, a foot-rail, and what stands on it: mugs, jugs, a cask on its side.
				for i in int(sz.z / 0.8) + 1:
					_box(Vector3(c.x - sz.x * 0.5 - 0.02, sz.y * 0.5, c.z - sz.z * 0.5 + i * sz.z / int(sz.z / 0.8)), Vector3(0.05, sz.y, 0.09), "wood", false)
				for y: float in [0.1, sz.y - 0.08]:
					_box(Vector3(c.x - sz.x * 0.5 - 0.02, y, c.z), Vector3(0.05, 0.12, sz.z), "wood", false)
				for i in 9:
					var on_it: Node3D
					if i % 4 == 3:
						on_it = Furniture.fitted("jug", Vector3.ZERO, 0.26)
					else:
						on_it = MeshInstance3D.new()
						(on_it as MeshInstance3D).mesh = WorkThings.mesh("mug")
					on_it.position = Vector3(c.x + 0.12 * sin(i * 2.3), sz.y + (0.06 if i % 4 == 3 else 0.13), c.z - sz.z * 0.42 + i * 0.32 + 0.1 * sin(i * 5.1))
					on_it.rotation.y = i * 1.9
					add_child(on_it)
				var cask := Furniture.fitted("barrel", Vector3(0.42, 0.5, 0.42))
				cask.rotation = Vector3(0, 0, PI * 0.5)
				cask.position = Vector3(c.x + 0.25, sz.y + 0.27, c.z + sz.z * 0.42)
				add_child(cask)
			"broom", "wall_shelf":      # (against the wall, out of the way)
				_furnish(th)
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
			"stone_chest":
				_box(c, sz, "stone")
				_box(Vector3(c.x, sz.y + 0.04, c.z), Vector3(sz.x + 0.08, 0.08, sz.z + 0.08), "stone", false)
			_:
				_furnish(th)
				_solid_only(c, sz)

func _furnish(th: Dictionary) -> void:
	var n := Furniture.make(th)
	n.position = Vector3(th.at.x, 0.0, th.at.y)
	n.rotation.y = float(th.get("turn", 0.0))
	add_child(n)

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

## A great stone hearth: two cheeks, a lintel and a chimney breast to the ceiling, soot at the back,
## and over a cottage's fire a black pot hung from an iron bar.
func _build_hearth(th: Dictionary) -> void:
	var sz: Vector3 = th.size
	_solid_only(Vector3(th.at.x, sz.y * 0.5, th.at.y), sz)
	var turn := float(th.get("turn", 0.0))
	if absf(sin(turn)) > 0.7:
		sz = Vector3(sz.z, sz.y, sz.x)
	var on := Node3D.new()
	on.position = Vector3(th.at.x, 0.0, th.at.y)
	on.rotation.y = turn
	add_child(on)
	var h: float = plan.size.y
	var cheek := 0.5 if sz.x > 2.5 else 0.32
	var open_w := sz.x - cheek * 2.0
	var open_h := 1.3 if sz.x > 2.5 else 1.1
	for e in [-1, 1]:
		_box(Vector3(e * (open_w + cheek) * 0.5, open_h * 0.5, 0), Vector3(cheek, open_h, sz.z), "stone", false, on)
	_box(Vector3(0, open_h + 0.1, 0.02), Vector3(sz.x + 0.1, 0.2, sz.z + 0.08), "dark", false, on)      # an oak lintel
	_box(Vector3(0, open_h + 0.225, 0.04), Vector3(sz.x + 0.2, 0.05, sz.z + 0.2), "wood", false, on)      # and the shelf over it
	_box(Vector3(0, (open_h + 0.25 + h) * 0.5, -0.1), Vector3(sz.x - 0.3, h - open_h - 0.25, sz.z - 0.2), "stone", false, on)
	_box(Vector3(0, open_h * 0.5, -sz.z * 0.5 + 0.06), Vector3(open_w, open_h, 0.1), "soot", false, on)
	_box(Vector3(0, 0.03, 0.22), Vector3(sz.x + 0.3, 0.06, sz.z + 0.45), "stone", false, on)
	if th.get("pot", false):
		_box(Vector3(0, open_h - 0.12, 0), Vector3(open_w, 0.03, 0.03), "soot", false, on)
		_box(Vector3(0, open_h - 0.22, 0), Vector3(0.014, 0.2, 0.014), "soot", false, on)
		var pot := Furniture.fitted("cauldron", Vector3(0.34, 0.32, 0.34) * (0.9 if sz.x < 1.8 else 1.0))
		pot.position = Vector3(0, open_h - 0.62, 0)
		on.add_child(pot)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.get("seed", 5))
	var top := open_h + 0.25
	for i in 3:
		var kind: String = ["jug", "candlestick", "pot", "bowl", "plate"][rng.randi() % 5]
		var small := Furniture.fitted(kind, Vector3.ZERO, 0.2 if kind != "plate" else 0.0)
		small.position = Vector3((i - 1) * sz.x * 0.33 + rng.randf_range(-0.08, 0.08), top, sz.z * 0.5 - 0.02)
		on.add_child(small)

# ------------------------------------------------------------------ homes

## The room of a house or a hobbit-hole (core/home_plan.gd): plastered walls between oak posts under
## a beamed ceiling, or a round-roofed hall panelled in wood; windows that let the day in; a rug,
## and herbs, onions and hams hung up to dry.
func _build_home() -> void:
	var s: Vector3 = plan.size
	var hole: bool = plan.style == "hole"
	var t := 0.3
	var hw := s.x * 0.5
	var hd := s.z * 0.5
	var door: Vector2 = plan.door
	var ds: Vector2 = plan.door_size
	var win: Vector2 = plan.window_size
	_box(Vector3(0, -t * 0.5, 0), Vector3(s.x + t * 2, t, s.z + t * 2), "floor")
	_box(Vector3(0, s.y + 0.4 if hole else s.y + t * 0.5, 0), Vector3(s.x + t * 2, t, s.z + t * 2), "ceiling")
	_box(Vector3(0, s.y * 0.5, -hd - t * 0.5), Vector3(s.x + t * 2, s.y + (0.8 if hole else 0.0), t), "plaster")
	for e: float in [-1.0, 1.0]:
		_box(Vector3(e * (hw + t * 0.5), s.y * 0.5, 0), Vector3(t, s.y, s.z), "plaster")
	# The front wall, cut for the door and each window: [x, half width, foot, head].
	var fz := hd + t * 0.5
	if hole:
		_box(Vector3(0, s.y * 0.5, fz), Vector3(s.x + t * 2, s.y + 0.8, t), "plaster")
	else:
		var cuts: Array = [[door.x, ds.x * 0.5, 0.0, ds.y]]
		for w: Vector2 in plan.windows:
			cuts.append([w.x, win.x * 0.5, w.y - win.y * 0.5, w.y + win.y * 0.5])
		cuts.sort_custom(func(a, b): return a[0] < b[0])
		var x := -hw - t
		for c: Array in cuts + [[hw + t, 0.0, 0.0, 0.0]]:
			var to: float = c[0] - c[1]
			_box(Vector3((x + to) * 0.5, s.y * 0.5, fz), Vector3(to - x, s.y, t), "plaster")
			x = c[0] + c[1]
			if c[1] > 0.0:
				_box(Vector3(c[0], (s.y + float(c[3])) * 0.5, fz), Vector3(c[1] * 2.0, s.y - float(c[3]), t), "plaster")
				if c[2] > 0.0:
					_box(Vector3(c[0], float(c[2]) * 0.5, fz), Vector3(c[1] * 2.0, c[2], t), "plaster")
	if hole:
		_vault()
		_round_things()
	else:
		_box(Vector3(door.x, ds.y * 0.5, fz + 0.05), Vector3(ds.x, ds.y, 0.1), "dark")
		for i in 5:      # its boards, and two iron straps
			_box(Vector3(door.x + (i - 2) * ds.x * 0.2, ds.y * 0.5, fz - 0.01), Vector3(ds.x * 0.19, ds.y, 0.04), "wood", false)
		for y: float in [0.4, ds.y - 0.35]:
			_box(Vector3(door.x - 0.1, y, fz - 0.035), Vector3(ds.x * 0.75, 0.06, 0.02), "soot", false)
		_box(Vector3(door.x + ds.x * 0.36, ds.y * 0.5, fz - 0.05), Vector3(0.03, 0.16, 0.05), "soot", false)
		for e: float in [-1.0, 1.0]:
			_box(Vector3(door.x + e * (ds.x * 0.5 + 0.07), ds.y * 0.5, hd - 0.02), Vector3(0.14, ds.y, 0.08), "dark", false)
		_box(Vector3(door.x, ds.y + 0.08, hd - 0.02), Vector3(ds.x + 0.3, 0.16, 0.08), "dark", false)
		for w: Vector2 in plan.windows:
			_box(Vector3(w.x, w.y, fz + 0.06), Vector3(win.x, win.y, 0.04), "pane", false)
			for k in 3:      # leaded in small panes
				_box(Vector3(w.x + (k - 1) * win.x * 0.27, w.y, fz + 0.03), Vector3(0.03 if k == 1 else 0.012, win.y, 0.03), "dark", false)
				_box(Vector3(w.x, w.y + (k - 1) * win.y * 0.27, fz + 0.03), Vector3(win.x, 0.012 if k != 1 else 0.03, 0.03), "dark", false)
			_box(Vector3(w.x, w.y - win.y * 0.5 - 0.03, hd - 0.03), Vector3(win.x + 0.24, 0.06, 0.2), "wood", false)
			_box(Vector3(w.x, w.y + win.y * 0.5 + 0.06, hd - 0.02), Vector3(win.x + 0.24, 0.12, 0.08), "dark", false)
			for e: float in [-1.0, 1.0]:
				_box(Vector3(w.x + e * (win.x * 0.5 + 0.05), w.y, hd - 0.02), Vector3(0.1, win.y, 0.08), "dark", false)
				_curtain(Vector3(w.x + e * (win.x * 0.5 - 0.02), w.y + win.y * 0.5 + 0.04, hd - 0.1), win.y + 0.12)
		# The frame of the house shows inside: posts in the walls, a rail, beams and joists above.
		var n := maxi(2, int(s.z / 1.7))
		for i in n + 1:
			var z := lerpf(-hd + 0.1, hd - 0.1, float(i) / n)
			for e: float in [-1.0, 1.0]:
				_box(Vector3(e * (hw - 0.03), s.y * 0.5, z), Vector3(0.1, s.y, 0.18), "dark", false)
		var m := maxi(2, int(s.x / 2.0))
		for i in m + 1:
			var bx := lerpf(-hw + 0.1, hw - 0.1, float(i) / m)
			_box(Vector3(bx, s.y * 0.5, -hd + 0.03), Vector3(0.18, s.y, 0.1), "dark", false)
			_box(Vector3(bx, s.y - 0.1, 0), Vector3(0.2, 0.2, s.z), "dark", false)
		var j := int(s.z / 0.55)
		for i in j:
			_box(Vector3(0, s.y - 0.03, -hd + (i + 0.5) * s.z / j), Vector3(s.x, 0.07, 0.09), "dark", false)
	for e: float in [-1.0, 1.0]:      # a board along the foot of the walls
		_box(Vector3(e * (hw - 0.012), 0.07, 0), Vector3(0.03, 0.14, s.z), "dark", false)
	_box(Vector3(0, 0.07, -hd + 0.012), Vector3(s.x, 0.14, 0.03), "dark", false)
	_rug()
	# What hangs from the beams between the hearth and the back wall.
	var rng := RandomNumberGenerator.new()
	rng.seed = int(plan.seed)
	for i in 4 if hole else 6 if plan.style == "home" else 14:
		var mi := MeshInstance3D.new()
		mi.mesh = Furniture.own(["herb_bunch", "onions", "ham", "herb_bunch"][rng.randi() % 4])
		mi.position = Vector3(hw - 1.1 - 0.02 * i, s.y - (0.17 if not hole else 0.42), -hd + 0.5 + i * 0.27)
		mi.rotation.y = rng.randf() * TAU
		mi.scale = Vector3.ONE * (0.85 if plan.get("small", false) else 1.0)
		add_child(mi)
	_way_out(Vector3(door.x, 1.2, hd - 0.05))

func _way_out(at: Vector3) -> void:
	var out := Usable.new()
	out.verb = "Leave"
	out.label = plan.name
	out.position = at
	out.reach = 2.2
	out.on_use = func(by: Node3D) -> void:
		if by is Hero:
			leave(by)
	add_child(out)

## Half a plain woollen curtain, hung in folds.
func _curtain(top: Vector3, long: float) -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const N := 14
	for i in N + 1:
		var u := float(i) / N
		for k in 2:
			st.set_uv(Vector2(u, k))
			st.add_vertex(top + Vector3((u - 0.5) * (0.26 + 0.05 * k), -long * k, 0.022 * sin(u * 24.0) * (0.7 + 0.5 * k)))
	for i in N:
		for v: int in [i * 2, i * 2 + 2, i * 2 + 1, i * 2 + 2, i * 2 + 3, i * 2 + 1]:
			st.add_index(v)
	st.generate_normals()
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.finish(st)
	mi.material_override = _mats["curtain"]
	add_child(mi)

## A woven rug: a border and stripes of the country's dyes.
func _rug() -> void:
	var at: Vector2 = plan.rug[0]
	var size: Vector2 = plan.rug[1]
	var dye := int(plan.rug[2])
	var bands := [[1.0, dye], [0.9, 4], [0.84, dye], [0.5, dye + 1], [0.42, 4], [0.36, dye + 1], [0.12, 4]]
	for i in bands.size():
		var b := MeshInstance3D.new()
		var bm := BoxMesh.new()
		bm.size = Vector3(size.x * (1.0 if i > 2 else float(bands[i][0]) + 0.02), 0.012, size.y * float(bands[i][0]))
		if i > 2:
			bm.size.x = size.x * 0.86
		b.mesh = bm
		b.position = Vector3(at.x, 0.004 + i * 0.0015, at.y)
		b.material_override = Furniture.cloth(Furniture.DYES[int(bands[i][1]) % Furniture.DYES.size()])
		add_child(b)

## A smial's round roof: walls that lean over into it, boarded, with ribs of dark wood.
func _arch(k: float) -> Vector2:
	var hw: float = plan.size.x * 0.5
	var foot := 1.0
	var a := k * PI
	# (upright to the height of a hobbit's shoulder, then round)
	return Vector2(-cos(a) * hw * (1.0 + 0.04 * sin(a)), foot + pow(sin(a), 0.85) * (float(plan.size.y) - foot))

func _vault() -> void:
	const N := 22
	var hd: float = plan.size.z * 0.5
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N:
		var a := _arch(float(i) / N)
		var b := _arch(float(i + 1) / N)
		var nor := Vector3(b.y - a.y, -(b.x - a.x), 0).normalized()
		for v: Vector3 in [Vector3(a.x, a.y, -hd), Vector3(b.x, b.y, hd), Vector3(b.x, b.y, -hd), Vector3(a.x, a.y, -hd), Vector3(a.x, a.y, hd), Vector3(b.x, b.y, hd)]:
			st.set_normal(nor)
			st.add_vertex(v)
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.finish(st)
	mi.material_override = _mats["ceiling"]
	add_child(mi)
	# Ribs, and a rail where the roof springs from the wall.
	var ribs := int(plan.size.z / 1.25)
	for r in ribs + 1:
		var z := lerpf(-hd + 0.07, hd - 0.07, float(r) / ribs)
		for i in N:
			var a := _arch(float(i) / N) * Vector2(0.985, 0.985)
			var b := _arch(float(i + 1) / N) * Vector2(0.985, 0.985)
			var one := _box(Vector3((a.x + b.x) * 0.5, (a.y + b.y) * 0.5, z), Vector3(a.distance_to(b) + 0.03, 0.1, 0.14), "dark", false)
			one.rotation.z = (b - a).angle()
		for e: float in [-1.0, 1.0]:
			_box(Vector3(e * (plan.size.x * 0.5 - 0.03), 0.5, z), Vector3(0.1, 1.04, 0.14), "dark", false)
	for e: float in [-1.0, 1.0]:
		_box(Vector3(e * (plan.size.x * 0.5 - 0.05), 1.02, 0), Vector3(0.12, 0.09, plan.size.z), "wood", false)

## The round door of a hole, with its ring of wood, and its round windows.
func _round_things() -> void:
	var hd: float = plan.size.z * 0.5
	var ring := func(at: Vector3, r: float, thick: float, mat: String) -> void:
		for i in 28:
			var a := TAU * (i + 0.5) / 28.0
			var one := _box(at + Vector3(cos(a) * r, sin(a) * r, 0), Vector3(thick, TAU * r / 28.0 + 0.012, 0.12), mat, false)
			one.rotation.z = a
	var disc := func(at: Vector3, r: float, thick: float, mat: String) -> void:
		var mi := MeshInstance3D.new()
		var cy := CylinderMesh.new()
		cy.top_radius = r
		cy.bottom_radius = r
		cy.height = thick
		cy.radial_segments = 40
		mi.mesh = cy
		mi.rotation.x = PI * 0.5
		mi.position = at
		mi.material_override = _mats[mat]
		add_child(mi)
	var r := 0.9
	var c := Vector3(plan.door.x, r + 0.02, hd - 0.02)
	disc.call(c, r, 0.06, "door")
	for i in 5:      # the gaps between its boards
		_box(c + Vector3((i - 2) * 0.3, 0, -0.032), Vector3(0.012, 2.0 * sqrt(maxf(0.0, r * r - pow((i - 2) * 0.3, 2.0))), 0.006), "soot", false)
	ring.call(c + Vector3(0, 0, -0.02), r + 0.06, 0.16, "dark")
	disc.call(c + Vector3(0, 0, -0.07), 0.05, 0.08, "brass")      # the knob, in the very middle
	for w: Vector2 in plan.windows:
		var at := Vector3(w.x, w.y, hd - 0.01)
		disc.call(at, 0.36, 0.05, "pane")
		ring.call(at + Vector3(0, 0, -0.03), 0.38, 0.09, "dark")
		_box(at + Vector3(0, 0, -0.03), Vector3(0.035, 0.74, 0.03), "dark", false)
		_box(at + Vector3(0, 0, -0.03), Vector3(0.74, 0.035, 0.03), "dark", false)

var _till := 0.0
func _process(dt: float) -> void:
	_till -= dt
	if is_in and _till <= 0.0:
		_till = 0.5
		_set_day()

## The day through the windows, as strong as it is outside at this hour.
func _set_day() -> void:
	if not _mats.has("pane"):
		return
	var h := sky.clock.hour if sky else 12.0
	var day := smoothstep(5.8, 8.2, h) * (1.0 - smoothstep(16.6, 18.8, h))
	var warm := 1.0 - smoothstep(0.2, 0.9, day)
	day *= 1.0 - 0.45 * (sky.grey if sky else 0.0)
	var c := Color(0.8, 0.88, 1.0).lerp(Color(1.0, 0.7, 0.45), warm * 0.7)
	var pane: StandardMaterial3D = _mats["pane"]
	pane.albedo_color = Color(0.05, 0.06, 0.08)
	pane.emission = c
	pane.emission_energy_multiplier = 0.02 + 1.5 * day
	for l: Light3D in _day_lights:
		l.light_color = c
		l.light_energy = float(l.get_meta("full")) * day
		l.visible = day > 0.02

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
	fire.radius = 0.45 if plan.style != "inn" else 0.68
	fire.burn = 1.0e9
	fire.dps = 0.0
	fire.logs = true
	fire.smokes = false          # (it goes up the chimney)
	var home: bool = plan.get("style", "") in ["home", "hole"]
	fire.light_at = 0.5
	fire.light_reach = 7.0 if home else 11.0
	add_child(fire)
	fire.position = Vector3(plan.fire.x, 0.07, plan.fire.y)
	if home:
		fire.scale = Vector3.ONE * 0.8
	for w: Vector2 in plan.get("windows", []):
		var spot := SpotLight3D.new()
		spot.spot_range = 7.0
		spot.spot_angle = 68.0
		spot.spot_angle_attenuation = 1.6
		spot.spot_attenuation = 0.7
		spot.shadow_enabled = _day_lights.is_empty()
		spot.position = Vector3(w.x, w.y + 0.1, plan.size.z * 0.5 - 0.14)
		spot.rotation.x = -0.5
		spot.light_specular = 0.15
		spot.set_meta("full", 3.4)
		add_child(spot)
		_day_lights.append(spot)
	if plan.has("windows"):
		var fill := OmniLight3D.new()      # the day thrown back from floor and walls
		fill.omni_range = maxf(8.0, plan.size.x)
		fill.omni_attenuation = 0.6
		fill.light_specular = 0.0
		fill.shadow_enabled = false
		fill.position = Vector3(plan.door.x * 0.5, 1.3, plan.size.z * 0.22)
		fill.set_meta("full", 1.5)
		add_child(fill)
		_day_lights.append(fill)
		_set_day()
	for l: Vector2 in plan.lamps:
		# A lantern hung from the beam over each table.
		var lamp := OmniLight3D.new()
		lamp.light_color = Color(1.0, 0.8, 0.58)
		lamp.light_energy = 2.0
		lamp.light_specular = 0.3
		lamp.omni_range = 8.0
		lamp.omni_attenuation = 1.2
		lamp.position = Vector3(l.x, plan.size.y - 0.9, l.y)
		add_child(lamp)
		if home:      # (a candle on the table lights a home)
			lamp.position.y = 1.15
			lamp.light_energy = 1.7
			lamp.omni_range = 6.5
			lamp.omni_attenuation = 0.9
			lamp.light_specular = 0.2
			continue
		var cage := Furniture.fitted("lantern", Vector3.ZERO, 0.5)
		cage.position = lamp.position - Vector3(0, 0.2, 0)
		add_child(cage)
		_box(lamp.position - Vector3(0, 0.03, 0), Vector3(0.168, 0.24, 0.168), "glow", false)
		_box(lamp.position + Vector3(0, 0.6, 0), Vector3(0.012, 0.62, 0.012), "soot", false)
