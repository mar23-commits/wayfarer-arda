## Where the townsfolk of Bree are and what they do: some walk up and down the Road and the lanes
## (keeping to one side), the rest stand about by the inn, the gate and house doors.
## Deterministic and node-free, so the tests can check it.
class_name TownsfolkPlan
extends RefCounted

const WALK_SPEED := 1.25       # m/s, an easy stroll (a hobbit's legs make it a little less)
const HOBBIT_WALK := 1.0
const KEEP_SIDE := 2.0         # metres from the Road's middle: walkers keep to one side

## The Road inside the town, as points every 3 m from the West-gate to the South-gate.
static func town_road() -> PackedVector2Array:
	var out := PackedVector2Array()
	for p in WorldLayout.road_samples(3.0):
		if WorldLayout.is_inside_town(p) and WorldLayout.town_ellipse(p) < 0.97:
			out.append(p)
	return out

## Shifts a path sideways (to its right) by `by` metres.
static func offset_path(path: PackedVector2Array, by: float) -> PackedVector2Array:
	var out := PackedVector2Array()
	for i in path.size():
		var a := path[maxi(0, i - 1)]
		var b := path[mini(path.size() - 1, i + 1)]
		var d := (b - a).normalized()
		out.append(path[i] + Vector2(-d.y, d.x) * by)
	return out

## A bigger crowd from the people we have: the list, then the same people again in the clothes and
## hair of another of their kind, a little taller or shorter, up to `count`.
static func crowd(list: Array, count: int) -> Array:
	var out := list.duplicate()
	var i := 0
	while out.size() < count and not list.is_empty():
		var one: Dictionary = (list[i % list.size()] as Dictionary).duplicate(true)
		var like := list.filter(func(e): return e.kind == one.kind and e.get("female", false) == one.get("female", false) and e.name != one.name)
		if not like.is_empty():
			var other: Dictionary = like[(i / list.size()) % like.size()]
			for k: String in other.tints:
				if one.tints.has(k):
					one.tints[k] = other.tints[k]
		one["name"] = "%s_%d" % [one.name, i / list.size() + 2]
		one["scale"] = float(one.get("scale", 1.0)) * (0.965 if i % 2 == 0 else 1.03)
		out.append(one)
		i += 1
	return out

const BREE_FOLK := 28          # about in Bree by day
const LANES := ["R5", "R6", "R7", "R11"]   # the streets people walk besides the Road (core/bree_sketch.gd)
const LANE_SIDE := 1.0

## The ways people walk in the town: [[points about 3 m apart, metres to keep from the middle], ...],
## the Road first.
static func walks() -> Array:
	var out := [[town_road(), KEEP_SIDE]]
	for s: Dictionary in WorldLayout.streets():
		if s.id in LANES:
			var pts := PackedVector2Array()
			for i in s.pts.size() - 1:
				var n := maxi(1, int(s.pts[i].distance_to(s.pts[i + 1]) / 3.0))
				for k in n:
					pts.append(s.pts[i].lerp(s.pts[i + 1], float(k) / n))
			if pts.size() > 21:
				out.append([pts, LANE_SIDE])
	return out

## One entry per person (index into the townsfolk list):
## {person: int, mode: "walk"|"stand", path: PackedVector2Array (walkers), phase: float (0..1 along
##  the path and back), speed: float, pos: Vector2 and facing: float (standers)}
static func plan(people: Array, houses: Array) -> Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 2941
	var ways := walks()
	var out: Array = []
	# Spots to stand: before the inn, inside the West-gate, and at house doors near the Road.
	var spots: Array = []
	var n_house := -1
	for h: Dictionary in houses:
		n_house += 1
		var fwd := Vector2(sin(h.facing), cos(h.facing))
		var door: Vector2 = h.pos + fwd * (h.size.y * 0.5 + 1.6)
		if h.kind == "inn":
			spots.push_front([door + Vector2(-fwd.y, fwd.x) * 3.0, h.facing])
			spots.push_front([door - Vector2(-fwd.y, fwd.x) * 2.0, h.facing])
		elif h.kind == "lodge":
			spots.push_front([door, h.facing])
		elif WorldLayout.road_distance(h.pos) < 40.0 or n_house % 4 == 0:   # and by a door here and there up the lanes
			spots.append([door, h.facing])
	for i in people.size():
		var hobbit: bool = people[i].get("kind", "") == "hobbit"
		var way: Array = ways[0 if i % 4 == 0 else 1 + (i / 4) % (ways.size() - 1)] if ways.size() > 1 else ways[0]
		var road: PackedVector2Array = way[0]
		if i % 2 == 0 and road.size() > 20:
			# Walk a stretch of the Road, or of a lane, and back.
			var n := road.size()
			var length := mini(n - 1, rng.randi_range(20, 50))
			var start := rng.randi_range(0, n - 1 - length)
			var side := float(way[1]) * (1.0 if rng.randf() < 0.5 else -1.0)
			var path := offset_path(road.slice(start, start + length + 1), side)
			out.append({"person": i, "mode": "walk", "path": path, "phase": rng.randf(),
				"speed": (HOBBIT_WALK if hobbit else WALK_SPEED) * rng.randf_range(0.9, 1.1)})
		else:
			var s: Array = spots[(i / 2) % spots.size()] if not spots.is_empty() else [WorldLayout.TOWN_CENTRE, 0.0]
			out.append({"person": i, "mode": "stand", "pos": s[0] + Vector2(rng.randf_range(-0.6, 0.6), rng.randf_range(-0.6, 0.6)),
				"facing": float(s[1]) + rng.randf_range(-0.6, 0.6)})
	return out

## Out by day, home by night: each person gets the hours they are about (rise 6 to 8.5, home 18.5
## to 21), seeded by their place in the list so it never changes between runs. One in five of those
## who stand about is a night owl, out until 23.30 (by the inn, at a gate, on a bench). Every crowd
## goes through this, so no one walks the lanes at three in the morning.
const OWL_UNTIL := 23.5
static func with_hours(plan: Array) -> Array:
	for k in plan.size():
		var e: Dictionary = plan[k]
		var rng := RandomNumberGenerator.new()
		rng.seed = 7919 * (int(e.person) + 1) + 13
		var rise := rng.randf_range(6.0, 8.5)
		var home := rng.randf_range(18.5, 21.0)
		if e.mode == "stand" and k % 5 == 2:
			home = OWL_UNTIL
		e["out"] = Vector2(rise, home)
	return plan

## Is this person about at this hour (0 to 24)?
static func is_out(e: Dictionary, hour: float) -> bool:
	var o: Vector2 = e.get("out", Vector2(0.0, 24.0))
	return hour >= o.x and hour < o.y

## Length of a path in metres.
static func path_length(path: PackedVector2Array) -> float:
	var l := 0.0
	for i in range(1, path.size()):
		l += path[i - 1].distance_to(path[i])
	return l

## Position and heading on a ping-pong walk: `phase` 0..1 goes along the path, 1..2 comes back.
## Returns [position: Vector2, direction: Vector2].
static func walk_at(path: PackedVector2Array, phase: float) -> Array:
	var p := fposmod(phase, 2.0)
	var back := p > 1.0
	var t := (2.0 - p) if back else p
	var total := path_length(path)
	var want := t * total
	for i in range(1, path.size()):
		var seg := path[i - 1].distance_to(path[i])
		if want <= seg or i == path.size() - 1:
			var k := clampf(want / maxf(seg, 0.001), 0.0, 1.0)
			var d := (path[i] - path[i - 1]).normalized()
			return [path[i - 1].lerp(path[i], k), -d if back else d]
		want -= seg
	return [path[0], Vector2.RIGHT]
