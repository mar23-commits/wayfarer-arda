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
	for j in range(low_z):
		for i in range(low_x):
			var p := px_to_world((i + 0.5) * 4.0, (j + 0.5) * 4.0)
			var d := WorldLayout.forest_density(p, th.wood_noise(p.x, p.y))
			wood.set_pixel(i, j, Color(d, d, d))
	wood.resize(RES_X, RES_Z, Image.INTERPOLATE_CUBIC)
	var img := Image.create(RES_X, RES_Z, false, Image.FORMAT_RGBA8)
	for j in range(RES_Z):
		for i in range(RES_X):
			var p := px_to_world(i + 0.5, j + 0.5)
			var te := WorldLayout.town_ellipse(p)
			var town := 1.0 - smoothstep(0.85, 1.0, te)
			img.set_pixel(i, j, Color(0.0, town, wood.get_pixel(i, j).r, 1.0))
	# The Road, rasterised along its length: its width and wear change as it goes.
	var fade := 3.0
	var near := {}   # pixel -> distance to the nearest centre-line sample so far
	var samples := WorldLayout.road_samples(1.0)
	for k in samples.size():
		var s := samples[k]
		var dir := (samples[mini(k + 1, samples.size() - 1)] - samples[maxi(k - 1, 0)]).normalized()
		var half_w := WorldLayout.road_half_width(s)
		var wear := WorldLayout.road_wear(s)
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
				if near.has(key) and float(near[key]) <= d:
					continue
				near[key] = d
				var v := (1.0 - smoothstep(half_w - 0.5, half_w + fade, d)) * wear
				var col := img.get_pixel(i, j)
				col.r = maxf(v, 0.0)
				col.a = clampf(0.5 + dir.cross(p - s) / ACROSS, 0.02, 1.0)
				img.set_pixel(i, j, col)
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
