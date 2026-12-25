## The small paths (PlotPlan's) painted for the ground's and the grass's shaders. The ground mask's two
## metres a pixel are too coarse for a path one body wide, and half a metre a pixel over all the land
## would be far too much: so only the squares of TILE metres that hold a path are kept, side by side in
## one picture (`PATH`), and a small one (`INDEX`, a pixel a square) says where in it each square lies.
class_name PathMap
extends RefCounted

const PATH := "res://world/data/paths.png"
const INDEX := "res://world/data/path_index.png"
const TILE := 64               # metres
const PER_M := 2               # pixels a metre
const SIDE := TILE * PER_M + 2 # pixels: a square and a pixel's edge all round, so its neighbours do not bleed in
const COLUMNS := 30

## Which squares hold a path, and what is painted in each: Vector2i -> PackedByteArray.
static func paint(lines: Array) -> Dictionary:
	var tiles := {}
	for l: Dictionary in lines:
		var half: float = l.half
		var reach := half + 0.45
		for i in l.pts.size() - 1:
			var a: Vector2 = l.pts[i]
			var b: Vector2 = l.pts[i + 1]
			var box := Rect2(a, Vector2.ZERO).expand(b).grow(reach + 1.0)
			var from := ((box.position - WorldLayout.MIN) / TILE).floor()
			var to := ((box.end - WorldLayout.MIN) / TILE).floor()
			for ty in range(int(from.y), int(to.y) + 1):
				for tx in range(int(from.x), int(to.x) + 1):
					var key := Vector2i(tx, ty)
					var corner := WorldLayout.MIN + Vector2(key) * TILE
					var p0 := ((box.position - corner) * PER_M).floor()
					var p1 := ((box.end - corner) * PER_M).ceil()
					for y in range(maxi(-1, int(p0.y)), mini(SIDE - 1, int(p1.y))):
						for x in range(maxi(-1, int(p0.x)), mini(SIDE - 1, int(p1.x))):
							var p := corner + Vector2(x + 0.5, y + 0.5) / PER_M
							var d := p.distance_to(Geometry2D.get_closest_point_to_segment(p, a, b))
							if d >= reach:
								continue
							if not tiles.has(key):
								var bytes := PackedByteArray()
								bytes.resize(SIDE * SIDE)
								tiles[key] = bytes
							var at := (y + 1) * SIDE + x + 1
							var v := roundi(255.0 * (1.0 - smoothstep(half - 0.25, reach, d)))
							if v > tiles[key][at]:
								tiles[key][at] = v
	return tiles

static func bake(all: Dictionary) -> void:
	var lines: Array = []
	for id: String in all:
		lines.append_array(all[id].paths)
	var tiles := paint(lines)
	var rows := maxi(1, ceili(tiles.size() / float(COLUMNS)))
	var img := Image.create(COLUMNS * SIDE, rows * SIDE, false, Image.FORMAT_L8)
	var index := Image.create(int(WorldLayout.EXTENT.x) / TILE, int(WorldLayout.EXTENT.y) / TILE, false, Image.FORMAT_RGB8)
	var keys := tiles.keys()
	keys.sort()
	for i in keys.size():
		var c := Vector2i(i % COLUMNS, i / COLUMNS)
		img.blit_rect(Image.create_from_data(SIDE, SIDE, false, Image.FORMAT_L8, tiles[keys[i]]), Rect2i(0, 0, SIDE, SIDE), c * SIDE)
		index.set_pixelv(keys[i], Color8(c.x + 1, c.y + 1, 0))
	img.save_png(PATH)
	index.save_png(INDEX)
	print("paths: %d squares, %d x %d" % [keys.size(), img.get_width(), img.get_height()])

static var _atlas: Image
static var _where: Image

## Whether a trodden path runs at p.
static func on_path(p: Vector2) -> bool:
	if _atlas == null:
		_atlas = (load(PATH) as Texture2D).get_image()
		_where = (load(INDEX) as Texture2D).get_image()
	var q := (p - WorldLayout.MIN) / TILE
	var key := Vector2i(q.floor())
	if key.x < 0 or key.y < 0 or key.x >= _where.get_width() or key.y >= _where.get_height():
		return false
	var c := _where.get_pixelv(key)
	if c.r8 == 0:
		return false
	var at := Vector2i(((q - Vector2(key)) * TILE * PER_M).floor()) + Vector2i.ONE + Vector2i(c.r8 - 1, c.g8 - 1) * SIDE
	return _atlas.get_pixelv(at).r > 0.5

## Gives a shader what shaders/paths.gdshaderinc reads.
static func give(m: ShaderMaterial) -> void:
	m.set_shader_parameter("path_atlas", load(PATH))
	m.set_shader_parameter("path_index", load(INDEX))
