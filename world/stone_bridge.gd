## A stone road bridge on three arches over a river, level with the Road at both ends, with low
## parapets: the Last Bridge and the Brandywine Bridge. Solid, so the hero walks over it.
class_name StoneBridge
extends RefCounted

## `west` and `east` are the deck's ends on the ground (x, z); `deck_y` the deck's top; `level` the
## water's surface under it. Built under `parent` with the given stone materials.
static func build(parent: Node3D, west: Vector2, east: Vector2, deck_y: float, level: float, stone: Material, old_stone: Material, width := 7.0) -> void:
	var mid := (west + east) * 0.5
	var length := west.distance_to(east) + 4.0
	var yaw := -atan2(east.y - west.y, east.x - west.x)
	var along := (east - west).normalized()
	var across := Vector2(-along.y, along.x)
	var bed := level - 2.5
	var half_w := width * 0.5
	_box(parent, Vector3(mid.x, deck_y - 0.6, mid.y), Vector3(length, 1.2, width), stone, yaw)
	for s in [-1.0, 1.0]:
		var p: Vector2 = mid + across * (half_w - 0.2) * s
		_box(parent, Vector3(p.x, deck_y + 0.45, p.y), Vector3(length, 0.9, 0.5), stone, yaw)
	# Two piers in the stream and abutments on the banks.
	var span := length / 3.0
	for k in [-1.5, -0.5, 0.5, 1.5]:
		var p: Vector2 = mid + along * span * k
		var top := deck_y - 1.2
		var h := top - bed
		_box(parent, Vector3(p.x, bed + h * 0.5, p.y), Vector3(3.2, h, width + 0.4), old_stone, yaw)
	# Three segmental arches with open waterways under them: each a vault (the arch's underside)
	# and the walls on both faces filling the spandrels between the arch and the deck.
	var top := deck_y - 1.0
	var w := span - 3.2
	var rise := clampf(top - (level + 0.8), 1.5, w * 0.5)
	var big_r := (w * w * 0.25 + rise * rise) / (2.0 * rise)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in [-1.0, 0.0, 1.0]:
		var p: Vector2 = mid + along * span * k
		var steps := 16
		for i in steps:
			var u0 := -w * 0.5 + w * i / steps
			var u1 := -w * 0.5 + w * (i + 1) / steps
			var y0 := top - big_r + sqrt(maxf(0.0, big_r * big_r - u0 * u0))
			var y1 := top - big_r + sqrt(maxf(0.0, big_r * big_r - u1 * u1))
			var a0: Vector2 = p + along * u0 - across * (half_w + 0.0)
			var a1: Vector2 = p + along * u1 - across * (half_w + 0.0)
			var b0: Vector2 = p + along * u0 + across * (half_w + 0.0)
			var b1: Vector2 = p + along * u1 + across * (half_w + 0.0)
			_quad(st, Vector3(a0.x, y0, a0.y), Vector3(a1.x, y1, a1.y), Vector3(b1.x, y1, b1.y), Vector3(b0.x, y0, b0.y))
			for side in [-1.0, 1.0]:
				var c0: Vector2 = p + along * u0 + across * half_w * side
				var c1: Vector2 = p + along * u1 + across * half_w * side
				_quad(st, Vector3(c0.x, y0, c0.y), Vector3(c1.x, y1, c1.y), Vector3(c1.x, deck_y, c1.y), Vector3(c0.x, deck_y, c0.y))
	st.generate_normals()
	st.generate_tangents()
	var arches := MeshInstance3D.new()
	arches.mesh = st.commit()
	var m := (old_stone as BaseMaterial3D).duplicate() as BaseMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_triplanar = true
	arches.material_override = m
	arches.name = "BridgeArches"
	parent.add_child(arches)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in [a, b, c, a, c, d]:
		st.set_uv(Vector2(v.x + v.z, v.y) * 0.25)
		st.add_vertex(v)

static func _box(parent: Node3D, centre: Vector3, size: Vector3, mat: Material, yaw: float) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = centre
	mi.rotation.y = yaw
	parent.add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	mi.add_child(body)
