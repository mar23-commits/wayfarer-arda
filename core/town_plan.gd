## The plan of Bree: where its houses, the inn, the gates and the lodge stand.
## Bree has about a hundred houses of stone for the Big Folk, most of them up the hill from
## the Road with windows looking west, and hobbit-holes higher up the slope (ShirePlan.BREE_HOLES).
## Deterministic and node-free, so the tests can check it.
class_name TownPlan
extends RefCounted

## Each house: {pos: Vector2 (centre), size: Vector2 (width along facing, depth), facing: float
## (radians, the way the front looks), storeys: int, roof: "thatch"|"slate", kind: "house"|"inn"|"lodge"}
static func houses(hm: HeightMap) -> Array:
	var out: Array = []
	var rng := RandomNumberGenerator.new()
	rng.seed = 3018
	# The inn: on the Road where it begins to bend, its front on the Road, wings running back
	# into the rising ground.
	out.append(inn())
	# The gatekeeper's lodge, just inside the West-gate.
	var wg := WorldLayout.west_gate()
	out.append({"pos": wg + Vector2(16.0, -14.0), "size": Vector2(8.0, 6.0), "facing": PI * 0.5, "storeys": 1, "roof": "thatch", "kind": "lodge"})
	var tries := 0
	while out.size() < 95 and tries < 6000:
		tries += 1
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * 0.9
		var p := WorldLayout.TOWN_CENTRE + Vector2(cos(a), sin(a)) * WorldLayout.TOWN_RADII * r
		# Most houses up the hill from the Road (north and east of it).
		var rc := WorldLayout.road_closest(p)
		var rd: float = rc[0]
		var cp: Vector2 = rc[1]
		var uphill := (p - cp).dot((WorldLayout.HILL_TOP - cp).normalized()) > 0.0
		if not uphill and rng.randf() < 0.8:
			continue
		if rd < 9.0:
			continue
		var size := Vector2(rng.randf_range(8.0, 13.0), rng.randf_range(6.0, 8.5))
		# Face the Road when close to it, otherwise face west down the slope.
		var facing := _facing_to(p, cp) if rd < 30.0 else PI * 0.5 + rng.randf_range(-0.35, 0.35)
		var h := {"pos": p, "size": size, "facing": facing, "storeys": 2 if rng.randf() < 0.55 else 1, "roof": "slate" if rng.randf() < 0.45 else "thatch", "kind": "house"}
		if _overlaps(h, out) or not _fits_inside(h):
			continue
		if ShirePlan.BREE_HOLES.any(func(v): return p.distance_to(v[0]) < 16.0 + size.length() * 0.5):
			continue   # clear of the hobbits' holes up the hill
		if hm and _slope_under(hm, h) > 7.0:
			continue
		out.append(h)
	return out

static func inn() -> Dictionary:
	var a: Vector2 = WorldLayout.ROAD[WorldLayout.WEST_GATE_INDEX + 1]
	var b: Vector2 = WorldLayout.ROAD[WorldLayout.WEST_GATE_INDEX + 2]
	var cp := a.lerp(b, 0.45)
	var along := (b - a).normalized()
	var n := Vector2(along.y, -along.x)          # left of the Road's direction
	if n.dot(WorldLayout.HILL_TOP - cp) < 0.0:
		n = -n                                   # the uphill side
	var size := Vector2(30.0, 14.0)
	var pos := cp + n * (WorldLayout.ROAD_WIDTH * 0.5 + 3.0 + size.y * 0.5)
	return {"pos": pos, "size": size, "facing": _facing_to(pos, cp), "storeys": 3, "roof": "slate", "kind": "inn"}

## Facing angle (rotation about +Y) so the front (local +Z) looks from p toward target.
## A free building plot near `near`: not touching any house, inside the dike, off the Road, on
## gentle ground. Searches outward in rings. Returns a house-like dict, facing the Road.
static func free_spot(hm: HeightMap, near: Vector2, size: Vector2, others: Array, kind := "stable") -> Dictionary:
	for ring in range(0, 40):
		var r := ring * 3.0
		var n := maxi(1, ring * 6)
		for k in n:
			var a := TAU * k / n
			var p := near + Vector2(cos(a), sin(a)) * r
			var cp: Vector2 = WorldLayout.road_closest(p)[1]
			var h := {"pos": p, "size": size, "facing": _facing_to(p, cp), "storeys": 1, "roof": "thatch", "kind": kind}
			if _overlaps(h, others) or not _fits_inside(h):
				continue
			if hm and _slope_under(hm, h) > 2.5:
				continue
			return h
	return {}

static func _facing_to(p: Vector2, target: Vector2) -> float:
	var d := target - p
	return atan2(d.x, d.y)

static func corners(h: Dictionary) -> PackedVector2Array:
	var s: Vector2 = h.size * 0.5
	var f: float = h.facing
	var out := PackedVector2Array()
	for c in [Vector2(-s.x, -s.y), Vector2(s.x, -s.y), Vector2(s.x, s.y), Vector2(-s.x, s.y)]:
		out.append((h.pos as Vector2) + c.rotated(-f))
	return out

static func _overlaps(h: Dictionary, others: Array) -> bool:
	for o in others:
		var gap := 4.0
		var r1: float = (h.size as Vector2).length() * 0.5 + gap
		var r2: float = (o.size as Vector2).length() * 0.5
		if (h.pos as Vector2).distance_to(o.pos) < r1 + r2 - 3.0:
			return true
	return false

static func _fits_inside(h: Dictionary) -> bool:
	for c in corners(h):
		if WorldLayout.town_ellipse(c) > 0.93:
			return false
		if WorldLayout.road_distance(c) < WorldLayout.ROAD_WIDTH * 0.5 + 1.5:
			return false
	return true

static func _slope_under(hm: HeightMap, h: Dictionary) -> float:
	var lo := INF
	var hi := -INF
	for c in corners(h):
		var y := hm.height(c.x, c.y)
		lo = minf(lo, y)
		hi = maxf(hi, y)
	return hi - lo

## The floor of a house. Bree is built on a hillside, so a house is set into the slope: its floor
## is level with the ground at its front door, and its back wall runs into the rising ground (at
## most BURY of its height, so the back still shows). Where even that leaves the door above the
## ground, door_steps() makes steps down.
const BURY := 0.65
static func floor_height(hm: HeightMap, h: Dictionary) -> float:
	var top := -INF
	for c in corners(h):
		top = maxf(top, hm.height(c.x, c.y))
	var fwd := Vector2(sin(h.facing), cos(h.facing))
	var door := door_point(h) + fwd * 0.4
	var front := hm.height(door.x, door.y)
	var wall_h := 3.0 * float(h.storeys)
	return clampf(front + 0.15, top - wall_h * BURY, top + 0.3)

## Hobbits build lower than Men: the Shire's and Buckland's cottages, and Staddle's (a hobbit
## village in Bree-land). Archet's and Combe's folk, like Bree's, are mostly Men.
static func hobbit_built(h: Dictionary) -> bool:
	var v := String(h.get("village", ""))
	return v != "" and (ShirePlan.VILLAGES.has(v) or v == "staddle")

## A house's storey height and door height (hobbits' are lower).
static func storey_height(h: Dictionary) -> float:
	return 2.4 if hobbit_built(h) else 3.0

static func door_height(h: Dictionary) -> float:
	return 1.75 if hobbit_built(h) else 2.1

## The windows on a house's front, per storey: x positions along the front (local, metres from
## the middle). Spaced evenly, none over the door on the ground floor, none within a frame's
## width of a corner.
static func window_xs(h: Dictionary, storey: int) -> Array:
	var w := float(h.size.x)
	var n := maxi(2, int(w / 3.2))
	var out: Array = []
	for k in n:
		var x := -w * 0.5 + (k + 0.5) * w / n
		if storey == 0 and absf(x - w * DOOR_X) < 1.2:
			continue
		if absf(x) > w * 0.5 - 0.75:
			continue
		out.append(x)
	return out

const DOOR_X := -0.2          # the door sits this share of the width left of centre, on the front
const STEP_RISE := 0.2        # most a step may rise
const STEP_TREAD := 0.32

## Where the front door is on the ground plan (just outside the front wall).
static func door_point(h: Dictionary) -> Vector2:
	var fwd := Vector2(sin(h.facing), cos(h.facing))
	var right := Vector2(cos(h.facing), -sin(h.facing))
	return h.pos + right * (float(h.size.x) * DOOR_X) + fwd * (float(h.size.y) * 0.5)

## Stone steps from the door down to the ground in front of it, in the house's own space (+Z out of
## the front): [[centre: Vector3, size: Vector3]], top step first. Each step rises at most STEP_RISE
## and comes STEP_TREAD further out, until its top is near the ground below it, so no door hangs
## in the air on sloping ground.
static func door_steps(hm: HeightMap, h: Dictionary) -> Array:
	var out: Array = []
	var floor_y := floor_height(hm, h)
	var fwd := Vector2(sin(h.facing), cos(h.facing))
	var door := door_point(h)
	var top := 0.0                       # top of the next step, relative to the floor
	for i in 40:
		var out_by := STEP_TREAD * (i + 1)
		var g := hm.height(door.x + fwd.x * out_by, door.y + fwd.y * out_by) - floor_y
		if top - g <= STEP_RISE * 0.6:
			break
		var rise := minf(STEP_RISE, (top - g) / ceilf((top - g) / STEP_RISE))
		top -= rise
		var z := float(h.size.y) * 0.5 + STEP_TREAD * (i + 0.5)
		var bottom := g - 0.3
		out.append([Vector3(float(h.size.x) * DOOR_X, (top + bottom) * 0.5, z), Vector3(1.5, top - bottom, STEP_TREAD)])
	return out
