## Saving the game (spec section 3): each journey keeps two saves, the one the game writes by itself
## at quiet moments and the one the player makes by hand. A save is JSON with a version, so that old
## saves can always be brought up to date; it holds what the player has done, never how the land looks.
## The world is built afresh from it, the same way as when a tale begins. Pure rules and files, no nodes.
class_name SaveGame
extends RefCounted

const VERSION := 2
const FOLDER := "user://saves"
const KINDS := ["auto", "hand"]
const EVERY := 180.0             # seconds of play between saves the game makes by itself
const AFTER_NEWS := 4.0          # seconds after a quest moves on before it is saved
const NEAR := 900.0              # a save's place is named by a place this near, else by the land

## What the story knows, as plain data.
static func story_data(s: QuestState) -> Dictionary:
	return {"quests": s.quests.duplicate(true), "flags": s.flags.duplicate(true), "items": s.items.duplicate(true),
		"gold": s.gold, "worn": s.worn.duplicate(), "skills": s.skills.duplicate(), "people": s.people, "calling": s.calling, "fellows": s.fellows.duplicate(true), "time": s.time, "echoes": s.echoes.duplicate(true), "talks": s.talks.duplicate()}

static func put_story(s: QuestState, d: Dictionary) -> void:
	var w: Dictionary = whole(d)
	s.quests = w.get("quests", {})
	s.flags = w.get("flags", {})
	s.items = w.get("items", {})
	s.gold = int(w.get("gold", 0))
	s.worn = w.get("worn", {})
	s.people = String(w.get("people", "men"))
	s.calling = String(w.get("calling", "wanderer"))
	s.skills = Skills.begin(s.people, s.calling)
	for id: String in w.get("skills", {}):
		if Skills.ALL.has(id):
			s.skills[id] = clampf(float(w.skills[id]), 0.0, Skills.MOST)
	Gear.outfit_out(s.items, s.worn)
	Gear.settle(s.items, s.worn)
	s.fellows = Fellows.sound(w.get("fellows", {}))
	if s.check({"quest": "archet_wolves", "outcome": "road"}) and not s.fellows.has("nat"):      # (he took the road before anyone could walk along)
		s.fellows["nat"] = Fellows.new_one("nat")
	s.time = float(w.get("time", CanonDays.START))
	s.echoes = w.get("echoes", [])
	s.talks = w.get("talks", [])
	s.messages.clear()

static func clock_data(c: SkyClock) -> Dictionary:
	return {"hour": c.hour, "day_of_year": c.day_of_year, "held": c.held, "days_lived": c.days_lived, "day_cap": c.day_cap}

static func put_clock(c: SkyClock, d: Dictionary) -> void:
	c.hour = clampf(float(d.get("hour", c.hour)), 0.0, 23.999)
	c.day_of_year = int(d.get("day_of_year", c.day_of_year))
	c.held = int(d.get("held", 0))      # (after the day: a new day begins the count again)
	c.days_lived = int(d.get("days_lived", c.days_lived))
	c.day_cap = int(d.get("day_cap", c.day_cap))

## JSON knows no whole numbers: a number without a fraction comes back as one here.
static func whole(v: Variant) -> Variant:
	if v is float and v == floorf(v) and absf(v) < 1.0e15:
		return int(v)
	if v is Dictionary:
		var d := {}
		for k in v:
			d[k] = whole(v[k])
		return d
	if v is Array:
		return v.map(func(x: Variant) -> Variant: return whole(x))
	return v

## Where the hero is, in words: "Bree", "near Weathertop", "in the wild".
static func place_name(p: Vector2) -> String:
	var best := {}
	var near := INF
	for pl: Dictionary in Places.all():
		var d := p.distance_to(pl.pos)
		# Inside a small place beats inside a wide one round it.
		var score := d / float(pl.found_within)
		if score < near and d < maxf(NEAR, float(pl.found_within)):
			near = score
			best = pl
	if best.is_empty():
		return "in the wild"
	return String(best.name) if near <= 1.0 else "near %s" % best.name

## The year of the Third Age for a day counted from 1 January 3018.
static func year(day: int) -> int:
	return 3018 + floori((day - 1) / 365.0)

## The line a save is known by: "3 October 3018, evening. Near Weathertop."
static func line(d: Dictionary) -> String:
	var c: Dictionary = d.get("clock", {})
	var day := int(c.get("day_of_year", CanonDays.start_day()))
	var date := Places.date(day)
	var at: Array = d.get("hero", {}).get("at", [0.0, 0.0, 0.0])
	var where := place_name(Vector2(float(at[0]), float(at[2])))
	return "%d %s %d, %s. %s." % [int(date[0]), date[1], year(day), part_of_day(float(c.get("hour", 9.0))), where[0].to_upper() + where.substr(1)]

static func part_of_day(hour: float) -> String:
	if hour < 5.0 or hour >= 22.0:
		return "night"
	if hour < 11.0:
		return "morning"
	if hour < 14.0:
		return "midday"
	if hour < 18.0:
		return "afternoon"
	return "evening"

# ------------------------------------------------------------------ files

static func path_of(journey: String, kind: String, folder := FOLDER) -> String:
	return "%s/%s_%s.json" % [folder, journey, kind]

## A name for a new journey, not used before.
static func new_journey(folder := FOLDER) -> String:
	var n := 1
	for s: Dictionary in all(folder):
		n = maxi(n, int(String(s.journey).trim_prefix("journey_")) + 1)
	return "journey_%d" % n

## Writes a save whole or not at all: beside the old one first, then in its place. The one before is
## kept as .old, should the new one ever prove spoilt.
static func write(d: Dictionary, journey: String, kind: String, folder := FOLDER) -> bool:
	DirAccess.make_dir_recursive_absolute(folder)
	var out := d.duplicate()
	out["version"] = VERSION
	out["journey"] = journey
	out["kind"] = kind
	out["saved_at"] = Time.get_unix_time_from_system()
	var path := path_of(journey, kind, folder)
	var f := FileAccess.open(path + ".new", FileAccess.WRITE)
	if f == null:
		return false
	f.store_string(JSON.stringify(out, "\t", true, true))
	var ok := f.get_error() == OK
	f.close()
	if not ok:
		return false
	if FileAccess.file_exists(path):
		DirAccess.rename_absolute(path, path + ".old")
	return DirAccess.rename_absolute(path + ".new", path) == OK

## The save there, brought up to date, or {} when there is none that can be read.
static func read(journey: String, kind: String, folder := FOLDER) -> Dictionary:
	var path := path_of(journey, kind, folder)
	for p: String in [path, path + ".old"]:
		if not FileAccess.file_exists(p):
			continue
		var j := JSON.new()
		if j.parse(FileAccess.get_file_as_string(p)) == OK and j.data is Dictionary:
			var d := up_to_date(j.data)
			if not d.is_empty():
				return d
	return {}

## Old saves always keep loading: each version's step to the next stands here. {} for what is not a
## save, or comes from a later game than this one.
static func up_to_date(d: Dictionary) -> Dictionary:
	var v := int(d.get("version", 0))
	if v < 1 or v > VERSION or not (d.get("story") is Dictionary and d.get("clock") is Dictionary and d.get("hero") is Dictionary):
		return {}
	if v < 2:      # (before skills and gear: a hero who has come so far has learnt something on the way)
		var story: Dictionary = d.story
		var done := 0
		for q: String in story.get("quests", {}):
			done += 1 if story.quests[q] is Dictionary and story.quests[q].get("done", false) else 0
		var skills := Skills.begin()
		for id: String in skills:
			skills[id] = minf(45.0, float(skills[id]) + done * 1.1)
		story["skills"] = skills
		d["version"] = 2
	return d

## Every save there is, the newest first.
static func all(folder := FOLDER) -> Array:
	var out: Array = []
	var dir := DirAccess.open(folder)
	if dir == null:
		return out
	for f in dir.get_files():
		var name := f.trim_suffix(".old").trim_suffix(".json")
		for k: String in KINDS:
			if name.ends_with("_" + k):
				var journey := name.trim_suffix("_" + k)
				if out.any(func(s: Dictionary) -> bool: return s.journey == journey and s.kind == k):
					continue
				var d := read(journey, k, folder)
				if not d.is_empty():
					out.append(d)
	out.sort_custom(func(a: Dictionary, b: Dictionary) -> bool: return float(a.saved_at) > float(b.saved_at))
	return out
