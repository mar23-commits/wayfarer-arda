## The birds of the land: which fly where, at what hours and in which season, and the paths they fly.
## Pure rules, no nodes: world/birds.gd draws them. A flight is {kind, mode, at, base, n, seed, speed,
## heading, reach}; `place` says where its i-th bird is t seconds on.
class_name BirdLife
extends RefCounted

## span: wing tip to wing tip (metres); n: how many together; up: how high over the land; speed: metres a
## second; beat: wing beats a second; glide: the share of the time the wings are held still; hours;
## months: from and to (over the new year if from > to); loose: how far apart they fly.
const KINDS := {
	"rook": {"span": 0.9, "n": [8, 22], "up": [12.0, 26.0], "speed": 10.0, "beat": 3.2, "glide": 0.25, "hours": Vector2(6.0, 18.5), "months": Vector2i(1, 12), "loose": 16.0, "mode": "wander"},
	"crow": {"span": 0.95, "n": [1, 3], "up": [7.0, 16.0], "speed": 9.0, "beat": 3.4, "glide": 0.15, "hours": Vector2(5.5, 19.5), "months": Vector2i(1, 12), "loose": 14.0, "mode": "wander"},
	"dove": {"span": 0.66, "n": [5, 11], "up": [8.0, 15.0], "speed": 12.0, "beat": 5.5, "glide": 0.2, "hours": Vector2(7.0, 18.0), "months": Vector2i(1, 12), "loose": 7.0, "mode": "circle"},
	"starling": {"span": 0.38, "n": [45, 70], "up": [16.0, 28.0], "speed": 14.0, "beat": 8.0, "glide": 0.1, "hours": Vector2(15.5, 18.6), "months": Vector2i(9, 3), "loose": 13.0, "mode": "swirl"},
	"swallow": {"span": 0.33, "n": [6, 12], "up": [4.0, 14.0], "speed": 11.0, "beat": 6.0, "glide": 0.45, "hours": Vector2(6.0, 20.0), "months": Vector2i(4, 9), "loose": 30.0, "mode": "dart"},
	"gull": {"span": 1.25, "n": [4, 10], "up": [8.0, 24.0], "speed": 9.0, "beat": 2.2, "glide": 0.6, "hours": Vector2(5.0, 20.0), "months": Vector2i(1, 12), "loose": 26.0, "mode": "wander"},
	"buzzard": {"span": 1.25, "n": [1, 2], "up": [26.0, 50.0], "speed": 9.0, "beat": 1.6, "glide": 0.92, "hours": Vector2(8.5, 17.5), "months": Vector2i(1, 12), "loose": 24.0, "mode": "soar"},
	"eagle": {"span": 2.2, "n": [1, 1], "up": [50.0, 85.0], "speed": 13.0, "beat": 1.1, "glide": 0.95, "hours": Vector2(8.0, 18.0), "months": Vector2i(1, 12), "loose": 0.0, "mode": "soar"},
	"goose": {"span": 1.65, "n": [9, 19], "up": [34.0, 56.0], "speed": 17.0, "beat": 3.0, "glide": 0.0, "hours": Vector2(6.5, 19.5), "months": Vector2i(9, 3), "loose": 0.0, "mode": "wedge"},
	"swan": {"span": 2.2, "n": [2, 4], "up": [12.0, 22.0], "speed": 16.0, "beat": 2.2, "glide": 0.0, "hours": Vector2(7.0, 18.0), "months": Vector2i(1, 12), "loose": 0.0, "mode": "wedge"},
	"owl": {"span": 0.95, "n": [1, 1], "up": [4.0, 8.0], "speed": 5.5, "beat": 2.0, "glide": 0.5, "hours": Vector2(18.6, 5.8), "months": Vector2i(1, 12), "loose": 0.0, "mode": "wander"},
	# These are only seen to fly when they are put up from the ground or the water (SETTLED).
	"duck": {"span": 0.9, "n": [1, 6], "up": [10.0, 20.0], "speed": 14.0, "beat": 7.0, "glide": 0.0, "hours": Vector2(0.0, 24.0), "months": Vector2i(1, 12), "loose": 4.0, "mode": "away"},
	"robin": {"span": 0.22, "n": [1, 2], "up": [2.0, 5.0], "speed": 7.0, "beat": 9.0, "glide": 0.2, "hours": Vector2(6.0, 19.0), "months": Vector2i(1, 12), "loose": 2.0, "mode": "away"},
}

## Birds on the ground and the water: how many, how near you come before they fly (or, for a swan, swim off).
const SETTLED := {
	"crow": {"n": [1, 5], "flush": 13.0, "hours": Vector2(6.0, 18.5), "within": 75.0},
	"robin": {"n": [1, 2], "flush": 4.5, "hours": Vector2(6.0, 18.8), "within": 38.0},
	"duck": {"n": [2, 6], "flush": 6.5, "hours": Vector2(5.0, 20.5), "within": 58.0},
	"swan": {"n": [1, 2], "flush": 0.0, "hours": Vector2(0.0, 24.0), "within": 120.0},
}
const GRID := 55.0             # at most one settled group in each cell of this size
const FLIGHTS := 4             # flights in the sky at once
const REACH := 80.0           # how far a wandering flight strays from the middle of its ground
const SEEN_AS := 0.017        # a bird is drawn at least this wide for each metre it is away, else it is a speck...
const AT_MOST := 3.0           # ...but never more than so many times its size
const CLIMB := 5.0             # metres a second, for birds put up

static func in_hours(h: Vector2, hour: float) -> bool:
	return hour >= h.x and hour < h.y if h.x < h.y else hour >= h.x or hour < h.y

static func in_months(m: Vector2i, month: int) -> bool:
	return month >= m.x and month <= m.y if m.x <= m.y else month >= m.x or month <= m.y

static func month_of(day_of_year: int) -> int:
	return clampi(int((Places.in_year(day_of_year) - 1) / 30.44) + 1, 1, 12)

static func flies(kind: String, hour: float, month: int) -> bool:
	return in_hours(KINDS[kind].hours, hour) and in_months(KINDS[kind].months, month)

## What may fly over a place at an hour and month: {kind: weight}.
static func over(p: Vector2, hour: float, month: int) -> Dictionary:
	var out := {}
	var sea := WorldLayout.sea_depth(p) > -260.0
	var river := minf(WorldLayout.brandywine_distance(p), WorldLayout.river_distance(p))
	var town := WorldLayout.town_ellipse(p) < 1.2 or VillagePlan.near_village(p)
	var woods := WorldLayout.forest_density(p, 0.5)
	var high := WorldLayout.weather_hills_distance(p) < WorldLayout.WEATHER_HILLS_WIDTH * 1.5 or WorldLayout.rim_distance(p) < WorldLayout.EDGE_RISE
	var want := {
		"gull": 8.0 if sea else 3.0 if river < 160.0 else 0.0,
		"rook": 4.0 if town else 2.5 if woods < 0.5 else 0.5,
		"crow": 2.0,
		"dove": 4.0 if town else 0.0,
		"starling": 3.0 if town or woods < 0.3 else 0.0,
		"swallow": 4.0 if town or river < 80.0 else 1.0 if woods < 0.2 else 0.0,
		"buzzard": 2.5 if not town and woods < 0.6 else 0.6,
		"eagle": 3.0 if high and p.x > 2500.0 else 0.0,
		"goose": 1.2,
		"swan": 1.5 if river < 250.0 else 0.0,
		"owl": 6.0 if woods > 0.15 or town else 2.5,
	}
	for kind: String in want:
		if want[kind] > 0.0 and flies(kind, hour, month):
			out[kind] = want[kind]
	return out

## How wide a bird is drawn, so far from the eye.
static func seen_span(kind: String, far: float) -> float:
	var span: float = KINDS[kind].span
	return clampf(far * SEEN_AS, span, span * AT_MOST)

## A new flight for the sky round `hero`, or {} (at night there is seldom anything). `ground`: a Callable
## from a point (Vector2) to the land's height there.
static func new_flight(hero: Vector2, hour: float, month: int, rng: RandomNumberGenerator, ground: Callable) -> Dictionary:
	var at := hero + Vector2.from_angle(rng.randf() * TAU) * rng.randf_range(25.0, 110.0)
	var may := over(at, hour, month)
	var sum := 0.0
	for w: float in may.values():
		sum += w
	if sum <= 0.0:
		return {}
	var roll := rng.randf() * sum
	for kind: String in may:
		roll -= float(may[kind])
		if roll <= 0.0:
			return make_flight(kind, at, rng, ground, hero)
	return {}

static func make_flight(kind: String, at: Vector2, rng: RandomNumberGenerator, ground: Callable, hero: Vector2) -> Dictionary:
	var k: Dictionary = KINDS[kind]
	var f := {"kind": kind, "mode": k.mode, "at": at, "n": rng.randi_range(k.n[0], k.n[1]), "seed": rng.randf() * 1000.0, "speed": float(k.speed) * rng.randf_range(0.92, 1.08),
		"heading": rng.randf() * TAU, "reach": REACH, "life": rng.randf_range(70.0, 160.0)}
	match k.mode:
		"wedge":      # across the sky from far off, passing not far from the hero
			var dir := Vector2.from_angle(f.heading)
			f.at = hero + dir.orthogonal() * rng.randf_range(-45.0, 45.0) - dir * 520.0
			f.reach = 0.0
			f.life = 1040.0 / float(f.speed)
		"circle":
			f.reach = rng.randf_range(28.0, 45.0)
		"soar":
			f.reach = rng.randf_range(26.0, 44.0) * (1.8 if kind == "eagle" else 1.0)
		"swirl":
			f.reach = 45.0
		"dart":
			f.reach = 14.0
		"wander":
			f.reach = 30.0 if kind == "owl" else REACH
	# High enough over the highest land it crosses.
	var top := -INF
	if k.mode == "wedge":
		for i in 14:
			top = maxf(top, ground.call(f.at + Vector2.from_angle(f.heading) * 80.0 * i))
	else:
		var wide: float = f.reach + float(k.loose) * 1.3 + (42.0 if k.mode in ["circle", "soar"] else 0.0)
		top = ground.call(at)
		for i in 36:
			top = maxf(top, ground.call(at + Vector2.from_angle(TAU * i / 12.0) * wide * (1.0 - 0.3 * (i / 12))))
		top += float(k.loose) * (0.5 if k.mode in ["wander", "circle"] else 0.0)      # (some fly lower than the rest)
	f["base"] = top + rng.randf_range(k.up[0], k.up[1])
	return f

## Birds put up from the ground at `at`, flying from the hero.
static func put_up(kind: String, at: Vector3, n: int, hero: Vector2, rng: RandomNumberGenerator) -> Dictionary:
	var away := (Vector2(at.x, at.z) - hero)
	return {"kind": kind, "mode": "away", "at": Vector2(at.x, at.z), "base": at.y + 0.3, "n": n, "seed": rng.randf() * 1000.0, "speed": float(KINDS[kind].speed) if KINDS[kind].mode == "away" else float(KINDS[kind].speed) * 0.9,
		"heading": away.angle() + rng.randf_range(-0.6, 0.6), "reach": 0.0, "life": 4.0 if kind == "robin" else 16.0}

## Where the i-th bird of a flight is at t seconds.
static func place(f: Dictionary, i: int, t: float) -> Vector3:
	var s: float = f.seed
	var at: Vector2 = f.at
	var speed: float = f.speed
	var r: float = f.reach
	var loose: float = KINDS[f.kind].loose
	# Each has its own place in the flock, and drifts about it.
	var own := Vector3(sin(i * 12.99 + s), sin(i * 7.23 + s * 1.7) * 0.45, cos(i * 4.41 + s * 0.6)) * loose
	var drift := Vector3(sin(t * 0.31 + i * 2.1), sin(t * 0.43 + i * 1.3) * 0.5, cos(t * 0.27 + i * 3.7)) * loose * 0.25
	match String(f.mode):
		"wedge":
			var dir := Vector2.from_angle(f.heading)
			var rank := (i + 1) / 2
			var side := dir.orthogonal() * (1.0 if i % 2 == 0 else -1.0) * rank * 2.0 - dir * rank * 2.2
			var p := at + dir * speed * t + side + dir.orthogonal() * sin(t * 0.13 + s) * 10.0
			return Vector3(p.x, float(f.base) + sin(t * 0.6 + rank * 0.7) * 0.5, p.y)
		"circle", "soar":
			var a := t * speed / maxf(r, 1.0) * (1.0 if int(s) % 2 == 0 else -1.0) + s
			var c := at + Vector2(sin(t * 0.021 + s), cos(t * 0.017 + s)) * 30.0
			if f.mode == "soar":
				a += i * 2.4
				own = Vector3(0.0, i * 9.0, 0.0)
				drift = Vector3.ZERO
			var p := c + Vector2.from_angle(a) * r * (1.0 + 0.12 * sin(t * 0.11 + i))
			return Vector3(p.x, float(f.base) + sin(t * 0.07 + s) * 5.0, p.y) + own + drift
		"swirl":      # the flock turns through itself, stretching and closing up
			var c := _loop(at, r, speed, s, t)
			var a := t * 0.55 + i * 2.399
			var ring := loose * sqrt(fposmod(i * 0.618, 1.0)) * (1.0 + 0.45 * sin(t * 0.7 + s))
			return Vector3(c.x + cos(a) * ring * 1.5, float(f.base) + sin(a * 1.3 + i) * loose * 0.35 + sin(t * 0.5) * 5.0, c.y + sin(a) * ring)
		"dart":       # each goes its own way about the place, low and quick
			var w := speed / loose
			var q := Vector2(sin(t * w + i * 1.7 + s) + 0.35 * sin(t * w * 1.9 + i), cos(t * w * 0.83 + i * 2.9) + 0.35 * cos(t * w * 2.1 + i * 0.7)) * loose * 0.75
			return Vector3(at.x + q.x, float(f.base) + sin(t * 0.8 + i * 2.2) * 2.5, at.y + q.y)
		"away":
			var dir := Vector2.from_angle(f.heading + sin(i * 5.1) * 0.35)
			var start := Vector2(sin(i * 12.99 + s), cos(i * 4.41 + s)) * minf(loose, 5.0) * (0.3 if i > 0 else 0.0)
			var late := maxf(0.0, t - fposmod(i * 0.37, 1.0) * 0.5)      # (not all at once)
			var gone := speed * (late - 0.5 * (1.0 - exp(-2.0 * late)))
			var p := at + start + dir * gone
			var up := minf(late * CLIMB * (0.5 if f.kind == "robin" else 1.0), 24.0)
			if f.kind == "robin":      # up, along, and down into the next hedge
				up = sin(clampf(late / 3.5, 0.0, 1.0) * PI) * 3.0
			return Vector3(p.x, float(f.base) + up, p.y)
	var c := _loop(at, r, speed, s, t)
	return Vector3(c.x, float(f.base) + sin(t * 0.17 + s) * (1.0 if f.kind == "owl" else 5.0), c.y) + own + drift

## An easy wandering loop within r of a middle, at about the given speed.
static func _loop(at: Vector2, r: float, speed: float, s: float, t: float) -> Vector2:
	var w := speed / maxf(r, 1.0)
	return at + Vector2(sin(t * w + s) + 0.3 * sin(t * w * 1.7 + s * 2.0), cos(t * w * 0.79 + s * 1.3) + 0.3 * cos(t * w * 1.5 + s)) * r * 0.75

## The birds settled in a cell of the land: {kind, pos, n}, or {}. The same every game.
static func settled_in(c: Vector2i) -> Dictionary:
	var r := RandomNumberGenerator.new()
	r.seed = hash(c * 32452843)
	var p := WorldLayout.MIN + (Vector2(c) + Vector2(r.randf_range(0.1, 0.9), r.randf_range(0.1, 0.9))) * GRID
	var roll := r.randf()
	var kind := ""
	if is_water(p):
		kind = "duck" if roll < 0.55 else "swan" if roll < 0.7 else ""
	elif is_water(p + Vector2(12, 0)) or is_water(p - Vector2(12, 0)) or WorldLayout.sea_depth(p) > -8.0 or Quarry.is_wet(p, 2.0) or WorldLayout.rim_distance(p) < 60.0:
		kind = ""
	elif WorldLayout.town_ellipse(p) < 1.1 or VillagePlan.near_village(p):
		kind = "robin" if roll < 0.3 else "crow" if roll < 0.42 else ""
	elif WorldLayout.forest_density(p, 0.5) > 0.3:
		kind = "robin" if roll < 0.35 else ""
	else:
		kind = "crow" if roll < 0.28 else "robin" if roll < 0.36 else ""
	if kind == "":
		return {}
	return {"kind": kind, "pos": p, "n": r.randi_range(SETTLED[kind].n[0], SETTLED[kind].n[1])}

## Still or slow water broad enough to swim on.
static func is_water(p: Vector2) -> bool:
	return WorldLayout.brandywine_distance(p) < WorldLayout.BRANDYWINE_WIDTH * 0.5 - 6.0 or p.distance_to(WorldLayout.BYWATER_POOL) < WorldLayout.BYWATER_POOL_RADIUS - 6.0 \
		or p.distance_to(VillagePlan.mere()) < VillagePlan.MERE_RADIUS - 4.0 or WorldLayout.river_distance(p) < WorldLayout.RIVER_WIDTH * 0.5 - 6.0

## How high that water stands.
static func water_top(p: Vector2, th: TerrainHeight) -> float:
	if p.distance_to(WorldLayout.BYWATER_POOL) < WorldLayout.BYWATER_POOL_RADIUS:
		return th.pool_level() - 0.15
	if p.distance_to(VillagePlan.mere()) < VillagePlan.MERE_RADIUS:
		return TerrainHeight.brook_level(VillagePlan.mere()) - 0.02
	return WorldLayout.BRANDYWINE_LEVEL - 0.4 if WorldLayout.brandywine_distance(p) < WorldLayout.BRANDYWINE_WIDTH else WorldLayout.RIVER_LEVEL - 0.5
