## The height of the land at any point, deterministic from a seed.
## No nodes, no scene access: the same function drives the mesh, the collision and the tests.
class_name TerrainHeight
extends RefCounted

var _broad := FastNoiseLite.new()
var _mid := FastNoiseLite.new()
var _fine := FastNoiseLite.new()
var _ridge := FastNoiseLite.new()
var _wood := FastNoiseLite.new()

func _init(seed_value: int = 3018) -> void:
	_broad.seed = seed_value
	_broad.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_broad.frequency = 1.0 / 1400.0
	_broad.fractal_octaves = 3
	_mid.seed = seed_value + 1
	_mid.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_mid.frequency = 1.0 / 260.0
	_mid.fractal_octaves = 4
	_fine.seed = seed_value + 2
	_fine.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_fine.frequency = 1.0 / 28.0
	_fine.fractal_octaves = 2
	_ridge.seed = seed_value + 3
	_ridge.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	_ridge.fractal_type = FastNoiseLite.FRACTAL_RIDGED
	_ridge.frequency = 1.0 / 500.0
	_ridge.fractal_octaves = 5
	_wood.seed = seed_value + 4
	_wood.frequency = 1.0 / 420.0
	_wood.fractal_octaves = 3

## Smooth land with no fine detail: used under the Road and the town so they lie level.
func smooth_height(x: float, z: float, mid_amount: float = 1.0) -> float:
	var p := Vector2(x, z)
	var h := 22.0 + _broad.get_noise_2d(x, z) * 26.0 + _mid.get_noise_2d(x, z) * 7.0 * mid_amount
	# Bree-hill: a broad dome, steeper on the east and north than on the town's western side.
	var d := p - WorldLayout.HILL_TOP
	d.x *= 1.0 if d.x > 0.0 else 0.8
	d.y *= 1.15 if d.y < 0.0 else 1.0
	var r := d.length() / WorldLayout.HILL_RADIUS
	h += WorldLayout.HILL_HEIGHT * exp(-r * r * 2.2)
	h += _east_land(p)
	# Fells at the rim of the region: the natural edge of the test land.
	var edge := WorldLayout.EDGE_RISE - WorldLayout.rim_distance(Vector2(x, z))
	if edge > 0.0:
		var e := edge / WorldLayout.EDGE_RISE
		h += e * e * 260.0 + _ridge.get_noise_2d(x, z) * 60.0 * e
	return h

## The full height, with small bumps and hollows, flattened along the Road and inside the town.
func height(x: float, z: float) -> float:
	var p := Vector2(x, z)
	var base := smooth_height(x, z)
	var detail := _fine.get_noise_2d(x, z) * 1.1 + _mid.get_noise_2d(x * 3.1, z * 3.1) * 2.2
	var h := base + detail
	# Inside the dike the ground is gentler (lived-on land).
	var te := WorldLayout.town_ellipse(p)
	if te < 1.0:
		h = lerpf(base + detail * 0.25, h, smoothstep(0.8, 1.0, te))
	# The dike: a ditch just outside the hedge line.
	var ditch := absf(te - 1.04) * WorldLayout.TOWN_RADII.y
	if ditch < 4.0 and not WorldLayout.is_gate_gap(p, 10.0):
		h -= (1.0 - ditch / 4.0) * 2.6
	# The Road: laid on the smooth land, with gentle verges.
	var rc := WorldLayout.road_closest(p)
	var rd: float = rc[0]
	if rd < 4.5 + 14.0:
		var cp: Vector2 = rc[1]
		var half_w := WorldLayout.road_half_width(cp)
		# The Road keeps to the lie of the land: it rides over the long swells and dips, smoothing
		# only the small bumps (an old road worn into the ground, not a levelled highway).
		var road_h := smooth_height(cp.x, cp.y, 0.6) + _fine.get_noise_2d(cp.x * 0.3, cp.y * 0.3) * 0.5 - 0.2
		var k := 1.0 - smoothstep(half_w + 1.0, half_w + 12.0, rd)
		h = lerpf(h, road_h, k)
	return _wet_land(p, h)

## Chapter 2's hills east of Bree: Weathertop's cone with a flat crown, and the Weather Hills' ridge.
func _east_land(p: Vector2) -> float:
	var add := 0.0
	var dw := p.distance_to(WorldLayout.WEATHERTOP)
	if dw < WorldLayout.WEATHERTOP_RADIUS * 2.2:
		# A steep cone with a flat crown, easing out into a broad foot.
		var r := maxf(0.0, dw - WorldLayout.WEATHERTOP_SUMMIT) / WorldLayout.WEATHERTOP_RADIUS
		var cone := pow(maxf(0.0, 1.0 - r), 1.45)
		var foot := exp(-r * r * 1.5) * 0.18
		add += WorldLayout.WEATHERTOP_HEIGHT * maxf(cone, foot)
	var dh := WorldLayout.weather_hills_distance(p)
	if dh < WorldLayout.WEATHER_HILLS_WIDTH * 2.5:
		var k := dh / WorldLayout.WEATHER_HILLS_WIDTH
		var crest := 0.7 + 0.45 * (_ridge.get_noise_2d(p.x * 1.7, p.y * 1.7) * 0.5 + 0.5)
		add = maxf(add, WorldLayout.WEATHER_HILLS_HEIGHT * crest * exp(-k * k * 1.8))
	# The dell: a sheltered hollow under the hill's north-west side.
	var dd := p.distance_to(WorldLayout.WEATHERTOP_DELL)
	if dd < 40.0:
		add -= (1.0 - smoothstep(0.0, 40.0, dd)) * 6.0
	return add

## The Midgewater's floor (a little under and over its water) and the river's channel, laid over
## the finished land after the Road (so the Road keeps its height up to the Last Bridge's ends).
func _wet_land(p: Vector2, h: float) -> float:
	var m := WorldLayout.marsh(p)
	if m > 0.0:
		var floor_h := marsh_level() + _fine.get_noise_2d(p.x * 0.6, p.y * 0.6) * 1.4 + _mid.get_noise_2d(p.x * 2.0, p.y * 2.0) * 0.8
		h = lerpf(h, floor_h, m)
	var rd := WorldLayout.river_distance(p)
	var half := WorldLayout.RIVER_WIDTH * 0.5
	if rd < WorldLayout.RIVER_VALLEY:
		# A broad valley whose sides fall at about 1 in 14 to low banks, so the Road comes down gently.
		var side := WorldLayout.RIVER_LEVEL + 5.0 + maxf(0.0, rd - half - 10.0) * 0.07
		var kv := 1.0 - smoothstep(WorldLayout.RIVER_VALLEY * 0.6, WorldLayout.RIVER_VALLEY, rd)
		h = lerpf(h, minf(h, side), kv)
	if rd < half + 10.0:
		# The stream's channel: steep banks a few metres high, a bed under the water.
		var bed := WorldLayout.RIVER_LEVEL - 2.2 * (1.0 - smoothstep(0.0, half, rd))
		var k := 1.0 - smoothstep(half, half + 10.0, rd)
		h = lerpf(h, minf(h, bed), k)
	return h

var _marsh_level := NAN
## The Midgewater's water level: a little under the broad land at its heart.
func marsh_level() -> float:
	if is_nan(_marsh_level):
		var c := WorldLayout.MIDGEWATER
		_marsh_level = 22.0 + _broad.get_noise_2d(c.x, c.y) * 26.0 - 3.0
	return _marsh_level

## Surface normal from central differences.
func normal(x: float, z: float, e: float = 1.0) -> Vector3:
	var hl := height(x - e, z)
	var hr := height(x + e, z)
	var hd := height(x, z - e)
	var hu := height(x, z + e)
	return Vector3(hl - hr, 2.0 * e, hd - hu).normalized()

## Slope in degrees.
func slope_deg(x: float, z: float) -> float:
	return rad_to_deg(acos(clampf(normal(x, z).y, -1.0, 1.0)))

func wood_noise(x: float, z: float) -> float:
	return _wood.get_noise_2d(x, z) * 0.5 + 0.5
