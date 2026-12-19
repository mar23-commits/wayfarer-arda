## Collisions for the world's solid things (spec stage 2: collisions): tree trunks and rocks from
## Flora's scatter, made only in the cells around the hero (3 x 3 cells of 256 m) so the physics
## stays small, and the houses of Bree as one static shape.
class_name Solids
extends Node3D

var flora: Flora
var focus: Node3D
var _cells := {}      # Vector2i -> StaticBody3D

func _physics_process(_dt: float) -> void:
	if flora == null or focus == null:
		return
	var p := focus.global_position
	var c := Vector2i(int(floor((p.x + WorldLayout.HALF) / Scatter.CELL)), int(floor((p.z + WorldLayout.HALF) / Scatter.CELL)))
	var want := {}
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			want[c + Vector2i(dx, dz)] = true
	for k in _cells.keys():
		if not want.has(k):
			_cells[k].queue_free()
			_cells.erase(k)
	for k in want:
		if not _cells.has(k) and flora.solids.has(k):
			_cells[k] = _make_cell(flora.solids[k])

func _make_cell(list: Array) -> StaticBody3D:
	var body := StaticBody3D.new()
	add_child(body)
	for s: Array in list:
		var shape := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = float(s[1])
		cyl.height = 4.0
		shape.shape = cyl
		shape.position = (s[0] as Vector3) + Vector3(0, 1.6, 0)
		body.add_child(shape)
	return body

func cell_count() -> int:
	return _cells.size()
