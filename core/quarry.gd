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
}

## Hearths turn raw meat into meals (one each).
const COOKS := {"venison": "roast_venison", "boar_meat": "roast_boar"}
## A meal heals at once and leaves you fed for a while: breath comes back faster.
const MEALS := {
	"roast_venison": {"name": "roast venison", "heal": 35.0, "fed": 300.0},
	"roast_boar": {"name": "roast boar", "heal": 50.0, "fed": 420.0},
}
const FED_BREATH := 1.6         # breath regains this much faster while fed
const ITEM_NAMES := {
	"venison": ["a haunch of venison", "haunches of venison"], "deer_hide": ["a deer hide", "deer hides"],
	"boar_meat": ["a side of boar", "sides of boar"], "boar_hide": ["a boar hide", "boar hides"],
	"roast_venison": ["a roast of venison", "roasts of venison"], "roast_boar": ["a roast of boar", "roasts of boar"],
}

const FLEE_UNTIL := 70.0        # a fleeing beast runs till it is this far from you
const SPAWN_WITHIN := 260.0     # herds come into the world this near the hero...
const DESPAWN_BEYOND := 340.0   # ... and leave it this far away
const GRID := 280.0             # one herd at most per cell of this size

## Where the herds live: deterministic, so the land is the same every game. [{id, kind, pos, count}]
static func herds() -> Array:
	var out: Array = []
	var n := int(WorldLayout.SIZE / GRID)
	for gx in n:
		for gz in n:
			var h := hash(Vector2i(gx, gz) * 7919)
			var r := RandomNumberGenerator.new()
			r.seed = h
			var p := Vector2(-WorldLayout.HALF + (gx + r.randf_range(0.25, 0.75)) * GRID,
					-WorldLayout.HALF + (gz + r.randf_range(0.25, 0.75)) * GRID)
			var kind := kind_at(p)
			if kind == "" or r.randf() > 0.7:
				continue
			var span: Array = KINDS[kind].herd
			out.append({"id": "%s_%d_%d" % [kind, gx, gz], "kind": kind, "pos": p, "count": r.randi_range(span[0], span[1])})
	return out

## What lives at a place: "boar" in the Chetwood, "deer" on the open land, "" where none may
## (in and around Bree and the villages, by the Road, at the camps, out on the fells).
static func kind_at(p: Vector2) -> String:
	if absf(p.x) > WorldLayout.HALF - WorldLayout.EDGE_RISE or absf(p.y) > WorldLayout.HALF - WorldLayout.EDGE_RISE:
		return ""
	if WorldLayout.town_ellipse(p) < 1.8 or WorldLayout.road_distance(p) < 60.0:
		return ""
	for v: Dictionary in VillagePlan.VILLAGES.values():
		if p.distance_to(v.centre) < float(v.radius) + 120.0:
			return ""
	for c: Vector2 in WorldLayout.CAMPS.values():
		if p.distance_to(c) < 120.0:
			return ""
	if p.distance_to(WorldLayout.wolf_den()) < 200.0:
		return ""
	if p.distance_to(WorldLayout.CHETWOOD_CENTRE) < WorldLayout.CHETWOOD_RADIUS * 0.8:
		return "boar"
	return "deer"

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
