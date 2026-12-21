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
	h += _country(p)
	return h

## The country round Bree-land as the books have it: rounded downs south-west and south-east, a
## deep little valley for Combe, rising heath to the north and the Trollshaws' hills in the east.
## It carries on past the land's edges, out to the horizon.
func _country(p: Vector2) -> float:
	var add := 0.0
	# Downs: broad rounded swells, no crags.
	var swell := smoothstep(-0.5, 0.7, _broad.get_noise_2d(p.x * 3.2 + 900.0, p.y * 3.2))
	var bd := WorldLayout.downs(p, WorldLayout.BARROW_DOWNS, WorldLayout.BARROW_DOWNS_RADII)
	add += bd * WorldLayout.BARROW_DOWNS_HEIGHT * (0.45 + 0.55 * swell)
	var sd := WorldLayout.downs(p, WorldLayout.SOUTH_DOWNS, WorldLayout.SOUTH_DOWNS_RADII)
	add += sd * WorldLayout.SOUTH_DOWNS_HEIGHT * (0.5 + 0.5 * swell)
	# The barrows: grassy mounds on the downs.
	for b: Vector2 in WorldLayout.BARROWS:
		var r := p.distance_to(b) / 16.0
		if r < 1.6:
			add += 4.5 * exp(-r * r * 2.0)
	# The heath rises gently northwards, away from the Road.
	add += smoothstep(-900.0, -2600.0, p.y) * (30.0 + _mid.get_noise_2d(p.x * 0.5, p.y * 0.5) * 12.0)
	# The Trollshaws: steep, close-set wooded hills.
	var tr := WorldLayout.trollshaws(p)
	if tr > 0.0:
		# The Road threads a valley through them, with cuttings and banks (as the books have it).
		var pass_k := smoothstep(30.0, 220.0, WorldLayout.road_distance(p))
		add += tr * (22.0 + pass_k * 42.0 + _troll_hills(p) * pass_k)
	# East of the Trollshaws the land falls away toward the Loudwater, rising to the far east
	# into the first foothills of the Misty Mountains.
	add += smoothstep(7400.0, 8200.0, p.x) * (10.0 + absf(_ridge.get_noise_2d(p.x, p.y)) * 30.0) * smoothstep(40.0, 260.0, WorldLayout.road_distance(p))
	# The high moors round Rivendell's hidden valley.
	add += WorldLayout.rivendell_gorge(p) * (70.0 + _mid.get_noise_2d(p.x * 1.5, p.y * 1.5) * 8.0)
	# The trolls' clearing: a level hollow among the hills, with the slope rising behind it.
	var tc := p.distance_to(WorldLayout.TROLL_CLEARING)
	if tc < WorldLayout.TROLL_CLEARING_RADIUS * 3.0:
		var floor_k := 1.0 - smoothstep(WorldLayout.TROLL_CLEARING_RADIUS * 0.8, WorldLayout.TROLL_CLEARING_RADIUS * 2.6, tc)
		add = lerpf(add, _clearing_floor(), floor_k)
	# Combe's valley, opening south toward the Road.
	var c := p - WorldLayout.COMBE
	var dv := Vector2(c.x / 70.0, c.y / (150.0 if c.y < 0.0 else 260.0)).length()
	if dv < 1.6:
		# A level floor for the village, steep sides up to the land round about.
		add -= 16.0 * (1.0 - smoothstep(0.55, 1.4, dv))
	return add

## The Trollshaws' hills: steep but rounded, close-set, with wooded valleys between (no crags).
func _troll_hills(p: Vector2) -> float:
	var n := _mid.get_noise_2d(p.x * 0.85 + 4100.0, p.y * 0.85) * 0.5 + 0.5
	var m := _broad.get_noise_2d(p.x * 4.0, p.y * 4.0) * 0.5 + 0.5
	return smoothstep(0.25, 0.85, n) * 46.0 + m * 14.0

var _clearing_add := NAN
## How much the hills add at the trolls' clearing (its floor is laid level at that).
func _clearing_floor() -> float:
	if is_nan(_clearing_add):
		var c := WorldLayout.TROLL_CLEARING
		var tr := WorldLayout.trollshaws(c)
		var pass_k := smoothstep(30.0, 220.0, WorldLayout.road_distance(c))
		_clearing_add = tr * (22.0 + pass_k * 42.0 + _troll_hills(c) * pass_k) * 0.9
	return _clearing_add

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
		# Averaged over a few metres round about, so no short pitch is steeper than a cart can take.
		var road_h := (smooth_height(cp.x, cp.y, 0.6) * 2.0 + smooth_height(cp.x + 26.0, cp.y, 0.6) + smooth_height(cp.x - 26.0, cp.y, 0.6)
			+ smooth_height(cp.x, cp.y + 26.0, 0.6) + smooth_height(cp.x, cp.y - 26.0, 0.6)) / 6.0 + _fine.get_noise_2d(cp.x * 0.3, cp.y * 0.3) * 0.5 - 0.2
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
	# The Loudwater: a valley falling to low banks, a channel with a stony bed; at the Ford the
	# banks come down gently on both sides and the bed lies shallow, so the Road wades across.
	var ld := WorldLayout.loudwater_distance(p)
	var lhalf := WorldLayout.LOUDWATER_WIDTH * 0.5
	if ld < WorldLayout.LOUDWATER_VALLEY:
		var at_ford := 1.0 - smoothstep(WorldLayout.FORD_REACH, WorldLayout.FORD_REACH + 140.0, p.distance_to(WorldLayout.ford()))
		# Among the high moors the valley is a gorge: a narrow floor and steep sides.
		var gorge := WorldLayout.rivendell_gorge(p)
		var lside := WorldLayout.LOUDWATER_LEVEL + lerpf(6.0, 1.5, at_ford) + maxf(0.0, ld - lhalf - lerpf(10.0, 30.0, gorge)) * lerpf(0.07, 1.1, gorge)
		var lkv := 1.0 - smoothstep(WorldLayout.LOUDWATER_VALLEY * 0.6, WorldLayout.LOUDWATER_VALLEY, ld)
		h = lerpf(h, minf(h, lside), lkv)
		var bank := lerpf(8.0, 30.0, at_ford)
		if ld < lhalf + bank:
			var depth := lerpf(2.4, 0.45, at_ford)
			var lbed := WorldLayout.LOUDWATER_LEVEL - depth * (1.0 - smoothstep(0.0, lhalf, ld)) - 0.15
			var lk := 1.0 - smoothstep(lhalf, lhalf + bank, ld)
			h = lerpf(h, minf(h, lbed), lk)
	# The shelf above the east bank where the house stands, level.
	var hd := p.distance_to(WorldLayout.RIVENDELL_HOUSE)
	if hd < WorldLayout.RIVENDELL_SHELF * 1.7:
		h = lerpf(h, WorldLayout.LOUDWATER_LEVEL + 7.0, 1.0 - smoothstep(WorldLayout.RIVENDELL_SHELF, WorldLayout.RIVENDELL_SHELF * 1.7, hd))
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
