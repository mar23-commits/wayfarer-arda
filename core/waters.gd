## Where water stands and how deep, for those who wade or ride into it. Nobody walks along the bed of a
## river: past a man's chest the deep water turns them back. Pure rules.
class_name Waters
extends RefCounted

const WADE := 1.15              # metres of water a man on foot will go into
const SLOWS := 0.35             # from this depth on it holds the legs

static var _pool := INF

## How high the water's surface stands at p, or -INF where there is none.
static func level_at(p: Vector2) -> float:
	if WorldLayout.brandywine_distance(p) < WorldLayout.BRANDYWINE_WIDTH * 0.5 + 4.0:
		return WorldLayout.BRANDYWINE_LEVEL - 0.4
	if WorldLayout.river_distance(p) < WorldLayout.RIVER_WIDTH * 0.5 + 4.0:
		return WorldLayout.RIVER_LEVEL - 0.5
	if absf(p.x - WorldLayout.loudwater_x(p.y)) < WorldLayout.LOUDWATER_WIDTH * 0.5 + 4.0:
		return WorldLayout.LOUDWATER_LEVEL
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

## How much slower one wades.
static func drag(d: float) -> float:
	return lerpf(1.0, 0.45, smoothstep(SLOWS, WADE, d))

## The step as far as the water lets it: along the bank rather than on into the deep. `ground` gives the
## height of the land at a point.
static func wade(from: Vector2, step: Vector2, ground: Callable, most := WADE) -> Vector2:
	var here := depth(from, ground.call(from))
	for s: Vector2 in [step, Vector2(step.x, 0.0), Vector2(0.0, step.y)]:
		var to := from + s
		var d := depth(to, ground.call(to))
		if d <= most or d <= here:
			return s
	return Vector2.ZERO
