## The birds (core/bird_life.gd): a few flights in the sky round the hero, by the place, the hour and the
## season, and crows, robins, ducks and swans on the ground and the water, who fly up when you come too
## near. All of a kind in the air are drawn in one go; the shader beats their wings.
class_name Birds
extends Node3D

const MOST := 90               # of one kind in the air
const COMES := 30.0            # seconds a flight takes to come in from far off, and to leave
const FROM := 420.0
const DROPPED := 260.0      # metres from the middle of its ground: it goes, and another comes

var hm: HeightMap
var th: TerrainHeight
var hero: Node3D
var clock: SkyClock
var flights: Array = []
var settled := {}              # Vector2i -> {kind, birds: [FarmAnimal], pos}
var _cells := {}               # Vector2i -> BirdLife.settled_in, looked up once
var _flown := {}               # Vector2i -> seconds until birds settle there again
var _meshes := {}              # kind -> MultiMeshInstance3D
var _solid := {}               # Vector2i -> buildings near that cell
var _rng := RandomNumberGenerator.new()
var _look := 0.0
var _was := Vector2.INF

func setup(heights: HeightMap, the_hero: Node3D, the_clock: SkyClock) -> void:
	hm = heights
	hero = the_hero
	clock = the_clock
	th = TerrainHeight.new()
	_rng.seed = 41
	var all := TownPlan.buildings(hm) + FarmPlan.buildings()
	for id: String in VillagePlan.VILLAGES:
		all += VillagePlan.houses(hm, id) + VillagePlan.works(id)
	for h: Dictionary in all:
		var c := Vector2i((h.pos / BirdLife.GRID).floor())
		for z in range(-1, 2):
			for x in range(-1, 2):
				var at := c + Vector2i(x, z)
				if not _solid.has(at):
					_solid[at] = []
				_solid[at].append(h)

func _ground(p: Vector2) -> float:
	return hm.height(p.x, p.y)

func _process(dt: float) -> void:
	if hero:
		var p := hero.global_position
		step(dt, Vector2(p.x, p.z), clock.hour, BirdLife.month_of(clock.day_of_year))

func step(dt: float, here: Vector2, hour: float, month: int) -> void:
	var jump := here.distance_to(_was) > 150.0      # (the first look, or a long way in a moment)
	_was = here
	_look -= dt
	if jump:
		flights.clear()
	if _look <= 0.0 or jump:
		_look = 1.0
		_sky(here, hour, month, jump)
		_settle(here, hour)
	_fly(dt, here)
	for c: Vector2i in settled.keys():
		_live(c, dt, here)

## Keeps a few flights in the sky, no two of a kind.
func _sky(here: Vector2, hour: float, month: int, at_once: bool) -> void:
	for f: Dictionary in flights.duplicate():
		if f.t > f.life + COMES:
			flights.erase(f)
		elif not f.mode in ["wedge", "away"] and f.t < f.life and here.distance_to(f.at) > DROPPED:
			f.life = f.t
		elif f.mode != "away" and f.t < f.life and not BirdLife.flies(f.kind, hour, month):
			f.life = f.t      # (their hour is past: they go)
	var up := flights.filter(func(f): return f.mode != "away")
	for i in (12 if at_once else 1):
		if up.size() >= BirdLife.FLIGHTS:
			break
		var f := BirdLife.new_flight(here, hour, month, _rng, _ground)
		if f.is_empty() or flights.any(func(o): return o.kind == f.kind):
			continue
		f["t"] = COMES if at_once else 0.0
		f["from"] = Vector2.from_angle(_rng.randf() * TAU) * FROM
		flights.append(f)
		up.append(f)

## Where a bird is, with the coming in from afar and the going away again.
static func spot(f: Dictionary, i: int, t: float) -> Vector3:
	var p := BirdLife.place(f, i, t)
	if f.mode in ["wedge", "away"]:
		return p
	var off := 1.0 - smoothstep(0.0, COMES, t) + smoothstep(0.0, COMES, t - float(f.life)) * -1.0
	return p + Vector3(f.from.x, 14.0 * absf(off), f.from.y) * off

func _fly(dt: float, here: Vector2) -> void:
	var eye := Vector3(here.x, hm.height(here.x, here.y) + 1.7, here.y)
	var count := {}
	var boxes := {}      # kind -> what its birds fill
	for f: Dictionary in flights:
		f.t += dt
		if f.mode == "away" and f.t > f.life:
			continue
		var k: Dictionary = BirdLife.KINDS[f.kind]
		var mm := _drawn(f.kind)
		for i in f.n:
			var at: int = count.get(f.kind, 0)
			if at >= MOST:
				break
			count[f.kind] = at + 1
			var p := spot(f, i, f.t)
			var next := spot(f, i, f.t + 0.12)
			var after := spot(f, i, f.t + 0.5)
			var way := next - p
			if way.length() < 0.001:
				way = Vector3.FORWARD
			way.y *= 0.6
			if Vector2(way.x, way.z).length() < 0.01:      # straight up: its beak still points somewhere
				way.z -= 0.05
			var basis := Basis.looking_at(way.normalized(), Vector3.UP)
			# It leans into its turn.
			var turn := Vector2(way.x, way.z).angle_to(Vector2(after.x - next.x, after.z - next.z))
			basis = basis * Basis(Vector3.FORWARD, clampf(turn * 1.6, -0.9, 0.9))
			mm.set_instance_transform(at, Transform3D(basis.scaled(Vector3.ONE * BirdLife.seen_span(f.kind, p.distance_to(eye)) * 0.5), p))
			boxes[f.kind] = (boxes[f.kind] as AABB).expand(p) if boxes.has(f.kind) else AABB(p, Vector3.ZERO)
			var glide: float = 0.0 if f.mode == "away" else k.glide
			mm.set_instance_custom_data(at, Color(fposmod(i * 0.618 + float(f.seed) * 0.37, 1.0), float(k.beat) * (1.35 if f.mode == "away" else 1.0), glide, 0.0))
	for kind: String in _meshes:
		(_meshes[kind].multimesh as MultiMesh).visible_instance_count = count.get(kind, 0)
		_meshes[kind].visible = boxes.has(kind)
		if boxes.has(kind):      # (no wider than the birds: a huge box draws the sun's shadows of everything)
			_meshes[kind].custom_aabb = (boxes[kind] as AABB).grow(4.0)

func _drawn(kind: String) -> MultiMesh:
	if not _meshes.has(kind):
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.use_custom_data = true
		mm.use_colors = true      # (without them the mesh's own colours come out black)
		mm.mesh = BirdMesh.of(kind)
		mm.instance_count = MOST
		mm.visible_instance_count = 0
		for i in MOST:
			mm.set_instance_color(i, Color.WHITE)
		var mi := MultiMeshInstance3D.new()
		mi.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF      # moved every frame, not every tick
		mi.multimesh = mm
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.name = "Flying_" + kind
		add_child(mi)
		_meshes[kind] = mi
	return _meshes[kind].multimesh

## The birds on the ground and the water near the hero.
func _settle(here: Vector2, hour: float) -> void:
	for c: Vector2i in _flown.keys():
		_flown[c] -= 1.0
		if _flown[c] <= 0.0:
			_flown.erase(c)
	var mid := Vector2i(((here - WorldLayout.MIN) / BirdLife.GRID).floor())
	for z in range(-2, 3):
		for x in range(-2, 3):
			var c := mid + Vector2i(x, z)
			if settled.has(c) or _flown.has(c):
				continue
			if not _cells.has(c):
				_cells[c] = BirdLife.settled_in(c)
				if not _cells[c].is_empty() and not _open(_cells[c].pos, 2.0):
					_cells[c] = {}
			var s: Dictionary = _cells[c]
			if s.is_empty():
				continue
			var k: Dictionary = BirdLife.SETTLED[s.kind]
			if here.distance_to(s.pos) < float(k.within) and here.distance_to(s.pos) > float(k.flush) + 4.0 and BirdLife.in_hours(k.hours, hour):
				settled[c] = {"kind": s.kind, "pos": s.pos, "birds": _alight(s, c)}
	for c: Vector2i in settled.keys():
		var s: Dictionary = settled[c]
		var k: Dictionary = BirdLife.SETTLED[s.kind]
		if here.distance_to(s.pos) > float(k.within) + 25.0:
			_clear(c)
		elif not BirdLife.in_hours(k.hours, hour):
			_put_up(c, here)

func _open(p: Vector2, room: float) -> bool:
	return not (_solid.get(Vector2i((p / BirdLife.GRID).floor()), []) as Array).any(func(h): return TownPlan._near_box(h, p) < room)

func _alight(s: Dictionary, c: Vector2i) -> Array:
	var out: Array = []
	var r := RandomNumberGenerator.new()
	r.seed = hash(c)
	var swims: bool = s.kind in ["duck", "swan"]
	for i in s.n:
		var at: Vector2 = s.pos + Vector2.from_angle(TAU * i / float(s.n) + r.randf()) * (0.0 if i == 0 else r.randf_range(1.5, 3.5))
		if swims and not BirdLife.is_water(at) or not swims and not _open(at, 0.8):
			continue
		var b := FarmAnimal.new()
		add_child(b)
		b.setup(s.kind, hash(c) + i)
		if swims:
			b.afloat = BirdLife.water_top(at, th)
		b.reach = 2.5 if swims else 1.6
		b.stand_at(at, r.randf() * TAU, hm)
		out.append(b)
	return out

func _live(c: Vector2i, dt: float, here: Vector2) -> void:
	var s: Dictionary = settled[c]
	var near := INF
	for b: FarmAnimal in s.birds:
		b.live(dt, here)
		near = minf(near, here.distance_to(b.here()))
	var flush: float = BirdLife.SETTLED[s.kind].flush
	if hero is Hero:
		flush *= 0.5 if hero.sneaking else 1.0
	if near < flush:
		_put_up(c, here)

func _put_up(c: Vector2i, here: Vector2) -> void:
	var s: Dictionary = settled[c]
	if s.kind != "swan" and not s.birds.is_empty():
		var f := BirdLife.put_up(s.kind, s.birds[0].position, s.birds.size(), here, _rng)
		f["t"] = 0.0
		flights.append(f)
	_clear(c)
	_flown[c] = 90.0

func _clear(c: Vector2i) -> void:
	for b: FarmAnimal in settled[c].birds:
		b.queue_free()
	settled.erase(c)
