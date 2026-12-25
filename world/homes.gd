## Going into the houses and hobbit-holes: every home (baked in world/data/
## days_<town>.bin by core/day_plan.gd) has a door to knock at, and opens where its folk are ours. One "Enter" waits at the nearest
## door; the room (core/home_plan.gd) is built as one goes in, with those of its folk who are at
## home at that hour, and taken down when one is out again.
class_name Homes
extends Node3D

const CELL := 24.0
const NEAR := 6.0

var hm: HeightMap
var hero: Hero
var life: TownLife
var director: FightDirector
var hud: GameHud
var sky: SkyRig
var outdoors: Array = []
var story: Story       # whose landlord goes in with one at the Green Dragon
var _landlord_from := Transform3D()
var room: Inside
var folk: Array[Person] = []
var _doors := {}       # cell -> [home]
var _door: Usable
var _home := {}
var _look := 0.0

func setup(heights: HeightMap, the_hero: Hero, crowds: Array, fights: FightDirector, the_sky: SkyRig, hidden: Array) -> void:
	hm = heights
	hero = the_hero
	director = fights
	sky = the_sky
	outdoors = hidden
	for crowd: TownLife in crowds:
		for h: Dictionary in crowd.homes:
			var one := h.merged({"life": crowd})
			var c := Vector2i(((h.door as Vector2) / CELL).floor())
			if not _doors.has(c):
				_doors[c] = []
			_doors[c].append(one)
	_door = Usable.new()
	_door.verb = "Enter"
	_door.reach = 2.3
	_door.on_use = _knock
	add_child(_door)
	_door.remove_from_group("usable")

## The nearest door that opens, within `reach` of p, or {}.
func nearest(p: Vector2, reach := NEAR) -> Dictionary:
	var best := {}
	var c := Vector2i((p / CELL).floor())
	for dx in [-1, 0, 1]:
		for dz in [-1, 0, 1]:
			for h: Dictionary in _doors.get(c + Vector2i(dx, dz), []):
				var d := p.distance_to(h.door)
				if d < reach and not h.town in h.life.gone:
					reach = d
					best = h
	return best

func all() -> Array:
	var out: Array = []
	for c: Vector2i in _doors:
		out.append_array(_doors[c])
	return out

func _process(dt: float) -> void:
	for p in folk:
		p.animate(dt, 0.0, false, true)
	_look -= dt
	if _look > 0.0 or hero == null or not hero.is_inside_tree():
		return
	_look = 0.2
	var h := {} if sky.indoors else nearest(Vector2(hero.global_position.x, hero.global_position.z))
	if h.get("door") == _home.get("door"):
		return
	_home = h
	if h.is_empty():
		_door.remove_from_group("usable")
		return
	_door.add_to_group("usable")
	_door.label = h.get("inn", "the hole" if h.get("hole", false) else "the house")
	_door.global_position = Vector3(h.door.x, float(h.floor) + (1.0 if h.hobbit else 1.3), h.door.y)

func _knock(by: Node3D) -> void:
	if not by is Hero or _home.is_empty():
		return
	if director and director.any_fighting():
		_say("Not with a fight on your heels.")
	elif _home.has("inn"):
		if _in_the_shire(_home) and HomePlan.inns_shut(_beat()):
			Sounds.play("latch", _door.global_position)
			_say("Boards are nailed across the door. No inns, by order of the Chief.")
		elif HomePlan.inn_barred(sky.clock.hour):
			Sounds.play("latch", _door.global_position)
			_say("The door is barred, and the last of the lamps is out.")
		else:
			open(_home, by)
	elif _home.folk.is_empty():
		Sounds.play("latch", _door.global_position)
		_say("You knock, but no one answers, and the door is locked.")
	elif HomePlan.barred(sky.clock.hour):
		Sounds.play("latch", _door.global_position)
		_say("The door is barred. They are abed in there.")
	else:
		open(_home, by)

func _say(what: String) -> void:
	if hud:
		hud.say(what)

func open(h: Dictionary, by: Hero) -> void:
	build(h)
	room.enter(by)

## Builds the room of `h` with its folk in it (its own function for the pictures and the tests).
func build(h: Dictionary) -> void:
	_clear()
	room = Inside.new()
	room.sky = sky
	room.outdoors = outdoors
	add_child(room)
	var plan := HomePlan.plan(h)
	room.setup(plan, {"pos": h.door, "facing": h.facing, "out": out_of(h)}, hm)
	room.went_out.connect(_clear, CONNECT_DEFERRED)
	folk = []
	if h.has("inn"):
		_fill_inn(h, plan)
		return
	var here := at_home(h)
	for i in mini(here.size(), plan.seats.size()):
		var s: Dictionary = plan.seats[order(plan)[i]]
		var p: Person = h.life.make_person(here[i], room)
		var tall := float(here[i].who.get("tall", 1.75))
		p.work = s.do
		if tall < 1.35 and s.do in ["sit_drink", "sit_pipe", "stir"]:
			p.work = "sit_talk" if s.has("seat") else "folded"      # (a child)
		if p.work == "stir" and not here[i].who.get("female", false) and here.size() > 1 and i > 0:
			p.work = "folded"
		p.position = Vector3(s.at.x, float(s.seat) - WorkMoves.seat_of(p) if s.has("seat") else 0.0, s.at.y)
		p.rotation.y = float(s.facing) + PI
		folk.append(p)

func _beat() -> int:
	return Tale.beat(story.state) if story else 0

static func _in_the_shire(h: Dictionary) -> bool:
	return h.hobbit

## An inn's room: its keeper behind the bar, and those of the town whose hour it is to be there
## (none, in the year of the Chief's Rules).
func _fill_inn(h: Dictionary, plan: Dictionary) -> void:
	var at: Vector2 = plan.keeper.at
	var landlord: Person = story._people.get("dragon_landlord") if story and h.inn == "The Green Dragon" else null
	if landlord:
		_landlord_from = landlord.global_transform
		landlord.global_transform = Transform3D(Basis(Vector3.UP, room.world_facing(float(plan.keeper.facing)) + PI).scaled(landlord.scale), room.world_point(at))
	else:
		var keeper: Person = h.life.make_person(keeper_of(h), room)
		keeper.position = Vector3(at.x, 0.0, at.y)
		keeper.rotation.y = float(plan.keeper.facing) + PI
		folk.append(keeper)
	if _in_the_shire(h) and HomePlan.inns_empty(_beat()):
		return
	var here: Array = h.life.at_inn(h.town)
	for i in mini(here.size(), plan.seats.size()):
		folk.append(_seat(h, here[i], plan.seats[i]))

## The keeper of an inn: always the same one, of the town's own kind.
static func keeper_of(h: Dictionary) -> Dictionary:
	var grown: Array = h.life.folk.filter(func(o): return o.town == h.town and not o.trade in ["child", "old"] and (String(o.who.get("kind", "man")) == "man") != bool(h.hobbit))
	if grown.is_empty():
		grown = h.life.folk
	var n := absi(hash(h.inn))
	return {"who": grown[n % grown.size()].who, "nth": n % 9973, "trade": "innkeeper"}

func _seat(h: Dictionary, one: Dictionary, s: Dictionary) -> Person:
	var p: Person = h.life.make_person(one, room)
	p.work = s.do
	p.position = Vector3(s.at.x, float(s.seat) - WorkMoves.seat_of(p) if s.has("seat") else 0.0, s.at.y)
	p.rotation.y = float(s.facing) + PI
	return p

## Which seats fill first: the cook at the pot, the table, then the chair by the fire.
static func order(plan: Dictionary) -> Array:
	var all_: Array = range(plan.seats.size())
	var key := func(i: int) -> int: return 0 if plan.seats[i].do == "stir" else 2 if i == 0 else 3 if plan.seats[i].do == "folded" else 1
	all_.sort_custom(func(a, b): return key.call(a) * 100 + a < key.call(b) * 100 + b)
	return all_

## Those of a home who are in it now.
func at_home(h: Dictionary) -> Array:
	return h.folk.map(func(i): return h.life.folk[i]).filter(func(o): return o.slot >= 0 and h.life._indoors(o) and not o.slots[o.slot].inn)

## Where one stands on coming out: before the step, facing away.
func out_of(h: Dictionary) -> Vector3:
	var p: Vector2 = h.door + Vector2(sin(h.facing), cos(h.facing)) * 1.7
	return Vector3(p.x, maxf(hm.height(p.x, p.y), VillagePlan.stand_height(hm, p)), p.y)

func _clear() -> void:
	folk = []
	if _landlord_from != Transform3D():      # back to his door
		if story and story._people.has("dragon_landlord"):
			story._people["dragon_landlord"].global_transform = _landlord_from
		_landlord_from = Transform3D()
	if room:
		room.queue_free()
		room = null
