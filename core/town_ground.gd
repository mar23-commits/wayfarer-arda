## The ground of one town as people walk it: a net of metre squares, each street, open ground or
## taken by a house, a wall, water or a thing that stands there. Finds a clear place to put
## something, and the way from door to door: along the streets where there are any, round corners,
## through the gaps in the walls. Slow (a second or two a town), so it is used when baking
## (tools/bake_days.gd) and by the tests, never while playing. Node-free.
class_name TownGround
extends RefCounted

const CELL := 1.0
const ROOM := 0.5              # a body keeps this far off walls
enum {OPEN = 0, SOLID = 1, WAY = 2, BED = 4, THING = 8, KEPT = 16, PATH = 32}      # (path: trodden, PlotPlan's; kept: someone works here, so nothing is set down on it)
const STREET_COST := 1.0
const OPEN_COST := 2.4
const PATH_COST := 1.25
const BED_COST := 9.0
const STEEP := 0.75            # rise over run no one walks up

var hm: HeightMap
var box: Rect2
var size: Vector2i
var kind: PackedByteArray
var net := AStarGrid2D.new()
var _netted := false

func _init(heights: HeightMap, bounds: Rect2) -> void:
	hm = heights
	box = bounds
	size = Vector2i((bounds.size / CELL).ceil())
	kind.resize(size.x * size.y)

func cell(p: Vector2) -> Vector2i:
	return Vector2i(((p - box.position) / CELL).floor())

func middle(c: Vector2i) -> Vector2:
	return box.position + (Vector2(c) + Vector2(0.5, 0.5)) * CELL

func holds(c: Vector2i) -> bool:
	return c.x >= 0 and c.y >= 0 and c.x < size.x and c.y < size.y

func at(p: Vector2) -> int:
	var c := cell(p)
	return kind[c.y * size.x + c.x] if holds(c) else SOLID

func _mark(c: Vector2i, what: int) -> void:
	if holds(c):
		var i := c.y * size.x + c.x
		kind[i] = kind[i] | what
		if _netted and what & (SOLID | THING):
			net.set_point_solid(c, true)
		elif _netted and what & PATH and not kind[i] & WAY:
			net.set_point_weight_scale(c, PATH_COST)

## A turned box on the ground ({pos, size, facing}), grown by `room`.
func add_box(h: Dictionary, what: int, room := ROOM) -> void:
	var half := (h.size as Vector2) * 0.5 + Vector2(room, room)
	var r := half.length() + CELL
	var a := cell(h.pos - Vector2(r, r))
	var b := cell(h.pos + Vector2(r, r))
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var q := (middle(Vector2i(x, y)) - (h.pos as Vector2)).rotated(float(h.facing)).abs()
			if q.x < half.x and q.y < half.y:
				_mark(Vector2i(x, y), what)

func add_disc(p: Vector2, r: float, what: int) -> void:
	var a := cell(p - Vector2(r, r))
	var b := cell(p + Vector2(r, r))
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			if middle(Vector2i(x, y)).distance_to(p) < r:
				_mark(Vector2i(x, y), what)

func add_line(a: Vector2, b: Vector2, half: float, what: int) -> void:
	var n := maxi(1, int(ceilf(a.distance_to(b) / (CELL * 0.5))))
	for i in n + 1:
		add_disc(a.lerp(b, float(i) / n), maxf(half, 0.71 * CELL), what)

func add_where(solid: Callable, step := 1) -> void:
	for y in range(0, size.y, step):
		for x in range(0, size.x, step):
			if solid.call(middle(Vector2i(x, y)) + Vector2(step - 1, step - 1) * CELL * 0.5):
				for j in step:
					for i in step:
						_mark(Vector2i(x + i, y + j), SOLID)

## Whether all the ground within r of p is free of `not_on`.
func clear(p: Vector2, r: float, not_on := SOLID | THING | WAY | BED | KEPT) -> bool:
	var a := cell(p - Vector2(r, r))
	var b := cell(p + Vector2(r, r))
	var own := cell(p)
	for y in range(a.y, b.y + 1):
		for x in range(a.x, b.x + 1):
			var c := Vector2i(x, y)
			if not holds(c) or (c == own or middle(c).distance_to(p) < r) and kind[y * size.x + x] & not_on:
				return false
	return true

func is_level(p: Vector2, r: float, most := 0.22) -> bool:
	var h := hm.height(p.x, p.y)
	for k in 4:
		var q := p + Vector2.from_angle(TAU * k / 4.0) * r
		if absf(hm.height(q.x, q.y) - h) > most * r:
			return false
	return true

## The nearest free place to p for a thing r across, or INF.
func find(p: Vector2, r: float, reach: float, not_on := SOLID | THING | WAY | BED | KEPT) -> Vector2:
	var ring := 0.0
	while ring <= reach:
		var n := maxi(1, int(TAU * ring / 1.5))
		for k in n:
			var q := p + Vector2.from_angle(TAU * k / n) * ring
			if clear(q, r, not_on) and is_level(q, maxf(r, 0.8)):
				return q
		ring += 1.0
	return Vector2.INF

# ---- the ways between --------------------------------------------------------------------------

func make_net() -> void:
	net.region = Rect2i(Vector2i.ZERO, size)
	net.cell_size = Vector2(CELL, CELL)
	net.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
	net.update()
	for y in size.y:
		for x in size.x:
			var k := kind[y * size.x + x]
			var c := Vector2i(x, y)
			if k & (SOLID | THING):
				net.set_point_solid(c, true)
			elif k & WAY:
				net.set_point_weight_scale(c, STREET_COST)
			else:
				var p := middle(c)
				var h := hm.height(p.x, p.y)
				var rise := maxf(absf(hm.height(p.x + CELL, p.y) - h), absf(hm.height(p.x, p.y + CELL) - h)) / CELL
				if rise > STEEP:
					net.set_point_solid(c, true)
				net.set_point_weight_scale(c, (BED_COST if k & BED else PATH_COST if k & PATH else OPEN_COST) + rise * 6.0)
	_netted = true

func _free_cell(p: Vector2) -> Vector2i:
	var c := cell(p)
	for ring in 4:
		for y in range(-ring, ring + 1):
			for x in range(-ring, ring + 1):
				var q := c + Vector2i(x, y)
				if maxi(absi(x), absi(y)) == ring and holds(q) and not net.is_point_solid(q):
					return q
	return Vector2i(-1, -1)

## The way from a to b, first and last point included; empty if there is none.
func way(a: Vector2, b: Vector2) -> PackedVector2Array:
	var out := PackedVector2Array()
	var ca := _free_cell(a)
	var cb := _free_cell(b)
	if ca.x < 0 or cb.x < 0:
		return out
	if a.distance_to(b) < 2.0:
		return PackedVector2Array([a, b])
	var ids := net.get_id_path(ca, cb)
	if ids.is_empty():
		return out
	# Pulled straight wherever a straight line is as good a walk.
	var costs := PackedFloat32Array([0.0])
	for i in range(1, ids.size()):
		costs.append(costs[i - 1] + Vector2(ids[i] - ids[i - 1]).length() * net.get_point_weight_scale(ids[i]))
	out.append(a)
	var i := 0
	while i < ids.size() - 1:
		var j := mini(i + 40, ids.size() - 1)
		while j > i + 1 and _line_cost(ids[i], ids[j]) > (costs[j] - costs[i]) * 1.03 + 0.3:
			j = i + maxi(1, (j - i) * 3 / 4)
		i = j
		out.append(middle(ids[i]))
	if out.size() > 1:
		out[-1] = b
	return out

func _line_cost(a: Vector2i, b: Vector2i) -> float:
	var long := Vector2(b - a).length()
	var n := int(ceilf(long * 2.0))
	var sum := 0.0
	for k in n + 1:
		var c := Vector2i((Vector2(a).lerp(Vector2(b), float(k) / n) + Vector2(0.5, 0.5)).floor())
		if net.is_point_solid(c):
			return INF
		sum += net.get_point_weight_scale(c)
	return sum / (n + 1) * long
