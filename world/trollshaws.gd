## The Trollshaws (core/stone_trolls.gd): on 13 October the Ranger's party comes down the Road and
## crosses the Last Bridge, the Ranger stooping for the stone, then leaves the Road north into the
## hills. Up in the hills, the clearing with three trolls of stone, an old bird's nest behind one
## troll's ear, and (after the party has passed) the ashes of their small fire. The hero only
## watches the party; nothing here lets the hero join them or speak with them.
class_name TrollshawsWorld
extends Node3D

const TROLL_MODEL := "res://assets/people/troll.glb"
const FRODO_SEAT := 0.55        # a hobbit's root above the pony's feet, sitting the saddle

var hm: HeightMap
var hero: Node3D
var state: QuestState
var sky: SkyRig
var story_info: Dictionary
var hud: GameHud
var on_event: Callable          # (on, key): enter trail_start / troll_clearing
var _party: Array = []          # [Node3D, metres behind the leader]
var _path: Array = []
var _t := -1.0
var _said := {}
var _fire: Node3D
var _was_in := {}
static var start_at := -1.0     # pictures only (--party=seconds)
## Its folk are moved every frame, so nothing smooths them between the ticks a second time.
func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func setup(heights: HeightMap, the_hero: Node3D, quests: QuestState, the_sky: SkyRig, info: Dictionary) -> void:
	hm = heights
	hero = the_hero
	state = quests
	sky = the_sky
	story_info = info
	_path = StoneTrolls.party_path()
	_make_trolls()
	_make_fire()

func _ground(p: Vector2) -> float:
	return hm.height(p.x, p.y)

## Stone: weathered grey rock, mossy, the same all over (skin, rags and all).
static func stone_material() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var p := "res://assets/textures/dressed_stone/dressed_stone"
	m.albedo_texture = load(p + "_diff.jpg")
	m.albedo_color = Color(0.78, 0.78, 0.72)   # weathered grey rock
	m.normal_enabled = true
	m.normal_texture = load(p + "_nor.jpg")
	m.roughness_texture = load(p + "_rough.jpg")
	m.metallic_specular = 0.2   # earth, stone, wood and thatch do not glare against the sun
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * 0.9
	return m

func _make_trolls() -> void:
	if not ResourceLoader.exists(TROLL_MODEL):
		return
	var stone := stone_material()
	for i in StoneTrolls.TROLLS.size():
		var t: Dictionary = StoneTrolls.TROLLS[i]
		var model := (load(TROLL_MODEL) as PackedScene).instantiate() as Node3D
		add_child(model)
		var at := StoneTrolls.troll_at(i)
		model.global_position = Vector3(at.x, _ground(at) - 0.15, at.y)
		model.rotation.y = float(t.yaw)
		model.scale = Vector3.ONE * StoneTrolls.SIZE
		for mi: MeshInstance3D in model.find_children("*", "MeshInstance3D", true, false):
			var n := mi.name.to_lower()
			# No eyes, teeth, lashes or hair-cards: all one stone.
			if n.contains("high-poly") or n.contains("low-poly") or n.contains("teeth") or n.contains("lash") or n.contains("haircards") or n.contains("brow"):
				mi.visible = false
			else:
				mi.material_override = stone
		var aps := model.find_children("*", "AnimationPlayer", true, false)
		if not aps.is_empty():
			var ap := aps[0] as AnimationPlayer
			var clip := "sneak_still" if t.pose == "stoop" else "idle"
			for k in ap.get_animation_list():
				if String(k).ends_with(clip):
					ap.play(k)
					ap.seek(0.4 if t.pose == "stoop" else 0.0, true)
					ap.pause()
					break
		_solid(at, StoneTrolls.SIZE * 0.55, StoneTrolls.SIZE * 1.9)
		if i == StoneTrolls.NEST_ON:
			_nest(model)

## A body of stone to walk into: a standing cylinder round the troll.
func _solid(at: Vector2, r: float, h: float) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := CylinderShape3D.new()
	shape.radius = r
	shape.height = h
	cs.shape = shape
	body.add_child(cs)
	add_child(body)
	body.global_position = Vector3(at.x, _ground(at) + h * 0.5, at.y)

## An old bird's nest of dry grass and twigs, behind the troll's left ear.
func _nest(model: Node3D) -> void:
	var sks := model.find_children("*", "Skeleton3D", true, false)
	if sks.is_empty():
		return
	var sk := sks[0] as Skeleton3D
	var hb := sk.find_bone("Head")
	if hb < 0:
		return
	var att := BoneAttachment3D.new()
	att.bone_idx = hb
	sk.add_child(att)
	var nest := MeshInstance3D.new()
	var tm := TorusMesh.new()
	tm.inner_radius = 0.018
	tm.outer_radius = 0.05
	tm.rings = 12
	tm.ring_segments = 6
	nest.mesh = tm
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.42, 0.36, 0.26)
	m.roughness = 1.0
	nest.material_override = m
	nest.position = Vector3(0.075, 0.08, -0.04)   # by the left ear and a little behind it
	nest.rotation = Vector3(0.3, 0.0, 0.5)
	att.add_child(nest)

## Ashes and a ring of stones where the party ate (shown once they have gone by).
func _make_fire() -> void:
	_fire = Node3D.new()
	add_child(_fire)
	var at := StoneTrolls.sign_at("troll_fire")
	_fire.global_position = Vector3(at.x, _ground(at), at.y)
	var ash := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.45
	cm.bottom_radius = 0.5
	cm.height = 0.05
	ash.mesh = cm
	var am := StandardMaterial3D.new()
	am.albedo_color = Color(0.2, 0.19, 0.18)
	am.roughness = 1.0
	ash.material_override = am
	_fire.add_child(ash)
	var sm := StandardMaterial3D.new()
	sm.albedo_color = Color(0.45, 0.44, 0.41)
	for k in 9:
		var a := TAU * k / 9.0
		var st := MeshInstance3D.new()
		var sp := SphereMesh.new()
		sp.radius = 0.11
		sp.height = 0.14
		st.mesh = sp
		st.material_override = sm
		st.position = Vector3(cos(a) * 0.62, 0.03, sin(a) * 0.62)
		_fire.add_child(st)
	_fire.visible = false

func _say(key: String, text: String) -> void:
	if _said.has(key) or hud == null:
		return
	_said[key] = true
	hud.say(text, 6.0)

func _make_party() -> void:
	var ids := ["strider", "frodo", "sam", "merry", "pippin"]
	var gaps := {"strider": 0.0, "frodo": 2.6, "sam": 4.6, "merry": 5.8, "pippin": 6.8}
	for id: String in ids:
		if not story_info.has(id):
			continue
		var info: Dictionary = story_info[id]
		var p := Person.new()
		p.model_path = info.model
		p.tints = Townsfolk.to_tints(info.tints)
		add_child(p)
		p.scale = Vector3.ONE * float(info.get("scale", 1.0))
		_party.append([p, gaps[id], id])
	# Frodo rides the pony (Bill) since his wound at Weathertop; the pony walks just behind the Ranger.
	var bill := Pony.new()
	add_child(bill)
	bill.setup(hm, _path[0], 0.0, Color(0.55, 0.45, 0.38))
	bill.set_physics_process(false)
	_party.append([bill, 2.6, "bill"])

func _free_party() -> void:
	for e: Array in _party:
		if is_instance_valid(e[0]):
			(e[0] as Node).queue_free()
	_party.clear()

func _process(dt: float) -> void:
	if hero == null:
		return
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	var beat := Tale.beat(state)
	var crossing := beat == Tale.PARTY_CROSSES and not state.flags.has("party_gone")
	if crossing:
		if _t < 0.0:
			_t = maxf(0.0, start_at)
			_make_party()
		_t += dt
		var lead := StoneTrolls.leader_s(_path, _t)
		var stoop := StoneTrolls.stooping(_path, _t)
		var near := false
		for e: Array in _party:
			var node: Node3D = e[0]
			var s := maxf(0.0, lead - float(e[1]))
			var a := StoneTrolls.along_path(_path, s)
			var b := StoneTrolls.along_path(_path, s + 0.6)
			var moving := not stoop and s > 0.0
			var y := _ground(a)
			if WorldLayout.on_bridge(a):
				y = maxf(y, hm.height(WorldLayout.road_closest(a + Vector2(-60, 0))[1].x, a.y) + 0.1)
			if node is Pony:
				var pony := node as Pony
				pony.facing = atan2(-(b - a).x, -(b - a).y)
				pony.rotation.y = pony.facing
				pony.global_position = Vector3(a.x, y, a.y)
				pony._play("walk" if moving else "idle", 0.85)
			else:
				var person := node as Person
				var rider: bool = e[2] == "frodo"
				if rider:   # in the saddle, a little behind the pony's middle
					var back := Vector2(sin(atan2(-(b - a).x, -(b - a).y)), cos(atan2(-(b - a).x, -(b - a).y))) * 0.05
					a += back
				node.global_position = Vector3(a.x, y + (FRODO_SEAT if rider else 0.0), a.y)
				node.rotation.y = atan2(-(b - a).x, -(b - a).y)
				if rider:
					person.stance = "ride"
					person.animate(dt, 0.12, false, true)
				elif e[2] == "strider" and stoop:
					person.animate(dt, 0.0, true, true)   # the Ranger stoops for the stone
				else:
					person.animate(dt, PACE_OF(moving) / node.scale.x, false, true)
			if hp.distance_to(a) < StoneTrolls.WARY:
				near = true
		if near:
			_say("wary", "The tall Ranger turns and looks hard at you, his hand on his sword hilt. Then he says something low to the others, and they go on, quicker.")
		if stoop:
			_say("stoop", "In the middle of the bridge the Ranger stops, stoops, and takes something up from between the stones. He looks at it a long moment in his hand.")
		if StoneTrolls.stone_taken(_path, _t):
			state.flags["stone_taken"] = true
		if lead > StoneTrolls.bridge_s(_path) + 300.0:
			_say("off", "Beyond the bridge they leave the Road, and go north up into the wooded hills.")
		if StoneTrolls.party_gone(_path, _t):
			state.flags["party_gone"] = true
			state.flags["stone_taken"] = true
			_free_party()
	elif not _party.is_empty():
		_free_party()
	# Following them: the trail's start, and the clearing.
	_fire.visible = state.flags.has("party_gone")
	_enter("trail_start", hp.distance_to(StoneTrolls.turn_off()) < 25.0 and state.flags.has("party_gone"))
	_enter("troll_clearing", hp.distance_to(StoneTrolls.centre()) < WorldLayout.TROLL_CLEARING_RADIUS + 8.0 and state.flags.has("party_gone"))
	if hp.distance_to(StoneTrolls.centre()) < 60.0:
		_say("trolls", "Among the trees ahead stand three huge grey shapes, still as standing stones.")

static func PACE_OF(moving: bool) -> float:
	return StoneTrolls.PACE if moving else 0.0

func _enter(key: String, inside: bool) -> void:
	if inside and not _was_in.get(key, false) and on_event.is_valid():
		on_event.call("enter", key)
	_was_in[key] = inside
