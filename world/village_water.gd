## Combe's water: the brook down the dale, the mill-pond with the mill's wheel below it and the still
## mere at the dale's end; and every bridge the villages' ways cross water on (VillagePlan.bridges):
## Combe's old stone one, Hobbiton's by the mill, and plank footbridges.
class_name VillageWater
extends Node3D

var hm: HeightMap

func setup(heights: HeightMap, stone: Material, dressed: Material, wood: Material) -> void:
	hm = heights
	_surface()
	for b: Dictionary in VillagePlan.bridges():
		if b.foot:
			_footbridge(b, wood)
		else:
			_bridge(b, stone, dressed)
	for h: Dictionary in VillagePlan.houses(hm, "combe"):
		if h.kind == "mill":
			var at: Vector2 = h.pos + Vector2(float(h.size.y) * 0.5 + 1.5, 0.0)
			var over := MillWheel.RADIUS - 0.5
			MillWheel.build(self, at, Vector2.RIGHT, TerrainHeight.brook_level(at) + over, 1.5, over, false, wood)

func _surface() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var line := PackedVector2Array()
	var brook := VillagePlan.brook()
	for i in brook.size() - 1:
		var n := maxi(1, int(brook[i].distance_to(brook[i + 1]) / 3.0))
		for k in n:
			line.append(brook[i].lerp(brook[i + 1], float(k) / n))
	line.append(brook[-1])
	var pond := VillagePlan.mill_pond()
	var edge := VillagePlan.BROOK_HALF + 1.6      # a little under the banks, so no gap shows
	for i in range(1, line.size() - 1):
		var mid := (line[i] + line[i + 1]) * 0.5
		if Geometry2D.is_point_in_polygon(mid, pond) or mid.distance_to(VillagePlan.mere()) < VillagePlan.MERE_RADIUS:
			continue
		var q: Array = []
		for k: int in [i, i + 1]:
			var across := (line[mini(k + 1, line.size() - 1)] - line[k - 1]).normalized().orthogonal() * edge
			for p: Vector2 in [line[k] - across, line[k] + across]:
				q.append(Vector3(p.x, TerrainHeight.brook_level(line[k]), p.y))
		for v: int in [0, 1, 2, 1, 3, 2]:
			st.add_vertex(q[v])
	var low := -INF
	for p: Vector2 in pond:
		low = maxf(low, p.y)
	_sheet(st, pond, TerrainHeight.brook_level(Vector2(0.0, low)))
	var round_ := PackedVector2Array()
	for k in 32:
		round_.append(VillagePlan.mere() + Vector2.from_angle(TAU * k / 32) * (VillagePlan.MERE_RADIUS + 1.6))
	_sheet(st, round_, TerrainHeight.brook_level(VillagePlan.mere()) - 0.02)
	var mi := MeshInstance3D.new()
	mi.name = "CombeBrook"
	mi.mesh = MeshKit.finish(st)
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.17, 0.21, 0.19, 0.86)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.15
	m.roughness = 0.06
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	mi.material_override = m
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)

func _sheet(st: SurfaceTool, ring: PackedVector2Array, y: float) -> void:
	var tri := Geometry2D.triangulate_polygon(ring)
	for i: int in tri:
		st.add_vertex(Vector3(ring[i].x, y, ring[i].y))

const DECK_HALF := 9.0         # half the bridge's length (VillagePlan.bridges)
const ARCH_HALF := 3.7
## One low arch under a humped deck, with parapets a cart's hub high. Solid to walk over.
func _bridge(b: Dictionary, stone: Material, dressed: Material) -> void:
	var c: Vector2 = b.pos
	var dir: Vector2 = b.dir
	var xf := Transform3D(Basis(Vector3(dir.x, 0, dir.y), Vector3.UP, Vector3(-dir.y, 0, dir.x)), Vector3(c.x, 0, c.y))
	var water := _level(b)
	var ends: Array = []
	for s: float in [-1.0, 1.0]:
		var p := c + dir * s * DECK_HALF
		ends.append(hm.height(p.x, p.y) - 0.05)
	var deck := func(x: float) -> float:
		return VillagePlan.deck_height(hm, b, x)
	var under := func(x: float) -> float:
		if absf(x) < ARCH_HALF:
			return water - 0.5 + 1.75 * sqrt(1.0 - pow(x / ARCH_HALF, 2.0))
		return minf(ends[0], ends[1]) - 1.6
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var cap := SurfaceTool.new()
	cap.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wide := float(b.width) * 0.5
	var steps: Array[float] = []
	for k in 13:
		steps.append(lerpf(-DECK_HALF, -ARCH_HALF, k / 12.0))
	for k in range(1, 16):
		steps.append(-cos(PI * k / 16.0) * ARCH_HALF)
	for k in 13:
		steps.append(lerpf(ARCH_HALF, DECK_HALF, k / 12.0))
	for i in steps.size() - 1:
		var x0 := steps[i]
		var x1 := steps[i + 1]
		var mid := (x0 + x1) * 0.5
		var u0: float = under.call(x0 if absf(mid) < ARCH_HALF else mid)
		var u1: float = under.call(x1 if absf(mid) < ARCH_HALF else mid)
		var d0: float = deck.call(x0)
		var d1: float = deck.call(x1)
		_face(st, xf, [Vector3(x0, d0, -wide), Vector3(x1, d1, -wide), Vector3(x1, d1, wide), Vector3(x0, d0, wide)], Vector3.UP)
		if absf(mid) < ARCH_HALF:
			_face(st, xf, [Vector3(x0, u0, -wide), Vector3(x1, u1, -wide), Vector3(x1, u1, wide), Vector3(x0, u0, wide)], Vector3.DOWN)
		for s: float in [-1.0, 1.0]:
			var outer := s * (wide + 0.02)
			var inner := s * (wide - 0.38)
			_face(st, xf, [Vector3(x0, u0, outer), Vector3(x1, u1, outer), Vector3(x1, d1 + 0.75, outer), Vector3(x0, d0 + 0.75, outer)], Vector3(0, 0, s))
			_face(st, xf, [Vector3(x0, d0, inner), Vector3(x1, d1, inner), Vector3(x1, d1 + 0.75, inner), Vector3(x0, d0 + 0.75, inner)], Vector3(0, 0, -s))
			# The coping: dressed stones a hand wider than the wall.
			var lo := Vector3(0, 0.75, 0)
			var hi := Vector3(0, 0.9, 0)
			var a := [Vector3(x0, d0, outer + s * 0.05), Vector3(x1, d1, outer + s * 0.05), Vector3(x1, d1, inner - s * 0.05), Vector3(x0, d0, inner - s * 0.05)]
			_face(cap, xf, [a[0] + hi, a[1] + hi, a[2] + hi, a[3] + hi], Vector3.UP)
			_face(cap, xf, [a[0] + lo, a[1] + lo, a[1] + hi, a[0] + hi], Vector3(0, 0, s))
			_face(cap, xf, [a[3] + lo, a[2] + lo, a[2] + hi, a[3] + hi], Vector3(0, 0, -s))
	for e: float in [-1.0, 1.0]:      # the parapets' ends
		for s: float in [-1.0, 1.0]:
			var x := e * DECK_HALF
			var y: float = deck.call(x)
			_face(st, xf, [Vector3(x, y - 0.5, s * (wide + 0.02)), Vector3(x, y - 0.5, s * (wide - 0.38)), Vector3(x, y + 0.9, s * (wide - 0.38)), Vector3(x, y + 0.9, s * (wide + 0.02))], Vector3(e, 0, 0))
	st.generate_tangents()
	cap.generate_tangents()
	var mesh := MeshKit.finish(st)
	MeshKit.finish(cap, mesh)
	mesh.surface_set_material(0, stone)
	mesh.surface_set_material(1, dressed)
	_stand(mesh, "%sBridge" % String(b.village).capitalize())

## The water's level under a bridge.
func _level(b: Dictionary) -> float:
	return TerrainHeight.brook_level(b.pos) if b.village == "combe" else hm.height(b.pos.x, b.pos.y) + 1.05

func _stand(mesh: ArrayMesh, title: String) -> void:
	var mi := MeshInstance3D.new()
	mi.name = title
	mi.mesh = mesh
	mi.visibility_range_end = 900.0
	add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(mesh.get_faces())
	cs.shape = shape
	body.add_child(cs)
	add_child(body)

## A footbridge: planks laid across two long beams on trestles, with a handrail on each side.
func _footbridge(b: Dictionary, wood: Material) -> void:
	var dir: Vector2 = b.dir
	var xf := Transform3D(Basis(Vector3(dir.x, 0, dir.y), Vector3.UP, Vector3(-dir.y, 0, dir.x)), Vector3(b.pos.x, 0, b.pos.y))
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half: float = b.half
	var wide: float = float(b.width) * 0.5
	var box := func(a: Vector3, size: Vector3, to := Vector3.INF) -> void:      # a beam from a to `to`, or a box round a
		var frame := Transform3D(Basis(), a)
		if to != Vector3.INF:
			frame = Transform3D(Basis(Vector3.BACK, atan2(to.y - a.y, to.x - a.x)), (a + to) * 0.5)
		var h := size * 0.5
		for n: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.UP, Vector3.DOWN, Vector3.BACK, Vector3.FORWARD]:
			var u := Vector3(n.y, n.z, n.x).abs()
			var v := n.abs().cross(u).abs()
			_face(st, xf * frame, [(n - u - v) * h, (n + u - v) * h, (n + u + v) * h, (n - u + v) * h], n)
	var planks := int(half * 2.0 / 0.3)
	for k in planks:
		var x := (k + 0.5) / planks * half * 2.0 - half
		box.call(Vector3(x, VillagePlan.deck_height(hm, b, x) - 0.04, sin(k * 7.3) * 0.04), Vector3(0.27, 0.08, wide * 2.0))
	for k in 6:
		var x0 := lerpf(-half, half, k / 6.0)
		var x1 := lerpf(-half, half, (k + 1) / 6.0)
		var y0 := VillagePlan.deck_height(hm, b, x0)
		var y1 := VillagePlan.deck_height(hm, b, x1)
		for s: float in [-1.0, 1.0]:
			var z := s * (wide - 0.08)
			box.call(Vector3(x0, y0 - 0.2, z), Vector3(x1 - x0 + 0.1, 0.24, 0.16), Vector3(x1, y1 - 0.2, z))
			box.call(Vector3(x0, y0 + 0.92, z), Vector3(x1 - x0 + 0.1, 0.08, 0.1), Vector3(x1, y1 + 0.92, z))
			var foot := xf * Vector3(x0, 0, z)
			var low := hm.height(foot.x, foot.z) - 0.3
			box.call(Vector3(x0, (low + y0 + 0.95) * 0.5, z), Vector3(0.13, y0 + 0.95 - low, 0.13))
	st.generate_tangents()
	var mesh := MeshKit.finish(st)
	mesh.surface_set_material(0, wood)
	_stand(mesh, "Footbridge")

## A four-cornered face with its normal `n` (in the bridge's frame), wound to face that way.
func _face(st: SurfaceTool, xf: Transform3D, q: Array, n: Vector3) -> void:
	var flip: bool = (q[1] - q[0]).cross(q[2] - q[0]).dot(n) > 0.0
	for i: int in ([0, 2, 1, 0, 3, 2] if flip else [0, 1, 2, 0, 2, 3]):
		var p: Vector3 = q[i]
		st.set_color(Color.WHITE)
		st.set_normal(xf.basis * n)
		st.set_uv(Vector2(p.x if absf(n.x) < 0.5 else p.z, p.z if absf(n.y) > 0.5 else -p.y) * 0.5)
		st.add_vertex(xf * p)
