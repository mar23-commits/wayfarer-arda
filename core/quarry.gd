## Game to hunt (spec section 13, "Hunting and the hearth"; Marcus chose it after chapter 1).
## Red deer graze the open land, wild boar root in the Chetwood. They notice you by scent and
## sound (sneaking helps), and run; a boar that is hurt, or that you come right up on, turns and
## charges. What a beast gives, what a hearth makes of it, and what a meal does. Pure rules and
## data, no nodes: the tests check them headless.
class_name Quarry
extends RefCounted

const KINDS := {
	"deer": {
		"name": "red deer", "model": "res://assets/creatures/deer.glb", "scale": 1.0,
		"health": 45.0, "walk": 1.2, "run": 10.5, "herd": [3, 5],
		"nose": 30.0, "nose_sneak": 12.0, "brave": false,
		"gives": {"venison": 2, "deer_hide": 1},
	},
	"boar": {
		"name": "wild boar", "model": "res://assets/creatures/boar.glb", "scale": 1.0,
		"health": 80.0, "walk": 1.0, "run": 7.5, "herd": [2, 3],
		"nose": 22.0, "nose_sneak": 9.0, "brave": true,
		"gives": {"boar_meat": 2, "boar_hide": 1},
		"tusk": 13.0,           # a charge's gore, before the hero's guard
		"close": 4.0,           # come this near and it turns on you
	},
	# The smaller folk of the wilds (small_in): `look` is a CreatureModel, `hours` when they are about,
	# `roam` how far they stray, `until` how far from you they run. Those that give nothing are not hunted.
	"hare": {
		"name": "hare", "look": "hare", "health": 8.0, "walk": 0.7, "run": 9.0, "herd": [1, 4], "body": Vector2(0.35, 0.2),
		"nose": 17.0, "nose_sneak": 6.0, "brave": false, "hours": Vector2(4.5, 21.5), "roam": 7.0, "until": 45.0,
		"gives": {"coney": 1},
	},
	"fox": {
		"name": "fox", "look": "fox", "health": 18.0, "walk": 0.9, "run": 8.0, "herd": [1, 1], "body": Vector2(0.5, 0.25),
		"nose": 26.0, "nose_sneak": 10.0, "brave": false, "hours": Vector2(16.0, 9.5), "roam": 30.0, "until": 60.0,
		"gives": {"fox_pelt": 1},
	},
	"goat": {
		"name": "wild goat", "look": "goat", "health": 40.0, "walk": 0.8, "run": 7.0, "herd": [4, 7], "body": Vector2(0.95, 0.35),
		"nose": 24.0, "nose_sneak": 10.0, "brave": false, "hours": Vector2(0.0, 24.0), "roam": 12.0, "until": 60.0,
		"gives": {"goat_meat": 2, "goat_hide": 1},
	},
	"badger": {
		"name": "badger", "model": "res://assets/creatures/badger.glb", "look": "badger", "health": 30.0, "walk": 0.6, "run": 3.5, "herd": [1, 2], "body": Vector2(0.35, 0.25),
		"nose": 12.0, "nose_sneak": 5.0, "brave": false, "hours": Vector2(19.5, 5.5), "roam": 14.0, "until": 35.0, "gives": {},
	},
	"otter": {
		"name": "otter", "model": "res://assets/creatures/otter.glb", "look": "otter", "health": 20.0, "walk": 0.6, "run": 4.0, "herd": [1, 2], "body": Vector2(0.3, 0.2),
		"nose": 15.0, "nose_sneak": 6.0, "brave": false, "hours": Vector2(4.0, 22.0), "roam": 8.0, "until": 35.0, "gives": {},
	},
	"squirrel": {
		"name": "squirrel", "look": "squirrel", "health": 4.0, "walk": 0.8, "run": 5.5, "herd": [1, 3], "body": Vector2(0.24, 0.1),
		"nose": 9.0, "nose_sneak": 4.0, "brave": false, "hours": Vector2(6.5, 18.5), "roam": 9.0, "until": 25.0, "gives": {},
	},
	"hedgehog": {
		"name": "hedgehog", "look": "hedgehog", "health": 5.0, "walk": 0.12, "run": 0.4, "herd": [1, 1], "body": Vector2(0.15, 0.1),
		"nose": 2.0, "nose_sneak": 1.0, "brave": false, "hours": Vector2(20.0, 5.5), "roam": 5.0, "until": 4.0, "gives": {},
	},
}

## Hearths turn raw meat into meals (one each).
const COOKS := {"venison": "roast_venison", "boar_meat": "roast_boar", "goat_meat": "roast_goat", "coney": "stewed_coney"}
## A meal heals at once and leaves you fed for a while: breath comes back faster.
const MEALS := {
	"roast_venison": {"name": "roast venison", "heal": 35.0, "fed": 300.0},
	"roast_boar": {"name": "roast boar", "heal": 50.0, "fed": 420.0},
	"roast_goat": {"name": "roast goat", "heal": 30.0, "fed": 300.0},
	"stewed_coney": {"name": "stewed coney", "heal": 25.0, "fed": 240.0},
	"pasty": {"name": "a mutton pasty", "heal": 22.0, "fed": 180.0}, "loaf": {"name": "brown bread", "heal": 12.0, "fed": 60.0},
	"cheese": {"name": "cheese", "heal": 10.0, "fed": 60.0}, "pears": {"name": "pears", "heal": 8.0, "fed": 60.0},
}
const FED_BREATH := 1.6         # breath regains this much faster while fed
const ITEM_NAMES := {
	"venison": ["a haunch of venison", "haunches of venison"], "deer_hide": ["a deer hide", "deer hides"],
	"boar_meat": ["a side of boar", "sides of boar"], "boar_hide": ["a boar hide", "boar hides"],
	"roast_venison": ["a roast of venison", "roasts of venison"], "roast_boar": ["a roast of boar", "roasts of boar"],
	"goat_meat": ["a side of goat", "sides of goat"], "goat_hide": ["a goat hide", "goat hides"], "roast_goat": ["a roast of goat", "roasts of goat"],
	"coney": ["a coney", "coneys"], "stewed_coney": ["a dish of stewed coney", "dishes of stewed coney"], "fox_pelt": ["a fox pelt", "fox pelts"],
}

const FLEE_UNTIL := 70.0        # a fleeing beast runs till it is this far from you
const SPAWN_WITHIN := 260.0     # herds come into the world this near the hero...
const DESPAWN_BEYOND := 340.0   # ... and leave it this far away
const GRID := 280.0             # one herd at most per cell of this size

## Where the herds live: deterministic, so the land is the same every game. [{id, kind, pos, count}]
static func herds() -> Array:
	var out: Array = []
	for gx in int(WorldLayout.EXTENT.x / GRID):
		for gz in int(WorldLayout.EXTENT.y / GRID):
			var h := hash(Vector2i(gx, gz) * 7919)
			var r := RandomNumberGenerator.new()
			r.seed = h
			var p := WorldLayout.MIN + Vector2((gx + r.randf_range(0.25, 0.75)) * GRID, (gz + r.randf_range(0.25, 0.75)) * GRID)
			var kind := kind_at(p)
			if kind == "" or r.randf() > 0.7:
				continue
			var span: Array = KINDS[kind].herd
			out.append({"id": "%s_%d_%d" % [kind, gx, gz], "kind": kind, "pos": p, "count": r.randi_range(span[0], span[1])})
	return out

## What lives at a place: "boar" in the Chetwood, "deer" on the open land, "" where none may
## (in and around Bree and the villages, by the Road, at the camps, out on the fells).
static func kind_at(p: Vector2) -> String:
	if WorldLayout.rim_distance(p) < WorldLayout.EDGE_RISE:
		return ""
	if WorldLayout.town_ellipse(p) < 1.8 or WorldLayout.road_distance(p) < 60.0:
		return ""
	if VillagePlan.near_village(p):
		return ""
	for v: Dictionary in VillagePlan.VILLAGES.values():
		if p.distance_to(v.centre) < float(v.radius) + 80.0:
			return ""
	for c: Vector2 in WorldLayout.CAMPS.values():
		if p.distance_to(c) < 120.0:
			return ""
	if p.distance_to(WorldLayout.wolf_den()) < 200.0:
		return ""
	if p.distance_to(WorldLayout.CHETWOOD_CENTRE) < WorldLayout.CHETWOOD_RADIUS * 0.8:
		return "boar"
	return "deer"

const SMALL_GRID := 90.0        # one place at most for the smaller beasts per cell of this size
const SMALL_WITHIN := 125.0
const SMALL_BEYOND := 175.0

## The smaller beasts of a cell of the land: {id, kind, pos, count}, or {} where there are none. The same
## every game. Each keeps to its own country: squirrels and badgers in the woods, hares on open grass,
## goats on the high bare hills, otters by the rivers, foxes nearly anywhere, hedgehogs by the farms.
static func small_in(c: Vector2i) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash(c * 15485863)
	var p := WorldLayout.MIN + (Vector2(c) + Vector2(r.randf_range(0.15, 0.85), r.randf_range(0.15, 0.85))) * SMALL_GRID
	var roll := r.randf()
	var kind := small_kind_at(p, roll)
	if kind == "":
		return {}
	var span: Array = KINDS[kind].herd
	return {"id": "small_%d_%d" % [c.x, c.y], "kind": kind, "pos": p, "count": r.randi_range(span[0], span[1])}

static func small_kind_at(p: Vector2, roll: float) -> String:
	if WorldLayout.rim_distance(p) < WorldLayout.EDGE_WALL + 10.0 or WorldLayout.sea_depth(p) > -2.0 or is_wet(p, 4.0):
		return ""
	if WorldLayout.town_ellipse(p) < 1.15 or WorldLayout.road_distance(p) < 14.0 or WorldLayout.is_inside_town(p):
		return ""
	if VillagePlan.near_village(p) or RivendellPlan.is_grounds(p):
		return ""
	for camp: Vector2 in WorldLayout.CAMPS.values():
		if p.distance_to(camp) < 60.0:
			return ""
	if is_wet(p, 26.0):
		return "otter" if roll < 0.5 else ""
	var woods := WorldLayout.forest_density(p, 0.5)
	if woods > 0.3:
		return "squirrel" if roll < 0.4 else "badger" if roll < 0.6 else "fox" if roll < 0.7 else ""
	if WorldLayout.weather_hills_distance(p) < WorldLayout.WEATHER_HILLS_WIDTH * 1.2 or WorldLayout.rim_distance(p) < WorldLayout.EDGE_RISE * 0.8:
		return "goat" if roll < 0.22 else "hare" if roll < 0.45 else "fox" if roll < 0.52 else ""
	if WorldLayout.marsh(p) > 0.2:
		return "otter" if roll < 0.15 else ""
	return "hare" if roll < 0.5 else "fox" if roll < 0.6 else "hedgehog" if roll < 0.68 else ""

## Whether p is in a river, stream or pool, or within `more` metres of one.
static func is_wet(p: Vector2, more := 0.0) -> bool:
	return WorldLayout.brandywine_distance(p) < WorldLayout.BRANDYWINE_WIDTH * 0.5 + more or WorldLayout.river_distance(p) < WorldLayout.RIVER_WIDTH * 0.5 + more \
		or WorldLayout.loudwater_distance(p) < WorldLayout.LOUDWATER_WIDTH * 0.5 + more or WorldLayout.water_closest(p).x < WorldLayout.WATER_WIDTH * 0.5 + more \
		or p.distance_to(WorldLayout.BYWATER_POOL) < WorldLayout.BYWATER_POOL_RADIUS + more or p.distance_to(VillagePlan.mere()) < VillagePlan.MERE_RADIUS + more

## Whether a kind is about at an hour of the day.
static func is_out(kind: String, hour: float) -> bool:
	var h: Vector2 = KINDS[kind].get("hours", Vector2(0.0, 24.0))
	return hour >= h.x and hour < h.y if h.x < h.y else hour >= h.x or hour < h.y

## Whether hero and arrows can bring it down: only those worth the eating or the hide.
static func is_hunted(kind: String) -> bool:
	return not (KINDS[kind].gives as Dictionary).is_empty()

## How aware a beast is of you after dt: by scent and sound, all round (no field of view).
static func notice(kind: String, a: float, dt: float, to_hero: Vector2, sneaking: bool, quiet := 1.0) -> float:
	var k: Dictionary = KINDS[kind]
	var d := to_hero.length()
	if d < Awareness.CLOSE:
		return Awareness.SEEN
	var reach: float = k.nose_sneak if sneaking else k.nose
	if d > reach:
		return maxf(0.0, a - Awareness.FADE * dt)
	var rate := (Awareness.RATE_SNEAK if sneaking else Awareness.RATE) * (1.0 - d / reach) + 0.15
	return minf(Awareness.SEEN, a + rate * quiet * dt)

## Whether a beast that has noticed you turns on you: only a brave one (a boar), when it is hurt
## or you are right on it.
static func turns_on_you(kind: String, hurt: bool, dist: float) -> bool:
	var k: Dictionary = KINDS[kind]
	return bool(k.brave) and (hurt or dist < float(k.get("close", 0.0)))

## Which way to run: straight away from you, bent away from the town and the villages.
static func flee_dir(at: Vector2, hero: Vector2) -> Vector2:
	var away := (at - hero).normalized() if at.distance_to(hero) > 0.01 else Vector2(1, 0)
	var ahead := at + away * 60.0
	if kind_at(ahead) == "" and WorldLayout.road_distance(ahead) >= 60.0:
		# Into the town or a village ahead: veer to the side that is clear.
		var left := Vector2(-away.y, away.x)
		away = (away + left * (1.0 if kind_at(at + left * 60.0) != "" else -1.0)).normalized()
	return away

## What you get when you dress a downed beast.
static func gives(kind: String) -> Dictionary:
	return (KINDS[kind].gives as Dictionary).duplicate()

## Cooking at a hearth: every raw meat in the bag becomes a meal. Returns {item: count} cooked.
static func cook(items: Dictionary) -> Dictionary:
	var made := {}
	for raw: String in COOKS:
		var n := int(items.get(raw, 0))
		if n <= 0:
			continue
		items.erase(raw)
		var meal: String = COOKS[raw]
		items[meal] = int(items.get(meal, 0)) + n
		made[meal] = n
	return made

## The best meal to eat now (the one that heals most), or "".
static func best_meal(items: Dictionary) -> String:
	var best := ""
	for m: String in MEALS:
		if int(items.get(m, 0)) > 0 and (best == "" or float(MEALS[m].heal) > float(MEALS[best].heal)):
			best = m
	return best

## Eat one of a meal: takes it from the bag; returns {heal, fed} or {} when there is none.
static func eat(items: Dictionary, meal: String) -> Dictionary:
	if int(items.get(meal, 0)) <= 0:
		return {}
	items[meal] = int(items[meal]) - 1
	if int(items[meal]) <= 0:
		items.erase(meal)
	return (MEALS[meal] as Dictionary).duplicate()

## A few words for a bag of things: "two haunches of venison and a deer hide".
static func list_words(got: Dictionary) -> String:
	var parts: Array = []
	for k: String in got:
		var n := int(got[k])
		var nm: Array = ITEM_NAMES.get(k, [k, k])
		const WORDS := ["no", "one", "two", "three", "four", "five", "six", "seven", "eight", "nine", "ten"]
		parts.append(nm[0] if n == 1 else "%s %s" % [WORDS[n] if n < WORDS.size() else str(n), nm[1]])
	if parts.size() <= 1:
		return "".join(parts)
	return ", ".join(parts.slice(0, parts.size() - 1)) + " and " + parts[-1]
