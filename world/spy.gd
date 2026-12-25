## Spies on the Road (chapter 2): Ferny's squint-eyed guest walks east from the South-gate to the
## Forsaken Inn, looking back now and then, sits writing at the old hearth, chalks a sign and
## walks off south. He waits for the hero before he sets off (the tale waits for the hero).
class_name Spy
extends Node3D

signal noticed(on_road: bool)    # he has seen the hero
signal reached_inn
signal left_sign(at: Vector2)    # his letter lies under a chalk hand on the hearthstone
signal gone

enum { WAIT, WALK, INN, WRITE, LEAVE, FLEE, DONE }

var hm: HeightMap
var hero: Node3D
var person: Person
var mode := WAIT
var talk: Usable
var _path := PackedVector2Array()
var _s := 0.0           # metres walked along the path
var _t := 0.0           # seconds since he set off (for looking back)
var _write := 0.0
var _away := Vector2.ZERO
var _away_left := 0.0
var _lost := 0.0
## Its folk are moved every frame, so nothing smooths them between the ticks a second time.
func _init() -> void:
	physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF

func setup(heights: HeightMap, the_hero: Node3D, p: Person) -> void:
	hm = heights
	hero = the_hero
	person = p
	_path = route()
	_place(_path[0], _path[1] - _path[0])

## The way he goes: out of the South-gate, east along the Road, and in at the Forsaken Inn.
static func route() -> PackedVector2Array:
	var path := WorldLayout.road_path()
	var a := WorldLayout.road_along(WorldLayout.south_gate())
	var inn_road: Vector2 = WorldLayout.road_closest(WorldLayout.FORSAKEN_INN)[1]
	var b := WorldLayout.road_along(inn_road)
	var out := PackedVector2Array()
	var s := 0.0
	for j in path.size():
		if j > 0:
			s += path[j].distance_to(path[j - 1])
		if s >= a and s <= b:
			out.append(path[j])
	out.append(inn_road)
	out.append(inn_spot())
	return out

## Where he sits in the ruin: by its old hearth.
static func inn_spot() -> Vector2:
	var c := WorldLayout.FORSAKEN_INN
	var rc: Vector2 = WorldLayout.road_closest(c)[1]
	return c - (rc - c).normalized() * 2.0

func _hero2() -> Vector2:
	return Vector2(hero.global_position.x, hero.global_position.z)

func _me2() -> Vector2:
	return Vector2(person.global_position.x, person.global_position.z)

func _sneaking() -> bool:
	return hero is Hero and (hero as Hero).sneaking

func _place(p: Vector2, dir: Vector2) -> void:
	person.global_position = Vector3(p.x, hm.height(p.x, p.y), p.y)
	if dir.length() > 0.01:
		person.global_rotation.y = atan2(-dir.x, -dir.y)

func _process(dt: float) -> void:
	if person == null or hero == null or mode == DONE:
		return
	match mode:
		WAIT:
			person.animate(dt, 0.0, false, true)
			if _hero2().distance_to(_path[0]) < 120.0:
				mode = WALK
		WALK:
			_walk(dt)
		INN, WRITE:
			person.animate(dt, 0.0, false, true)
			var near := _hero2().distance_to(_me2()) < 60.0
			if mode == INN and near:
				mode = WRITE
			if mode == WRITE:
				_write += dt
				var facing := (WorldLayout.FORSAKEN_INN - _me2()).normalized()
				if SpyWatch.notices(_me2(), facing, _hero2(), _sneaking(), SpyWatch.looking_back(_write + 1.0)):
					mode = INN
					noticed.emit(false)
				elif _write > SpyWatch.WRITE_FOR:
					left_sign.emit(_me2())
					run_off(false)
		LEAVE, FLEE:
			var speed := SpyWatch.RUN if mode == FLEE else SpyWatch.WALK
			_away_left -= speed * dt
			var p := _me2() + _away * speed * dt
			_place(p, _away)
			person.animate(dt, speed, false, true)
			if _away_left <= 0.0:
				mode = DONE
				gone.emit()
				queue_free()

func _walk(dt: float) -> void:
	_t += dt
	var looking := SpyWatch.looking_back(_t)
	var at := _along(_s)
	var dir := (_along(_s + 1.0) - at).normalized()
	if looking:
		person.animate(dt, 0.0, false, true)
		person.global_rotation.y = atan2(dir.x, dir.y)   # turned round, looking back
	else:
		_s += SpyWatch.WALK * dt
		at = _along(_s)
		_place(at, dir)
		person.animate(dt, SpyWatch.WALK, false, true)
	if SpyWatch.notices(at, dir, _hero2(), _sneaking(), looking):
		noticed.emit(true)
		run_off(true)
		return
	var d := _hero2().distance_to(at)
	_lost = _lost + dt if d > SpyWatch.LOST else 0.0
	if _s >= _length():
		mode = INN
		reached_inn.emit()

## He leaves south: running if he knows he is followed, walking once his sign is laid.
func run_off(flee: bool) -> void:
	mode = FLEE if flee else LEAVE
	var from := _me2()
	_away = (Vector2(0.15, 1.0) + (from - _hero2()).normalized() * (0.6 if flee else 0.0)).normalized()
	_away_left = 260.0
	if talk and is_instance_valid(talk):
		talk.queue_free()

## True after he has been out of the hero's sight for a while on the Road.
func is_lost() -> bool:
	return _lost > 25.0

## At the ruin already.
func sit_at_inn() -> void:
	_s = _length()
	_place(_along(_s), WorldLayout.FORSAKEN_INN - _along(_s))
	mode = INN
	reached_inn.emit()

func _length() -> float:
	var l := 0.0
	for i in _path.size() - 1:
		l += _path[i].distance_to(_path[i + 1])
	return l

func _along(s: float) -> Vector2:
	for i in _path.size() - 1:
		var l := _path[i].distance_to(_path[i + 1])
		if s <= l:
			return _path[i].lerp(_path[i + 1], s / maxf(l, 0.01))
		s -= l
	return _path[_path.size() - 1]
