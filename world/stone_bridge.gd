## A stone road bridge on arches over a river, level with the Road at both ends, with low
## parapets: the Last Bridge and the Brandywine Bridge. Solid, so the hero walks over it.
class_name StoneBridge
extends RefCounted

## `west` and `east` are the deck's ends on the ground (x, z); `deck_y` the deck's top; `level` the
## water's surface under it; `water_half` half the river's width along the deck. The arches stand
## over the water only, between abutments on the two banks; from the abutments to the ends the deck
## runs on solid approach walls over dry land, so no arch is ever half buried in a bank. Built under
## `parent` with the given stone materials.
static func build(parent: Node3D, west: Vector2, east: Vector2, deck_y: float, level: float, stone: Material, old_stone: Material, width := 7.0, water_half := 20.0) -> void:
	var mid := (west + east) * 0.5
	var length := west.distance_to(east) + 4.0
	var yaw := -atan2(east.y - west.y, east.x - west.x)
	var along := (east - west).normalized()
	var across := Vector2(-along.y, along.x)
	var bed := level - 2.5
	var half_w := width * 0.5
	var pier_t := 2.4
	# The run over the water: the river and a little of each bank, cut into arches of 8-12 m.
	var run := minf(water_half * 2.0 + 4.0, length - 2.0)
	var n := maxi(3, int(round(run / 10.0)))
	if n % 2 == 0:
		n += 1   # an odd number, so one arch stands over the middle of the stream
	var span := run / float(n)
	# The deck, with a string course along each face under it.
	_box(parent, Vector3(mid.x, deck_y - 0.6, mid.y), Vector3(length, 1.2, width), stone, yaw)
	for sd in [-1.0, 1.0]:
		var p: Vector2 = mid + across * (half_w + 0.08) * sd
		_box(parent, Vector3(p.x, deck_y - 1.15, p.y), Vector3(length, 0.22, 0.2), stone, yaw, false)
	# Parapets, each with a coping a hand wider than the wall.
	for sd in [-1.0, 1.0]:
		var p: Vector2 = mid + across * (half_w - 0.25) * sd
		_box(parent, Vector3(p.x, deck_y + 0.45, p.y), Vector3(length, 0.9, 0.5), old_stone, yaw)
		_box(parent, Vector3(p.x, deck_y + 0.96, p.y), Vector3(length + 0.2, 0.14, 0.7), stone, yaw, false)
	# Solid approach walls over the land from each abutment to the deck's end.
	var land := (length - run) * 0.5
	if land > 0.5:
		for sd in [-1.0, 1.0]:
			var p: Vector2 = mid + along * (run * 0.5 + land * 0.5) * sd
			var h := deck_y - 1.2 - (bed - 1.0)
			_box(parent, Vector3(p.x, bed - 1.0 + h * 0.5, p.y), Vector3(land, h, width), old_stone, yaw)
	# Piers between the arches (abutments at the two ends), each with a pointed cutwater on both
	# faces to part the stream.
	var top := deck_y - 1.2
	for i in n + 1:
		var u := -run * 0.5 + span * i
		var p: Vector2 = mid + along * u
		var h := top - bed
		_box(parent, Vector3(p.x, bed + h * 0.5, p.y), Vector3(pier_t, h, width + 0.4), old_stone, yaw)
		if i == 0 or i == n:
			continue
		var ch := level + 1.2 - bed
		for sd in [-1.0, 1.0]:
			var c: Vector2 = p + across * (half_w + 0.2) * sd
			var nose := pier_t / sqrt(2.0)
			_box(parent, Vector3(c.x, bed + ch * 0.5, c.y), Vector3(nose, ch, nose), old_stone, yaw + PI * 0.25, false)
			# A set-off over the cutwater: a smaller stone, stepped back.
			_box(parent, Vector3(c.x, bed + ch + 0.2, c.y), Vector3(nose * 0.7, 0.4, nose * 0.7), stone, yaw + PI * 0.25, false)
	# Segmental arches with open waterways: each a vault (the arch's underside), the walls on both
	# faces filling the spandrels between the arch and the deck, and a ring of dressed stone (the
	# voussoirs) standing a little proud of each face round the arch's edge.
	var w := span - pier_t
	var crown := deck_y - 1.0   # the crown a little up inside the deck slab, never through the Road
	var rise := clampf(crown - (level + 0.8), 1.5, w * 0.5)
	var big_r := (w * w * 0.25 + rise * rise) / (2.0 * rise)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring := SurfaceTool.new()
	ring.begin(Mesh.PRIMITIVE_TRIANGLES)
	var ring_t := 0.6
	for k in n:
		var p: Vector2 = mid + along * (-run * 0.5 + span * (k + 0.5))
		var steps := 16
		for i in steps:
			var u0 := -w * 0.5 + w * i / steps
			var u1 := -w * 0.5 + w * (i + 1) / steps
			var y0 := crown - big_r + sqrt(maxf(0.0, big_r * big_r - u0 * u0))
			var y1 := crown - big_r + sqrt(maxf(0.0, big_r * big_r - u1 * u1))
			var a0: Vector2 = p + along * u0 - across * half_w
			var a1: Vector2 = p + along * u1 - across * half_w
			var b0: Vector2 = p + along * u0 + across * half_w
			var b1: Vector2 = p + along * u1 + across * half_w
			_quad(st, Vector3(a0.x, y0, a0.y), Vector3(a1.x, y1, a1.y), Vector3(b1.x, y1, b1.y), Vector3(b0.x, y0, b0.y))
			# The ring follows the arch outward along its radius.
			var r0 := Vector2(u0, y0 - (crown - big_r)).normalized()
			var r1 := Vector2(u1, y1 - (crown - big_r)).normalized()
			for sd in [-1.0, 1.0]:
				var c0: Vector2 = p + along * u0 + across * half_w * sd
				var c1: Vector2 = p + along * u1 + across * half_w * sd
				_quad(st, Vector3(c0.x, y0, c0.y), Vector3(c1.x, y1, c1.y), Vector3(c1.x, top, c1.y), Vector3(c0.x, top, c0.y))
				var o0: Vector2 = p + along * u0 + across * (half_w + 0.1) * sd
				var o1: Vector2 = p + along * u1 + across * (half_w + 0.1) * sd
				var e0: Vector2 = o0 + along * r0.x * ring_t
				var e1: Vector2 = o1 + along * r1.x * ring_t
				_quad(ring, Vector3(o0.x, y0, o0.y), Vector3(o1.x, y1, o1.y), Vector3(e1.x, minf(y1 + r1.y * ring_t, top), e1.y), Vector3(e0.x, minf(y0 + r0.y * ring_t, top), e0.y))
				# The ring's underside, so it reads as a thickness and not a painted band.
				var i0: Vector2 = p + along * u0 + across * half_w * sd
				var i1: Vector2 = p + along * u1 + across * half_w * sd
				_quad(ring, Vector3(i0.x, y0, i0.y), Vector3(i1.x, y1, i1.y), Vector3(o1.x, y1, o1.y), Vector3(o0.x, y0, o0.y))
	_commit(parent, st, old_stone, "BridgeArches")
	_commit(parent, ring, stone, "BridgeArchRings")

static func _commit(parent: Node3D, st: SurfaceTool, mat: Material, name: String) -> void:
	st.generate_normals()
	st.generate_tangents()
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.finish(st)
	var m := (mat as BaseMaterial3D).duplicate() as BaseMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_triplanar = true
	mi.material_override = m
	mi.name = name
	parent.add_child(mi)

static func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in [a, b, c, a, c, d]:
		st.set_uv(Vector2(v.x + v.z, v.y) * 0.25)
		st.add_vertex(v)

static func _box(parent: Node3D, centre: Vector3, size: Vector3, mat: Material, yaw: float, solid := true) -> void:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = mat
	mi.position = centre
	mi.rotation.y = yaw
	parent.add_child(mi)
	if not solid:
		return
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	mi.add_child(body)
