## Builds tree meshes in code: tapered, textured trunks and branches, with leaf cards at the
## branch tips. Kinds suit Bree-land and the Chetwood: oak, ash and Scots pine.
class_name TreeFactory
extends RefCounted

enum Kind { OAK, ASH, PINE }

static var _bark_broad: StandardMaterial3D
static var _bark_pine: StandardMaterial3D
static var _leaf_mats := {}

static func bark_material(kind: int) -> StandardMaterial3D:
	var pine := kind == Kind.PINE
	if pine and _bark_pine:
		return _bark_pine
	if not pine and _bark_broad:
		return _bark_broad
	var n := "pine_bark" if pine else "bark_brown_02"
	var m := StandardMaterial3D.new()
	m.albedo_texture = load("res://assets/textures/%s/%s_diff.jpg" % [n, n])
	m.normal_enabled = true
	m.normal_texture = load("res://assets/textures/%s/%s_nor.jpg" % [n, n])
	m.roughness_texture = load("res://assets/textures/%s/%s_rough.jpg" % [n, n])
	m.albedo_color = Color(0.5, 0.42, 0.34) if not pine else Color(0.8, 0.62, 0.5)   # darker: bare in winter it shows
	if pine:
		_bark_pine = m
	else:
		_bark_broad = m
	return m

static func leaf_material(kind: int) -> ShaderMaterial:
	if _leaf_mats.has(kind):
		return _leaf_mats[kind]
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/leaves.gdshader")
	m.set_shader_parameter("atlas", LeafAtlas.needles() if kind == Kind.PINE else LeafAtlas.broad())
	match kind:
		Kind.PINE:
			m.set_shader_parameter("needles", 1.0)
			m.set_shader_parameter("leaf_a", Color(0.07, 0.13, 0.06))
			m.set_shader_parameter("leaf_b", Color(0.13, 0.2, 0.08))
			m.set_shader_parameter("alpha_cut", 0.4)
		Kind.ASH:
			m.set_shader_parameter("leaf_a", Color(0.17, 0.27, 0.08))
			m.set_shader_parameter("leaf_b", Color(0.33, 0.40, 0.13))
		_:
			m.set_shader_parameter("leaf_a", Color(0.14, 0.22, 0.06))
			m.set_shader_parameter("leaf_b", Color(0.27, 0.33, 0.10))
	_leaf_mats[kind] = m
	return m

## The leaves of the Shire's hedges: broad leaves like the oaks', a little darker for the holly in
## them, and never all fallen (core/season.gd hedge_leaves; set by world/season_rig.gd). Every hedge
## built of leaf cards uses this, never leaf_material (a test holds that).
static var _hedge_mat: ShaderMaterial
static func hedge_material() -> ShaderMaterial:
	if _hedge_mat:
		return _hedge_mat
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/leaves.gdshader")
	m.set_shader_parameter("atlas", LeafAtlas.broad())
	m.set_shader_parameter("leaf_a", Color(0.15, 0.24, 0.075))
	m.set_shader_parameter("leaf_b", Color(0.3, 0.38, 0.13))
	m.set_shader_parameter("hedge", 1.0)
	_hedge_mat = m
	return m

## The solid body behind the sprays (world/hedge.gd), in the same leaves and colours.
static var _hedge_body_mat: ShaderMaterial
static func hedge_body_material() -> ShaderMaterial:
	if _hedge_body_mat == null:
		_hedge_body_mat = ShaderMaterial.new()
		_hedge_body_mat.shader = load("res://shaders/hedge.gdshader")
		for k: String in ["atlas", "leaf_a", "leaf_b"]:
			_hedge_body_mat.set_shader_parameter(k, hedge_material().get_shader_parameter(k))
	return _hedge_body_mat

static var _cut_bark: StandardMaterial3D

## Bark for felled trunks, stumps and logs (plain meshes, not TreeFactory's): the oak's bark
## textures laid on in world space, so a long trunk is not one stretched picture.
static func cut_bark_material() -> StandardMaterial3D:
	if _cut_bark:
		return _cut_bark
	var m: StandardMaterial3D = bark_material(Kind.OAK).duplicate()
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3(0.6, 0.6, 0.6)
	_cut_bark = m
	return m

## Returns an ArrayMesh with two surfaces: 0 bark, 1 leaves. `detail` 1 = near, 0 = far.
static func build(kind: int, seed_value: int, detail: int = 1) -> ArrayMesh:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var bark := SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var tips: Array = []
	var height: float
	var radius: float
	match kind:
		Kind.PINE:
			height = rng.randf_range(15.0, 22.0)
			radius = rng.randf_range(0.22, 0.32)
		Kind.ASH:
			height = rng.randf_range(13.0, 18.0)
			radius = rng.randf_range(0.25, 0.35)
		_:
			height = rng.randf_range(9.0, 12.0)
			radius = rng.randf_range(0.45, 0.6)
	var sides := 8 if detail == 1 else 5
	# Trunk, slightly bent.
	var lean := Vector3(rng.randf_range(-0.6, 0.6), 0, rng.randf_range(-0.6, 0.6))
	var trunk_pts: Array = []
	var segs := 6
	for s in range(segs + 1):
		var t := float(s) / segs
		trunk_pts.append(Vector3(0, height * t, 0) + lean * t * t + Vector3(rng.randf_range(-0.1, 0.1), 0, rng.randf_range(-0.1, 0.1)) * float(s > 0))
	_tube(bark, trunk_pts, radius * 1.25, radius * 0.18, sides, true)
	# Branches.
	var count: int
	var start: float
	match kind:
		Kind.PINE:
			count = 9
			start = 0.6
		Kind.ASH:
			count = 10
			start = 0.3
		_:
			count = 11
			start = 0.2
	for b in range(count):
		var t := lerpf(start, 0.92, (b + rng.randf() * 0.8) / count)
		var base := _along(trunk_pts, t)
		var ang := b * 2.39996 + rng.randf_range(-0.3, 0.3)   # golden angle spiral
		var up := 0.15 if kind == Kind.PINE else rng.randf_range(0.35, 0.8)
		var dir := Vector3(cos(ang), up, sin(ang)).normalized()
		var length := height * (0.38 if kind == Kind.OAK else 0.26) * (1.15 - t * (0.9 if kind == Kind.PINE else 0.5))
		_branch(bark, tips, rng, base, dir, length, radius * 0.45 * (1.1 - t), 2 if detail == 1 else 1, sides - 2, kind)
	# Crown top.
	tips.append(trunk_pts[segs])
	# Leaf cards at the tips; normals point out from the crown's centre.
	var crown_c := Vector3.ZERO
	for p in tips:
		crown_c += p
	crown_c /= max(1, tips.size())
	crown_c.y -= 1.0
	var per_tip := 8 if detail == 1 else 3
	var card := (1.6 if kind == Kind.PINE else 2.3) * (1.0 if detail == 1 else 1.6)
	for p in tips:
		for k in range(per_tip):
			var c: Vector3 = p + Vector3(rng.randf_range(-1, 1), rng.randf_range(-0.6, 0.8), rng.randf_range(-1, 1)) * card * 0.55
			_card(leaves, rng, c, card * rng.randf_range(0.8, 1.2), (c - crown_c).normalized())
	var mesh := MeshKit.finish(bark)
	MeshKit.finish(leaves, mesh)
	mesh.surface_set_material(0, bark_material(kind))
	mesh.surface_set_material(1, leaf_material(kind))
	return mesh

static func _branch(st: SurfaceTool, tips: Array, rng: RandomNumberGenerator, base: Vector3, dir: Vector3, length: float, r: float, depth: int, sides: int, kind: int) -> void:
	var pts: Array = []
	var n := 4
	var droop := 0.05 if kind == Kind.PINE else -0.08
	var d := dir
	var p := base
	for s in range(n + 1):
		pts.append(p)
		d = (d + Vector3(rng.randf_range(-0.15, 0.15), droop + rng.randf_range(-0.1, 0.1), rng.randf_range(-0.15, 0.15))).normalized()
		p += d * length / n
	_tube(st, pts, r, r * 0.25, max(3, sides), false)
	if depth <= 0 or length < 1.2:
		tips.append(pts[n])
		tips.append(pts[n - 1])
		if kind == Kind.PINE:
			tips.append(pts[n - 2])
		return
	var kids := 3 if kind != Kind.PINE else 2
	for k in range(kids):
		var t := rng.randf_range(0.45, 1.0)
		var b := _along(pts, t)
		var side := dir.cross(Vector3.UP).normalized()
		if side.length() < 0.1:
			side = Vector3.RIGHT
		var nd := (dir + side * rng.randf_range(-0.9, 0.9) + Vector3(0, rng.randf_range(0.0, 0.5), 0)).normalized()
		_branch(st, tips, rng, b, nd, length * rng.randf_range(0.45, 0.65), r * 0.55, depth - 1, sides, kind)
	tips.append(pts[n])

static func _along(pts: Array, t: float) -> Vector3:
	var f := t * (pts.size() - 1)
	var i := clampi(int(f), 0, pts.size() - 2)
	return (pts[i] as Vector3).lerp(pts[i + 1], f - i)

static func _tube(st: SurfaceTool, pts: Array, r0: float, r1: float, sides: int, flare: bool) -> void:
	var rings: Array = []
	for s in range(pts.size()):
		var t := float(s) / (pts.size() - 1)
		var fwd: Vector3
		if s < pts.size() - 1:
			fwd = ((pts[s + 1] as Vector3) - pts[s]).normalized()
		else:
			fwd = ((pts[s] as Vector3) - pts[s - 1]).normalized()
		var side := fwd.cross(Vector3.FORWARD if absf(fwd.z) < 0.9 else Vector3.RIGHT).normalized()
		var up := side.cross(fwd).normalized()
		var r := lerpf(r0, r1, t)
		if flare and s == 0:
			r *= 1.35
		var ring: Array = []
		for k in range(sides + 1):
			var a := TAU * k / sides
			var off := (side * cos(a) + up * sin(a))
			ring.append([(pts[s] as Vector3) + off * r, off, Vector2(float(k) / sides * maxf(1.0, r * 6.0), (pts[s] as Vector3).y * 0.6 + t)])
		rings.append(ring)
	for s in range(rings.size() - 1):
		for k in range(sides):
			var a: Array = rings[s][k]
			var b: Array = rings[s][k + 1]
			var c: Array = rings[s + 1][k]
			var d: Array = rings[s + 1][k + 1]
			for v in [a, c, b, b, c, d]:
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])

static func _card(st: SurfaceTool, rng: RandomNumberGenerator, c: Vector3, size: float, outward: Vector3) -> void:
	var a := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
	var b := a.cross(outward).normalized()
	if b.length() < 0.1:
		b = Vector3.RIGHT
	a = outward.cross(b).normalized()
	var h := size * 0.5
	var col := Color(rng.randf(), rng.randf(), 0.0)
	var q := [c - a * h - b * h, c + a * h - b * h, c + a * h + b * h, c - a * h + b * h]
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_color(col)
		st.set_normal(outward)
		st.set_uv(uv[i])
		st.add_vertex(q[i])
