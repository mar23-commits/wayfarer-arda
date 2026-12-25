## Where water stands and how deep, for those who wade, ride or swim in it. Nobody walks along the bed of
## a river: where it is over the neck the hero swims, and foes and beasts turn back at the chest. Pure rules.
class_name Waters
extends RefCounted

const WADE := 1.15              # metres of water a man on foot will go into
const SLOWS := 0.35             # from this depth on it holds the legs
const FLOATS := 1.45            # metres of water that lift one off one's feet
const STANDS := 1.32            # and to stand on them again
const SINK := 1.35              # metres of the hero under the surface, treading water
const SWIM := 1.05              # metres a second
const SWIM_HARD := 1.75
const TIRES := 1.4              # Breath a second, in swimming on
const TIRES_HARD := 5.5
const RESTS := 3.0              # Breath a second won back in treading water
const DROWNS := 9.0             # Health a second, once there is no Breath left and one still swims on

static var _pool := INF

## How high the water's surface stands at p, or -INF where there is none.
static func level_at(p: Vector2) -> float:
	if WorldLayout.brandywine_distance(p) < WorldLayout.BRANDYWINE_WIDTH * 0.5 + 4.0:
		return WorldLayout.BRANDYWINE_LEVEL - 0.4
	if WorldLayout.river_distance(p) < WorldLayout.RIVER_WIDTH * 0.5 + 4.0:
		return WorldLayout.RIVER_LEVEL - 0.5
	if absf(p.x - WorldLayout.loudwater_x(p.y)) < WorldLayout.LOUDWATER_WIDTH * 0.5 + 4.0:
		return WorldLayout.LOUDWATER_LEVEL - 0.1
	if WorldLayout.sea_depth(p) > 0.0:
		return WorldLayout.SEA_LEVEL
	if p.distance_to(WorldLayout.BYWATER_POOL) < WorldLayout.BYWATER_POOL_RADIUS:
		if _pool == INF:
			_pool = TerrainHeight.new().pool_level() - 0.15
		return _pool
	if p.distance_to(VillagePlan.mere()) < VillagePlan.MERE_RADIUS:
		return TerrainHeight.brook_level(VillagePlan.mere()) - 0.02
	return -INF

static func depth(p: Vector2, ground: float) -> float:
	return maxf(0.0, level_at(p) - ground)

## The nearest place to p where one can stand dry.
static func ashore(p: Vector2, hm: HeightMap) -> Vector2:
	for r in range(0, 90):
		for k in 16 if r > 0 else 1:
			var q := p + Vector2.from_angle(TAU * k / 16.0) * r * 2.0
			if depth(q, hm.height(q.x, q.y)) <= 0.0 and not (q.x < WorldLayout.MIN.x or q.x > WorldLayout.MAX.x):
				return q
	return p

## Whether one is afloat: `under` is how far the feet are below the surface, `d` how deep the water is.
static func floats(was: bool, d: float, under: float) -> bool:
	return d > STANDS if was else d > FLOATS and under > SINK - 0.2

## How fast one swims: not much faster for pushing hard, and slowly backwards.
static func pace(input: Vector2, hard: bool) -> float:
	var n := minf(input.length(), 1.0)
	return 0.0 if n < 0.1 else n * (SWIM_HARD if hard and input.y < -0.1 else SWIM * (0.7 if input.y > 0.1 else 1.0))

## What a second of it costs: {breath, health}.
static func toll(speed: float, breath: float) -> Dictionary:
	if speed < 0.1:
		return {"breath": RESTS, "health": 0.0}
	return {"breath": -(TIRES_HARD if speed > SWIM * 1.15 else TIRES), "health": DROWNS if breath <= 0.0 else 0.0}

## How much slower one wades.
static func drag(d: float) -> float:
	return lerpf(1.0, 0.45, smoothstep(SLOWS, WADE, d))

## A foe's or a beast's step as far as the water lets it: along the bank rather than on into the deep.
static func wade(from: Vector2, step: Vector2, hm: HeightMap, most := WADE) -> Vector2:
	if level_at(from + step) == -INF:
		return step
	var here := depth(from, hm.height(from.x, from.y))
	for s: Vector2 in [step, Vector2(step.x, 0.0), Vector2(0.0, step.y)]:
		var to := from + s
		var d := depth(to, hm.height(to.x, to.y))
		if d <= most or d <= here:
			return s
	return Vector2.ZERO
