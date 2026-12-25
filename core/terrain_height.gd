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
	# The Shire's land is gentler: long low swells, farmed and lived-in.
	var calm := 1.0 - 0.45 * WorldLayout.shire(p)
	var h := 22.0 + _broad.get_noise_2d(x, z) * 26.0 * calm + _mid.get_noise_2d(x, z) * 7.0 * mid_amount * calm
	h += hill_height(p)
	h += _east_land(p)
	h += _country(p)
	h = _combe_dale(p, h)
	h += _west_land(p)
	return _far_west(p, h)

## Bree-hill: a broad round hill, its sides the plan's contours (WorldLayout.HILL_CUT) run smoothly.
static func hill_height(p: Vector2) -> float:
	var d := p - WorldLayout.HILL_TOP
	d.y /= 0.9
	var r := d.length()
	var cut := WorldLayout.HILL_CUT
	if r >= (cut[-1] as Vector2).x:
		return 0.0
	for i in cut.size() - 1:
		var a: Vector2 = cut[i]
		var b: Vector2 = cut[i + 1]
		if r <= b.x:
			var before: Vector2 = cut[i - 1] if i > 0 else Vector2(-b.x, b.y)
			var after: Vector2 = cut[i + 2] if i + 2 < cut.size() else Vector2(b.x * 2.0 - a.x, b.y)
			return cubic_interpolate_in_time(a.y, b.y, before.y, after.y, (r - a.x) / (b.x - a.x), b.x - a.x, before.x - a.x, after.x - a.x)
	return 0.0

## The far west: the Far Downs and the Tower Hills (rounded, grassy), the Havens' level shelf, and
## the land going down under the sea along the shore of the Gulf.
func _far_west(p: Vector2, h: float) -> float:
	if p.x > -5600.0:
		return h
	var swell := smoothstep(-0.5, 0.7, _broad.get_noise_2d(p.x * 3.2 + 900.0, p.y * 3.2))
	# The Road goes over the downs and through the hills by low saddles, never steeply.
	var fd := WorldLayout.downs(p, WorldLayout.FAR_DOWNS, WorldLayout.FAR_DOWNS_RADII)
	var tw := WorldLayout.downs(p, WorldLayout.TOWER_HILLS, WorldLayout.TOWER_HILLS_RADII)
	if fd > 0.0 or tw > 0.0:
		var saddle := 0.22 + 0.78 * smoothstep(40.0, 450.0, WorldLayout.road_distance(p))
		h += fd * WorldLayout.FAR_DOWNS_HEIGHT * (0.5 + 0.5 * swell) * saddle
		h += tw * WorldLayout.TOWER_HILLS_HEIGHT * (0.7 + 0.3 * swell) * saddle
	# The coast: the land slopes down to a low shore and on under the water.
	var d := WorldLayout.sea_depth(p)          # metres west of the shore line
	var shore := WorldLayout.SEA_LEVEL + 1.5
	var k := smoothstep(-900.0, 0.0, d)        # from 900 m inland, the land eases down to the shore
	h = lerpf(h, shore + maxf(h - shore, 0.0) * 0.15, k)
	if d > 0.0:
		# Shallows a hero can wade out to the unseen wall, then deeper water.
		var depth := d / 40.0 if d < 55.0 else 55.0 / 40.0 + (d - 55.0) / 12.0
		# The harbour by the quays is deep enough for a ship.
		var harbour := Vector2(WorldLayout.coast_x(WorldLayout.MITHLOND.y) - 40.0, WorldLayout.MITHLOND.y)
		# A deep berth only right under the white ship, by the long quay.
		var berth := ((p - harbour - Vector2(-4.0, 8.0)) / Vector2(26.0, 9.0)).length()
		depth = maxf(depth, 4.5 * (1.0 - smoothstep(0.6, 1.0, berth)))
		h = shore - minf(depth, 16.0)
	# The Havens: a level shelf of land above the water for the quays and the halls.
	var dm := p.distance_to(WorldLayout.MITHLOND + Vector2(120.0, 0.0))
	if dm < WorldLayout.MITHLOND_FLAT * 3.8 and d < 0.0:
		h = lerpf(WorldLayout.SEA_LEVEL + 3.2, h, smoothstep(WorldLayout.MITHLOND_FLAT, WorldLayout.MITHLOND_FLAT * 3.8, dm))
	return h

## The west (21 Dec 2026): the Shire a little higher than the river lands, the Hill at Hobbiton,
## the White Downs round Michel Delving, the wooded Green Hill Country, the Old Forest's uneven floor.
func _west_land(p: Vector2) -> float:
	if p.x > -600.0:
		return 0.0
	var add := (1.0 - smoothstep(-1300.0, -700.0, p.x)) * 12.0
	var dh := p.distance_to(WorldLayout.HOBBITON_HILL) / WorldLayout.HOBBITON_HILL_RADIUS
	if dh < 2.5:
		add += WorldLayout.HOBBITON_HILL_HEIGHT * exp(-dh * dh * 2.4)
	# A long low bank north of Bywater's pool, with holes along its foot.
	var bank := (p - WorldLayout.BYWATER_POOL - Vector2(16.0, -135.0)) / Vector2(170.0, 75.0)
	if bank.length_squared() < 6.0:
		add += 9.0 * exp(-bank.length_squared())
	var swell := smoothstep(-0.5, 0.7, _broad.get_noise_2d(p.x * 3.2 + 900.0, p.y * 3.2))
	add += WorldLayout.downs(p, WorldLayout.WHITE_DOWNS, WorldLayout.WHITE_DOWNS_RADII) * WorldLayout.WHITE_DOWNS_HEIGHT * (0.5 + 0.5 * swell)
	# The scarp above Michel Delving: the Downs' chalk face, rising from the town's street.
	var scarp := smoothstep(330.0, 200.0, absf(p.x - WorldLayout.TOWN_HOLE.x)) * smoothstep(22.0, -105.0, p.y - WorldLayout.TOWN_HOLE.y) * smoothstep(-400.0, -150.0, p.y - WorldLayout.TOWN_HOLE.y)
	add += scarp * 17.0
	var gh := WorldLayout.downs(p, WorldLayout.GREEN_HILLS, WorldLayout.GREEN_HILLS_RADII)
	if gh > 0.0:
		add += gh * WorldLayout.GREEN_HILLS_HEIGHT * (0.45 + 0.55 * (_mid.get_noise_2d(p.x * 0.7 + 2200.0, p.y * 0.7) * 0.5 + 0.5))
	add += WorldLayout.old_forest(p) * _mid.get_noise_2d(p.x * 1.3, p.y * 1.3) * 9.0
	add += buck_hill(p)
	return add

## Buck Hill, long from north to south, with Brandy Hall dug into its west side above the river.
static func buck_hill(p: Vector2) -> float:
	var r := (p - ShirePlan.buck_hill()) / ShirePlan.BUCK_HILL_RADII
	return ShirePlan.BUCK_HILL_HEIGHT * exp(-r.length_squared() * 2.4) if r.length_squared() < 6.0 else 0.0

## The Water's surface along its course, every WATER_STEP metres from its source: never rising,
## always a little under the land it runs through, meeting the Brandywine at the river's level.
const WATER_STEP := 10.0
var _water_levels := PackedFloat32Array()
func water_level(along: float) -> float:
	if _water_levels.is_empty():
		var total := WorldLayout.water_length()
		var n := int(total / WATER_STEP) + 2
		var lvl := INF
		var src := _water_point(0.0)
		var top := smooth_height(src.x, src.y) - 2.6
		for i in n:
			var s := minf(i * WATER_STEP, total)
			var q := _water_point(s)
			lvl = minf(lvl, smooth_height(q.x, q.y) - 2.6)
			# Never flat for long: at most a steady fall from the source to the Brandywine.
			lvl = minf(lvl, lerpf(top, WorldLayout.BRANDYWINE_LEVEL + 0.4, s / total))
			# The last stretch comes down to meet the Brandywine.
			var end_k := smoothstep(total - 260.0, total, s)
			_water_levels.append(maxf(lerpf(lvl, WorldLayout.BRANDYWINE_LEVEL + 0.4, end_k), WorldLayout.BRANDYWINE_LEVEL + 0.4))
		for i in range(1, _water_levels.size()):
			_water_levels[i] = minf(_water_levels[i], _water_levels[i - 1])
	var f := clampf(along / WATER_STEP, 0.0, float(_water_levels.size() - 1))
	var i0 := int(f)
	var i1 := mini(i0 + 1, _water_levels.size() - 1)
	return lerpf(_water_levels[i0], _water_levels[i1], f - i0)

static func _water_point(s: float) -> Vector2:
	var pts := WorldLayout.THE_WATER
	for i in pts.size() - 1:
		var l := (pts[i] as Vector2).distance_to(pts[i + 1])
		if s <= l:
			return (pts[i] as Vector2).lerp(pts[i + 1], s / maxf(l, 0.01))
		s -= l
	return pts[pts.size() - 1]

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
	return add

## Combe's deep narrow dale, east of the hill: a level floor for its two streets, falling gently
## south with the brook, steep banks on both sides and at both ends.
const DALE_HALF := 50.0        # half the floor's width
const DALE_BANK := 58.0        # and how broad the banks are
static func _combe_dale(p: Vector2, h: float) -> float:
	var c := p - WorldLayout.COMBE
	if absf(c.x) > 120.0 or c.y < -310.0 or c.y > 330.0:
		return h
	var out := Vector2(maxf(absf(c.x) - DALE_HALF, 0.0) / DALE_BANK, maxf(maxf(-215.0 - c.y, c.y - 235.0), 0.0) / 75.0).length()
	return lerpf(minf(h, dale_floor(c.y) + absf(c.x) * 0.02), h, smoothstep(0.0, 1.0, out))

static func dale_floor(south: float) -> float:
	return lerpf(8.5, 4.5, clampf((south + 260.0) / 480.0, 0.0, 1.0))

## The brook's surface at p: a little under the dale's floor.
static func brook_level(p: Vector2) -> float:
	return dale_floor(p.y - WorldLayout.COMBE.y) - 0.75

## The brook's bed, the mill-pond and the mere, dug under the floor of the dale.
func _brook_bed(p: Vector2, h: float) -> float:
	var d := VillagePlan.water_distance(p)
	if d > 40.0:
		return h
	var level := brook_level(p)
	h = maxf(h, level + 0.5)      # no dry hollow by the banks lies under the water
	if d > 6.0:
		return h
	if d > 0.0:
		return lerpf(level + 0.1, h, smoothstep(0.0, 6.0, d))
	var mere := maxf(VillagePlan.MERE_RADIUS - p.distance_to(VillagePlan.mere()), 0.0)
	return level - 0.5 - minf(mere, 5.0) * 0.12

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
	if te < 1.6:
		h = _terraces(p, h)
	elif VillagePlan.near_village(p):
		h = _lanes(p, h)
	# The dike: a deep ditch, with the earth out of it thrown up in a bank under the hedge.
	if te > 0.9 and te < 1.1:
		var dd := WorldLayout.dike_distance(p)
		var gap := smoothstep(8.0, 14.0, minf(p.distance_to(WorldLayout.west_gate()), p.distance_to(WorldLayout.south_gate())))
		h -= (1.0 - smoothstep(1.2, 5.0, dd)) * 3.4 * gap
		if te < 1.0:
			h += (1.0 - smoothstep(0.0, 7.0, absf(dd - 11.0))) * 0.9 * gap
	h = _footings(p, h)
	if te > 1.6 and VillagePlan.near_village(p):
		h = _lanes(p, h, 0.9)      # (a house's level ground stops at the lane's edge)
	# The Road: laid on the smooth land, with gentle verges.
	var rc := WorldLayout.road_closest(p)
	var rd: float = rc[0]
	var verge := lerpf(12.0, 32.0, smoothstep(1.06, 0.98, te))   # (a town's main street has broad level sides)
	if rd < 4.5 + 2.0 + verge:
		var cp: Vector2 = rc[1]
		var half_w := WorldLayout.road_half_width(cp)
		var k := 1.0 - smoothstep(half_w + 1.0, half_w + verge, rd)
		h = lerpf(h, _road_height(cp, rc), k)
	return _dug(p, _brook_bed(p, _wet_land(p, h)))

## The Road keeps to the lie of the land: it rides over the long swells and dips, smoothing only the
## small bumps (an old road worn into the ground, not a levelled highway). Averaged over a few metres
## round about, so no short pitch is steeper than a cart can take.
func _road_height(cp: Vector2, rc: Array) -> float:
	var own := _road_lie(cp)
	var near := WorldLayout.town_ellipse(cp)
	if near > 1.5:
		return own
	lay_street()
	var at := (WorldLayout.road_along_at(rc) - _street_from) / STREET_STEP
	if at < 0.0 or at >= _street.size() - 1:
		return own
	var ends := smoothstep(0.0, 14.0, minf(at, _street.size() - 1.0 - at))
	return lerpf(own, lerpf(_street[int(at)], _street[int(at) + 1], at - floorf(at)), ends)

func _road_lie(cp: Vector2) -> float:
	return (smooth_height(cp.x, cp.y, 0.6) * 2.0 + smooth_height(cp.x + 26.0, cp.y, 0.6) + smooth_height(cp.x - 26.0, cp.y, 0.6)
		+ smooth_height(cp.x, cp.y + 26.0, 0.6) + smooth_height(cp.x, cp.y - 26.0, 0.6)) / 6.0 + _fine.get_noise_2d(cp.x * 0.3, cp.y * 0.3) * 0.5 - 0.2

## Through Bree the Road has been levelled by a thousand years of carts: its height there is the
## land's averaged over a long stretch, so it climbs to the Pony at an easy slope.
const STREET_STEP := 5.0
const STREET_EASE := 70.0      # metres along the Road it is averaged over, either way
var _street := PackedFloat32Array()
var _street_from := 0.0

func lay_street() -> void:
	if not _street.is_empty():
		return
	_street_from = WorldLayout.road_along(WorldLayout.west_gate()) - 90.0
	var n := int((WorldLayout.road_along(WorldLayout.south_gate()) + 90.0 - _street_from) / STREET_STEP)
	var raw := PackedFloat32Array()
	for i in n:
		raw.append(_road_lie(WorldLayout.road_at(_street_from + i * STREET_STEP)))
	var made := PackedFloat32Array()
	var reach := int(STREET_EASE * 2.0 / STREET_STEP)
	for i in n:
		var sum := 0.0
		var weights := 0.0
		for k in range(-reach, reach + 1):
			var w := exp(-0.5 * pow(k * STREET_STEP / STREET_EASE, 2.0))
			sum += raw[clampi(i + k, 0, n - 1)] * w
			weights += w
		made.append(sum / weights)
	_street = made

## Bree's streets are cut into the hill: level across, with the ground eased up to them on both
## sides, so the houses along them stand on terraces.
const TERRACE := 13.0
func _terraces(p: Vector2, h: float) -> float:
	var most := 0.0
	var sum := 0.0
	var weights := 0.0
	for s: Dictionary in WorldLayout.streets():
		if not (s.box as Rect2).grow(TERRACE + 4.0).has_point(p):
			continue
		var c := WorldLayout.line_closest(s.pts, p)
		var k := 1.0 - smoothstep(float(s.half) + 1.5, float(s.half) + TERRACE, c[0])
		if k <= 0.0:
			continue
		var q: Vector2 = c[1]
		var level := (smooth_height(q.x, q.y, 0.6) * 2.0 + smooth_height(q.x + 9.0, q.y, 0.6) + smooth_height(q.x - 9.0, q.y, 0.6)
			+ smooth_height(q.x, q.y + 9.0, 0.6) + smooth_height(q.x, q.y - 9.0, 0.6)) / 6.0 - 0.1
		most = maxf(most, k)
		sum += level * k * k
		weights += k * k
	return lerpf(h, sum / weights, most) if weights > 0.0 else h

## The villages' lanes: worn into the slope, level across and eased along their length, so they climb
## a bank evenly; the ground beside them is eased up to them.
const LANE_STEP := 5.0
const LANE_EASE := 16.0
var _lane_levels: Array = []   # for each of VillagePlan.ways(), its height every LANE_STEP metres

func lay_lanes() -> void:
	if not _lane_levels.is_empty():
		return
	var made: Array = []
	for w: Dictionary in VillagePlan.ways():
		var raw := PackedFloat32Array()
		var pts: PackedVector2Array = w.pts
		var run := 0.0
		for i in pts.size() - 1:
			var long := pts[i].distance_to(pts[i + 1])
			while run <= long:
				var q := pts[i].lerp(pts[i + 1], run / maxf(long, 0.01))
				raw.append(smooth_height(q.x, q.y, 0.8))
				run += LANE_STEP
			run -= long
		raw.append(smooth_height(pts[-1].x, pts[-1].y, 0.8))
		var out := PackedFloat32Array()
		var reach := int(LANE_EASE * 2.0 / LANE_STEP)
		for i in raw.size():
			var near := mini(reach, mini(i, raw.size() - 1 - i))   # the ends stay on the land they meet
			var sum := 0.0
			var weights := 0.0
			for k in range(-near, near + 1):
				var g := exp(-0.5 * pow(k * LANE_STEP / LANE_EASE, 2.0))
				sum += raw[i + k] * g
				weights += g
			out.append(sum / weights)
		made.append(out)
	_lane_levels = made

func _lanes(p: Vector2, h: float, only := 0.0) -> float:
	lay_lanes()
	var most := 0.0
	var sum := 0.0
	var weights := 0.0
	var ways := VillagePlan.ways()
	for i in ways.size():
		var w: Dictionary = ways[i]
		var broad := only if only > 0.0 else 5.0 if w.kind == "path" else 9.0
		if not (w.box as Rect2).grow(broad + 4.0).has_point(p):
			continue
		var best := INF
		var along := 0.0
		var run := 0.0
		var pts: PackedVector2Array = w.pts
		for k in pts.size() - 1:
			var long := pts[k].distance_to(pts[k + 1])
			var q := Geometry2D.get_closest_point_to_segment(p, pts[k], pts[k + 1])
			var d := p.distance_squared_to(q)
			if d < best:
				best = d
				along = run + pts[k].distance_to(q)
			run += long
		var k := 1.0 - smoothstep(float(w.half) + minf(0.8, broad - 0.9), float(w.half) + broad, sqrt(best))
		if k <= 0.0:
			continue
		var levels: PackedFloat32Array = _lane_levels[i]
		var f := clampf(along / LANE_STEP, 0.0, levels.size() - 1.001)
		most = maxf(most, k)
		sum += lerpf(levels[int(f)], levels[mini(int(f) + 1, levels.size() - 1)], f - floorf(f)) * k * k
		weights += k * k
	return lerpf(h, sum / weights, most) if weights > 0.0 else h

## Every house in Bree, Staddle, Combe and Archet stands on ground made level for it, at the height of the ground before its
## door: the hill is cut back behind it and built up under its low side. The Pony's forecourt, arch
## and yard are one such level, at the Road's height, so its wings run back into the hill.
const FOOTING_EASE := 6.0      # metres over which the ground eases back to the land
const FOOTING_CELL := 32.0
var _footing_cells := {}       # Vector2i -> [[middle, half size, facing, level], ...]
var _laying := false

func lay_footings() -> void:
	if not _footing_cells.is_empty() or _laying:
		return
	lay_street()
	_laying = true             # (the levels are those of the land without any footing)
	var made := {}
	var built := TownPlan.houses().duplicate()
	for id: String in VillagePlan.VILLAGES:
		built += VillagePlan.houses(null, id) + VillagePlan.works(id)
		if id == "archet":
			built.append(VillagePlan.farm_ground(VillagePlan.houses(null, id)))
	built += FarmPlan.buildings()
	for h: Dictionary in built:
		var fwd := Vector2(sin(h.facing), cos(h.facing))
		var before: Vector2 = h.pos + fwd * (h.size.y * 0.5 + 1.8)
		var mid: Vector2 = h.pos
		var half: Vector2 = h.size * 0.5 + Vector2(1.2, 1.2)
		if h.kind == "inn":
			before = WorldLayout.road_closest(h.pos)[1]
			var back := TownPlan.WING.y + 3.0
			var front := 9.0
			mid += fwd * (front - back) * 0.5
			half = Vector2(h.size.x * 0.5 + 3.0, (h.size.y + front + back) * 0.5)
		var level := height(before.x, before.y)
		if h.has("village"):      # on a village's slopes a house is set into the hill, not up on a mound
			var here := height(h.pos.x, h.pos.y)
			level = clampf(level, here - 1.6, here + 0.7)
		var entry := [mid, half, float(h.facing), level]
		var reach := half.length() + FOOTING_EASE
		var a := ((mid - Vector2(reach, reach)) / FOOTING_CELL).floor()
		var b := ((mid + Vector2(reach, reach)) / FOOTING_CELL).floor()
		for j in range(int(a.y), int(b.y) + 1):
			for i in range(int(a.x), int(b.x) + 1):
				if not made.has(Vector2i(i, j)):
					made[Vector2i(i, j)] = []
				made[Vector2i(i, j)].append(entry)
	_footing_cells = made
	_laying = false

func _footings(p: Vector2, h: float) -> float:
	if _laying:
		return h
	if _footing_cells.is_empty():
		lay_footings()
	var here: Array = _footing_cells.get(Vector2i((p / FOOTING_CELL).floor()), [])
	if here.is_empty():
		return h
	var most := 0.0
	var sum := 0.0
	var weights := 0.0
	for e: Array in here:
		var q := (p - (e[0] as Vector2)).rotated(e[2]).abs() - (e[1] as Vector2)
		var out := Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length()
		var k := 1.0 - smoothstep(0.0, FOOTING_EASE, out)
		if k > 0.0:
			most = maxf(most, k)
			sum += float(e[3]) * k * k * k
			weights += k * k * k
	return lerpf(h, sum / weights, most) if weights > 0.0 else h

## Hobbit-holes are dug into the land itself: a level yard before each door, and the bank the hole
## runs back into rising behind it as part of the ground (turfed by the grass), so every door sits
## in a bank and never on a bare slope. Shapes from ShirePlan.hole_shape, floors cached once
## (tools/bake_world.gd fills the cache before its threads start).
var _hole_floors := PackedFloat32Array()
var _holes: Array = []
const HOLE_CELL := 64.0
var _hole_cells := {}          # Vector2i -> the numbers of the holes that reach into it, in order

func hole_floors() -> PackedFloat32Array:
	if _hole_floors.is_empty():
		var list := ShirePlan.holes()
		for i in list.size():
			var reach := float(list[i].width) * 1.6 + 16.0
			var a := (((list[i].pos as Vector2) - Vector2(reach, reach)) / HOLE_CELL).floor()
			var b := (((list[i].pos as Vector2) + Vector2(reach, reach)) / HOLE_CELL).floor()
			for y in range(int(a.y), int(b.y) + 1):
				for x in range(int(a.x), int(b.x) + 1):
					if not _hole_cells.has(Vector2i(x, y)):
						_hole_cells[Vector2i(x, y)] = PackedInt32Array()
					_hole_cells[Vector2i(x, y)] += PackedInt32Array([i])
		var f := PackedFloat32Array()
		for h: Dictionary in list:
			# A hole cut into a slope (Staddle's, Combe's) has its floor level with the path before it.
			var hp: Vector2 = h.pos + Vector2(sin(h.facing), cos(h.facing)) * float(h.get("cut", 0.0))
			f.append(height_undug(hp.x, hp.y) + (0.15 if h.has("cut") else 0.0))
		_holes = list
		_hole_floors = f
	return _hole_floors

## The height before any hole is dug (the land as it lay).
func height_undug(x: float, z: float) -> float:
	var saved := _hole_floors
	var held := _holes
	_hole_floors = PackedFloat32Array([0.0])   # not empty, and no holes: nothing is dug
	_holes = []
	var h := height(x, z)
	_hole_floors = saved
	_holes = held
	return h

func _dug(p: Vector2, h: float) -> float:
	if not ShirePlan.dug_land(p):
		return h
	var floors := hole_floors()
	if _holes.is_empty():
		return h
	for i: int in _hole_cells.get(Vector2i((p / HOLE_CELL).floor()), PackedInt32Array()):
		var hole: Dictionary = _holes[i]
		var hp: Vector2 = hole.pos
		if p.distance_to(hp) > float(hole.width) * 1.6 + 16.0:
			continue
		var sh := ShirePlan.hole_shape(hole)
		var f := float(hole.facing)
		var fwd := Vector2(sin(f), cos(f))
		var d := p - hp
		var lz := d.dot(fwd)
		var lx := d.dot(Vector2(fwd.y, -fwd.x))
		var floor_y := floors[i]
		# The yard: level before the face, easing out to the land round about.
		var out_x := maxf(absf(lx) - float(sh.yard_half), 0.0)
		var out_z := maxf(lz - float(sh.yard), 0.0)
		var k := 1.0 - smoothstep(0.0, 5.0, Vector2(out_x, out_z).length())
		if lz > -2.0:
			h = lerpf(h, floor_y, k)
		# The bank: a half dome whose brow is ShirePlan.HOOD m behind the face (the face's turfed
		# hood, drawn by world/shire.gd, covers the step between), so the ground just behind the
		# face is never above the floor and no ground creeps over a door (samples are 2 m apart).
		if lz < -2.0 and hole.has("cut") and absf(lx) < float(sh.rx) + 4.0:
			# The hillside is cut back from the face, so none of it hangs over the door.
			var cut := floor_y + (-2.0 - lz) * 1.5 + maxf(absf(lx) - float(sh.rx), 0.0) * 1.2
			h = minf(h, cut)
		if lz < -2.0:
			var e := pow(lx / float(sh.rx), 2.0) + pow(minf(lz + ShirePlan.HOOD, 0.0) / float(sh.rz), 2.0)
			if e < 1.0:
				h = maxf(h, floor_y + float(sh.bank) * sqrt(1.0 - e) * smoothstep(-2.0, -ShirePlan.HOOD, lz))
	return h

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
	# The Brandywine: a broad valley falling gently to low banks a little over the water, and a
	# deep channel (the Road crosses on the Brandywine Bridge).
	var bw := WorldLayout.brandywine_distance(p)
	var bhalf := WorldLayout.BRANDYWINE_WIDTH * 0.5
	if bw < WorldLayout.BRANDYWINE_VALLEY:
		var bside := WorldLayout.BRANDYWINE_LEVEL + 3.5 + maxf(0.0, bw - bhalf - 14.0) * 0.06 + buck_hill(p)
		var bkv := 1.0 - smoothstep(WorldLayout.BRANDYWINE_VALLEY * 0.6, WorldLayout.BRANDYWINE_VALLEY, bw)
		h = lerpf(h, minf(h, bside), bkv)
		if bw < bhalf + 60.0:
			h = maxf(h, WorldLayout.BRANDYWINE_LEVEL + 1.0)   # no dry hollows under the water's level by the banks
	if bw < bhalf + 10.0:
		var bbed := WorldLayout.BRANDYWINE_LEVEL - 3.0 * (1.0 - smoothstep(0.0, bhalf, bw))
		var bk := 1.0 - smoothstep(bhalf, bhalf + 10.0, bw)
		h = lerpf(h, minf(h, bbed), bk)
	# The Water: a small river in a shallow valley, its banks a little over the stream; Bywater's pool.
	var wc := WorldLayout.water_closest(p)
	if wc.x < 130.0:
		var wl := water_level(wc.y)
		var wside := wl + 1.0 + maxf(0.0, wc.x - WorldLayout.WATER_WIDTH * 0.5 - 6.0) * 0.08
		# (Below the Hill the land climbs at once, so its lanes do too, with no step in the slope.)
		if p.y < WorldLayout.HOBBITON.y:
			wside += maxf(0.0, wc.x - 16.0) * 0.165 * (1.0 - smoothstep(300.0, 460.0, p.distance_to(WorldLayout.HOBBITON_HILL)))
		var wk := 1.0 - smoothstep(80.0, 130.0, wc.x)
		h = lerpf(h, minf(h, wside), wk)
		if wc.x < 40.0:
			h = maxf(h, wl + 0.5)
		var whalf := WorldLayout.WATER_WIDTH * 0.5
		if wc.x < whalf + 4.0:
			var wbed := wl - 1.1 * (1.0 - smoothstep(0.0, whalf, wc.x))
			h = lerpf(h, minf(h, wbed), 1.0 - smoothstep(whalf, whalf + 4.0, wc.x))
	var pd := p.distance_to(WorldLayout.BYWATER_POOL)
	if pd < WorldLayout.BYWATER_POOL_RADIUS + 14.0:
		var pl := pool_level()
		var r := pd / WorldLayout.BYWATER_POOL_RADIUS
		var pool_floor := pl - 1.8 * maxf(0.0, 1.0 - r * r)
		h = lerpf(h, minf(maxf(h, pl + 0.5), pl + 0.5 + maxf(0.0, pd - WorldLayout.BYWATER_POOL_RADIUS) * 0.1), 1.0 - smoothstep(WorldLayout.BYWATER_POOL_RADIUS, WorldLayout.BYWATER_POOL_RADIUS + 14.0, pd))
		if r < 1.0:
			h = minf(h, lerpf(pool_floor, pl + 0.5, smoothstep(0.75, 1.0, r)))
	# The Loudwater: a valley falling to low banks, a channel with a stony bed; at the Ford the
	# banks come down gently on both sides and the bed lies shallow, so the Road wades across.
	var ld := WorldLayout.loudwater_distance(p)
	var lhalf := WorldLayout.LOUDWATER_WIDTH * 0.5
	if ld < WorldLayout.LOUDWATER_VALLEY:
		var at_ford := 1.0 - smoothstep(WorldLayout.FORD_REACH, WorldLayout.FORD_REACH + 140.0, p.distance_to(WorldLayout.ford()))
		# Among the high moors the valley is a gorge: a narrow floor and steep sides.
		var gorge := WorldLayout.rivendell_gorge(p)
		var lside := WorldLayout.LOUDWATER_LEVEL + lerpf(6.0, 1.5, at_ford) + maxf(0.0, ld - lhalf - lerpf(10.0, 30.0, gorge) - RivendellPlan.widening(p)) * lerpf(0.07, 1.1, gorge)
		var lkv := 1.0 - smoothstep(WorldLayout.LOUDWATER_VALLEY * 0.6, WorldLayout.LOUDWATER_VALLEY, ld)
		h = lerpf(h, minf(h, lside), lkv)
		var bank := lerpf(8.0, 30.0, at_ford)
		if ld < lhalf + bank:
			var depth := lerpf(2.4, 0.45, at_ford)
			var lbed := WorldLayout.LOUDWATER_LEVEL - depth * (1.0 - smoothstep(0.0, lhalf, ld)) - 0.15
			var lk := 1.0 - smoothstep(lhalf, lhalf + bank, ld)
			h = lerpf(h, minf(h, lbed), lk)
	# The shelf above the east bank where the house stands, level; and the winding path down the other side.
	if absf(p.x - WorldLayout.RIVENDELL_HOUSE.x) < 300.0 and absf(p.y - WorldLayout.RIVENDELL_HOUSE.y) < 300.0:
		h = lerpf(h, WorldLayout.RIVENDELL_FLOOR, RivendellPlan.shelf(p))
		h = _valley_path(p, h)
	return h

## The path down into Rivendell, a level bench cut in the valley's side. Its height every PATH_STEP
## metres is the land's own there, evened out, and never rises again on the way down.
const PATH_STEP := 3.0
var _path_levels := PackedFloat32Array()
func path_levels() -> PackedFloat32Array:
	if _path_levels.is_empty():
		_path_levels = PackedFloat32Array([0.0])     # (while this holds one height, no path is cut)
		var own := PackedFloat32Array()
		var pts := RivendellPlan.path()
		var along := 0.0
		for i in pts.size() - 1:
			var long := pts[i].distance_to(pts[i + 1])
			while own.size() * PATH_STEP <= along + long:
				var q := pts[i].lerp(pts[i + 1], (own.size() * PATH_STEP - along) / long)
				own.append(height(q.x, q.y))
			along += long
		var made := PackedFloat32Array()
		for i in own.size():
			var sum := 0.0
			for k in range(-3, 4):
				sum += own[clampi(i + k, 0, own.size() - 1)] / 7.0
			made.append(maxf(sum, made[-1]) if i > 0 and i * PATH_STEP < along - 120.0 else sum)
		_path_levels = made
	return _path_levels

func _valley_path(p: Vector2, h: float) -> float:
	if RivendellPlan.path_distance(p) > 5.0 or path_levels().size() < 2:
		return h
	var pts := RivendellPlan.path()
	var most := 0.0
	var sum := 0.0
	var weights := 0.0
	var along := 0.0
	for i in pts.size() - 1:
		var q := Geometry2D.get_closest_point_to_segment(p, pts[i], pts[i + 1])
		var k := 1.0 - smoothstep(1.6, 5.0, p.distance_to(q))
		if k > 0.0:
			var at := clampf((along + pts[i].distance_to(q)) / PATH_STEP, 0.0, _path_levels.size() - 1.001)
			most = maxf(most, k)
			sum += lerpf(_path_levels[int(at)], _path_levels[int(at) + 1], at - floorf(at)) * k * k
			weights += k * k
		along += pts[i].distance_to(pts[i + 1])
	# (By the bridge the bank stays as it is.)
	return lerpf(h, sum / weights, most * smoothstep(5.0, 7.0, WorldLayout.loudwater_distance(p) - WorldLayout.LOUDWATER_WIDTH * 0.5)) if weights > 0.0 else h

## Bywater's pool lies level with the Water where the stream passes it.
func pool_level() -> float:
	return water_level(WorldLayout.water_closest(WorldLayout.BYWATER_POOL).y)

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
