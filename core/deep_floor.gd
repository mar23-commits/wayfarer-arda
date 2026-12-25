## The ground of a deep place (core/deep_plan.gd) for those who walk by rule and not by the physics: foes and
## friends. It knows how high the floor is, does not let them through walls, tells whether one can see another,
## and finds the way round corners. A HeightMap in all else, so whoever walks the land can walk here.
class_name DeepFloor
extends HeightMap

var middle := Vector2.ZERO          # where in the world the plan's (0, 0) lies
var drained := false:
	set(v):
		if v != drained:
			drained = v
			_grid = null
var _grid: AStarGrid2D

const LOW := Vector2i(-28, -104)
const SIZE := Vector2i(56, 106)

func _init(at := Vector2.ZERO) -> void:
	middle = at
	roofed = true

func local(p: Vector2) -> Vector2:
	return p - middle

func height(x: float, z: float) -> float:
	var p := local(Vector2(x, z))
	var i: int = DeepPlan.cells().get(DeepPlan.cell(p), -1)
	if i < 0:      # in a wall: as high as the floor beside it
		for d: Vector2 in [Vector2(0, 0.6), Vector2(0, -0.6), Vector2(0.6, 0), Vector2(-0.6, 0)]:
			i = DeepPlan.cells().get(DeepPlan.cell(p + d), -1)
			if i >= 0:
				break
	return DeepPlan.DEPTH + (DeepPlan.level(i, p.y) if i >= 0 else 0.0)

func normal(_x: float, _z: float) -> Vector3:
	return Vector3.UP

func stands(p: Vector2, r := 0.0) -> bool:
	for d: Vector2 in [Vector2.ZERO] if r <= 0.0 else [Vector2(r, r), Vector2(-r, r), Vector2(r, -r), Vector2(-r, -r)]:
		if not DeepPlan.open(DeepPlan.cell(local(p) + d), drained):
			return false
	return true

## A step that does not go through a wall: along it instead.
func within(at: Vector2, step: Vector2, r := 0.4) -> Vector2:
	if stands(at + step, r) or not stands(at, r) and stands(at + step):
		return step
	for one: Vector2 in [Vector2(step.x, 0.0), Vector2(0.0, step.y)]:
		if one != Vector2.ZERO and stands(at + one, r):
			return one
	return Vector2.ZERO

func sees(a: Vector2, b: Vector2) -> bool:
	var n := int(ceil(a.distance_to(b) / 0.5))
	for i in range(1, n):
		var i_at: int = DeepPlan.cells().get(DeepPlan.cell(local(a.lerp(b, float(i) / n))), -1)
		if i_at < 0:
			return false
	return true

func _clear(a: Vector2, b: Vector2, r: float) -> bool:
	var n := int(ceil(a.distance_to(b) / 0.4))
	for i in range(1, n):
		if not stands(a.lerp(b, float(i) / n), r):
			return false
	return true

## Where to walk now to come from a to b.
func way(a: Vector2, b: Vector2, r := 0.4) -> Vector2:
	if _clear(a, b, r):
		return b
	if _grid == null:
		_grid = AStarGrid2D.new()
		_grid.region = Rect2i(LOW, SIZE)
		_grid.diagonal_mode = AStarGrid2D.DIAGONAL_MODE_ONLY_IF_NO_OBSTACLES
		_grid.update()
		for x in SIZE.x:
			for z in SIZE.y:
				var c := LOW + Vector2i(x, z)
				if not DeepPlan.open(c, drained):
					_grid.set_point_solid(c)
	var from := DeepPlan.cell(local(a))
	var to := DeepPlan.cell(local(b))
	if not _grid.is_in_boundsv(from) or not _grid.is_in_boundsv(to):
		return a
	var path := _grid.get_id_path(from, to, true)
	var best := a
	for c: Vector2i in path.slice(1, 14):
		var p := Vector2(c) + Vector2(0.5, 0.5) + middle
		if best != a and not _clear(a, p, r):
			break
		best = p
	return best
