## Crowds and walks: a crowd made of the people we have, and the simple walk up and down a lane that
## the Shire's hobbits still go. The folk of Bree-land have whole days instead: core/day_plan.gd.
## Deterministic and node-free, so the tests can check it.
class_name TownsfolkPlan
extends RefCounted

const WALK_SPEED := 1.25       # m/s, an easy stroll (a hobbit's legs make it a little less)
const HOBBIT_WALK := 1.0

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
const DYES := [[0.5, 0.24, 0.18], [0.36, 0.42, 0.26], [0.27, 0.34, 0.43], [0.58, 0.47, 0.25], [0.42, 0.33, 0.25], [0.62, 0.58, 0.49], [0.4, 0.27, 0.32],
	[0.3, 0.38, 0.35], [0.54, 0.35, 0.2], [0.45, 0.45, 0.42], [0.33, 0.27, 0.22]]
const BROWNS := [[0.42, 0.34, 0.27], [0.3, 0.28, 0.26], [0.5, 0.44, 0.34], [0.36, 0.3, 0.2], [0.44, 0.42, 0.4]]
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
		# From the second round on, cloth out of another dye-pot: madder, weld, woad, walnut, undyed wool.
		if i >= list.size():
			var n := i - list.size()
			one.tints["tunic"] = DYES[n % DYES.size()].duplicate()
			one.tints["breeches"] = BROWNS[(n / 3) % BROWNS.size()].duplicate()
			if one.tints.has("cloak"):
				one.tints["cloak"] = DYES[(n * 5 + 3) % DYES.size()].map(func(c): return c * 0.7)
		one["name"] = "%s_%d" % [one.name, i / list.size() + 2]
		one["scale"] = float(one.get("scale", 1.0)) * (0.965 if i % 2 == 0 else 1.03)
		out.append(one)
		i += 1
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
