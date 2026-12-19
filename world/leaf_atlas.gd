## Draws the leaf and needle textures once at start: a 2 x 2 atlas of leaf sprays, so the leaf
## shader only needs one texture read per pixel. R = which leaf (for colour), A = coverage.
class_name LeafAtlas
extends RefCounted

const SIZE := 1024
static var _broad: ImageTexture
static var _needles: ImageTexture

static func broad() -> ImageTexture:
	if _broad == null:
		_broad = _make(false)
	return _broad

static func needles() -> ImageTexture:
	if _needles == null:
		_needles = _make(true)
	return _needles

static func _make(needle: bool) -> ImageTexture:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0, 0, 0, 0))
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 if needle else 5
	var half := SIZE / 2
	for q in range(4):
		var ox := (q % 2) * half
		var oy := (q / 2) * half
		var count := 90 if needle else 42
		for k in range(count):
			var c := Vector2(rng.randf_range(0.12, 0.88), rng.randf_range(0.12, 0.88)) * half
			var a := rng.randf() * TAU
			var pick := rng.randf()
			var size := Vector2(0.2, 0.012) * half if needle else Vector2(1.0, 0.5) * (0.055 + rng.randf() * 0.035) * half
			if needle:
				# Needles radiate from a few twig points.
				c = Vector2(rng.randf_range(0.25, 0.75), rng.randf_range(0.25, 0.75)) * half
			_leaf(img, ox, oy, half, c, a, size, pick)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

static func _leaf(img: Image, ox: int, oy: int, half: int, c: Vector2, a: float, size: Vector2, pick: float) -> void:
	var ca := cos(a)
	var sa := sin(a)
	var rx := int(ceil(absf(ca) * size.x + absf(sa) * size.y)) + 2
	var ry := int(ceil(absf(sa) * size.x + absf(ca) * size.y)) + 2
	for y in range(maxi(0, int(c.y) - ry), mini(half, int(c.y) + ry)):
		for x in range(maxi(0, int(c.x) - rx), mini(half, int(c.x) + rx)):
			var d := Vector2(x + 0.5, y + 0.5) - c
			var lx := (ca * d.x + sa * d.y) / size.x
			var ly := (-sa * d.x + ca * d.y) / size.y
			ly *= 1.0 + maxf(lx, 0.0) * 0.6      # pointed tip
			var v := lx * lx + ly * ly
			if v < 1.0:
				var shade := 0.75 + 0.25 * (1.0 - absf(ly))   # lighter along the midrib
				img.set_pixel(ox + x, oy + y, Color(pick, shade, 0.0, 1.0))
