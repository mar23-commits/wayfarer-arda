## The people of Bree, placed and moved by core/townsfolk_plan.gd. Each is a Person (a realistic
## MakeHuman model with motion capture) with its own colours from assets/people/townsfolk.json.
class_name Townsfolk
extends Node3D

const MANIFEST := "res://assets/people/townsfolk.json"
const SHOW_WITHIN := 160.0     # metres: further than this they are hidden and not animated
const MAKE_ROOM := 1.4         # a walker stops when the hero is this close in front
const TURN_RATE := 6.0
const SEEN_WITHIN := 30.0      # metres: going home or coming out waits until the hero is further off

## The hour of day (set by main every frame): people are out only in their hours.
var hour := 12.0:
	set(v):
		if not _hour_known:
			_hour_known = true
			_settle_all = true
		hour = v
var _hour_known := false
var _settle_all := true

var hm: HeightMap
var hero: Node3D
var plan: Array = []
var people: Array[Person] = []
## E on a townsperson: main opens the talk page.
signal talk_requested(talk: Talk)

## Reads the list of townsfolk (model, scale, colours). Empty if missing.
static func read_manifest() -> Array:
	return read_list(MANIFEST)

## Reads a list of people (model, scale, colours) from a JSON file.
static func read_list(path: String) -> Array:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		return []
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d if d is Array else []

static func to_tints(raw: Dictionary) -> Dictionary:
	var out := {}
	for k: String in raw:
		var c: Array = raw[k]
		out[k] = Color(c[0], c[1], c[2])
	return out

## `list_path` and `made_plan` let the same crowd code serve another place (the Shire's hobbits:
## assets/people/shirefolk.json placed by ShirePlan.folk_plan).
func setup(heights: HeightMap, houses: Array, the_hero: Node3D, list_path := MANIFEST, made_plan: Array = [], made_list: Array = []) -> void:
	hm = heights
	hero = the_hero
	var list := read_list(list_path)
	if not made_list.is_empty():
		list = made_list
	elif list_path == MANIFEST:
		list = TownsfolkPlan.crowd(list, TownsfolkPlan.BREE_FOLK)
	var nth := {}   # how many of each kind so far, so no two of a crowd share a name
	plan = TownsfolkPlan.with_hours(made_plan if not made_plan.is_empty() else TownsfolkPlan.plan(list, houses))
	for entry: Dictionary in plan:
		var info: Dictionary = list[entry.person]
		var p := Person.new()
		p.model_path = info.model
		p.tints = to_tints(info.tints)
		p.scale = Vector3.ONE * float(info.get("scale", 1.0))
		add_child(p)
		people.append(p)
		var sort := [info.get("kind", "man"), info.get("female", false)]
		nth[sort] = int(nth.get(sort, -1)) + 1
		_make_talkable(p, TalkBook.for_person(nth[sort], String(sort[0]), bool(sort[1])))
		if entry.mode == "stand":
			var pos: Vector2 = entry.pos
			p.position = Vector3(pos.x, hm.height(pos.x, pos.y), pos.y)
			p.rotation.y = float(entry.facing) + PI
	_place_walkers(0.0)

## Lets E talk to a person: they turn to face the hero, and the talk page opens.
func _make_talkable(p: Person, talk_data: Dictionary) -> void:
	var u := Usable.new()
	u.verb = "Talk to"
	u.label = String(talk_data.who)
	u.position.y = 1.45
	u.on_use = func(by: Node3D) -> void:
		Usable.face_for_talk(p, by)
		talk_requested.emit(Talk.new(talk_data))
	p.add_child(u)

func _place_walkers(dt: float) -> void:
	var hp := (hero.global_position if hero.is_inside_tree() else hero.position) if hero else Vector3(INF, 0, INF)
	for i in plan.size():
		var e: Dictionary = plan[i]
		var p := people[i]
		var dist := p.position.distance_to(hp)
		# Home at night: the change waits until the hero is not close by, so no one vanishes in
		# front of them (when the hour is first known, everyone is set at once).
		if _settle_all or dist > SEEN_WITHIN:
			e["home"] = not TownsfolkPlan.is_out(e, hour)
		var near := dist < SHOW_WITHIN and not bool(e.get("home", false))
		p.visible = near
		if e.mode != "walk":
			if near:
				p.animate(dt, 0.0, false, true)
			continue
		var path: PackedVector2Array = e.path
		var at := TownsfolkPlan.walk_at(path, e.phase)
		var pos: Vector2 = at[0]
		var dir: Vector2 = at[1]
		# Make room: wait while the hero stands just ahead.
		var to_hero := Vector2(hp.x - pos.x, hp.z - pos.y)
		var blocked := to_hero.length() < MAKE_ROOM * 2.0 and to_hero.normalized().dot(dir) > 0.3
		var speed := 0.0 if blocked else float(e.speed)
		e.phase = fposmod(float(e.phase) + speed * dt / maxf(TownsfolkPlan.path_length(path), 1.0), 2.0)
		p.position = Vector3(pos.x, hm.height(pos.x, pos.y), pos.y)
		var want := atan2(-dir.x, -dir.y)
		p.rotation.y = HeroMotion.turn_toward(p.rotation.y, want, TURN_RATE, dt) if dt > 0.0 else want
		if near:
			# Animation speed is in the person's own size: a hobbit's clip is scaled with them.
			p.animate(dt, speed / p.scale.x, false, true)

func _physics_process(dt: float) -> void:
	_place_walkers(dt)
	if _hour_known:
		_settle_all = false
