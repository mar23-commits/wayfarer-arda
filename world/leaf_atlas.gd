## Draws the leaf and needle textures once at start: a 2 x 2 atlas of leaf sprays, so the leaf
## shader only needs one texture read per pixel. Each spray is a twig that begins in the middle of
## the picture's lower edge, with side twigs and a leaf at every joint: no leaf hangs loose in the
## air (a test follows them). R = which leaf (for colour), G = light, B = twig, A = coverage.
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

## A tile of leaves lying close over one another, with no edge where it repeats: a hedge's body.
static var _dense: ImageTexture
static func dense() -> ImageTexture:
	if _dense == null:
		var half := SIZE / 2
		var img := Image.create(half, half, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.5, 0.45, 0, 0))
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		for k in 330:
			var at := Vector2(rng.randf(), rng.randf())
			var dir := Vector2.from_angle(rng.randf() * TAU)
			var size := rng.randf_range(0.04, 0.054)
			var pick := rng.randf()
			for dy in [-1.0, 0.0, 1.0]:
				for dx in [-1.0, 0.0, 1.0]:
					var p := at + Vector2(dx, dy)
					if Rect2(-0.12, -0.12, 1.24, 1.24).has_point(p):
						_leaf(img, Vector2i.ZERO, p, dir, size, pick)
		img.generate_mipmaps()
		_dense = ImageTexture.create_from_image(img)
	return _dense

## A fern's frond, root at the lower edge: leaflets in pairs along the stem, longest a third of the
## way up. R = light, A = coverage.
static var _frond: ImageTexture
static func frond() -> ImageTexture:
	if _frond == null:
		var img := Image.create(128, 512, false, Image.FORMAT_RGBA8)
		img.fill(Color(0.8, 0.8, 0.8, 0))
		const PAIRS := 25
		for y in 512:
			var t := 1.0 - (y + 0.5) / 512.0
			for x in 128:
				var u := (x + 0.5) / 64.0 - 1.0
				var off := absf(u)
				if off < 0.05 * (1.2 - t):
					img.set_pixel(x, y, Color(0.75, 0.75, 0.75, 1))
					continue
				# Leaflets lean toward the tip; which one is this, and how far across it?
				var along := (t - off * 0.055) * PAIRS + (0.5 if u > 0.0 else 0.0)
				var i := floorf(along)
				var foot := i / PAIRS
				if foot < 0.1:
					continue
				var reach := 0.97 * smoothstep(0.04, 0.34, foot) * pow(clampf((1.02 - foot) / 0.68, 0.0, 1.0), 0.75)
				var out := off / maxf(reach, 0.02)
				var across := absf(along - i - 0.5) * 2.0
				var wide := 0.86 * (1.0 - out * out * 0.85) * (0.88 + 0.12 * sin(out * reach * 60.0))   # toothed edges
				if out < 1.0 and across < wide:
					var light := 0.7 + 0.3 * (1.0 - across) + 0.12 * sin(i * 12.9)
					img.set_pixel(x, y, Color(light, light, light, 1))
		img.generate_mipmaps()
		_frond = ImageTexture.create_from_image(img)
	return _frond

static func _make(needle: bool) -> ImageTexture:
	var img := Image.create(SIZE, SIZE, false, Image.FORMAT_RGBA8)
	img.fill(Color(0.5, 0.8, 0, 0))   # not black: the empty part shows at the leaves' edges from afar
	var rng := RandomNumberGenerator.new()
	rng.seed = 11 if needle else 5
	for q in range(4):
		_spray(img, Vector2i(q % 2, q / 2) * (SIZE / 2), rng, needle)
	img.generate_mipmaps()
	return ImageTexture.create_from_image(img)

## One spray: the stem from the lower edge upward, side twigs in turn to left and right.
static func _spray(img: Image, o: Vector2i, rng: RandomNumberGenerator, needle: bool) -> void:
	var root := Vector2(0.5, 0.995)
	var tip := Vector2(rng.randf_range(0.42, 0.58), 0.1)
	var bend := Vector2(rng.randf_range(-0.07, 0.07), 0.0)
	var twigs: Array = [[root, root.lerp(tip, 0.5) + bend, tip]]
	var sides := 11 if needle else 9
	for k in sides:
		var t := lerpf(0.14, 0.86, (k + rng.randf() * 0.5) / sides)
		var from := _on(twigs[0], t)
		var side := -1.0 if k % 2 == 0 else 1.0
		var up := (tip - root).normalized()
		var out := up.rotated(side * rng.randf_range(0.75, 1.15))
		var reach := (0.44 - absf(t - 0.4) * 0.38) * rng.randf_range(0.85, 1.1)
		var to := (from + out * reach).clamp(Vector2(0.07, 0.07), Vector2(0.93, 0.93))
		twigs.append([from, from.lerp(to, 0.5) - up * -0.02, to])
	for i in twigs.size():
		var tw: Array = twigs[i]
		var wide := 0.009 if i == 0 else 0.005
		for k in 8:
			_line(img, o, _on(tw, k / 8.0), _on(tw, (k + 1) / 8.0), wide * (1.0 - k / 12.0), Color(0.35, 0.8, 1.0, 1.0))
	for i in twigs.size():
		var tw: Array = twigs[i]
		var length: float = (tw[0] as Vector2).distance_to(tw[2])
		var gap := 0.017 if needle else 0.047
		var n := maxi(3, int(length / gap))
		for k in range(1, n + 1):
			var t := float(k) / n
			var at := _on(tw, t)
			var along := (_on(tw, minf(t + 0.05, 1.0)) - _on(tw, t - 0.05)).normalized()
			for side: float in ([0.0] if k == n else [-1.0, 1.0]):
				var dir := along.rotated(side * (rng.randf_range(0.5, 0.8) if needle else rng.randf_range(0.65, 1.15)))
				if needle:
					_line(img, o, at, at + dir * rng.randf_range(0.055, 0.075), 0.0032, Color(rng.randf(), rng.randf_range(0.75, 1.0), 0.0, 1.0))
				else:
					_leaf(img, o, at, dir, rng.randf_range(0.042, 0.056), rng.randf())

## A point on a twig (from, bend, to).
static func _on(tw: Array, t: float) -> Vector2:
	return (tw[0] as Vector2).lerp(tw[1], t).lerp((tw[1] as Vector2).lerp(tw[2], t), t)

static func _line(img: Image, o: Vector2i, a: Vector2, b: Vector2, wide: float, col: Color) -> void:
	var half := SIZE / 2.0
	var pa := a * half
	var pb := b * half
	var r := maxf(wide * half * 0.5, 0.75)
	var lo := pa.min(pb) - Vector2(r, r)
	var hi := pa.max(pb) + Vector2(r, r)
	for y in range(maxi(0, int(lo.y)), mini(int(half), int(hi.y) + 1)):
		for x in range(maxi(0, int(lo.x)), mini(int(half), int(hi.x) + 1)):
			var p := Vector2(x + 0.5, y + 0.5)
			if p.distance_to(Geometry2D.get_closest_point_to_segment(p, pa, pb)) <= r:
				img.set_pixel(o.x + x, o.y + y, col)

## A leaf growing from the point `at` on its twig, `size` half as long as the leaf.
static func _leaf(img: Image, o: Vector2i, at: Vector2, dir: Vector2, size: float, pick: float) -> void:
	var half := SIZE / 2.0
	var c := (at + dir * size * 0.92) * half
	var r := size * half
	for y in range(maxi(0, int(c.y - r)), mini(int(half), int(c.y + r) + 1)):
		for x in range(maxi(0, int(c.x - r)), mini(int(half), int(c.x + r) + 1)):
			var d := (Vector2(x + 0.5, y + 0.5) - c) / r
			var lx := d.dot(dir)
			var ly := d.dot(dir.orthogonal()) / 0.52
			ly *= 1.0 + maxf(lx, 0.0) * 0.6      # pointed tip
			if lx * lx + ly * ly < 1.0:
				var shade := 0.75 + 0.25 * (1.0 - absf(ly))   # lighter along the midrib
				img.set_pixel(o.x + x, o.y + y, Color(pick, shade, 0.0, 1.0))
