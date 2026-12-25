## The folk of a town going about their day, as core/day_plan.gd laid it out (world/data/days_*.bin):
## they come out in the morning, work, eat, talk, sit at the inn and go home to bed. Someone far off
## is only a place on a path; within MADE_WITHIN of the hero a Person is made for them, a few in each
## frame, so a town of seventy costs no more than those one can see. The things they work with stand
## here too, solid.
class_name TownLife
extends Node3D

const MADE_WITHIN := 170.0
const DROPPED_BEYOND := 200.0
const MAKE_ROOM := 1.4         # a walker stops when the hero is this close in front
const TURN_RATE := 6.0
const SEEN_WITHIN := 45.0      # metres: a sudden change (a night slept away) shows no one move this near
const FAR_TICKS := 20          # those with no body are moved every so many ticks
const KEEP_RIGHT := 0.45       # metres to the right of the path, so those who meet pass each other
const WALK := 1.25
const HOBBIT_WALK := 1.0
const DOOR_SLOPE := 0.625      # doorsteps: rise over run (TownPlan.STEP_RISE, STEP_TREAD)

signal talk_requested(talk: Talk)

## The hour of day (set by main every frame).
var hour := 12.0
var rain := 0.0               # how hard it rains (set by main): those with no work out of doors go in from it
var hm: HeightMap
var hero: Node3D
var folk: Array = []
var gone: Array = []           # places that are not there now, nor their people (the Bridge Inn, for a while)
var animals: Array = []        # {kind, pos, reach, facing, town, body} (core/day_plan.gd)
var homes: Array = []          # the doors that open (core/day_plan.gd, homes_of), their folk by number in `folk`
var _models := {}
var _lamps: Array = []         # the lights on the lamp-posts
var _lit := -1
var _tick := 0
var _last_hour := -1.0
var _clock := 0.0

## Those a town draws its folk from: the people we have, and more of them in each other's clothes.
static func people_of(id: String) -> Array:
	var list := Townsfolk.read_list(Townsfolk.MANIFEST)
	if id == "rivendell":      # the three Elves of the house, in more colours
		var elves := (JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json")) as Dictionary).values().filter(func(p): return p is Dictionary and String(p.get("name", "")).begins_with("elf_"))
		for one: Dictionary in elves:
			one.kind = "elf"
		return TownsfolkPlan.crowd(elves, 24)
	if not (id in VillagePlan.SHIRE or FarmPlan.is_hobbits(id)):
		return TownsfolkPlan.crowd(list, 60)
	# The Shire's own hobbits, and Bree's hobbits' faces under Shire names among them.
	var shire := Townsfolk.read_list("res://assets/people/shirefolk.json")
	for one: Dictionary in list.filter(func(p): return p.get("kind", "") == "hobbit"):
		var here := one.duplicate(true)
		here.kind = "shire"
		shire.append(here)
	return TownsfolkPlan.crowd(shire, 60)

## The children: two of Men and two hobbits, and the same again in other clothes.
const CHILDREN := "res://assets/people/children.json"
const RUN := 2.7       # metres a second, at play
static func children_of(id: String) -> Array:
	var list := Townsfolk.read_list(CHILDREN)
	if id in VillagePlan.SHIRE or FarmPlan.is_hobbits(id):
		for one: Dictionary in list:
			if one.kind == "hobbit":
				one.kind = "shire"
	return TownsfolkPlan.crowd(list, 24)

func setup(heights: HeightMap, the_hero: Node3D, places: Array) -> void:
	hm = heights
	hero = the_hero
	for id: String in places:
		var days := DayPlan.load_days(id)
		_stand(days.get("things", []))
		for h: Dictionary in days.get("homes", []):
			homes.append(h.merged({"town": id, "folk": h.folk.map(func(i): return i + folk.size())}, true))
		var nth := {}   # how many of each kind so far, so no two of a town share a name
		for one: Dictionary in days.get("folk", []):
			if not _models.has(one.who.model):      # read now, so meeting someone never halts the game
				_models[one.who.model] = load(one.who.model)
			var sort := [one.who.get("kind", "man"), one.who.get("female", false)]
			nth[sort] = int(nth.get(sort, -1)) + 1
			var r := RandomNumberGenerator.new()
			r.seed = folk.size() * 7919 + 13
			one.merge({"town": id, "nth": nth[sort], "body": null, "slot": -1, "stop": 0, "way": PackedVector2Array(), "along": 0.0, "wait": 0.0, "leg": 0,
				"pos": Vector2.ZERO, "face": 0.0, "speed": (HOBBIT_WALK if sort[0] in ["hobbit", "shire"] else WALK) * r.randf_range(0.9, 1.1), "since": 0.0})
			folk.append(one)
		for a: Dictionary in days.get("animals", []):
			animals.append(a.merged({"town": id, "body": null}))

## The stalls, anvils, benches, coops and woodstacks: the like things of each square of ground are drawn
## together (a town has hundreds), and each has a plain solid box.
const SQUARE := 48.0
const THINGS_SHADE := 45.0
func _stand(things: Array) -> void:
	var body := StaticBody3D.new()
	add_child(body)
	var squares := {}      # [kind, square] -> [Transform3D]
	for t: Dictionary in things:
		var at := Transform3D(Basis(Vector3.UP, float(t.facing)).scaled(Vector3.ONE * float(t.scale)), Vector3(t.pos.x, hm.height(t.pos.x, t.pos.y) - 0.02, t.pos.y))
		var key := [t.kind, Vector2i((t.pos / SQUARE).floor())]
		if not squares.has(key):
			squares[key] = []
		squares[key].append(at)
		if t.kind == "lamp_post":
			var light := WorkThings.lamp_light(true)
			light.transform = at * light.transform
			add_child(light)
			_lamps.append(light)
		var bounds := WorkThings.mesh(t.kind).get_aabb()
		var shape := BoxShape3D.new()
		# (a stall's roof is over one's head: only its board is solid)
		shape.size = Vector3(bounds.size.x, minf(bounds.size.y, 1.0 if String(t.kind).begins_with("stall") else 2.1), minf(bounds.size.z, 1.0 if String(t.kind).begins_with("stall") else 9.0)) * float(t.scale)
		var cs := CollisionShape3D.new()
		cs.shape = shape
		cs.position = at.origin + Vector3.UP * shape.size.y * 0.5
		cs.rotation.y = t.facing
		body.add_child(cs)
	for key: Array in squares:
		var list: Array = squares[key]
		var middle := Vector3.ZERO
		for at: Transform3D in list:
			middle += at.origin / list.size()
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = WorkThings.mesh(key[0])
		mm.instance_count = list.size()
		for i in list.size():
			mm.set_instance_transform(i, (list[i] as Transform3D).translated(-middle))
		var n := MultiMeshInstance3D.new()
		n.name = "%s_%d_%d" % [key[0], key[1].x, key[1].y]
		n.multimesh = mm
		n.position = middle
		n.visibility_range_end = WorkThings.seen(key[0]) + SQUARE * 0.5
		n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(n)
		# (its shadow is drawn only near by: each of the sun's shadow maps draws it again)
		var shade := n.duplicate() as MultiMeshInstance3D
		shade.name = n.name + "_shade"
		shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
		shade.visibility_range_end = minf(n.visibility_range_end, THINGS_SHADE + SQUARE * 0.5)
		add_child(shade)

func _hero_at() -> Vector3:
	return (hero.global_position if hero.is_inside_tree() else hero.position) if hero else Vector3(INF, 0, INF)

func _physics_process(dt: float) -> void:
	step(dt)

func step(dt: float) -> void:
	_tick += 1
	_clock += dt
	var hp := _hero_at()
	var here := Vector2(hp.x, hp.z)
	# The hour has jumped (the first tick, a night's sleep, a loaded game): everyone is set where
	# they would be by now.
	var jump := _last_hour < 0.0 or absf(wrapf(hour - _last_hour, -12.0, 12.0)) > 0.25
	_last_hour = hour
	var makes := 2 if not jump else 1000
	_animals_live(dt, here, jump)
	var lit := int(WorkThings.lamps_lit(hour))
	if lit != _lit:
		_lit = lit
		for lamp: Node3D in _lamps:
			lamp.visible = lit == 1
		if WorkThings.lamp_glass:
			WorkThings.lamp_glass.emission_energy_multiplier = 3.0 * lit
	for i in folk.size():
		var one: Dictionary = folk[i]
		if jump:
			_settle(one)
		elif one.body == null and (i + _tick) % FAR_TICKS != 0:
			continue
		if not jump:
			_live(one, dt if one.body else dt * FAR_TICKS, here)
		var d := here.distance_to(one.pos)
		_shelter(one, jump or d > SEEN_WITHIN)
		var indoors: bool = _indoors(one) or one.town in gone
		if one.body == null and d < MADE_WITHIN and not indoors and makes > 0:
			makes -= 1
			_embody(one)
		elif one.body and (d > DROPPED_BEYOND or indoors and d > 12.0):
			one.body.queue_free()
			one.body = null
		if one.body:
			_show(one, dt, here, indoors)

## Hens, dogs, cats and the beasts at pasture, only while you are near enough to see them.
func _animals_live(dt: float, here: Vector2, at_once: bool) -> void:
	for i in animals.size():
		var a: Dictionary = animals[i]
		if a.body == null and not at_once and (i + _tick) % FAR_TICKS != 0:
			continue
		var d := here.distance_to(a.pos)
		var out: bool = FarmAnimal.is_out(a.kind, hour) and not a.town in gone
		var within: float = CreatureModel.SHAPES[a.kind].far
		if a.body == null and out and d < within:
			var one := FarmAnimal.new()
			add_child(one)
			one.setup(a.kind, i * 131 + 7)
			one.reach = a.reach
			one.stand_at(a.pos, a.facing, hm)
			a.body = one
		elif a.body and (d > within + 12.0 or not out and d > 15.0):
			a.body.queue_free()
			a.body = null
		if a.body:
			a.body.live(dt, here)

## In from the rain, and out again after it, when no one is near enough to see them do it.
func _shelter(one: Dictionary, unseen: bool) -> void:
	if not unseen or not one.way.is_empty():
		return
	if one.get("dry", false):
		one.dry = rain > 0.15
	elif rain > 0.3:
		one.dry = one.trade == "child" or Weather.drives_in(one.slots[one.slot].stops[one.stop].do, rain)

func _indoors(one: Dictionary) -> bool:
	return one.get("dry", false) or one.way.is_empty() and one.slots[one.slot].stops[one.stop].do == "inside"

## Straight to where this hour has them, in the midst of what they do.
func _settle(one: Dictionary) -> void:
	one.slot = DayPlan.slot_at(one, hour)
	var stops: Array = one.slots[one.slot].stops
	one.stop = int(one.nth * 7 + hour * 3.0) % stops.size()
	_arrive(one)
	one.wait = float(stops[one.stop].secs) * fposmod(one.nth * 0.37, 1.0)
	one.face = float(stops[one.stop].facing) + PI
	if stops.size() < 2 or _all_here(stops):
		return
	# Their round has stops and walks between them, and they may be anywhere on it: so a town just
	# come to has people walking its streets from the first moment.
	var pace: float = maxf(0.1, one.speed)
	var walks: Array = stops.map(func(q): return _length(q.way) / pace)
	var whole := 0.0
	for i in stops.size():
		whole += float(stops[i].secs) + walks[i]
	var at := fposmod(one.nth * 0.618034 + hour * 0.71, 1.0) * whole
	for i in stops.size():
		if at < float(stops[i].secs):
			one.stop = i
			_arrive(one)
			one.wait = float(stops[i].secs) - at
			one.face = float(stops[i].facing) + PI
			return
		at -= float(stops[i].secs)
		if at < walks[i]:
			_set_off(one, stops[i].way, (i + 1) % stops.size())
			if not one.way.is_empty():
				_walk(one, at * pace / _pace(one), Vector2(INF, INF))
			return
		at -= walks[i]

static func _length(way: PackedVector2Array) -> float:
	var sum := 0.0
	for k in range(1, way.size()):
		sum += way[k].distance_to(way[k - 1])
	return sum

func _arrive(one: Dictionary) -> void:
	var s: Dictionary = one.slots[one.slot].stops[one.stop]
	one.way = PackedVector2Array()
	one.pos = s.pos
	one.wait = s.secs

func _set_off(one: Dictionary, way: PackedVector2Array, to: int) -> void:
	one.stop = to
	if way.size() < 2:
		_arrive(one)
		return
	one.way = way
	one.leg = 0
	one.along = 0.0

func _live(one: Dictionary, dt: float, here: Vector2) -> void:
	var slot := DayPlan.slot_at(one, hour)
	if not one.way.is_empty():
		_walk(one, dt, here)
		return
	if slot != one.slot:
		# One slot at a time: each walk was laid from the stops of the slot before.
		var next: int = (one.slot + 1) % one.slots.size()
		var way: PackedVector2Array = one.slots[next].enter[one.stop]
		one.slot = next
		_set_off(one, way, 0)
		return
	var stops: Array = one.slots[one.slot].stops
	if stops.size() < 2:
		return
	if _all_here(stops):       # a talk: they take turns by the one clock, so one speaks as the others listen
		one.stop = int(_clock / float(stops[0].secs)) % stops.size()
		return
	one.wait -= dt
	if one.wait <= 0.0:
		_set_off(one, stops[one.stop].way, (one.stop + 1) % stops.size())

func _all_here(stops: Array) -> bool:
	return stops[-1].pos == stops[0].pos and stops[1].pos == stops[0].pos

func _walk(one: Dictionary, dt: float, here: Vector2) -> void:
	var way: PackedVector2Array = one.way
	var go := _pace(one) * dt
	one.halted = false
	if one.body:
		var ahead := (way[one.leg + 1] - way[one.leg]).normalized()
		var to_hero: Vector2 = here - one.pos
		if to_hero.length() < MAKE_ROOM and to_hero.normalized().dot(ahead) > 0.3:
			one.halted = true
			return
	while go > 0.0:
		var long := way[one.leg].distance_to(way[one.leg + 1])
		if one.along + go < long:
			one.along += go
			break
		go -= long - float(one.along)
		one.along = 0.0
		one.leg += 1
		if one.leg >= way.size() - 1:
			_arrive(one)
			return
	var a := way[one.leg]
	var b := way[one.leg + 1]
	var dir := (b - a).normalized()
	# To the right of the line, but back on it at either end and at each corner.
	var near_end := minf(one.along if one.leg == 0 else INF, a.distance_to(b) - one.along if one.leg == way.size() - 2 else INF)
	one.pos = a + dir * one.along + Vector2(-dir.y, dir.x) * KEEP_RIGHT * clampf(near_end / 2.0, 0.0, 1.0)
	one.face = atan2(-dir.x, -dir.y)

func _pace(one: Dictionary) -> float:
	var s: Dictionary = one.slots[one.slot].stops[one.stop]
	return RUN * float(one.speed) / WALK * float(one.who.get("scale", 1.0)) if s.get("run", false) else float(one.speed)

func _embody(one: Dictionary) -> void:
	var p := make_person(one, self)
	one.body = p
	one.halted = false
	p.rotation.y = one.face
	p.position = Vector3(one.pos.x, VillagePlan.stand_height(hm, one.pos), one.pos.y)

## The person themself, in their own clothes, who can be talked to.
func make_person(one: Dictionary, under: Node3D) -> Person:
	var p := Person.new()
	p.model_path = one.who.model
	p.tints = Townsfolk.to_tints(one.who.tints)
	p.scale = Vector3.ONE * float(one.who.get("scale", 1.0))
	under.add_child(p)
	var talk_data := TalkBook.for_person(one.nth, String(one.who.get("kind", "man")), bool(one.who.get("female", false)), one.trade, one.town)
	var u := Usable.new()
	u.verb = "Talk to"
	u.label = String(talk_data.who)
	var tall := float(one.who.get("tall", 1.75))      # (a child's face is lower)
	u.position.y = tall - 0.3
	p.set_meta("face_height", tall - 0.15)
	u.on_use = func(by: Node3D) -> void:
		if not WorkMoves.is_seated(p.work):
			Usable.face_for_talk(p, by)
		elif by.has_method("frame_talk"):      # one who sits stays sitting
			Usable.speaks(p)
			by.frame_talk(p.global_position + Vector3.UP * 1.1 * p.scale.y)
		talk_requested.emit(Talk.new(TalkBook.to_hero(talk_data, by.state.people if by is Hero else "men", one.nth)))
	p.add_child(u)
	return p

## Those of a town who are in its inn now.
func at_inn(town: String) -> Array:
	return folk.filter(func(o): return o.town == town and o.slot >= 0 and _indoors(o) and o.slots[o.slot].inn)

func _show(one: Dictionary, dt: float, here: Vector2, indoors: bool) -> void:
	var p: Person = one.body
	p.visible = not indoors
	if indoors:
		return
	var stops: Array = one.slots[one.slot].stops
	var s: Dictionary = stops[one.stop]
	var walking: bool = not one.way.is_empty()
	var speed: float = _pace(one) if walking and not one.get("halted", false) else 0.0
	var move: String = s.by if walking else s.do
	if p.work != move:
		p.work = move
	var y := VillagePlan.stand_height(hm, one.pos)
	# Up the doorsteps, over the sill.
	for q: Dictionary in ([s] if s.do == "inside" else []) + ([stops[(one.stop - 1 + stops.size()) % stops.size()]] if walking else []):
		if q.has("step"):
			var out_by: float = (one.pos as Vector2).distance_to(q.pos) - 0.95
			if out_by < 4.0:
				y = maxf(y, float(q.floor) - maxf(out_by, 0.0) * DOOR_SLOPE)
	# One on their feet steps out of the hero's way (core/crowd.gd), and back again.
	var was: Vector2 = one.get("aside", Vector2.ZERO)
	if dt > 0.0:
		var step_to := Vector2.ZERO
		if hero is CharacterBody3D and not WorkMoves.is_seated(p.work):
			var v: Vector3 = (hero as CharacterBody3D).velocity
			step_to = Crowd.aside(one.pos, here, Vector2(v.x, v.z), hero is Hero and (hero as Hero).riding)
		one.aside = was.lerp(step_to, 1.0 - exp(-Crowd.STEP * dt))
		speed = maxf(speed, (was.distance_to(one.aside) / dt) if was.distance_to(one.aside) > 0.2 * dt else 0.0)
	var stand: Vector2 = one.pos + one.get("aside", Vector2.ZERO)
	if not walking and float(s.seat) > 0.0:
		y += float(s.seat) - WorkMoves.seat_of(p)
	p.position = p.position.lerp(Vector3(stand.x, y, stand.y), 1.0 if dt <= 0.0 or p.position.distance_to(Vector3(stand.x, y, stand.y)) > 1.5 else 1.0 - exp(-9.0 * dt))
	var want: float = one.face if walking else float(s.facing) + PI
	p.rotation.y = HeroMotion.turn_toward(p.rotation.y, want, TURN_RATE, dt) if dt > 0.0 else want
	p.animate(dt, speed / p.scale.x, false, true)

## Who is out of doors now, and where: for the tests and the pictures.
func out_now() -> Array:
	return folk.filter(func(o): return not _indoors(o))
