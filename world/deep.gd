## The deep places under the ruined keep, built from core/deep_plan.gd: floors, walls and vaults follow from the
## plan's square metres. Going in hides the land above and gives everyone who walks by rule the ground of the deep
## (core/deep_floor.gd); friends come along; those who hold it stand in their places until they are beaten.
class_name Deep
extends Node3D

const GROUP := "deep_"

var plan := DeepFloor.new()
var hm: HeightMap
var hero: Hero
var story: Story
var director: FightDirector
var sky: SkyRig
var hud: GameHud
var fellows: FellowsTale
var outdoors: Array = []
var is_in := false
var turned: Array = []          # wheels turned so far
var _built := false
var _mats := {}
var _bodies := {}
var _holders: Array = []
var _water: MeshInstance3D
var _gate: Node3D
var _pool_stop: StaticBody3D
var _sun: SpotLight3D
var _patch: MeshInstance3D
var _fade: ColorRect
var _areas_seen := {}
var _look := 0.0

func setup(heights: HeightMap, the_hero: Hero, the_story: Story, fights: FightDirector, the_sky: SkyRig, the_hud: GameHud, friends: FellowsTale, hidden: Array) -> void:
	hm = heights
	hero = the_hero
	story = the_story
	director = fights
	sky = the_sky
	hud = the_hud
	fellows = friends
	outdoors = hidden
	var keep: Array = WildPlaces.NAMED.filter(func(n: Array) -> bool: return n[0] == DeepPlan.KEEP)[0]
	plan.middle = keep[4]
	position = Vector3(plan.middle.x, DeepPlan.DEPTH, plan.middle.y)
	visible = false
	_bodies = NightTale.bodies()
	_build_mouth()

func _state() -> QuestState:
	return story.state

func _event(on: String, key: String) -> void:
	_state().fire(QuestBook.TRIGGERS, on, key)

## A point of the plan in the world, so high over its floor.
func world_point(p: Vector2, up := 0.0) -> Vector3:
	var w := p + plan.middle
	return Vector3(w.x, plan.height(w.x, w.y) + up, w.y)

# ------------------------------------------------------------------ the way in

const MOUTH := Vector2(3.4, -2.6)       # in the keep's own frame

func mouth() -> Vector2:
	return WildPlaces.to_world(WildPlaces.named(DeepPlan.KEEP), MOUTH)

## In the keep's floor: a stair-head with a kerb round it, and the dark.
func _build_mouth() -> void:
	var m := mouth()
	var top := hm.height(m.x, m.y)
	var root := Node3D.new()
	root.name = "StairHead"
	root.top_level = true
	add_child(root)
	root.global_position = Vector3(m.x, top, m.y)
	_mats = _materials()
	for b: Array in [[Vector3(-1.35, 0.3, 0), Vector3(0.5, 0.9, 4.0)], [Vector3(1.35, 0.3, 0), Vector3(0.5, 0.9, 4.0)], [Vector3(0, 0.3, -1.85), Vector3(3.2, 0.9, 0.5)]]:
		_block(root, b[0], b[1], "dressed")
	_block(root, Vector3(0, 0.06, -0.3), Vector3(2.2, 0.24, 2.7), "black", false)
	for i in 3:
		_block(root, Vector3(0, 0.36 - i * 0.05, 1.9 - i * 0.42), Vector3(2.2, 0.1, 0.4), "dressed", false)
	var u := Usable.new()
	u.verb = "Go down"
	u.label = "the stair under the keep"
	u.reach = 3.2
	root.add_child(u)
	u.position = Vector3(0, 0.8, 0.3)
	u.on_use = func(_by: Node) -> void:
		if director.any_fighting():
			hud.say("Not with a fight on your heels.")
		else:
			enter()
	outdoors.append(root)

func enter() -> void:
	if is_in:
		return
	await _fade_to(1.0)
	set_in(true)
	hero.global_position = world_point(DeepPlan.ARRIVE, 0.05)
	hero.velocity = Vector3.ZERO
	hero.yaw = 0.0
	hero.body_yaw = 0.0
	_friends_to(DeepPlan.ARRIVE + Vector2(0, 0.5))
	_event("enter", "deep_stair")
	await _fade_to(0.0)

func leave() -> void:
	if not is_in:
		return
	if _pressed():
		hud.say("Not with a blade so near your back.")
		return
	await _fade_to(1.0)
	set_in(false)
	var out := outside_point()
	hero.global_position = out + Vector3.UP * 0.05
	hero.velocity = Vector3.ZERO
	_friends_to(Vector2(out.x, out.z))
	await _fade_to(0.0)

## One may run from a fight down here, but not with a foe within reach.
func _pressed() -> bool:
	return _holders.any(func(f: Variant) -> bool: return is_instance_valid(f) and f is Foe and f.alerted and not f.is_down() and f.global_position.distance_to(hero.global_position) < 9.0)

## In front of the stair-head, under the sky.
func outside_point() -> Vector3:
	var m := mouth() + Vector2(0, 3.0)
	return Vector3(m.x, hm.height(m.x, m.y), m.y)

## From one world into the other, at once: no fade, and the hero is not moved.
func set_in(v: bool) -> void:
	if v == is_in:
		return
	is_in = v
	if v and not _built:
		_build()
	visible = v
	for n: Node3D in outdoors:
		if n != fellows:
			n.visible = not v
	sky.indoors = v
	sky.under = 1.9 if v else 1.0
	sky.update_now()
	var ground: HeightMap = plan if v else hm
	hero.hm = ground
	hero.arrows.hm = ground
	fellows.under = plan if v else null
	if v:
		plan.drained = _state().flags.has("deep_drained")
		_set_water(plan.drained)
		_set_shutter(_state().flags.has("deep_shutter"))
		_man()
	else:
		for f: Node3D in _holders:
			if is_instance_valid(f):
				director.take_off(f)
		_holders.clear()

func _friends_to(p: Vector2) -> void:
	for f: Follower in fellows.made.values():
		if f.with_hero() and not f.told().wait:
			f.hm = plan if is_in else hm
			f.stand((p + plan.middle if is_in else p) + Vector2(0.7 * (1 if f.place_in_line % 2 == 0 else -1), 0.3), hero.yaw)

## Those who hold it, each in his place; the fallen lie where they fell.
func _man() -> void:
	var groups := {}
	for h: Array in DeepPlan.HOLDERS:
		if not groups.has(h[2]):
			groups[h[2]] = []
		groups[h[2]].append(h)
	for g: String in groups:
		if g == "hall" and (_state().flags.has("deep_sunned")):
			continue
		var list: Array = groups[g].map(func(h: Array) -> Dictionary: return _bodies[h[0]])
		var made := director.add_band(get_parent(), list, plan.middle + (groups[g][0][1] as Vector2), plan, GROUP + g)
		for i in made.size():
			var f: Foe = made[i]
			_holders.append(f)
			if f.kind == "troll":
				f.quest_key = "deep_troll"
				f.fell.connect(func(_k: String) -> void: _event("fell", "deep_troll"))
			if not f.is_down():
				var at := world_point(groups[g][i][1])
				f.position = at
				f.facing = PI + float(i) * 0.7
	director.hm = hm

func _process(dt: float) -> void:
	if not is_in:
		return
	_look -= dt
	if _look > 0.0:
		return
	_look = 0.3
	var hp := plan.local(Vector2(hero.global_position.x, hero.global_position.z))
	var a := DeepPlan.area_at(hp)
	if a == "cistern" and not _areas_seen.has(a):
		_areas_seen[a] = true
		_event("enter", "deep_cistern")
	var day: bool = sky.is_day()
	var open: bool = _state().flags.has("deep_shutter")
	_sun.visible = open and day
	_patch.visible = _sun.visible
	for f: Node3D in _holders:
		if is_instance_valid(f) and f is Foe and not f.is_down():
			var lit := DeepPlan.sun_in_hall(open, day, plan.local(f.ground_pos()))
			f.in_sun = lit
			if lit and f.k.sun == "stone":
				director.turns.release(f.id)
				director.foes.erase(f)
				f.turn_to_stone()
				_event("sunned", "deep_troll")
				hud.say("The sun falls on the troll, and what falls to the floor after that is only an echo.", 6.0)

# ------------------------------------------------------------------ wheels, water, chain

func _turn(w: Dictionary) -> void:
	if plan.drained:
		hud.say("It turns freely now. There is nothing left behind it.")
		return
	turned = DeepPlan.turn(turned, w.id)
	Sounds.play("anvil", world_point(w.at, 1.0), -6.0)
	if turned.is_empty():
		hud.say("It turns, stops, and runs back under your hands. Behind the walls the others run back too.")
	elif turned.size() < DeepPlan.ORDER.size():
		hud.say("It turns, and stays. Somewhere behind the wall a stone shifts." if turned.size() == 1 and w.id == DeepPlan.ORDER[0] else "It turns, and stays. The water has begun to stir.")
	else:
		_state().apply([{"setFlag": "deep_drained"}])
		hud.say("Under your feet something as heavy as a house lets go. The water begins to fall.", 6.0)
		plan.drained = true
		_event("drained", "deep_cistern")
		var tw := create_tween()
		tw.tween_property(_water, "position:y", DeepPlan.EMPTY, 9.0).set_trans(Tween.TRANS_SINE)
		tw.parallel().tween_property(_gate, "position:y", 3.1, 7.0).set_delay(2.0)
		tw.tween_callback(func() -> void: _set_water(true))

func _set_water(dry: bool) -> void:
	_water.position.y = DeepPlan.EMPTY if dry else DeepPlan.FULL
	_water.visible = not dry
	_gate.position.y = 3.1 if dry else 0.0
	for c: Node in _gate.find_children("*", "CollisionShape3D", true, false) + _pool_stop.get_children():
		if c is CollisionShape3D:
			c.set_deferred("disabled", dry)

func _set_shutter(open: bool) -> void:
	_sun.visible = open and sky.is_day()
	_patch.visible = _sun.visible

func _pull() -> void:
	if _state().flags.has("deep_shutter"):
		hud.say("The chain has run out. High up, the shaft stands open.")
		return
	_state().apply([{"setFlag": "deep_shutter"}])
	Sounds.play("clash", world_point(DeepPlan.SHAFT, 6.0), 4.0)
	hud.say("The chain runs out, screaming. High above, a shutter falls open, and %s." % ("daylight comes down like a post" if sky.is_day() else "there are stars in it"), 5.0)

# ------------------------------------------------------------------ building

func _materials() -> Dictionary:
	var out := {}
	for m: Array in [["wall", "stacked_stone_wall", 0.42, Color(0.52, 0.51, 0.48)], ["floor", "dressed_stone", 0.36, Color(0.44, 0.43, 0.4)], ["dressed", "dressed_stone", 0.55, Color(0.62, 0.61, 0.57)], ["wood", "oak_wood_planks", 0.7, Color(0.45, 0.35, 0.27)]]:
		out[m[0]] = story.pony._tex_mat(m[1], m[2], m[3])
	var black := StandardMaterial3D.new()
	black.albedo_color = Color.BLACK
	black.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	out["black"] = black
	var iron := StandardMaterial3D.new()
	iron.albedo_color = Color(0.2, 0.18, 0.16)
	iron.metallic = 0.8
	iron.roughness = 0.6
	out["iron"] = iron
	var water := StandardMaterial3D.new()
	water.albedo_color = Color(0.025, 0.05, 0.05, 0.9)
	water.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	water.roughness = 0.06
	water.metallic_specular = 0.6
	out["water"] = water
	return out

func _block(on: Node3D, at: Vector3, size: Vector3, mat: String, solid := true, turn := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mats[mat]
	mi.position = at
	mi.rotation = turn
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

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3, n: Vector3) -> void:
	var turned_round := (b - a).cross(c - a).dot(n) > 0.0      # (the engine's front is clockwise)
	for v: Vector3 in ([a, c, b, a, d, c] if turned_round else [a, b, c, a, c, d]):
		st.set_normal(n)
		st.add_vertex(v)

func _build() -> void:
	_built = true
	var walls := SurfaceTool.new()
	var floors := SurfaceTool.new()
	walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	floors.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cells := DeepPlan.cells()
	for c: Vector2i in cells:
		var i: int = cells[c]
		var x := float(c.x)
		var z := float(c.y)
		var f0 := DeepPlan.level(i, z)
		var f1 := DeepPlan.level(i, z + 1.0)
		var h0 := DeepPlan.ceiling(i, z)
		var h1 := DeepPlan.ceiling(i, z + 1.0)
		_quad(floors, Vector3(x, f0, z), Vector3(x + 1, f0, z), Vector3(x + 1, f1, z + 1), Vector3(x, f1, z + 1), Vector3(0, 1, f0 - f1).normalized())
		if DeepPlan.AREAS[i][0] != "hall" or (Vector2(x + 0.5, z + 0.5) - DeepPlan.SHAFT).length() > 1.6:      # (the shaft goes up)
			_quad(walls, Vector3(x, h0, z), Vector3(x + 1, h0, z), Vector3(x + 1, h1, z + 1), Vector3(x, h1, z + 1), Vector3(0, -1, 0))
		# [the edge's two ends, the cell beyond, the way it faces]
		for e: Array in [[Vector2(x, z), Vector2(x + 1, z), Vector2i(0, -1)], [Vector2(x, z + 1), Vector2(x + 1, z + 1), Vector2i(0, 1)],
				[Vector2(x, z), Vector2(x, z + 1), Vector2i(-1, 0)], [Vector2(x + 1, z), Vector2(x + 1, z + 1), Vector2i(1, 0)]]:
			var a: Vector2 = e[0]
			var b: Vector2 = e[1]
			var n := Vector3(-e[2].x, 0, -e[2].y)
			var lo_a := DeepPlan.level(i, a.y)
			var lo_b := DeepPlan.level(i, b.y)
			var hi_a := DeepPlan.ceiling(i, a.y)
			var hi_b := DeepPlan.ceiling(i, b.y)
			var j: int = cells.get(c + e[2], -1)
			if j < 0:
				_quad(walls, Vector3(a.x, lo_a, a.y), Vector3(b.x, lo_b, b.y), Vector3(b.x, hi_b, b.y), Vector3(a.x, hi_a, a.y), n)
			elif j != i:
				var up_a := DeepPlan.level(j, a.y)
				var up_b := DeepPlan.level(j, b.y)
				if up_a > lo_a + 0.001 or up_b > lo_b + 0.001:
					_quad(walls, Vector3(a.x, lo_a, a.y), Vector3(b.x, lo_b, b.y), Vector3(b.x, maxf(up_b, lo_b), b.y), Vector3(a.x, maxf(up_a, lo_a), a.y), n)
				var dn_a := DeepPlan.ceiling(j, a.y)
				var dn_b := DeepPlan.ceiling(j, b.y)
				if dn_a < hi_a - 0.001 or dn_b < hi_b - 0.001:
					_quad(walls, Vector3(a.x, minf(dn_a, hi_a), a.y), Vector3(b.x, minf(dn_b, hi_b), b.y), Vector3(b.x, hi_b, b.y), Vector3(a.x, hi_a, a.y), n)
	for part: Array in [[walls, "wall"], [floors, "floor"]]:
		var mi := MeshInstance3D.new()
		mi.mesh = (part[0] as SurfaceTool).commit()
		mi.material_override = _mats[part[1]]
		add_child(mi)
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var shape := mi.mesh.create_trimesh_shape()
		(shape as ConcavePolygonShape3D).backface_collision = true
		cs.shape = shape
		body.add_child(cs)
		add_child(body)
	_vaults()
	_cistern()
	_hall()
	_things()

## Pillars get feet and heads, and round arches go from pillar to pillar and to the walls.
func _vaults() -> void:
	for p: Array in DeepPlan.PILLARS:
		var i: int = DeepPlan.cells()[DeepPlan.cell(Vector2(p[0] + p[2] + 0.5, p[1]))]
		var lo := DeepPlan.level(i, p[1])
		var hi := DeepPlan.ceiling(i, p[1])
		_block(self, Vector3(p[0], lo + 0.2, p[1]), Vector3(2.35, 0.4, 2.35), "dressed")
		_block(self, Vector3(p[0], hi * 0.62 + lo * 0.38, p[1]), Vector3(2.3, 0.3, 2.3), "dressed", false)
	# [from x, to x, z, floor, height of the crown over it, springing]
	for z: float in [-16.0, -24.0]:
		for s: Array in [[-3.0, 3.0], [-9.0, -5.0], [5.0, 9.0]]:
			_arch(Vector3(s[0], -4.0 + 2.7, z), Vector3(s[1], -4.0 + 2.7, z), 1.8)
	for z: float in [-44.0, -58.0]:
		_arch(Vector3(-8.0, -7.0 + 4.0, z), Vector3(8.0, -7.0 + 4.0, z), 2.9)
	for z: float in [-80.0, -88.0, -96.0]:
		_arch(Vector3(-8.0, -10.0 + 6.2, z), Vector3(8.0, -10.0 + 6.2, z), 4.2)
		for sd: float in [-1.0, 1.0]:
			_arch(Vector3(sd * 10.0, -10.0 + 6.2, z), Vector3(sd * 15.0, -10.0 + 6.2, z), 2.4)
	# Dressed stone round every way through.
	for d: Array in [[Vector2(0, -12.0), 2.0, 3.0, false], [Vector2(-9.0, -19.5), 1.5, 2.7, true], [Vector2(9.0, -19.5), 1.5, 2.7, true], [Vector2(-15.0, -19.5), 1.5, 2.7, true], [Vector2(15.0, -19.5), 1.5, 2.7, true],
			[Vector2(0, -28.0), 2.0, 3.0, false], [Vector2(0, -40.0), 2.0, 3.0, false], [Vector2(0, -62.0), 2.0, 3.2, false], [Vector2(0, -74.0), 2.0, 3.2, false]]:
		var along: bool = d[3]
		var at := Vector3(d[0].x, plan.height(d[0].x + plan.middle.x + (0.2 if along else 0.0), d[0].y + plan.middle.y + 0.2) - DeepPlan.DEPTH, d[0].y)
		for sd: float in [-1.0, 1.0]:
			var off := Vector3(0, float(d[2]) * 0.5, sd * float(d[1])) if along else Vector3(sd * float(d[1]), float(d[2]) * 0.5, 0)
			_block(self, at + off, Vector3(0.6, d[2], 0.34) if along else Vector3(0.34, d[2], 0.6), "dressed")
		_block(self, at + Vector3(0, float(d[2]) - 0.16, 0), Vector3(0.6, 0.34, float(d[1]) * 2.0) if along else Vector3(float(d[1]) * 2.0, 0.34, 0.6), "dressed", false)

## A round arch of cut stones between two points at one height.
func _arch(a: Vector3, b: Vector3, rise: float) -> void:
	const STONES := 11
	var mid := (a + b) * 0.5
	var half := (b - a) * 0.5
	for i in STONES:
		var t0 := PI * i / STONES
		var t1 := PI * (i + 1) / STONES
		var p0 := mid - half * cos(t0) + Vector3.UP * sin(t0) * rise
		var p1 := mid - half * cos(t1) + Vector3.UP * sin(t1) * rise
		var d := p1 - p0
		var angle := atan2(d.y, Vector2(d.x, d.z).length() * signf(half.x + half.z))
		_block(self, (p0 + p1) * 0.5, Vector3(d.length() * 1.04, 0.42, 0.7), "dressed", false, Vector3(0, 0, angle))

func _cistern() -> void:
	_water = MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = Vector2(14.0, 10.0)
	_water.mesh = pm
	_water.material_override = _mats.water
	add_child(_water)
	_water.position = Vector3(0, DeepPlan.FULL, -51.0)
	# A kerb round the pool, open at the steps; and while it is full, nobody goes in.
	for k: Array in [[Vector3(-7.15, -6.75, -51), Vector3(0.3, 0.5, 10.6)], [Vector3(7.15, -6.75, -51), Vector3(0.3, 0.5, 10.6)], [Vector3(0, -6.75, -56.15), Vector3(14.6, 0.5, 0.3)],
			[Vector3(-4.6, -6.75, -45.85), Vector3(5.2, 0.5, 0.3)], [Vector3(4.6, -6.75, -45.85), Vector3(5.2, 0.5, 0.3)]]:
		_block(self, k[0], k[1], "dressed")
	_pool_stop = StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(14.0, 6.0, 10.0)
	cs.shape = bs
	cs.position = Vector3(0, -5.0, -51.0)
	_pool_stop.add_child(cs)
	add_child(_pool_stop)
	# The iron gate, that the emptying of the water lifts.
	_gate = Node3D.new()
	add_child(_gate)
	var y := plan.height(plan.middle.x, plan.middle.y + DeepPlan.GATE_Z + 0.5) - DeepPlan.DEPTH
	for i in 9:
		_block(_gate, Vector3(-1.8 + i * 0.45, y + 1.6, DeepPlan.GATE_Z + 0.5), Vector3(0.07, 3.3, 0.07), "iron", false)
	for h: float in [0.5, 1.5, 2.5]:
		_block(_gate, Vector3(0, y + h, DeepPlan.GATE_Z + 0.5), Vector3(4.0, 0.09, 0.05), "iron", false)
	var stop := StaticBody3D.new()
	var gs := CollisionShape3D.new()
	var gb := BoxShape3D.new()
	gb.size = Vector3(4.0, 3.4, 0.3)
	gs.shape = gb
	gs.position = Vector3(0, y + 1.6, DeepPlan.GATE_Z + 0.5)
	stop.add_child(gs)
	_gate.add_child(stop)
	for w: Dictionary in DeepPlan.WHEELS:
		_wheel(w)

## A wheel of bronze on a stone post, with its sign cut over it in the wall.
func _wheel(w: Dictionary) -> void:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(w.at.x, -7.0, w.at.y)
	var side := signf(w.at.x)
	_block(root, Vector3(side * 0.1, 0.55, 0), Vector3(0.6, 1.1, 0.6), "dressed")
	var ring := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.36
	tm.outer_radius = 0.44
	ring.mesh = tm
	ring.material_override = _mats.iron
	root.add_child(ring)
	ring.position = Vector3(-side * 0.28, 1.15, 0)
	ring.rotation.z = PI * 0.5
	for i in 3:
		_block(root, Vector3(-side * 0.28, 1.15, 0), Vector3(0.05, 0.8, 0.05), "iron", false, Vector3(PI * i / 3.0, 0, 0))
	var pale := StandardMaterial3D.new()
	pale.albedo_color = Color(0.75, 0.73, 0.66)
	pale.roughness = 0.9
	var on_wall := Node3D.new()      # the sign, a hand's breadth deep in pale stone
	root.add_child(on_wall)
	on_wall.position = Vector3(side * 0.56, 2.1, 0)
	var strokes: Array = []
	match w.id:
		"snow":
			for i in 3:
				strokes.append([Vector2.ZERO, 1.0, PI * i / 3.0])
		"rain":
			strokes = [[Vector2(0, 0.25), 0.9, PI * 0.5], [Vector2(0, 0.42), 0.55, PI * 0.5], [Vector2(-0.3, -0.12), 0.35, 0.3], [Vector2(0, -0.12), 0.35, 0.3], [Vector2(0.3, -0.12), 0.35, 0.3]]
		"river":
			for r in 3:
				for i in 4:
					strokes.append([Vector2(-0.45 + i * 0.3, 0.25 - r * 0.25), 0.34, PI * 0.5 + (0.45 if i % 2 == 0 else -0.45)])
	for s: Array in strokes:
		var b := _block(on_wall, Vector3(0, s[0].y, s[0].x), Vector3(0.06, s[1], 0.07), "dressed", false, Vector3(s[2], 0, 0))
		b.material_override = pale
	var u := Usable.new()
	u.verb = "Turn"
	u.label = w.label
	u.reach = 2.4
	root.add_child(u)
	u.position = Vector3(-side * 0.3, 1.2, 0)
	u.on_use = func(_by: Node) -> void: _turn(w)

func _hall() -> void:
	# The high seat, and steps up to it.
	for i in 2:
		_block(self, Vector3(0, -10.0 + 0.12 + i * 0.24, -100.9 - i * 0.3), Vector3(7.0 - i * 1.4, 0.24, 2.2 - i * 0.6), "dressed", i == 1)
	_block(self, Vector3(0, -9.1, -101.6), Vector3(1.7, 0.9, 0.9), "dressed")
	_block(self, Vector3(0, -8.0, -101.9), Vector3(1.7, 2.6, 0.3), "dressed")
	for sd: float in [-1.0, 1.0]:
		_block(self, Vector3(sd * 0.95, -8.8, -101.6), Vector3(0.25, 1.4, 0.9), "dressed", false)
	# The shaft, and what comes down it by day.
	var c := DeepPlan.SHAFT
	for i in 12:
		var a := TAU * i / 12.0
		_block(self, Vector3(c.x + cos(a) * 1.75, 3.5, c.y + sin(a) * 1.75), Vector3(0.3, 6.2, 1.0), "dressed", false, Vector3(0, -a, 0))
	_sun = SpotLight3D.new()
	_sun.light_color = Color(1.0, 0.95, 0.84)
	_sun.light_energy = 26.0
	_sun.spot_range = 24.0
	_sun.spot_angle = 24.0
	_sun.spot_attenuation = 0.4
	_sun.shadow_enabled = true
	_sun.distance_fade_enabled = true
	_sun.distance_fade_begin = 90.0
	_sun.distance_fade_shadow = 40.0
	_sun.light_volumetric_fog_energy = 4.0
	add_child(_sun)
	_sun.position = Vector3(c.x, 2.0, c.y)
	_sun.rotation.x = -PI * 0.5
	# (the light standing in the dusty air)
	_patch = MeshInstance3D.new()
	var cone := CylinderMesh.new()
	cone.top_radius = 1.3
	cone.bottom_radius = 4.6
	cone.height = 12.0
	cone.cap_top = false
	cone.cap_bottom = false
	_patch.mesh = cone
	var haze := ShaderMaterial.new()
	haze.shader = load("res://shaders/light_shaft.gdshader")
	_patch.material_override = haze
	_patch.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_patch)
	_patch.position = Vector3(c.x, -4.0, c.y)
	# The chain, on the west wall.
	for i in 16:
		_block(self, Vector3(DeepPlan.CHAIN.x - 0.3, -9.2 + i * 0.22, DeepPlan.CHAIN.y), Vector3(0.05, 0.17, 0.1) if i % 2 == 0 else Vector3(0.1, 0.17, 0.05), "iron", false)
	var u := Usable.new()
	u.verb = "Pull"
	u.label = "the chain"
	u.reach = 2.6
	add_child(u)
	u.position = Vector3(DeepPlan.CHAIN.x, -8.7, DeepPlan.CHAIN.y)
	u.on_use = func(_by: Node) -> void: _pull()

func _things() -> void:
	for f: Vector2 in DeepPlan.FIRES:
		var fire := Fire.new()
		fire.burn = 1.0e9
		fire.dps = 0.0
		fire.logs = true
		fire.radius = 0.6
		fire.light_reach = 13.0
		add_child(fire)
		fire.global_position = world_point(f)
	for t: Vector2 in DeepPlan.TORCHES:
		_torch(t)
	# The stores: barrels and sacks along the wall; a table of planks.
	for i in 7:
		var at := Vector2(-26.2 + (i % 2) * 0.95, -14.0 - i * 0.55)
		var barrel := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.32
		cm.bottom_radius = 0.34
		cm.height = 0.85
		barrel.mesh = cm
		barrel.material_override = _mats.wood
		add_child(barrel)
		barrel.global_position = world_point(at, 0.43)
	# The records: shelves of stone, long empty, and the writing on the east wall.
	for i in 4:
		_block(self, Vector3(17.0 + i * 2.6, -3.2, -25.6), Vector3(2.2, 1.6, 0.6), "dressed")
	_block(self, Vector3(25.8, -2.2, DeepPlan.WRITING.y), Vector3(0.3, 2.2, 4.2), "dressed")
	var glimmer := OmniLight3D.new()
	glimmer.light_color = Color(0.72, 0.82, 0.95)
	glimmer.light_energy = 1.3
	glimmer.omni_range = 9.0
	add_child(glimmer)
	glimmer.position = Vector3(22.5, -1.2, -19.5)
	_use("Read", "the writing on the wall", world_point(DeepPlan.WRITING, 1.6), func() -> void:
		hud.say(DeepPlan.RHYME, 14.0)
		if not _state().flags.has("deep_read"):
			_state().apply([{"setFlag": "deep_read"}])
			hero.learn("lore", 6.0))
	for f: Array in DeepPlan.FINDS:
		if _state().flags.has(f[0]):
			continue
		var chest := Node3D.new()
		add_child(chest)
		chest.global_position = world_point(f[2])
		_block(chest, Vector3(0, 0.3, 0), Vector3(1.1, 0.5, 0.6), "wood")
		_block(chest, Vector3(0, 0.6, 0), Vector3(1.16, 0.12, 0.66), "wood", false)
		for sd: float in [-0.35, 0.35]:
			_block(chest, Vector3(sd, 0.36, 0), Vector3(0.07, 0.66, 0.7), "iron", false)
		var u := _use("Open", f[1], chest.global_position + Vector3.UP * 0.6, Callable())
		u.on_use = func(_by: Node) -> void:
			var got := {}
			var gold := 0
			for e: Dictionary in f[3]:
				if e.has("give"):
					got[e.give] = int(got.get(e.give, 0)) + 1
				gold += int(e.get("gold", 0))
			_state().apply(f[3] + [{"setFlag": f[0]}, {"msg": "You take %s." % Spoils.words({"gold": gold, "items": got})}])
			_event("pickup", f[0])
			u.queue_free()
	_use("Climb", "the stair to the keep", world_point(DeepPlan.WAY_UP, 1.2), leave)
	_block(self, Vector3(DeepPlan.BACK_STAIR.x + 0.9, -8.4, DeepPlan.BACK_STAIR.y), Vector3(0.7, 3.2, 2.0), "black", false)
	_use("Climb", "the hidden stair to the keep", world_point(DeepPlan.BACK_STAIR, 1.2), leave)

func _use(verb: String, label: String, at: Vector3, what: Callable) -> Usable:
	var u := Usable.new()
	u.verb = verb
	u.label = label
	u.reach = 2.6
	add_child(u)
	u.global_position = at
	if what.is_valid():
		u.on_use = func(_by: Node) -> void: what.call()
	return u

func _torch(at: Vector2) -> void:
	var p := world_point(at, 1.9)
	var stick := _block(self, Vector3.ZERO, Vector3(0.06, 0.6, 0.06), "wood", false)
	stick.global_position = p
	var f := Fire.new()
	f.burn = 1.0e9
	f.dps = 0.0
	f.smokes = false
	f.cookable = false
	f.radius = 0.16
	f.light_at = 0.3
	f.light_reach = 12.0
	add_child(f)
	f.global_position = p + Vector3.UP * 0.28
	f.scale = Vector3.ONE * 0.45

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
