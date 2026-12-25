## Kitchen gardens: long ridges of dug earth that lie on the ground as it falls, and in them rows of
## cabbages, leeks, carrots and beans on their poles, or earth new turned. The plants are small meshes
## made in code, drawn many at once and only near by.
class_name Crops
extends RefCounted

const KINDS := ["cabbage", "leek", "carrot", "cabbage", "bean", "bare"]
const APART := {"cabbage": 0.46, "leek": 0.2, "carrot": 0.24, "bean": 0.62, "kale": 0.5, "onion": 0.2, "herb": 0.34, "flower": 0.3}
const ROWS := {"cabbage": 2, "leek": 3, "carrot": 3, "bean": 1, "kale": 2, "onion": 3, "herb": 2, "flower": 2}
const RIDGE := 0.15            # how high the earth is heaped
const SLICE := 0.6
const SEEN := 90.0

static var _meshes := {}

## Lays out beds ({pos, size, facing}) under `parent`; `earth` is the ground's own dug-earth material.
static func lay(parent: Node3D, hm: HeightMap, beds: Array, earth: Material, earth_seen: float, rng: RandomNumberGenerator) -> void:
	if beds.is_empty():
		return
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plants := {}        # kind -> [Transform3D]
	var middle := Vector3.ZERO
	for b: Dictionary in beds:
		middle += Vector3(b.pos.x, hm.height(b.pos.x, b.pos.y), b.pos.y) / beds.size()
	for b: Dictionary in beds:
		var fwd := Vector2(sin(b.facing), cos(b.facing))
		var side := Vector2(fwd.y, -fwd.x)
		var half: float = b.size.x * 0.5
		var long: float = b.size.y
		_ridge(st, hm, b.pos, fwd, side, half, long)
		var kind: String = b.get("crop", KINDS[rng.randi() % KINDS.size()])
		if kind == "bare":
			continue
		if not plants.has(kind):
			plants[kind] = []
		var n := int((long - 0.4) / float(APART[kind]))
		for r in int(ROWS[kind]):
			var x: float = (r - (int(ROWS[kind]) - 1) * 0.5) * half * 2.0 / (float(ROWS[kind]) + 0.35)
			for i in n:
				if rng.randf() < 0.07:
					continue        # one was eaten
				var p: Vector2 = b.pos + side * (x + rng.randf_range(-0.03, 0.03)) + fwd * ((i + 0.5) / n - 0.5) * (long - 0.4)
				var size := rng.randf_range(0.75, 1.15)
				plants[kind].append(Transform3D(Basis(Vector3.UP, rng.randf() * TAU).scaled(Vector3.ONE * size), Vector3(p.x, hm.height(p.x, p.y) + RIDGE * 0.85, p.y) - middle))
	var ground := MeshInstance3D.new()
	ground.mesh = MeshKit.finish(st)
	ground.mesh.surface_set_material(0, earth)
	ground.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	ground.visibility_range_end = earth_seen
	parent.add_child(ground)
	for kind: String in plants:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = mesh(kind)
		mm.instance_count = plants[kind].size()
		for i in plants[kind].size():
			mm.set_instance_transform(i, plants[kind][i])
		var mi := MultiMeshInstance3D.new()
		mi.multimesh = mm
		mi.position = middle
		mi.visibility_range_end = SEEN + 40.0
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF if kind == "carrot" else GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		parent.add_child(mi)

## A ridge with a rounded top, each slice on the ground where it is.
static func _ridge(st: SurfaceTool, hm: HeightMap, pos: Vector2, fwd: Vector2, side: Vector2, half: float, long: float) -> void:
	var shape := [[-1.12, -0.12], [-0.86, 0.6], [-0.45, 1.0], [0.45, 0.96], [0.86, 0.62], [1.12, -0.12]]
	var n := maxi(2, int(long / SLICE))
	var rings: Array = []
	for i in n + 1:
		var end := 0.0 if i == 0 or i == n else 1.0
		var ring: Array = []
		for s: Array in shape:
			var p := pos + fwd * (float(i) / n - 0.5) * long + side * float(s[0]) * half
			ring.append(Vector3(p.x, hm.height(p.x, p.y) + (float(s[1]) * RIDGE if end > 0.0 else -0.04), p.y))
		rings.append(ring)
	for i in n:
		for j in shape.size() - 1:
			var a: Vector3 = rings[i][j]
			var b: Vector3 = rings[i][j + 1]
			var c: Vector3 = rings[i + 1][j + 1]
			var d: Vector3 = rings[i + 1][j]
			var nor := (d - a).cross(b - a).normalized()
			if nor.y < 0.0:
				nor = -nor
			for v: Vector3 in [a, b, c, a, c, d]:
				st.set_normal(nor)
				st.set_uv(Vector2(v.x, v.z) * 0.6)
				st.add_vertex(v)

static func mesh(kind: String) -> ArrayMesh:
	if _meshes.has(kind):
		return _meshes[kind]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	match kind:
		"cabbage":
			# A tight pale head, wrapped in leaves that open out round it, wide and ruffled at the rim.
			_heart(st, Vector3(0, 0.1, 0), 0.088, Color(0.4, 0.52, 0.29))
			for ring in 2:
				var n: int = [6, 5][ring]
				for i in n:
					var a := TAU * (i + ring * 0.5) / n + rng.randf_range(-0.15, 0.15)
					_broad_leaf(st, a, [0.25, 0.165][ring] * rng.randf_range(0.88, 1.1), [0.07, 0.16][ring] * rng.randf_range(0.85, 1.15), [0.125, 0.105][ring],
						[Color(0.2, 0.32, 0.22), Color(0.3, 0.43, 0.27)][ring], rng.randf() * TAU)
		"leek":
			for i in 7:
				var a := TAU * i / 7.0 + rng.randf_range(-0.3, 0.3)
				var out := Vector3(cos(a), 0, sin(a))
				var h := rng.randf_range(0.26, 0.42)
				_leaf(st, [Vector3.ZERO, out * 0.03 + Vector3.UP * h * 0.6, out * 0.1 + Vector3.UP * h, out * 0.19 + Vector3.UP * h * 0.86], [0.014, 0.017, 0.013, 0.002], Color(0.27, 0.4, 0.27))
		"kale":          # tall and curled, blue-green
			for i in 15:
				var a := TAU * i * 0.382 + rng.randf_range(-0.2, 0.2)
				var out := Vector3(cos(a), 0, sin(a))
				var h := 0.1 + 0.027 * i
				var r := lerpf(0.2, 0.09, i / 15.0)
				_leaf(st, [Vector3.UP * h * 0.7, out * r * 0.6 + Vector3.UP * (h + 0.05), out * r + Vector3.UP * (h + 0.07), out * r * 1.4 + Vector3.UP * (h - 0.01)], [0.012, 0.05, 0.075, 0.03], Color(0.17, 0.27, 0.2).lerp(Color(0.33, 0.44, 0.3), i / 15.0))
		"onion":
			for i in 5:
				var a := TAU * i / 5.0 + rng.randf_range(-0.4, 0.4)
				var out := Vector3(cos(a), 0, sin(a))
				var h := rng.randf_range(0.2, 0.34)
				_leaf(st, [Vector3.ZERO, out * 0.02 + Vector3.UP * h * 0.55, out * 0.06 + Vector3.UP * h, out * 0.16 + Vector3.UP * h * 0.72], [0.008, 0.009, 0.007, 0.002], Color(0.38, 0.46, 0.24))
		"herb":          # sage, thyme and mint in cushions
			for i in 22:
				var a := TAU * i * 0.382
				var out := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.4, 1.0)
				var h := rng.randf_range(0.12, 0.3)
				_leaf(st, [Vector3.ZERO, out * 0.07 + Vector3.UP * h * 0.6, out * 0.12 + Vector3.UP * h, out * 0.17 + Vector3.UP * h * 0.95], [0.004, 0.022, 0.026, 0.004], Color(0.33, 0.41, 0.27).lerp(Color(0.46, 0.5, 0.4), rng.randf()))
		"flower":        # marigolds and daisies, that the bees come to
			for i in 9:
				var a := TAU * i * 0.382 + rng.randf()
				var out := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.3, 1.0)
				var h := rng.randf_range(0.2, 0.42)
				var top := out * 0.11 + Vector3.UP * h
				_leaf(st, [Vector3.ZERO, out * 0.05 + Vector3.UP * h * 0.4, out * 0.09 + Vector3.UP * h * 0.8, top], [0.02, 0.026, 0.012, 0.003], Color(0.28, 0.4, 0.2))
				var petal: Color = [Color(0.75, 0.42, 0.08), Color(0.78, 0.74, 0.64), Color(0.72, 0.56, 0.14)][i % 3]
				for k in 6:
					var o := Vector3(cos(TAU * k / 6.0), 0.12, sin(TAU * k / 6.0))
					_leaf(st, [top, top + o * 0.018, top + o * 0.032, top + o * 0.04], [0.006, 0.013, 0.013, 0.004], petal)
		"carrot":
			for i in 11:
				var a := TAU * i / 11.0 + rng.randf_range(-0.3, 0.3)
				var out := Vector3(cos(a), 0, sin(a))
				var h := rng.randf_range(0.16, 0.27)
				_leaf(st, [Vector3.ZERO, out * 0.04 + Vector3.UP * h * 0.7, out * 0.09 + Vector3.UP * h, out * 0.15 + Vector3.UP * h * 0.9], [0.004, 0.012, 0.035, 0.008], Color(0.3, 0.46, 0.18))
		"bean":
			for k in 3:
				var a := TAU * k / 3.0
				var foot := Vector3(cos(a), 0, sin(a)) * 0.24
				var top := Vector3(0, 1.75, 0) - foot * 0.25
				_leaf(st, [foot, foot.lerp(top, 0.33), foot.lerp(top, 0.66), top], [0.011, 0.01, 0.009, 0.008], Color(0.42, 0.33, 0.22))
				for i in 13:
					var at := foot.lerp(top, 0.06 + 0.068 * i)
					var out := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU)
					var s := rng.randf_range(0.07, 0.11)
					_leaf(st, [at, at + out * s * 0.8 + Vector3.UP * 0.02, at + out * s * 1.5 - Vector3.UP * 0.02, at + out * s * 2.0 - Vector3.UP * 0.07], [0.004, s * 0.62, s * 0.5, 0.003], Color(0.26, 0.4, 0.17).lerp(Color(0.5, 0.48, 0.2), rng.randf() * 0.35))
	var out_mesh := MeshKit.finish(st)
	var m := StandardMaterial3D.new()
	m.vertex_color_use_as_albedo = true
	m.vertex_color_is_srgb = true
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.roughness = 0.75
	m.backlight_enabled = true
	m.backlight = Color(0.12, 0.16, 0.06)
	out_mesh.surface_set_material(0, m)
	_meshes[kind] = out_mesh
	return out_mesh

## A cabbage's heart: a ball a little flattened, creased where one leaf wraps over the next.
static func _heart(st: SurfaceTool, at: Vector3, r: float, c: Color) -> void:
	const ROUND := 9
	const UP := 4
	var point := func(i: int, j: int) -> Vector3:
		var a := TAU * i / ROUND
		var b := lerpf(-0.6, PI * 0.5, float(j) / UP)
		return Vector3(cos(a) * cos(b), sin(b) * 0.9, sin(a) * cos(b)) * r * (1.0 + 0.07 * sin(a * 3.0 + b * 2.4))
	for j in UP:
		for i in ROUND:
			for k: Vector2i in [Vector2i(i, j), Vector2i(i + 1, j), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i, j + 1)]:
				var v: Vector3 = point.call(k.x, k.y)
				st.set_normal(v.normalized())
				st.set_color(c.darkened(0.3 * (1.0 - float(k.y) / UP)).lightened(0.09 * float(k.x % 3)))
				st.add_vertex(at + v)

## A wide leaf from the foot of the plant, `long` out and `high` up, hollowed along its rib and wavy at the rim.
static func _broad_leaf(st: SurfaceTool, a: float, long: float, high: float, wide: float, c: Color, wave: float) -> void:
	const ALONG := 4
	const ACROSS := 4
	var out := Vector3(cos(a), 0, sin(a))
	var side := Vector3(-out.z, 0, out.x)
	var point := func(i: int, j: int) -> Vector3:
		var t := float(i) / ALONG
		var s := float(j) / ACROSS * 2.0 - 1.0
		var w: float = wide * sin(PI * (0.14 + 0.72 * t)) * (1.0 - 0.25 * t * t)
		# up beside the head, then over and down towards the tip
		var up := high * (sin(PI * 0.62 * t) / sin(PI * 0.62 * 0.8)) + absf(s) * 0.045 * t
		var rim := 0.016 * t * sin(wave + s * 5.0 + t * 7.0) * (0.3 + absf(s))
		return out * (long * (t - 0.12 * absf(s) * t)) + side * w * s + Vector3.UP * (up + rim + 0.012)
	for i in ALONG:
		for j in ACROSS:
			for k: Vector2i in [Vector2i(i, j), Vector2i(i, j + 1), Vector2i(i + 1, j + 1), Vector2i(i, j), Vector2i(i + 1, j + 1), Vector2i(i + 1, j)]:
				var here: Vector3 = point.call(k.x, k.y)
				var nor: Vector3 = ((point.call(k.x + 1, k.y) as Vector3) - point.call(k.x - 1, k.y)).cross((point.call(k.x, k.y + 1) as Vector3) - point.call(k.x, k.y - 1)).normalized()
				st.set_normal((nor if nor.y > 0.0 else -nor).lerp(Vector3.UP, 0.25).normalized())
				var rib := 1.0 - absf(float(k.y) / ACROSS * 2.0 - 1.0)
				st.set_color(c.lightened(0.16 if rib > 0.9 else 0.04 + 0.08 * float(k.x) / ALONG))
				st.add_vertex(here)

## A leaf along a line of points, so wide at each, a little lighter to its tip.
static func _leaf(st: SurfaceTool, line: Array, wide: Array, c: Color) -> void:
	for i in line.size() - 1:
		var a: Vector3 = line[i]
		var b: Vector3 = line[i + 1]
		var along := (b - a).normalized()
		var side := along.cross(Vector3.UP if absf(along.y) < 0.95 else Vector3.RIGHT).normalized()
		var nor := side.cross(along).normalized()
		if nor.y < 0.0:
			nor = -nor
		var q := [a - side * float(wide[i]), a + side * float(wide[i]), b + side * float(wide[i + 1]), b - side * float(wide[i + 1])]
		for k: int in [0, 1, 2, 0, 2, 3]:
			st.set_normal(nor.lerp(Vector3.UP, 0.4).normalized())
			st.set_color(c.lightened(0.05 + 0.1 * (i + (1 if k > 1 else 0)) / line.size()))
			st.add_vertex(q[k])
