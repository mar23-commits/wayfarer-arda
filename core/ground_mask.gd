## The ground mask tells the terrain shader what lies where:
## R = the Road's packed earth, G = trodden town ground, B = woodland floor.
class_name GroundMask
extends RefCounted

const PATH := "res://world/data/ground_mask.png"
const PX := 2.0                      # metres per pixel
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
	# The Road, rasterised along its length.
	var half_w := WorldLayout.ROAD_WIDTH * 0.5
	var fade := 3.0
	var reach := int(ceil((half_w + fade) / PX)) + 1
	for s in WorldLayout.road_samples(1.0):
		var c := world_to_px(s)
		for dj in range(-reach, reach + 1):
			for di in range(-reach, reach + 1):
				var i := int(c.x) + di
				var j := int(c.y) + dj
				if i < 0 or j < 0 or i >= RES_X or j >= RES_Z:
					continue
				var p := px_to_world(i + 0.5, j + 0.5)
				var d := p.distance_to(s)
				var v := 1.0 - smoothstep(half_w - 0.5, half_w + fade, d)
				var col := img.get_pixel(i, j)
				if v > col.r:
					col.r = v
					img.set_pixel(i, j, col)
	return img
