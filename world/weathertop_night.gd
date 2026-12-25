## The night of 6 October under Weathertop (core/weathertop.gd): the Ranger and the four hobbits
## at their fire in the dell, and the five black shapes that come up the slopes to it. The hero
## sees it from off the hill; near the dell a dread holds them back. Next morning the camp is
## empty. Nothing here lets the hero into that fight.
class_name WeathertopNight
extends Node3D

var hm: HeightMap
var hero: Node3D
var state: QuestState
var sky: SkyRig
var story_info: Dictionary
var hud: GameHud
var on_dell_entered: Callable
var _fire: Fire
var _flare: OmniLight3D
var _campers: Array[Person] = []
var _wraiths: Array[Person] = []
var _t := -1.0                 # seconds since the shapes were first seen (-1: not yet)
var _said := {}
var _was_in_dell := false
static var start_at := -1.0    # pictures only (--dread=seconds): start the shapes this far on
## Its folk are moved every frame, so nothing smooths them between the ticks a second time.
func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func setup(heights: HeightMap, the_hero: Node3D, quests: QuestState, the_sky: SkyRig, info: Dictionary) -> void:
	hm = heights
	hero = the_hero
	state = quests
	sky = the_sky
	story_info = info
	var d := Weathertop.dell()
	position = Vector3(d.x, hm.height(d.x, d.y), d.y)
	_fire = Fire.new()
	_fire.radius = 0.5
	_fire.burn = 1.0e9
	_fire.dps = 0.0
	_fire.cookable = false
	add_child(_fire)
	_fire.visible = false
	_flare = OmniLight3D.new()
	_flare.light_color = Color(1.0, 0.62, 0.3)
	_flare.omni_range = 40.0
	_flare.light_energy = 0.0
	_flare.position.y = 2.0
	add_child(_flare)

## The five at the fire: the Ranger standing, the hobbits round it.
func _make_campers() -> void:
	var at := {"strider": Vector2(0, -2.4), "frodo": Vector2(1.6, 0.9), "sam": Vector2(-1.7, 0.8), "merry": Vector2(0.7, 1.9), "pippin": Vector2(-0.8, -1.7)}
	for id: String in at:
		var p := _person(id, Weathertop.dell() + at[id])
		if p:
			p.look_at(Vector3(Weathertop.dell().x, p.global_position.y, Weathertop.dell().y), Vector3.UP, true)
			_campers.append(p)

func _make_wraiths() -> void:
	for i in Weathertop.WRAITHS:
		var p := _person("wraith", Weathertop.wraith_at(i, 0.0))
		if p == null:
			return
		_wraiths.append(p)
		_faceless(p)

func _person(id: String, at: Vector2) -> Person:
	if not story_info.has(id):
		return null
	var info: Dictionary = story_info[id]
	var p := Person.new()
	p.model_path = info.model
	p.tints = Townsfolk.to_tints(info.tints)
	add_child(p)
	p.scale = Vector3.ONE * float(info.get("scale", 1.0))
	p.global_position = Vector3(at.x, hm.height(at.x, at.y), at.y)
	return p

## No face under the hood: only black, and no eyes, teeth, brows or hair.
static func _faceless(p: Person) -> void:
	var black := StandardMaterial3D.new()
	black.albedo_color = Color(0.01, 0.01, 0.012)
	black.roughness = 1.0
	for m: Node in p.find_children("*", "MeshInstance3D", true, false):
		var mi := m as MeshInstance3D
		var n := mi.name.to_lower()
		if n.contains("high-poly") or n.contains("eye") or n.contains("teeth") or n.contains("hair") or n.contains("brow") or n.contains("lash"):
			mi.visible = false
		else:
			mi.material_override = black

func _say(key: String, text: String) -> void:
	if _said.has(key) or hud == null:
		return
	_said[key] = true
	hud.say(text, 6.0)

func _process(dt: float) -> void:
	if hero == null:
		return
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	var near := hp.distance_to(Weathertop.crown()) < 2500.0
	if near:
		state.flags["near_weathertop"] = true
	else:
		state.flags.erase("near_weathertop")
	var beat := Tale.beat(state)
	var hour := sky.clock.hour if sky else 12.0
	var night := beat == Tale.DELL_NIGHT
	_fire.visible = night
	if night and _campers.is_empty():
		_make_campers()
	elif not night and not _campers.is_empty():
		for c in _campers:
			c.queue_free()
		_campers.clear()
	for c in _campers:
		c.animate(dt, 0.0, false, true)
	# The shapes come once it is full dark.
	if night and _t < 0.0 and (hour >= 21.0 or hour < 4.0):
		_t = maxf(0.0, start_at)
		_make_wraiths()
		_say("shapes", "Out on the dark slopes below the dell, something moves: black shapes, darker than the night, climbing slowly toward the little fire.")
	var d := 0.0
	if _t >= 0.0 and night:
		_t += dt
		var ph := Weathertop.night_phase(_t)
		for i in _wraiths.size():
			var w := _wraiths[i]
			var a := Weathertop.wraith_at(i, _t)
			var b := Weathertop.wraith_at(i, _t + 0.25)
			var speed := a.distance_to(b) / 0.25
			w.global_position = Vector3(a.x, hm.height(a.x, a.y), a.y)
			if speed > 0.05:
				w.rotation.y = atan2(-(b - a).x, -(b - a).y) + PI
			w.animate(dt, speed, false, true)
			w.visible = ph != "gone"
		_flare.light_energy = 12.0 * absf(sin(_t * 9.0)) if ph == "flare" else 0.0
		if ph == "flare":
			_say("flare", "A shrill cry rings out of the dell, and fire leaps up there: brands swung and flung. The black shapes waver.")
		elif ph == "flee":
			_say("flee", "The shapes draw back from the dell, and are gone into the dark. Below, the little fire is built up high, and burns on all night.")
		d = Weathertop.dread(hp, _t)
	if "dread_from" in hero:
		hero.dread_from["weathertop"] = d
	if d > 0.05:
		_say("dread", "A cold dread comes over you: your legs will hardly carry you nearer, and your breath comes short.")
	if d > 0.8:
		state.flags["felt_dread"] = true
	if beat == Tale.DELL_MORNING and not _wraiths.is_empty():
		for w in _wraiths:
			w.queue_free()
		_wraiths.clear()
	var in_dell := hp.distance_to(Weathertop.dell()) < 30.0
	if in_dell and not _was_in_dell and on_dell_entered.is_valid():
		on_dell_entered.call()
	_was_in_dell = in_dell
