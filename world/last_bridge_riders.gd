## The Last Bridge, 8 to 11 October (core/last_bridge.gd): three black riders on black horses hold
## the bridge, and a cold dread keeps the hero back from it. On the 11th the rider of the Elves
## comes down the Road from the east on a white horse, shining; the black riders fly west before
## him, he lays a pale green stone on the bridge and rides after them. The hero only watches, then
## may go and look at the stone (it stays where it was laid).
class_name LastBridgeRiders
extends Node3D

const SEAT := 0.78             # the rider's root above the horse's feet (a full-sized horse)
const SEAT_BACK := -0.1         # behind the horse's origin (negative: ahead of it, behind the withers)

var hm: HeightMap
var hero: Node3D
var state: QuestState
var sky: SkyRig
var story_info: Dictionary
var hud: GameHud
var on_stone: Callable         # the hero looks at the stone
var _black: Array = []         # [Pony, Person]
var _white: Array = []
var _shine: OmniLight3D
var _stone: MeshInstance3D
var _stone_use: Usable
var _t := -1.0                 # seconds since the white rider was first seen
var _said := {}
var _deck_y := 0.0
static var start_at := -1.0    # pictures only (--white=seconds)

func setup(heights: HeightMap, the_hero: Node3D, quests: QuestState, the_sky: SkyRig, info: Dictionary) -> void:
	hm = heights
	hero = the_hero
	state = quests
	sky = the_sky
	story_info = info
	var c := WorldLayout.LAST_BRIDGE
	var rx := WorldLayout.river_x(c.y)
	var w := Vector2(rx - WorldLayout.BRIDGE_HALF_SPAN, c.y)
	var e := Vector2(rx + WorldLayout.BRIDGE_HALF_SPAN, c.y)
	var wy: Vector2 = WorldLayout.road_closest(w)[1]
	var ey: Vector2 = WorldLayout.road_closest(e)[1]
	_deck_y = maxf(hm.height(wy.x, wy.y), hm.height(ey.x, ey.y)) + 0.1

## The ground under p, or the bridge's deck where the Road runs over it.
func _ground(p: Vector2) -> float:
	if WorldLayout.on_bridge(p):
		return maxf(hm.height(p.x, p.y), _deck_y)
	return hm.height(p.x, p.y)

## A horse with a rider on it. The rider sits the horse (the "ride" clip), moved with it.
func _mount(id: String, at: Vector2, coat: Color) -> Array:
	var horse := Pony.new()
	horse.size = 1.0
	add_child(horse)
	horse.setup(hm, at, PI * 0.5, coat)
	horse.set_physics_process(false)   # moved here (and kept on the bridge's deck), not led
	var rider: Person = null
	if story_info.has(id):
		var info: Dictionary = story_info[id]
		rider = Person.new()
		rider.model_path = info.model
		rider.tints = Townsfolk.to_tints(info.tints)
		rider.stance = "ride"
		add_child(rider)
		rider.scale = Vector3.ONE * float(info.get("scale", 1.0))
	var m := [horse, rider]
	_place(m, at, PI * 0.5, 0.0, 0.016)
	return m

func _place(m: Array, at: Vector2, facing: float, speed: float, dt: float) -> void:
	var horse: Pony = m[0]
	var y := _ground(at)
	horse.global_position = Vector3(at.x, y, at.y)
	horse.facing = facing
	horse.rotation.y = facing
	if speed < 0.3:
		horse._play("idle", 1.0)
	elif speed < 6.0:
		horse._play("walk", clampf(speed / (Pony.WALK / Pony.SIZE), 0.5, 2.0))
	else:
		horse._play("canter", clampf(speed / 12.0, 0.8, 1.8))
	var rider: Person = m[1]
	if rider:
		var back := -horse.forward() * SEAT_BACK
		rider.global_position = Vector3(at.x + back.x, y + SEAT, at.y + back.y)
		rider.rotation.y = facing
		rider.animate(dt, clampf(speed / 12.0, 0.15, 1.6), false, true)

func _say(key: String, text: String) -> void:
	if _said.has(key) or hud == null:
		return
	_said[key] = true
	hud.say(text, 6.0)

static func _facing(a: Vector2, b: Vector2, fallback: float) -> float:
	var d := b - a
	if d.length() < 0.01:
		return fallback
	return atan2(-d.x, -d.y)

func _make_black() -> void:
	for i in LastBridge.RIDERS:
		var m := _mount("wraith", LastBridge.rider_post(i), Color(0.04, 0.04, 0.045))
		if m[1]:
			WeathertopNight._faceless(m[1])
		_black.append(m)

func _make_white() -> void:
	var m := _mount("glorfindel", LastBridge.white_rider_at(0.0), Color(1.0, 1.0, 1.0))
	_white = m
	var horse: Pony = m[0]
	# He shines, as if a light were in him: a soft white light about him and his horse.
	_shine = OmniLight3D.new()
	_shine.light_color = Color(0.92, 0.95, 1.0)
	_shine.omni_range = 14.0
	_shine.light_energy = 2.2
	_shine.position.y = 2.2
	horse.add_child(_shine)
	for mi: MeshInstance3D in horse.find_children("*", "MeshInstance3D", true, false):
		for k in mi.get_surface_override_material_count():
			var mat := mi.get_surface_override_material(k) as BaseMaterial3D
			if mat:
				mat.emission_enabled = true
				mat.emission = Color(0.9, 0.92, 1.0)
				mat.emission_energy_multiplier = 0.35

func _free(m: Array) -> void:
	for n: Node in m:
		if n and is_instance_valid(n):
			n.queue_free()

## The stone on the deck once he has laid it: small, pale green, clear.
func _show_stone() -> void:
	if _stone:
		return
	var at := LastBridge.stone_at()
	_stone = MeshInstance3D.new()
	var sm := SphereMesh.new()
	sm.radius = 0.035
	sm.height = 0.05
	sm.radial_segments = 10
	sm.rings = 6
	_stone.mesh = sm
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.62, 0.86, 0.7, 0.8)
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	mat.roughness = 0.05
	mat.metallic_specular = 1.0
	mat.emission_enabled = true
	mat.emission = Color(0.4, 0.8, 0.55)
	mat.emission_energy_multiplier = 0.4
	_stone.material_override = mat
	add_child(_stone)
	_stone.global_position = Vector3(at.x, _ground(at) + 0.03, at.y)

func _process(dt: float) -> void:
	if hero == null:
		return
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	var beat := Tale.beat(state)
	var hour := sky.clock.hour if sky else 12.0
	if LastBridge.in_view(hp):
		state.flags["bridge_in_view"] = true
	else:
		state.flags.erase("bridge_in_view")
	var held := beat == Tale.BRIDGE_HELD
	if held:
		# A night spent within sight of them, and the next day comes round (core/tale.gd).
		if state.flags.has("bridge_in_view"):
			state.flags["bridge_seen"] = true
		if state.flags.has("bridge_seen") and (hour < 5.0 or hour >= 22.0):
			state.flags["bridge_night"] = true
		if state.flags.has("bridge_night") and hour >= 6.0 and hour < 22.0:
			state.flags["bridge_waited"] = true
	var riders_out := held or beat == Tale.WHITE_RIDER and _t < LastBridge.GALLOP + LastBridge.ROUT + 1.0 \
		and not state.check({"quest": "last_bridge", "stage": "stone"}) and not state.check({"quest": "last_bridge", "done": true})
	if riders_out and _black.is_empty():
		_make_black()
	if beat == Tale.WHITE_RIDER and _t < 0.0 and not riders_out:
		_t = 1.0e9      # loaded after it happened: nothing more to see
	var d := 0.0
	if held:
		for i in _black.size():
			_place(_black[i], LastBridge.rider_post(i), PI * 0.5, 0.0, dt)   # facing west
		d = LastBridge.dread(hp, true)
		if state.flags.has("bridge_in_view"):
			_say("held", "On the Last Bridge three black riders sit their black horses, facing west, as still as stones.")
	if beat == Tale.WHITE_RIDER and _t < 1.0e8:
		if _t < 0.0:
			_t = maxf(0.0, start_at)
			_make_white()
		_t += dt
		var ph := LastBridge.phase(_t)
		for i in _black.size():
			var a := LastBridge.rider_at(i, _t)
			var b := LastBridge.rider_at(i, _t + 0.25)
			_place(_black[i], a, _facing(a, b, PI * 0.5), a.distance_to(b) / 0.25, dt)
		if not _white.is_empty():
			var a := LastBridge.white_rider_at(_t)
			var b := LastBridge.white_rider_at(_t + 0.25)
			var face: float = (_white[0] as Pony).facing
			_place(_white, a, _facing(a, b, face), a.distance_to(b) / 0.25, dt)
		if _t < LastBridge.GALLOP * 0.7:
			d = LastBridge.dread(hp, true) * (1.0 - _t / (LastBridge.GALLOP * 0.7))
		if ph == "gallop" and _t > LastBridge.GALLOP * 0.55:
			_say("rout", "The black riders wheel their horses and fly west along the Road. Down to the bridge comes a rider on a white horse, and a light is about him, as if it shone through him.")
		if ph == "halt":
			_say("halt", "On the middle of the bridge the white rider halts, and stoops from the saddle a moment.")
			if _t >= LastBridge.GALLOP + 0.5:
				_show_stone()
		if ph == "pursue":
			_say("pursue", "Then he is away after them, swift as wind, and the Road is empty.")
			if state.check({"quest": "last_bridge", "stage": "held"}):
				state.apply([{"quest": "last_bridge", "stage": "stone"}])
		if ph == "gone":
			for m: Array in _black:
				_free(m)
			_black.clear()
			_free(_white)
			_white = []
			_t = 1.0e9
	if beat >= Tale.WHITE_RIDER and _t >= 1.0e8 or beat > Tale.WHITE_RIDER:
		if not _black.is_empty():
			for m: Array in _black:
				_free(m)
			_black.clear()
		_show_stone()
		if state.check({"quest": "last_bridge", "stage": "held"}):
			state.apply([{"quest": "last_bridge", "stage": "stone"}])
	if _stone and _stone_use == null and state.check({"quest": "last_bridge", "stage": "stone"}):
		_stone_use = Usable.new()
		_stone_use.verb = "Look at"
		_stone_use.label = "a pale green stone"
		_stone_use.reach = 2.5
		add_child(_stone_use)
		_stone_use.global_position = _stone.global_position + Vector3(0, 0.25, 0)
		_stone_use.on_use = func(_by) -> void:
			if on_stone.is_valid():
				on_stone.call()
			_stone_use.queue_free()
	# After the stone is laid, a night passes before the Ranger comes for it (core/tale.gd).
	if state.check({"quest": "last_bridge", "done": true}) and (hour < 5.0 or hour >= 22.0):
		state.flags["stone_night"] = true
	if _stone:
		_stone.visible = not state.flags.has("stone_taken")
	if "dread_from" in hero:
		hero.dread_from["last_bridge"] = d
	if d > 0.05:
		_say("dread", "A cold dread comes over you as you go nearer the bridge: your legs will hardly carry you, and your breath comes short.")
