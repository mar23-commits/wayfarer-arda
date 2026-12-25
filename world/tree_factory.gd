## Builds tree meshes in code: tapered, textured trunks and limbs, with sprays of leaves rooted on
## the limbs, from saplings to old trees. Kinds suit Bree-land and the Chetwood: oak, ash and Scots pine.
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
	m.metallic_specular = 0.2   # earth, stone, wood and thatch do not glare against the sun
	m.albedo_color = Color(0.62, 0.53, 0.44) if not pine else Color(0.9, 0.72, 0.6)   # darker than the picture: bare in winter it shows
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
	m.set_shader_parameter("leaf_a", Color(0.125, 0.205, 0.062))
	m.set_shader_parameter("leaf_b", Color(0.25, 0.325, 0.11))
	m.set_shader_parameter("hedge", 1.0)
	_hedge_mat = m
	return m

## The solid body behind the sprays (world/hedge.gd), in the same leaves and colours.
static var _hedge_body_mat: ShaderMaterial
static func hedge_body_material() -> ShaderMaterial:
	if _hedge_body_mat == null:
		_hedge_body_mat = ShaderMaterial.new()
		_hedge_body_mat.shader = load("res://shaders/hedge.gdshader")
		_hedge_body_mat.set_shader_parameter("atlas", LeafAtlas.dense())
		for k: String in ["leaf_a", "leaf_b"]:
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

## How old a tree is: a wood is full of all four (core/scatter.gd).
enum Age { SAPLING, YOUNG, GROWN, OLD }

## Under a grown tree one can walk and see: nothing hangs lower than this (metres, before scaling).
const HEADROOM := 3.2

## [height from, to, trunk radius, limbs, lowest limb (share of the height), limb length (share of
## the height), times the limbs fork, spray length] for each kind and age.
const HABIT := {
	Kind.OAK: [
		[1.8, 2.6, 0.022, 9, 0.25, 0.3, 0, 0.5],
		[5.0, 7.0, 0.11, 13, 0.25, 0.34, 1, 0.85],
		[9.5, 11.5, 0.48, 17, 0.32, 0.42, 2, 1.25],
		[12.0, 14.0, 0.8, 21, 0.27, 0.48, 2, 1.45]],
	Kind.ASH: [
		[2.0, 3.0, 0.02, 9, 0.3, 0.22, 0, 0.5],
		[6.5, 9.0, 0.1, 15, 0.28, 0.24, 1, 0.85],
		[13.0, 17.0, 0.3, 18, 0.3, 0.26, 2, 1.25],
		[17.0, 20.0, 0.45, 20, 0.33, 0.28, 2, 1.45]],
	Kind.PINE: [
		[1.2, 2.0, 0.025, 14, 0.08, 0.32, 0, 0.42],
		[5.0, 8.0, 0.1, 30, 0.12, 0.25, 0, 0.85],
		[14.0, 19.0, 0.27, 24, 0.48, 0.2, 1, 1.15],
		[18.0, 22.0, 0.4, 22, 0.6, 0.21, 1, 1.35]],
}

## Returns an ArrayMesh with two surfaces: 0 bark, 1 leaves. `detail` 1 = near, 0 = far: the same
## tree with fewer, larger sprays and no fine twigs, so nothing jumps where one gives way to the other.
## -1 = very far, and for the shadows of trees some way off: the trunk and a few great sprays.
static func build(kind: int, seed_value: int, detail: int = 1, age: int = Age.GROWN) -> ArrayMesh:
	return _draw(grow(kind, seed_value, age), kind, seed_value, detail)

## A hazel bush: a spray of leafy stems from one root, a little over a Man's height at most.
static func bush(seed_value: int) -> ArrayMesh:
	return _draw(grow_bush(seed_value), Kind.ASH, seed_value, 1)

static func grow_bush(seed_value: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var limbs: Array = []
	var sprays: Array = []
	for k in 7:
		var ang := k * 2.39996 + rng.randf_range(-0.3, 0.3)
		var out := rng.randf_range(0.25, 0.9)
		var dir := Vector3(cos(ang) * out, 1.0, sin(ang) * out).normalized()
		_limb(limbs, sprays, rng, Vector3(cos(ang), 0.0, sin(ang)) * 0.08, dir, rng.randf_range(0.9, 1.5), 0.022, 2, 1, 0.48, Kind.ASH, 0.1)
	return {"limbs": limbs, "sprays": sprays}

static func _draw(tree: Dictionary, kind: int, seed_value: int, detail: int) -> ArrayMesh:
	var way := clampi(detail, -1, 1) + 1
	var bark := SurfaceTool.new()
	bark.begin(Mesh.PRIMITIVE_TRIANGLES)
	for limb: Array in tree.limbs:
		var level: int = limb[3]
		if level > [0, 1, 9][way]:
			continue
		var sides: int = ([9, 6, 4, 3] if detail >= 1 else [5, 3] if detail == 0 else [3])[level]
		_tube(bark, limb[0], limb[1], limb[2], sides, level == 0)
	var leaves := SurfaceTool.new()
	leaves.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value + 1
	var crown := Vector3.ZERO
	for sp: Array in tree.sprays:
		crown += sp[0]
	crown /= maxi(1, tree.sprays.size())
	var far := 0.1
	for sp: Array in tree.sprays:
		far = maxf(far, crown.distance_to(sp[0]))
	crown.y -= far * 0.2
	var every: int = [14, 4, 1][way]
	var grown: float = [3.0, 1.75, 1.0][way]
	for i in tree.sprays.size():
		if i % every != 0:
			continue
		var sp: Array = tree.sprays[i]
		var out: Vector3 = (sp[0] + sp[1] * sp[2] * 0.6 - crown)
		var deep := clampf(out.length() / far, 0.0, 1.0)   # leaves inside the crown stand in its shade
		_spray(leaves, rng, sp[0], sp[1], float(sp[2]) * grown, (out.normalized() + sp[1] * 0.35).normalized(), deep)
	var mesh := MeshKit.finish(bark)
	MeshKit.finish(leaves, mesh)
	mesh.surface_set_material(0, bark_material(kind))
	mesh.surface_set_material(1, leaf_material(kind))
	return mesh

## The tree itself, before it is drawn: {limbs: [[points, radius at the foot, at the tip, level]],
## sprays: [[root, direction, length]]}. The trunk is level 0. Every spray is rooted on a limb.
static func grow(kind: int, seed_value: int, age: int) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = seed_value
	var hb: Array = HABIT[kind][age]
	var height := rng.randf_range(hb[0], hb[1])
	var radius: float = hb[2]
	var limbs: Array = []
	var sprays: Array = []
	# The trunk, slightly bent.
	var lean := Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * height * 0.05
	var trunk: Array = []
	var segs := 6
	for s in range(segs + 1):
		var t := float(s) / segs
		trunk.append(Vector3(0, height * t, 0) + lean * t * t + Vector3(rng.randf_range(-1, 1), 0, rng.randf_range(-1, 1)) * height * 0.009 * float(s > 0))
	limbs.append([trunk, radius * 1.25, radius * 0.16, 0])
	var low := HEADROOM if age >= Age.GROWN else 0.15
	var count: int = hb[3]
	for b in range(count):
		var t := lerpf(hb[4], 0.94, (b + rng.randf() * 0.8) / count)
		var ang := b * 2.39996 + rng.randf_range(-0.3, 0.3)   # golden angle spiral
		# The lowest limbs reach out, the highest climb: an old oak's lowest are nearly level.
		var high := (t - float(hb[4])) / (0.94 - float(hb[4]))
		var up := rng.randf_range(-0.05, 0.25)
		if kind != Kind.PINE:
			up = lerpf(0.12 if age == Age.OLD else 0.3, 1.5, high * high) + rng.randf_range(-0.12, 0.25) + (0.3 if kind == Kind.ASH else 0.0)
		var dir := Vector3(cos(ang), up, sin(ang)).normalized()
		# Limbs of very uneven length: a crown is never a ball.
		var length: float = height * hb[5] * (1.2 - t * 0.95 if kind == Kind.PINE else 1.05 - high * high * 0.5) * rng.randf_range(0.72, 1.15)
		_limb(limbs, sprays, rng, _along(trunk, t), dir, length, radius * lerpf(1.25, 0.16, t) * 0.45, 1, hb[6], hb[7], kind, low)
	for k in 5:   # the crown's top, up to the very tip of the trunk
		_leaf_out(sprays, rng, trunk, 1.0 - k * 0.035, Vector3(rng.randf_range(-1, 1), 1.0, rng.randf_range(-1, 1)).normalized(), hb[7], low)
	return {"limbs": limbs, "sprays": sprays}

static func _limb(limbs: Array, sprays: Array, rng: RandomNumberGenerator, base: Vector3, dir: Vector3, length: float, r: float, level: int, forks: int, spray: float, kind: int, low: float) -> void:
	var n: int = [0, 4, 3, 2][level]
	var droop := 0.03 if kind == Kind.PINE else -0.07
	var pts: Array = []
	var d := dir
	var p := base
	for s in range(n + 1):
		pts.append(p)
		d = (d + Vector3(rng.randf_range(-0.2, 0.2), droop + rng.randf_range(-0.12, 0.12), rng.randf_range(-0.2, 0.2))).normalized()
		p += d * length / n
		p.y = maxf(p.y, low + 0.1)
	limbs.append([pts, maxf(r, 0.006), maxf(r * 0.3, 0.003), level])
	var side := dir.cross(Vector3.UP).normalized()
	if side.length() < 0.1:
		side = Vector3.RIGHT
	if forks > 0:
		for k in 3:
			var t := lerpf(0.3, 0.9, (k + rng.randf()) / 3.0)
			var turn := k * 2.1 + rng.randf_range(-0.6, 0.6) + level   # all round the limb, so the crown fills out
			var fan := side * cos(turn) + side.cross(dir) * sin(turn) * (0.25 if kind == Kind.PINE else 0.9)
			var nd := (dir + fan * rng.randf_range(0.6, 1.05) + Vector3(0, 0.1, 0)).normalized()
			_limb(limbs, sprays, rng, _along(pts, t), nd, length * rng.randf_range(0.45, 0.68), r * 0.5, level + 1, forks - 1, spray, kind, low)
	# Leaves along the outer part, closest at the tip: to both sides, up and down.
	var m := clampi(int(ceil(length * (0.8 if forks == 0 else 0.45) / (spray * 0.2))), 3, 9)
	var from := 0.15 if forks == 0 else 0.6
	for k in m:
		var t := lerpf(from, 1.0, (k + 1.0) / m)
		var turn := k * 2.4 + rng.randf_range(-0.5, 0.5)
		var fan := side * cos(turn) + side.cross(dir) * sin(turn) * (0.45 if kind == Kind.PINE else 0.8)
		_leaf_out(sprays, rng, pts, t, (dir * (0.5 + 0.7 * t) + fan + Vector3(0, 0.12, 0)).normalized(), spray, low)

static func _leaf_out(sprays: Array, rng: RandomNumberGenerator, pts: Array, t: float, dir: Vector3, spray: float, low: float) -> void:
	var root := _along(pts, t)
	var size := spray * rng.randf_range(0.8, 1.2)
	if root.y + dir.y * size * 1.2 < low:   # it would hang down into one's face: it turns up instead
		dir = Vector3(dir.x, absf(dir.y), dir.z)
	sprays.append([root, dir, size])

## A spray of leaves: a card whose lower edge is held at `root` (where the picture's twig begins)
## and which reaches out along `dir`. It stirs at the tip and not at the root (COLOR.b), and is
## darker the deeper in the crown (COLOR.a).
static func _spray(st: SurfaceTool, rng: RandomNumberGenerator, root: Vector3, dir: Vector3, size: float, normal: Vector3, deep := 1.0) -> void:
	var w := dir.cross(Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1))).normalized()
	if w.length() < 0.1:
		w = dir.cross(Vector3.RIGHT if absf(dir.x) < 0.9 else Vector3.UP).normalized()
	w *= size * 0.5
	var col := Color(rng.randf(), rng.randf(), 0.0, deep)
	var q := [root - w, root + w, root + w + dir * size, root - w + dir * size]
	var uv := [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)]
	for i in [0, 1, 2, 0, 2, 3]:
		col.b = 1.0 if i > 1 else 0.0
		st.set_color(col)
		st.set_normal(normal)
		st.set_uv(uv[i])
		st.add_vertex(q[i])

static func _along(pts: Array, t: float) -> Vector3:
	var f := t * (pts.size() - 1)
	var i := clampi(int(f), 0, pts.size() - 2)
	return (pts[i] as Vector3).lerp(pts[i + 1], f - i)

static func _tube(st: SurfaceTool, pts: Array, r0: float, r1: float, sides: int, flare: bool) -> void:
	var side := Vector3.RIGHT
	var rings: Array = []
	for s in range(pts.size()):
		var t := float(s) / (pts.size() - 1)
		var fwd: Vector3
		if s < pts.size() - 1:
			fwd = ((pts[s + 1] as Vector3) - pts[s]).normalized()
		else:
			fwd = ((pts[s] as Vector3) - pts[s - 1]).normalized()
		# Each ring turns on from the one before, so no limb is twisted flat between two.
		if s == 0:
			side = fwd.cross(Vector3.FORWARD if absf(fwd.z) < 0.9 else Vector3.RIGHT).normalized()
		else:
			side = (side - fwd * side.dot(fwd)).normalized()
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
			for v in [a, b, c, b, d, c]:   # its outside is the side that shows
				st.set_normal(v[1])
				st.set_uv(v[2])
				st.add_vertex(v[0])

## A free card of leaves, for hedges, ivy and weeds (they lie against something); a tree's leaves are
## sprays rooted on its limbs (_spray).
static func _card(st: SurfaceTool, rng: RandomNumberGenerator, c: Vector3, size: float, outward: Vector3) -> void:
	var a := Vector3(rng.randf_range(-1, 1), rng.randf_range(-1, 1), rng.randf_range(-1, 1)).normalized()
	var b := a.cross(outward).normalized()
	if b.length() < 0.1:
		b = Vector3.RIGHT
	a = outward.cross(b).normalized()
	var h := size * 0.5
	var col := Color(rng.randf(), rng.randf(), 1.0)
	var q := [c - a * h - b * h, c + a * h - b * h, c + a * h + b * h, c - a * h + b * h]
	var uv := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]
	for i in [0, 1, 2, 0, 2, 3]:
		st.set_color(col)
		st.set_normal(outward)
		st.set_uv(uv[i])
		st.add_vertex(q[i])
