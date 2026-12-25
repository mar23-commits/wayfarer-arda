## Plays every sound of the game (rules in core/hearing.gd, files made by tools/sounds/make_sounds.py).
## Anything that makes a noise calls Sounds.play(kind, where); without a Sounds in the world (tests,
## pictures) nothing happens.
class_name Sounds
extends Node3D

const VOICES := 28              # sounds at once; a new one takes the place of the oldest
const NEAR_STEPS := 16.0        # whose steps are heard
const BUSES := {"Deeds": "sound", "Land": "land_sound"}      # bus -> its setting

static var now: Sounds
var hero: Node3D
var hm: HeightMap
var sky: SkyRig
var _mask: Image
var _streams := {}
var _voices: Array[AudioStreamPlayer3D] = []
var _next := 0
var state: QuestState          # (its gold is heard as it comes and goes)
var _gold := -1
var _loops := {}                # kind -> AudioStreamPlayer
var _call := 4.0                # till the next bird
var _look := 0.0
var _water := 999.0
var _wood := 0.0
var _town := false
var _paths: Image
var _index: Image

func _enter_tree() -> void:
	now = self

func _exit_tree() -> void:
	if now == self:
		now = null

static func make_buses() -> void:
	for bus: String in BUSES:
		if AudioServer.get_bus_index(bus) < 0:
			AudioServer.add_bus()
			AudioServer.set_bus_name(AudioServer.bus_count - 1, bus)
		set_volume(BUSES[bus], float(SettingsStore.get_value(BUSES[bus], 0.8)))

## `share`: 0 (off) to 1.
static func set_volume(setting: String, share: float) -> void:
	var i := AudioServer.get_bus_index(BUSES.find_key(setting))
	if i >= 0:
		AudioServer.set_bus_mute(i, share < 0.01)
		AudioServer.set_bus_volume_db(i, linear_to_db(maxf(share, 0.01)) + 3.0)

func setup(heights: HeightMap, the_hero: Node3D, the_sky: SkyRig, mask: Texture2D) -> void:
	hm = heights
	hero = the_hero
	sky = the_sky
	process_mode = Node.PROCESS_MODE_ALWAYS
	make_buses()
	_mask = mask.get_image()
	if _mask.is_compressed():
		_mask.decompress()
	for i in VOICES:
		var v := AudioStreamPlayer3D.new()
		v.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		v.bus = "Deeds"
		add_child(v)
		_voices.append(v)
	for kind: String in ["wind", "stream", "crickets", "rain"]:
		var p := AudioStreamPlayer.new()
		p.stream = loop(kind)
		p.volume_db = -80.0
		p.bus = "Land"
		add_child(p)
		_loops[kind] = p

static func loop(kind: String) -> AudioStream:
	var s := load("res://assets/sounds/%s.ogg" % kind) as AudioStreamOggVorbis
	s.loop = true
	return s

## `kind` from Hearing.KINDS, heard from `at`; `louder` in dB.
static func play(kind: String, at: Vector3, louder := 0.0, bus := "Deeds", pitch := 1.0) -> void:
	if now and kind != "":
		now._play(kind, at, louder, bus, pitch)

func _play(kind: String, at: Vector3, louder: float, bus: String, pitch: float) -> void:
	var k: Array = Hearing.KINDS[kind]
	var ear := get_viewport().get_camera_3d()
	if ear and ear.global_position.distance_to(at) > float(k[1]):
		return
	if not _streams.has(kind):
		var all: Array = []
		for i in int(k[0]):
			all.append(load(Hearing.file(kind, i)))
		_streams[kind] = all
	var v := _voices[_next]
	_next = (_next + 1) % VOICES
	v.stream = _streams[kind].pick_random()
	v.pitch_scale = pitch * randf_range(1.0 - float(k[2]), 1.0 + float(k[2]))
	v.volume_db = louder
	v.max_distance = float(k[1])
	v.unit_size = clampf(float(k[1]) * 0.16, 3.0, 40.0)
	v.bus = bus
	v.global_position = at
	v.play()

## A foot comes down at `at`.
static func step(at: Vector3, speed: float, sneaking: bool, bare: bool, louder := 0.0) -> void:
	if now:
		now._play(Hearing.step(now.ground(at), bare), at, Hearing.step_loudness(speed, sneaking) + louder, "Deeds", 1.0)

func ground(at: Vector3) -> String:
	if sky.indoors:
		return "step_wood"
	var p := Vector2(at.x, at.z)
	var land := hm.height(p.x, p.y)
	if at.y > land + 0.7:           # on a bridge, a stair, a floor
		return "step_wood"
	var px := GroundMask.world_to_px(p)
	var c := _mask.get_pixel(clampi(int(px.x), 0, _mask.get_width() - 1), clampi(int(px.y), 0, _mask.get_height() - 1))
	return Hearing.ground(c, water_over(p, land), PathMap.on_path(p), false)

## How deep the water stands over the land at p (m; 0 where it is dry).
static func water_over(p: Vector2, land: float) -> float:
	var top := -INF
	if WorldLayout.brandywine_distance(p) < WorldLayout.BRANDYWINE_WIDTH * 0.5:
		top = WorldLayout.BRANDYWINE_LEVEL
	elif WorldLayout.river_distance(p) < WorldLayout.RIVER_WIDTH * 0.5:
		top = WorldLayout.RIVER_LEVEL
	elif absf(p.x - WorldLayout.loudwater_x(p.y)) < WorldLayout.LOUDWATER_WIDTH * 0.5:
		top = WorldLayout.LOUDWATER_LEVEL
	return maxf(0.0, top - land)

## How far the nearest running water is.
static func to_water(p: Vector2) -> float:
	return minf(minf(WorldLayout.river_distance(p) - WorldLayout.RIVER_WIDTH * 0.5, WorldLayout.brandywine_distance(p) - WorldLayout.BRANDYWINE_WIDTH * 0.5),
		minf(absf(p.x - WorldLayout.loudwater_x(p.y)) - WorldLayout.LOUDWATER_WIDTH * 0.5, VillagePlan.water_distance(p)))

func _process(dt: float) -> void:
	if hero == null or not hero.is_inside_tree():
		return
	var here := Vector2(hero.global_position.x, hero.global_position.z)
	if state and state.gold != _gold:
		if _gold >= 0:
			_play("coins", hero.global_position + Vector3.UP, 0.0, "Deeds", 1.0)
		_gold = state.gold
	_look -= dt
	if _look <= 0.0:
		_look = 0.5
		_water = to_water(here)
		_wood = WorldLayout.forest_density(here, 0.5)
		_town = WorldLayout.town_ellipse(here) < 1.0 or VillagePlan.near_village(here)
	var hour := sky.clock.hour
	var month := BirdLife.month_of(sky.clock.day_of_year)
	var inside := -16.0 if sky.indoors else 0.0
	_ease("wind", lerpf(-15.0, -5.0, clampf(hm.height(here.x, here.y) / 160.0, 0.0, 1.0)) + 3.0 * _wood + inside, dt)
	_ease("stream", linear_to_db(clampf(1.0 - _water / 45.0, 0.0, 1.0) ** 2) - 3.0 + inside * 2.0, dt)
	_ease("crickets", linear_to_db(Hearing.crickets(hour, month)) + inside * 2.0, dt)
	_ease("rain", linear_to_db(sky.rain if "rain" in sky else 0.0) - 2.0 + inside * 0.7, dt)
	_call -= dt
	if _call <= 0.0 and not get_tree().paused:
		_call = randf_range(4.0, 14.0) * (2.2 if hour < 5.0 or hour > 20.5 else 1.0)
		if not sky.indoors:
			_sing(hour, month)

func _sing(hour: float, month: int) -> void:
	var all := Hearing.callers(hour, month, _wood, _town)
	var sum := 0.0
	for c: Array in all:
		sum += float(c[1])
	var roll := randf() * sum
	for c: Array in all:
		roll -= float(c[1])
		if roll <= 0.0:
			var reach: float = Hearing.KINDS[c[0]][1]
			var off := Vector2.from_angle(randf() * TAU) * randf_range(0.2, 0.7) * reach
			var at := hero.global_position + Vector3(off.x, 0.0, off.y)
			at.y = hm.height(at.x, at.z) + 6.0
			_play(c[0], at, 0.0, "Land", 1.0)
			return

func _ease(kind: String, want: float, dt: float) -> void:
	var p: AudioStreamPlayer = _loops[kind]
	want = maxf(want, -80.0)
	if want > -60.0 and not p.playing:
		p.play(randf() * p.stream.get_length())
	p.volume_db = move_toward(p.volume_db, want, dt * (60.0 if p.volume_db < -50.0 else 14.0))
	if p.playing and p.volume_db <= -60.0 and want <= -60.0:
		p.stop()

## A sound that goes on by a thing (a fire), as its child.
static func hum(on: Node3D, kind: String, reach: float, loud := 0.0) -> void:
	if now == null:
		return
	var p := AudioStreamPlayer3D.new()
	p.stream = loop(kind)
	p.max_distance = reach
	p.unit_size = reach * 0.16
	p.volume_db = loud
	p.bus = "Land"
	p.autoplay = true
	on.add_child(p)
