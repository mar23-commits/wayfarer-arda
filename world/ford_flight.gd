## The flight to the Ford of Bruinen, 20 October (core/ford.gd), seen from afar: the white horse
## with Frodo on it, the nine black riders, the flood that sweeps them away, the fire on the bank.
class_name FordFlightWorld
extends Node3D

var hm: HeightMap
var hero: Node3D
var state: QuestState
var sky: SkyRig
var story_info: Dictionary
var hud: GameHud
var _white: Array = []
var _black: Array = []
var _fire: Array = []           # [Person, OmniLight3D]
var _flood: MeshInstance3D
var _flood_mat: ShaderMaterial
var _t := -1.0
var _said := {}
static var start_at := -1.0     # pictures only (--ford=seconds)
## Its folk are moved every frame, so nothing smooths them between the ticks a second time.
func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func setup(heights: HeightMap, the_hero: Node3D, quests: QuestState, the_sky: SkyRig, info: Dictionary) -> void:
	hm = heights
	hero = the_hero
	state = quests
	sky = the_sky
	story_info = info

func _ground(p: Vector2) -> float:
	return maxf(hm.height(p.x, p.y), WorldLayout.LOUDWATER_LEVEL - 0.4)

func _say(key: String, text: String) -> void:
	if _said.has(key) or hud == null:
		return
	_said[key] = true
	hud.say(text, 6.0)

## The flood: a strip over the river from far upstream to well below the Ford, drawn only behind
## its moving front (shaders/flood.gdshader).
func _make_flood() -> void:
	var down := FordFlight.downstream()
	var f := WorldLayout.ford()
	var origin := f - down * FordFlight.WAVE_FROM
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var half := WorldLayout.LOUDWATER_WIDTH * 0.5 + 6.0
	var y := WorldLayout.LOUDWATER_LEVEL + 0.6
	var z := origin.y
	var step := 4.0
	var end_z := f.y + 260.0
	while z < end_z:
		var x0 := WorldLayout.loudwater_x(z)
		var x1 := WorldLayout.loudwater_x(z + step)
		var a := Vector3(x0 - half, y, z)
		var b := Vector3(x0 + half, y, z)
		var c := Vector3(x1 - half, y, z + step)
		var d := Vector3(x1 + half, y, z + step)
		for v in [a, b, c, b, d, c]:
			st.add_vertex(v)
		z += step
	_flood = MeshInstance3D.new()
	_flood.mesh = MeshKit.finish(st)
	_flood_mat = ShaderMaterial.new()
	_flood_mat.shader = load("res://shaders/flood.gdshader")
	_flood_mat.set_shader_parameter("origin", origin)
	_flood_mat.set_shader_parameter("down_dir", down)
	_flood.material_override = _flood_mat
	_flood.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_flood)

func _make() -> void:
	_white = Mounts.make(self, hm, story_info, "frodo", FordFlight.white_at(0.0), Color(1, 1, 1), Mounts.HOBBIT_SEAT)
	for i in FordFlight.RIDERS:
		var m := Mounts.make(self, hm, story_info, "wraith", FordFlight.rider_at(i, 0.0), Color(0.04, 0.04, 0.045))
		if m[1]:
			WeathertopNight._faceless(m[1])
		_black.append(m)
	# The fire-bearers: the Elf, the Ranger, and three hobbits, with burning brands.
	for id: String in ["glorfindel", "strider", "sam", "merry", "pippin"]:
		if not story_info.has(id):
			continue
		var info: Dictionary = story_info[id]
		var p := Person.new()
		p.model_path = info.model
		p.tints = Townsfolk.to_tints(info.tints)
		add_child(p)
		p.scale = Vector3.ONE * float(info.get("scale", 1.0))
		p.visible = false
		var light := OmniLight3D.new()
		light.light_color = Color(1.0, 0.6, 0.28)
		light.omni_range = 9.0
		light.light_energy = 3.0
		light.position = Vector3(0.35, 1.9, -0.2)
		p.add_child(light)
		_fire.append([p, light])
	_make_flood()

func _free() -> void:
	Mounts.free_all(_white)
	for m: Array in _black:
		Mounts.free_all(m)
	for e: Array in _fire:
		if is_instance_valid(e[0]):
			(e[0] as Node).queue_free()
	if _flood:
		_flood.queue_free()
	_white = []
	_black.clear()
	_fire.clear()
	_flood = null

func _process(dt: float) -> void:
	if hero == null:
		return
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	if FordFlight.near(hp):
		state.flags["near_ford"] = true
	else:
		state.flags.erase("near_ford")
	var on := Tale.beat(state) == Tale.FORD and not state.check({"quest": "the_ford", "done": true})
	var d := 0.0
	if on:
		if _t < 0.0:
			_t = maxf(0.0, start_at)
			_make()
		_t += dt
		var a := FordFlight.white_at(_t)
		var b := FordFlight.white_at(_t + 0.25)
		Mounts.place(_white, a, _ground(a), Mounts.facing(a, b, (_white[0] as Pony).facing), a.distance_to(b) / 0.25, dt)
		for i in _black.size():
			var ra := FordFlight.rider_at(i, _t)
			var rb := FordFlight.rider_at(i, _t + 0.25)
			var m: Array = _black[i]
			var sink := 0.0
			if _t > FordFlight.flood_hits():
				sink = clampf((_t - FordFlight.flood_hits()) / FordFlight.SWEEP, 0.0, 1.0) * 2.4
			Mounts.place(m, ra, _ground(ra) - sink, Mounts.facing(ra, rb, (m[0] as Pony).facing), ra.distance_to(rb) / 0.25, dt)
			for n in m:
				if n is Node3D:
					(n as Node3D).visible = not FordFlight.swept(i, _t)
		for i in _fire.size():
			var person: Person = _fire[i][0]
			var fa := FordFlight.fire_at(i, _t)
			var fb := FordFlight.fire_at(i, _t + 0.25)
			person.visible = _t > FordFlight.flood_hits() - FordFlight.FIRE_AFTER - 6.0
			person.global_position = Vector3(fa.x, hm.height(fa.x, fa.y), fa.y)
			person.rotation.y = Mounts.facing(fa, fa + FordFlight.along(), 0.0)
			person.animate(dt, fa.distance_to(fb) / 0.25 / person.scale.x, false, true)
			(_fire[i][1] as OmniLight3D).light_energy = 3.0 + sin(_t * 17.0 + i) * 0.8
		var wave := (_t - FordFlight.wave_starts()) * FordFlight.WAVE_SPEED
		_flood_mat.set_shader_parameter("front_along", wave)
		d = FordFlight.dread(hp, _t)
		if _t > FordFlight.white_crosses() - 6.0:
			_say("white", "The white horse flies down to the Ford with the little rider clinging on; it plunges through the water in a burst of spray and up the far bank, and there it stands.")
		if _t > FordFlight.riders_halt():
			_say("halt", "The black riders come after, nine of them, and halt at the water's edge, as if the river forbade them.")
		if _t > FordFlight.wave_starts() - 1.0:
			_say("ride_in", "Then they spur their horses into the Ford. Up the river comes a roaring.")
		if _t > FordFlight.flood_hits() - 3.0:
			_say("flood", "Down the river a flood comes foaming, its crests like white horses charging; behind the riders on the bank there is fire. The water takes them all.")
		if FordFlight.done(_t):
			_free()
			state.apply([{"quest": "the_ford", "complete": "flood"}, {"quest": "rivendell", "stage": "seek"}])
	if "dread_from" in hero:
		hero.dread_from["ford"] = d
	if d > 0.05:
		_say("dread", "A cold dread comes over you as the black riders pass: your legs will hardly carry you.")
