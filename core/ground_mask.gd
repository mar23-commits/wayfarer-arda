## The ground mask tells the terrain shader what lies where:
## R = the Road's packed earth, G = trodden town ground, B = woodland floor.
class_name GroundMask
extends RefCounted

const PATH := "res://world/data/ground_mask.png"
const RES := 2048
const PX := WorldLayout.SIZE / RES   # 2 m per pixel

static func world_to_px(p: Vector2) -> Vector2:
	return (p + Vector2(WorldLayout.HALF, WorldLayout.HALF)) / PX

static func bake(th: TerrainHeight) -> Image:
	# Woodland at low resolution, scaled up smoothly.
	var low := 512
	var wood := Image.create(low, low, false, Image.FORMAT_L8)
	for j in range(low):
		for i in range(low):
			var p := Vector2((i + 0.5) * WorldLayout.SIZE / low - WorldLayout.HALF, (j + 0.5) * WorldLayout.SIZE / low - WorldLayout.HALF)
			var d := WorldLayout.forest_density(p, th.wood_noise(p.x, p.y))
			wood.set_pixel(i, j, Color(d, d, d))
	wood.resize(RES, RES, Image.INTERPOLATE_CUBIC)
	var img := Image.create(RES, RES, false, Image.FORMAT_RGBA8)
	for j in range(RES):
		for i in range(RES):
			var p := Vector2((i + 0.5) * PX - WorldLayout.HALF, (j + 0.5) * PX - WorldLayout.HALF)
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
				if i < 0 or j < 0 or i >= RES or j >= RES:
					continue
				var p := Vector2((i + 0.5) * PX - WorldLayout.HALF, (j + 0.5) * PX - WorldLayout.HALF)
				var d := p.distance_to(s)
				var v := 1.0 - smoothstep(half_w - 0.5, half_w + fade, d)
				var col := img.get_pixel(i, j)
				if v > col.r:
					col.r = v
					img.set_pixel(i, j, col)
	return img
