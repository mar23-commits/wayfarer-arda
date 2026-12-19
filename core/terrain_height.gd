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
	# Fells at the rim of the region: the natural edge of the test land.
	var edge := maxf(absf(x), absf(z)) - (WorldLayout.HALF - WorldLayout.EDGE_RISE)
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
	var half_w := WorldLayout.ROAD_WIDTH * 0.5
	if rd < half_w + 14.0:
		var cp: Vector2 = rc[1]
		# The Road keeps to the broad lie of the land, not every small rise.
		var road_h := smooth_height(cp.x, cp.y, 0.2) - 0.15
		var k := 1.0 - smoothstep(half_w + 1.0, half_w + 14.0, rd)
		h = lerpf(h, road_h, k)
	return h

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
