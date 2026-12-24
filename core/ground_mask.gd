## The ground mask tells the terrain shader what lies where:
## R = the Road's packed earth (how worn), G = trodden town ground, B = woodland floor,
## A = where across the Road a point lies (0.5 on the centre line, ACROSS metres per unit), so the
## shader can draw the cart ruts and the grass down the middle finer than a pixel.
class_name GroundMask
extends RefCounted

const PATH := "res://world/data/ground_mask.png"
const PX := 2.0                      # metres per pixel
const ACROSS := 16.0                 # metres across the Road per unit of A
const RES_X := int(WorldLayout.EXTENT.x / PX)
const RES_Z := int(WorldLayout.EXTENT.y / PX)

static func world_to_px(p: Vector2) -> Vector2:
	return (p - WorldLayout.MIN) / PX

static func px_to_world(i: float, j: float) -> Vector2:
	return Vector2(i * PX, j * PX) + WorldLayout.MIN

static func bake(th: TerrainHeight) -> Image:
	# Woodland at low resolution, scaled up smoothly.
	var low_x := RES_X / 4
	var low_z := RES_Z / 4
	var wood := Image.create(low_x, low_z, false, Image.FORMAT_L8)
	WorldLayout.road_path()                          # (made once, before the worker threads read them)
	WorldLayout.town_ellipse(Vector2.ZERO)
	VillagePlan.near_village(Vector2.ZERO)
	ShirePlan.near_hole(Vector2.ZERO)
	var bytes := PackedByteArray()
	bytes.resize(low_x * low_z)
	var row := func(j: int) -> void:
		for i in range(low_x):
			var p := px_to_world((i + 0.5) * 4.0, (j + 0.5) * 4.0)
			bytes[j * low_x + i] = clampi(roundi(WorldLayout.forest_density(p, th.wood_noise(p.x, p.y)) * 255.0), 0, 255)
	WorkerThreadPool.wait_for_group_task_completion(WorkerThreadPool.add_group_task(row, low_z, -1, true))
	wood.set_data(low_x, low_z, false, Image.FORMAT_L8, bytes)
	wood.resize(RES_X, RES_Z, Image.INTERPOLATE_CUBIC)
	var img := Image.create(RES_X, RES_Z, false, Image.FORMAT_RGBA8)
	for j in range(RES_Z):
		for i in range(RES_X):
			var p := px_to_world(i + 0.5, j + 0.5)
			img.set_pixel(i, j, Color(0.0, 0.0, wood.get_pixel(i, j).r, 1.0))
	_town(img)
	# The Road, rasterised along its length: its width and wear change as it goes; then Bree's
	# streets and lanes, worn bare, and the hobbits' path, half grown over.
	var near := {}   # pixel -> how far inside the nearest way it lies (metres past its edge)
	_way(img, near, WorldLayout.road_samples(1.0), 0.0, 0.0)
	for s: Dictionary in WorldLayout.streets() + VillagePlan.ways() + FarmPlan.ways() + RivendellPlan.ways():
		var pts := PackedVector2Array()
		for i in s.pts.size() - 1:
			var n := maxi(1, int(ceil(s.pts[i].distance_to(s.pts[i + 1]))))
			for k in n:
				pts.append(s.pts[i].lerp(s.pts[i + 1], float(k) / n))
		pts.append(s.pts[-1])
		var inside: bool = s.id != "R4" and not s.has("village")
		_way(img, near, pts, float(s.half), {"street": 0.95, "lane": 0.9 if inside else 0.72, "road": 0.8, "path": 0.55}[s.kind])
	# The Greenway: an old grass-grown road, two faint ruts and little bare earth.
	var gs := PackedVector2Array()
	for i in WorldLayout.GREENWAY.size() - 1:
		var a: Vector2 = WorldLayout.GREENWAY[i]
		var b: Vector2 = WorldLayout.GREENWAY[i + 1]
		var n := int(ceil(a.distance_to(b)))
		for k in n:
			gs.append(a.lerp(b, float(k) / n))
	for k in range(1, gs.size() - 1):
		var s := gs[k]
		var dir := (gs[k + 1] - gs[k - 1]).normalized()
		var c := world_to_px(s)
		for dj in range(-4, 5):
			for di in range(-4, 5):
				var i := int(c.x) + di
				var j := int(c.y) + dj
				if i < 0 or j < 0 or i >= RES_X or j >= RES_Z:
					continue
				var p := px_to_world(i + 0.5, j + 0.5)
				var d := p.distance_to(s)
				var v := (1.0 - smoothstep(1.6, 4.0, d)) * 0.34
				var col := img.get_pixel(i, j)
				if v > col.r and col.r < 0.4:
					col.r = v
					col.a = clampf(0.5 + dir.cross(p - s) / ACROSS, 0.02, 1.0)
					img.set_pixel(i, j, col)
	return img

## Draws one way along points a metre apart: `half` its half width and `wear` how bare it is
## (0 for the Road, whose own rules give both). Where ways meet, the one a point is deeper in wins.
static func _way(img: Image, near: Dictionary, samples: PackedVector2Array, half: float, worn: float) -> void:
	var fade := 3.0 if half <= 0.0 else 1.6
	for k in samples.size():
		var s := samples[k]
		var dir := (samples[mini(k + 1, samples.size() - 1)] - samples[maxi(k - 1, 0)]).normalized()
		var half_w := half if half > 0.0 else WorldLayout.road_half_width(s)
		var wear := worn if worn > 0.0 else WorldLayout.road_wear(s)
		var reach := int(ceil((half_w + fade) / PX)) + 1
		var c := world_to_px(s)
		for dj in range(-reach, reach + 1):
			for di in range(-reach, reach + 1):
				var i := int(c.x) + di
				var j := int(c.y) + dj
				if i < 0 or j < 0 or i >= RES_X or j >= RES_Z:
					continue
				var p := px_to_world(i + 0.5, j + 0.5)
				var d := p.distance_to(s)
				var key := j * RES_X + i
				if near.has(key) and float(near[key]) <= d - half_w:
					continue
				near[key] = d - half_w
				var v := (1.0 - smoothstep(half_w - 0.5, half_w + fade, d)) * wear
				var col := img.get_pixel(i, j)
				col.r = maxf(v, 0.0)
				col.a = clampf(0.5 + dir.cross(p - s) / ACROSS, 0.02, 1.0)
				img.set_pixel(i, j, col)

## Bree's trodden ground: bare round every building, in the Pony's yard and the front of each plot,
## worn along the streets' edges; the garths, orchards and the green stay grass.
static func _town(img: Image) -> void:
	for h: Dictionary in TownPlan.houses() + TownPlan.wings() + TownPlan.works():
		_trodden(img, h.pos, h.size, h.facing, 1.0, 3.0)
	# The Pony's forecourt, from its door to the Road.
	var inn := TownPlan.inn()
	var fwd := Vector2(sin(inn.facing), cos(inn.facing))
	_trodden(img, inn.pos + fwd * (float(inn.size.y) * 0.5 + 9.0), Vector2(float(inn.size.x) + 2.0, 18.0), inn.facing, 0.9, 5.0)
	for p: Dictionary in TownPlan.plots():
		_trodden(img, p.pos, p.size, p.facing, 0.55, 1.0)
	# A path worn from each door to its street.
	for h: Dictionary in TownPlan.houses():
		var door := TownPlan.door_point(h)
		var to: Vector2 = WorldLayout.nearest_way(door)
		var n := int(door.distance_to(to) / 2.0)
		for i in n + 1:
			_trodden(img, door.lerp(to, float(i) / maxi(n, 1)), Vector2(1.2, 1.2), 0.0, 0.95, 1.4)
	for a: PackedVector2Array in TownPlan.areas("yard"):
		var box := Rect2(a[0], Vector2.ZERO)
		for q: Vector2 in a:
			box = box.expand(q)
		_each(img, box.grow(2.0), func(p: Vector2) -> float: return 1.0 if Geometry2D.is_point_in_polygon(p, a) else 0.0)
	for s: Dictionary in WorldLayout.streets():
		if s.id == "R4":
			continue
		for i in s.pts.size() - 1:
			var a: Vector2 = s.pts[i]
			var b: Vector2 = s.pts[i + 1]
			var box := Rect2(a, Vector2.ZERO).expand(b).grow(9.0)
			_each(img, box, func(p: Vector2) -> float: return 0.8 * (1.0 - smoothstep(float(s.half) + 1.0, float(s.half) + 7.0, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))))

	for id: String in VillagePlan.VILLAGES:
		_village(img, id)
	for p: Dictionary in FarmPlan.places():
		_farm(img, p)

## A village's trodden ground, more lightly worn than the town's: round its buildings, before its
## doors, in its plots, by the hobbit-holes' doors, round the well, and along the lanes' edges.
static func _village(img: Image, id: String) -> void:
	for h: Dictionary in VillagePlan.houses(null, id) + VillagePlan.works(id):
		_trodden(img, h.pos, h.size, h.facing, 1.0, 2.6)
		var door := TownPlan.door_point(h)
		var to: Vector2 = VillagePlan.nearest_way(door, false)[0]
		var n := int(door.distance_to(to) / 2.0)
		if h.has("walls") and n < 20:
			for i in n + 1:
				_trodden(img, door.lerp(to, float(i) / maxi(n, 1)), Vector2(1.2, 1.2), 0.0, 0.95, 1.4)
	for p: Dictionary in VillagePlan.plots(id):
		_trodden(img, p.pos, p.size, p.facing, 0.45, 1.0)
	for h: Dictionary in VillagePlan.holes():
		if h.village == id:
			for i in 4:
				_trodden(img, h.pos + Vector2(sin(h.facing), cos(h.facing)) * (1.5 + i * 1.7), Vector2(1.6 if i > 0 else 4.0, 1.6), h.facing, 0.9, 1.6)
	for a: PackedVector2Array in VillagePlan.areas(id, "square"):      # the market place: gravel, worn away at its edge
		var ring := a.duplicate()
		ring.append(a[0])
		_each(img, _around(a), func(p: Vector2) -> float: return smoothstep(0.0, 7.0, WorldLayout.line_closest(ring, p)[0]) if Geometry2D.is_point_in_polygon(p, a) else 0.0, true)
	for a: PackedVector2Array in VillagePlan.areas(id, "yard"):
		_each(img, _around(a), func(p: Vector2) -> float: return 0.5 if Geometry2D.is_point_in_polygon(p, a) else 0.0)
	var w := VillagePlan.well(id)
	if w != Vector2.INF:
		_trodden(img, w, Vector2(3.0, 3.0), 0.0, 1.0, 5.0)
	for s: Dictionary in VillagePlan.ways():
		if s.village != id or s.kind == "path":
			continue
		for i in s.pts.size() - 1:
			var a: Vector2 = s.pts[i]
			var b: Vector2 = s.pts[i + 1]
			if not VillagePlan.houses(null, id).any(func(h): return h.pos.distance_to(a) < 40.0):
				continue      # out between the fields only the wheels' way is bare
			_each(img, Rect2(a, Vector2.ZERO).expand(b).grow(7.0), func(p: Vector2) -> float: return 0.7 * (1.0 - smoothstep(float(s.half) + 0.5, float(s.half) + 5.0, p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b)))))

## A farm's or hamlet's: bare round the buildings and in the yard, a path from each door to the track,
## and the plough's strips over its field.
static func _farm(img: Image, p: Dictionary) -> void:
	for h: Dictionary in p.houses + p.works:
		_trodden(img, h.pos, h.size, h.facing, 1.0, 2.8)
	for h: Dictionary in p.houses:
		var door := TownPlan.door_point(h)
		var to := door
		var best := 24.0
		for w: Dictionary in p.ways:
			var c := WorldLayout.line_closest(w.pts, door)
			if float(c[0]) < best:
				best = c[0]
				to = c[1]
		var n := int(door.distance_to(to) / 2.0)
		for i in n + 1:
			_trodden(img, door.lerp(to, float(i) / maxi(n, 1)), Vector2(1.2, 1.2), 0.0, 0.9, 1.4)
	for q: Dictionary in p.plots:
		_trodden(img, q.pos, q.size, q.facing, 0.45, 1.0)
	if p.has("yard"):
		var fwd := Vector2(0.0, 1.0).rotated(Vector2(p.yard[0][0]).angle_to_point(p.yard[0][1]))
		_trodden(img, p.pos + fwd * 3.0, Vector2(20.0, 15.0), 0.0, 0.85, 5.0)
	if p.well != Vector2.INF:
		_trodden(img, p.well, Vector2(3.0, 3.0), 0.0, 1.0, 4.0)
	for f: Array in p.fields:
		if f[0] == "field":
			var a: PackedVector2Array = f[1]
			var across := (a[1] - a[0]).normalized()
			var ring := a.duplicate()
			ring.append(a[0])
			_each(img, _around(a), func(q: Vector2) -> float:
				if not Geometry2D.is_point_in_polygon(q, a):
					return 0.0
				var strip := absf(fposmod((q - a[0]).dot(across) / 9.0, 1.0) - 0.5) * 2.0
				return 0.75 * smoothstep(0.12, 0.35, strip) * smoothstep(1.0, 3.0, WorldLayout.line_closest(ring, q)[0]))

static func _trodden(img: Image, at: Vector2, size: Vector2, facing: float, much: float, out: float) -> void:
	var r := size.length() * 0.5 + out
	_each(img, Rect2(at - Vector2(r, r), Vector2(r, r) * 2.0), func(p: Vector2) -> float:
		var q := (p - at).rotated(facing).abs() - size * 0.5
		return much * (1.0 - smoothstep(0.0, out, Vector2(maxf(q.x, 0.0), maxf(q.y, 0.0)).length())))

## Raises the trodden share (G) of every pixel in `box` to what `much` gives for its middle.
static func _around(a: PackedVector2Array) -> Rect2:
	var box := Rect2(a[0], Vector2.ZERO)
	for q: Vector2 in a:
		box = box.expand(q)
	return box

## Wears the ground (or, with `paved`, lays the road's gravel on it) as much as `much` says at each point.
static func _each(img: Image, box: Rect2, much: Callable, paved := false) -> void:
	var a := world_to_px(box.position)
	var b := world_to_px(box.end)
	for j in range(maxi(0, int(a.y)), mini(RES_Z, int(b.y) + 1)):
		for i in range(maxi(0, int(a.x)), mini(RES_X, int(b.x) + 1)):
			var g: float = much.call(px_to_world(i + 0.5, j + 0.5))
			var col := img.get_pixel(i, j)
			if paved and g > col.r:
				col.r = g
				img.set_pixel(i, j, col)
			elif not paved and g > col.g:
				col.g = g
				img.set_pixel(i, j, col)
