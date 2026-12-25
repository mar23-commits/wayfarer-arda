## The furniture and household things of every inside (world/inside.gd): Poly Haven's scanned and
## modelled pieces fitted to the size the plan asks for and stained as country work would be, and
## a few of our own (beds, chests, a workbench, a cradle) made with the same kit as the things out
## of doors (world/work_things.gd). `make` gives a node standing on the floor, its front to +Z.
class_name Furniture
extends RefCounted

const OAK := Color(0.72, 0.52, 0.36)
const DARK_OAK := Color(0.5, 0.36, 0.26)

## kind: [model, stain]. Each is scaled to the plan's size on every side.
const MODELS := {
	"table": ["painted_wooden_table", Color(1.1, 0.68, 0.45)], "bench": ["WoodenTable_01", Color(0.6, 0.55, 0.5)],
	"stool": ["wooden_stool_01", Color(0.78, 0.6, 0.45)], "chair": ["painted_wooden_chair_01", Color(0.42, 0.27, 0.16)],
	"rocking_chair": ["Rockingchair_01", Color(0.9, 0.85, 0.8)], "great_bed": ["GothicBed_01", Color(1.0, 0.93, 0.82)],
	"dresser": ["painted_wooden_cabinet_02", Color(1.15, 0.8, 0.52)], "cupboard": ["painted_wooden_cabinet", Color(0.5, 0.4, 0.29)],
	"commode": ["GothicCommode_01", Color(0.9, 0.85, 0.8)], "bookcase": ["wooden_bookshelf_worn", Color(0.6, 0.46, 0.36)],
	"spinning_wheel": ["spinning_wheel_01", Color(1, 1, 1)], "barrel": ["wine_barrel_01", Color(1, 1, 1)],
	"bucket": ["wooden_bucket_01", Color(1, 1, 1)], "round_table": ["round_wooden_table_01", Color(0.9, 0.85, 0.8)],
	"wall_shelf": ["painted_wooden_shelves", Color(0.8, 0.66, 0.5)], "settle": ["painted_wooden_bench", Color(0.7, 0.6, 0.45)],
	# small things, at their own size
	"pot": ["ceramic_pot", Color(0.85, 0.75, 0.62)], "jug": ["ceramic_vase_02", Color(0.55, 0.4, 0.28)], "bowl": ["wooden_bowl_02", Color(0.85, 0.7, 0.55)],
	"trencher": ["wooden_bowl_01", Color(0.8, 0.7, 0.6)], "plate": ["carved_wooden_plate", Color(0.62, 0.46, 0.32)], "spoon": ["wooden_spoon", Color(1, 1, 1)],
	"board": ["wooden_cutting_board", Color(0.85, 0.75, 0.65)], "candlestick": ["wooden_candlestick", Color(0.9, 0.8, 0.7)],
	"tray": ["wicker_basket_01", Color(1, 1, 1)], "basket": ["wicker_basket_02", Color(0.9, 0.8, 0.7)], "cauldron": ["brass_pot_01", Color(0.8, 0.8, 0.8)],
	"pan": ["brass_pan_01", Color(0.8, 0.75, 0.7)], "lantern": ["wooden_lantern_01", Color(1, 1, 1)], "apple": ["food_apple_01", Color(1, 1, 1)],
	"pears": ["food_pears_asian_01", Color(1, 1, 1)], "onion": ["yellow_onion", Color(1, 1, 1)],
}
## Dyes of the country: madder, woad, weld, walnut, undyed, green of the two last.
const DYES := [Color(0.42, 0.17, 0.13), Color(0.2, 0.27, 0.38), Color(0.52, 0.42, 0.2), Color(0.32, 0.23, 0.17), Color(0.62, 0.56, 0.46), Color(0.25, 0.32, 0.2)]

static var _stained := {}     # [material, stain] -> material
static var _boxes := {}       # model -> its bounds
static var _own := {}

## A thing of the plan ({kind, size, turn, laid, dye}), standing on the floor at the origin.
static func make(t: Dictionary) -> Node3D:
	var kind := String(t.kind)
	var size: Vector3 = t.size
	if absf(sin(float(t.get("turn", 0.0)))) > 0.7 and not t.get("round", false):
		size = Vector3(size.z, size.y, size.x)      # (the plan's size is as it stands in the room)
	var out := Node3D.new()
	var rng := RandomNumberGenerator.new()
	rng.seed = int(t.get("laid", 1))
	if MODELS.has(kind):
		out.add_child(fitted(kind, size))
	else:
		var mi := MeshInstance3D.new()
		mi.mesh = own(kind, int(t.get("dye", 0)))
		var box := mi.mesh.get_aabb()
		var want: Dictionary = {"bed": Vector3(1.05, 0, 2.0), "chest": Vector3(0.76, 0.42, 0.42), "workbench": Vector3(1.3, 0.8, 0.6), "cradle": Vector3(0.55, 0.6, 0.85)}
		if want.has(kind):
			var s: Vector3 = want[kind]
			mi.scale = Vector3(size.x / s.x, size.x / s.x if s.y <= 0.0 else size.y / s.y, size.z / s.z)
		elif box.size.x > 0.0 and kind in ["sacks", "wood_pile"]:
			mi.scale = Vector3.ONE * minf(size.x / box.size.x, 1.0)
		out.add_child(mi)
	match kind:
		"table", "round_table":
			_lay(out, size, rng)
		"dresser":
			_on_shelves(out, size, rng, [1.16, 1.58, 1.9, 2.18], 2.57, -0.13 / 0.73)
		"bookcase":
			_on_shelves(out, size, rng, [0.1, 0.4, 0.68, 0.96, 1.28, 1.66], 2.06, 0.0)
		"cupboard", "commode":
			_top(out, size, rng)
	return out

## One of MODELS, scaled to `size` (or, with Vector3.ZERO, its own), its foot on the floor.
static func fitted(kind: String, size := Vector3.ZERO, tall := 0.0) -> Node3D:
	var name_: String = MODELS[kind][0]
	var n: Node3D = (load("res://assets/models/%s/%s.gltf" % [name_, name_]) as PackedScene).instantiate()
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		if ResourceLoader.exists(Flora.light_path(name_)):
			m.mesh = Flora.model_mesh(name_)
		for s in m.mesh.get_surface_count():
			m.set_surface_override_material(s, stained(m.mesh.surface_get_material(s), MODELS[kind][1]))
	if not _boxes.has(name_):
		_boxes[name_] = _bounds(n)
	var box: AABB = _boxes[name_]
	var hold := Node3D.new()
	var s := Vector3.ONE * (tall / box.size.y if tall > 0.0 else 1.0)
	if size != Vector3.ZERO:
		s = size / box.size
	n.transform = Transform3D(Basis.from_scale(s), Vector3(-box.get_center().x, -box.position.y, -box.get_center().z) * s) * n.transform
	hold.add_child(n)
	return hold

static func _bounds(n: Node3D) -> AABB:
	var box := AABB()
	var first := true
	for m: MeshInstance3D in n.find_children("*", "MeshInstance3D", true, false):
		var t := Transform3D()
		var q: Node = m
		while q is Node3D:
			t = (q as Node3D).transform * t
			q = q.get_parent()
		var b := t * m.mesh.get_aabb()
		box = b if first else box.merge(b)
		first = false
	return box

static func stained(m: Material, stain: Color) -> Material:
	if not m is BaseMaterial3D or stain == Color(1, 1, 1):
		return m
	var id := [m, stain]
	if not _stained.has(id):
		var out := m.duplicate() as BaseMaterial3D
		out.albedo_color = (m as BaseMaterial3D).albedo_color * stain
		_stained[id] = out
	return _stained[id]

# ---- what stands on things ----------------------------------------------------------------------

static func _place(on: Node3D, kind: String, at: Vector3, turn := 0.0, tall := 0.0) -> Node3D:
	var n := fitted(kind, Vector3.ZERO, tall)
	n.position = at
	n.rotation.y = turn
	on.add_child(n)
	return n

static func _thing(on: Node3D, kind: String, at: Vector3, turn := 0.0) -> void:
	var n := MeshInstance3D.new()
	n.mesh = WorkThings.mesh(kind) if kind == "mug" else own(kind)
	n.position = at
	n.rotation.y = turn
	on.add_child(n)

## A table laid: a plate or a bowl before each seat, a loaf on its board, a jug, a candle, fruit.
static func _lay(on: Node3D, size: Vector3, rng: RandomNumberGenerator) -> void:
	var y := size.y
	for side: float in [-1.0, 1.0]:
		for e: float in [-0.27, 0.27]:
			var at := Vector3(size.x * e + rng.randf_range(-0.04, 0.04), y, side * size.z * 0.3)
			match rng.randi() % 4:
				0:
					_place(on, "plate", at, rng.randf() * TAU)
					_place(on, "spoon", at + Vector3(0.18, 0, 0), rng.randf_range(-0.3, 0.3))
				1:
					_place(on, "bowl", at, rng.randf() * TAU)
					_place(on, "spoon", at + Vector3(0.13, 0, 0.0), rng.randf_range(-0.4, 0.4))
				2:
					_thing(on, "mug", at + Vector3(0, 0.07, 0), rng.randf() * TAU)
	var mid := rng.randf_range(-0.05, 0.05)
	_place(on, "candlestick", Vector3(mid, y, 0.0), rng.randf() * TAU)
	_flame(on, Vector3(mid, y + 0.235, 0.0))
	_place(on, "board", Vector3(mid - 0.32, y, 0.02), rng.randf_range(-0.3, 0.3))
	_thing(on, "loaf", Vector3(mid - 0.34, y + 0.035, 0.02), rng.randf_range(-0.5, 0.5))
	if rng.randf() < 0.6:
		_place(on, "jug", Vector3(mid + 0.24, y, -0.05), rng.randf() * TAU, 0.24)
	else:
		_place(on, "trencher", Vector3(mid + 0.28, y, 0.0), rng.randf() * TAU)
		for i in 4:
			_place(on, "apple", Vector3(mid + 0.28, y + 0.03 + (0.05 if i == 3 else 0.0), 0.0) + (Vector3(cos(i * 2.1), 0, sin(i * 2.1)) * 0.055 if i < 3 else Vector3.ZERO), rng.randf() * TAU, 0.07)

## Pots, plates, baskets and jugs along the boards of a dresser (heights of a model `native` metres tall).
static func _on_shelves(on: Node3D, size: Vector3, rng: RandomNumberGenerator, boards: Array, native: float, back: float) -> void:
	for i in boards.size():
		var room: float = ((float(boards[i + 1]) if i + 1 < boards.size() else native - 0.1) - float(boards[i])) * size.y / native - 0.05
		var x := -size.x * 0.5 + 0.17
		var y: float = float(boards[i]) * size.y / native + 0.004
		while x < size.x * 0.5 - 0.12:
			var z := size.z * back
			var pick := rng.randi() % 7
			match pick:
				0:
					_place(on, "jug", Vector3(x, y, z), rng.randf() * TAU, minf(room, rng.randf_range(0.18, 0.28)))
				1:
					for k in 3:
						_place(on, "plate", Vector3(x, y + k * 0.017, z), rng.randf() * TAU)
					x += 0.08
				2:
					_place(on, "pot", Vector3(x + 0.06, y, z), rng.randf_range(-0.3, 0.3), minf(room, 0.2))
					x += 0.14
				3:
					for k in 2:
						_place(on, "bowl", Vector3(x + k * 0.03, y + k * 0.03, z), rng.randf() * TAU)
				4:
					_thing(on, "books", Vector3(x + 0.04, y, z), 0.0)
					x += 0.12
				5:
					_thing(on, "mug", Vector3(x, y + 0.07, z), rng.randf() * TAU)
			x += rng.randf_range(0.2, 0.32)

static func _top(on: Node3D, size: Vector3, rng: RandomNumberGenerator) -> void:
	_place(on, "basket" if rng.randf() < 0.5 else "pot", Vector3(-size.x * 0.24, size.y, 0), rng.randf_range(-0.3, 0.3), 0.2)
	if rng.randf() < 0.6:
		_place(on, "jug", Vector3(size.x * 0.1, size.y, -0.05), rng.randf() * TAU, 0.27)
	_thing(on, "books", Vector3(size.x * 0.32, size.y, 0), rng.randf_range(-0.2, 0.2))

static func _flame(on: Node3D, at: Vector3) -> void:
	_thing(on, "flame", at)

# ---- our own ------------------------------------------------------------------------------------

static func own(kind: String, dye := 0) -> Mesh:
	var id := [kind, dye if kind in ["bed", "cradle"] else 0]
	if not _own.has(id):
		if kind == "sacks":
			_own[id] = WorkThings.mesh("sacks")
		else:
			var p := WorkThings.Parts.new()
			_shape(kind, p, DYES[dye % DYES.size()])
			_own[id] = p.done()
	return _own[id]

static func cloth(c: Color) -> StandardMaterial3D:
	if not _own.has(c):
		var m := StandardMaterial3D.new()
		m.albedo_texture = load("res://assets/textures/poly_wool_herringbone/poly_wool_herringbone_diff.jpg")
		m.albedo_color = c * 1.7
		m.normal_enabled = true
		m.normal_texture = load("res://assets/textures/rough_linen/rough_linen_nor.jpg")
		m.uv1_triplanar = true
		m.uv1_scale = Vector3.ONE * 3.0
		m.roughness = 1.0
		_own[c] = m
	return _own[c]

## A stuffed or folded cloth: a box with soft edges, uneven as wool and straw lie.
static func _soft(p: WorkThings.Parts, m: Material, at: Vector3, size: Vector3, seed_no: int, wrinkle := 0.012) -> void:
	const N := 14
	const RINGS := 9
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var pow_ := func(v: float, e: float) -> float: return signf(v) * pow(absf(v), e)
	for j in RINGS + 1:
		var b := -PI * 0.5 + PI * j / RINGS
		for i in N * 2:
			var a := TAU * i / (N * 2)
			var x: float = pow_.call(cos(a), 0.3) * pow_.call(cos(b), 0.4)
			var z: float = pow_.call(sin(a), 0.3) * pow_.call(cos(b), 0.4)
			var y: float = pow_.call(sin(b), 0.6)
			var w := wrinkle * (sin(x * 9.0 + z * 13.0 + seed_no) + 0.6 * sin(z * 21.0 - x * 7.0 + seed_no * 2.0)) if y > 0.0 else 0.0
			st.set_uv(Vector2(float(i) / N, float(j) / RINGS))
			st.add_vertex(at + Vector3(x * size.x * 0.5, y * size.y * 0.5 + w, z * size.z * 0.5))
	for j in RINGS:
		for i in N * 2:
			var k := (i + 1) % (N * 2)
			for v: int in [j * N * 2 + i, j * N * 2 + k, (j + 1) * N * 2 + i, j * N * 2 + k, (j + 1) * N * 2 + k, (j + 1) * N * 2 + i]:
				st.add_index(v)
	st.generate_normals()
	p.put(MeshKit.finish(st), m, Transform3D())

static func _shape(kind: String, p: WorkThings.Parts, dye: Color) -> void:
	var wood := WorkThings._mat(WorkThings.WOOD, 0.8)
	var old := WorkThings._mat(WorkThings.OLD_WOOD)
	var iron := WorkThings._mat(WorkThings.IRON, 0.5, 0.8)
	var linen := cloth(Color(0.66, 0.62, 0.54))
	match kind:
		"bed":      # a plank bed, a straw mattress in linen, a bolster, a woollen blanket turned down
			for x: float in [-0.49, 0.49]:
				p.box(old, Vector3(x, 0.3, 0), Vector3(0.05, 0.2, 1.9))
				p.box(old, Vector3(x, 0.42, -0.96), Vector3(0.08, 0.84, 0.08))
				p.box(old, Vector3(x, 0.28, 0.96), Vector3(0.08, 0.56, 0.08))
			p.box(old, Vector3(0, 0.6, -0.96), Vector3(0.92, 0.36, 0.04))
			p.box(old, Vector3(0, 0.38, 0.96), Vector3(0.92, 0.26, 0.04))
			p.box(old, Vector3(0, 0.25, 0), Vector3(0.94, 0.03, 1.88))
			_soft(p, linen, Vector3(0, 0.37, 0), Vector3(0.94, 0.24, 1.88), 1, 0.006)
			_soft(p, linen, Vector3(0, 0.52, -0.72), Vector3(0.78, 0.16, 0.36), 4)
			_soft(p, cloth(dye), Vector3(0, 0.41, 0.24), Vector3(1.0, 0.24, 1.42), 7, 0.01)
			_soft(p, linen, Vector3(0, 0.5, -0.4), Vector3(0.98, 0.08, 0.22), 9, 0.004)
		"cradle":
			for z: float in [-0.36, 0.36]:
				p.box(old, Vector3(0, 0.3, z), Vector3(0.42, 0.34, 0.03))
				p.box(old, Vector3(0, 0.05, z), Vector3(0.52, 0.06, 0.04))
			for x: float in [-0.2, 0.2]:
				p.box(old, Vector3(x, 0.27, 0), Vector3(0.025, 0.26, 0.72), Vector3(0, 0, -8.0 * signf(x)))
			p.box(old, Vector3(0, 0.55, -0.26), Vector3(0.42, 0.025, 0.22))
			_soft(p, linen, Vector3(0, 0.27, 0), Vector3(0.36, 0.16, 0.68), 2)
			_soft(p, cloth(dye), Vector3(0, 0.33, 0.12), Vector3(0.37, 0.12, 0.44), 5)
		"chest":      # planks, iron bands and a hasp, the lid a little domed
			p.box(wood, Vector3(0, 0.17, 0), Vector3(0.76, 0.3, 0.42))
			p.box(wood, Vector3(0, 0.345, 0), Vector3(0.78, 0.05, 0.44))
			p.box(wood, Vector3(0, 0.385, 0), Vector3(0.77, 0.035, 0.36))
			p.box(wood, Vector3(0, 0.41, 0), Vector3(0.76, 0.02, 0.24))
			for x: float in [-0.27, 0.27]:
				p.box(iron, Vector3(x, 0.17, 0), Vector3(0.05, 0.31, 0.436))
				p.box(iron, Vector3(x, 0.35, 0), Vector3(0.05, 0.056, 0.452))
				p.box(iron, Vector3(x, 0.392, 0), Vector3(0.05, 0.04, 0.37))
				p.box(iron, Vector3(x, 0.416, 0), Vector3(0.05, 0.02, 0.25))
			p.box(iron, Vector3(0, 0.29, 0.216), Vector3(0.07, 0.11, 0.014))
			for x: float in [-0.34, 0.34]:
				p.box(wood, Vector3(x, 0.015, 0), Vector3(0.07, 0.03, 0.4))
		"workbench":      # a thick top on splayed legs, a vice, a mallet, chisels, shavings
			p.box(wood, Vector3(0, 0.76, 0), Vector3(1.3, 0.08, 0.56))
			for x: float in [-0.52, 0.52]:
				for z: float in [-0.2, 0.2]:
					p.box(old, Vector3(x, 0.36, z), Vector3(0.09, 0.74, 0.09), Vector3(6.0 * signf(z), 0, 0))
				p.box(old, Vector3(x, 0.2, 0), Vector3(0.06, 0.08, 0.42))
			p.box(old, Vector3(0, 0.2, -0.1), Vector3(1.0, 0.07, 0.05))
			p.box(wood, Vector3(-0.42, 0.68, 0.31), Vector3(0.28, 0.2, 0.05))
			p.rod(iron, Vector3(-0.42, 0.66, 0.2), Vector3(-0.42, 0.66, 0.42), 0.016)
			p.rod(old, Vector3(-0.54, 0.66, 0.4), Vector3(-0.3, 0.66, 0.4), 0.01)
			p.rod(old, Vector3(0.05, 0.82, 0.1), Vector3(0.33, 0.82, 0.02), 0.014)
			p.rod(wood, Vector3(0.02, 0.84, 0.05), Vector3(0.08, 0.84, 0.17), 0.042)
			for i in 3:
				p.rod(iron, Vector3(0.3 + i * 0.07, 0.808, -0.18), Vector3(0.32 + i * 0.07, 0.808, -0.05), 0.007)
				p.rod(wood, Vector3(0.32 + i * 0.07, 0.812, -0.05), Vector3(0.335 + i * 0.07, 0.812, 0.05), 0.013)
			for i in 9:
				p.rod(WorkThings._mat(Color(0.7, 0.55, 0.36)), Vector3(-0.3 + i * 0.05, 0.81, -0.1 + 0.03 * (i % 3)), Vector3(-0.27 + i * 0.05, 0.812, -0.1 + 0.03 * (i % 4)), 0.012, 0.008, 6)
		"wood_pile":
			for r in 4:
				for i in 6 - r:
					var x := (i - (5 - r) * 0.5) * 0.125
					p.rod(WorkThings._mat(Color(0.36, 0.27, 0.19)), Vector3(x, 0.06 + r * 0.108, -0.2), Vector3(x + 0.01, 0.06 + r * 0.108, 0.2), 0.062, -1.0, 7)
					p.rod(WorkThings._mat(Color(0.62, 0.46, 0.29)), Vector3(x, 0.06 + r * 0.108, -0.204), Vector3(x + 0.01, 0.06 + r * 0.108, 0.204), 0.052, -1.0, 7)
		"broom":      # leaning in its corner, the twigs on the floor
			for i in 24:
				var a := TAU * i / 24.0
				p.rod(WorkThings._mat(WorkThings.STRAW), Vector3(cos(a) * 0.075, 0.0, sin(a) * 0.05 - 0.02), Vector3(cos(a) * 0.02, 0.4, sin(a) * 0.02), 0.004, 0.007, 4)
			p.rod(WorkThings._mat(WorkThings.LEATHER), Vector3(0, 0.36, 0), Vector3(0, 0.42, 0.004), 0.03)
			p.rod(wood, Vector3(0, 0.36, 0), Vector3(0, 1.4, 0.06), 0.014)
		"loaf":
			_soft(p, WorkThings._mat(Color(0.5, 0.3, 0.13), 0.9), Vector3(0, 0.055, 0), Vector3(0.25, 0.13, 0.15), 3, 0.004)
		"books":
			var x := 0.0
			for i in 4:
				var t: float = [0.035, 0.05, 0.03, 0.045][i]
				var h: float = [0.22, 0.25, 0.2, 0.23][i]
				p.box(WorkThings._mat([Color(0.3, 0.12, 0.08), Color(0.17, 0.2, 0.13), Color(0.32, 0.22, 0.12), Color(0.14, 0.16, 0.24)][i], 0.7), Vector3(x + t * 0.5 - 0.09, h * 0.5, 0), Vector3(t, h, 0.16), Vector3(0, 0, -7.0 if i == 3 else 0.0))
				x += t + 0.003
		"flame":
			var hot := WorkThings._mat(Color(1.0, 0.72, 0.35), 0.6, 0.0, 6.0)
			p.turned(hot, Vector3.ZERO, [Vector2(0.002, 0.0), Vector2(0.007, 0.008), Vector2(0.0075, 0.016), Vector2(0.004, 0.032), Vector2(0.0006, 0.048)], Vector3.ONE, Vector3.ZERO, 0, 8)
		"herb_bunch":      # hung by the stalks to dry
			var green := [Color(0.32, 0.36, 0.2), Color(0.42, 0.4, 0.24), Color(0.38, 0.33, 0.36)]
			for i in 26:
				var a := TAU * i * 0.382
				var r := 0.03 + 0.05 * fposmod(i * 0.37, 1.0)
				p.rod(WorkThings._mat(green[i % 3]), Vector3(cos(a) * 0.006, -0.08, sin(a) * 0.006), Vector3(cos(a) * r, -0.3 - 0.08 * fposmod(i * 0.61, 1.0), sin(a) * r), 0.003, 0.012, 4)
			p.rod(WorkThings._mat(WorkThings.STRAW), Vector3(0, 0, 0), Vector3(0, -0.1, 0), 0.006)
		"ham":
			p.rod(WorkThings._mat(WorkThings.STRAW), Vector3(0, 0, 0), Vector3(0, -0.1, 0), 0.006)
			p.turned(WorkThings._mat(Color(0.36, 0.17, 0.11), 0.6), Vector3(0, -0.46, 0), [Vector2(0.02, 0.0), Vector2(0.085, 0.03), Vector2(0.1, 0.1), Vector2(0.085, 0.19), Vector2(0.045, 0.28), Vector2(0.024, 0.34), Vector2(0.03, 0.38)], Vector3(1, 1, 0.75), Vector3(0.02, 0, 0), 4, 12)
		"onions":      # a string of them
			p.rod(WorkThings._mat(WorkThings.STRAW), Vector3(0, 0, 0), Vector3(0, -0.5, 0), 0.009)
			for i in 13:
				var a := i * 2.2
				p.turned(WorkThings._mat(Color(0.55, 0.32, 0.13), 0.5), Vector3(cos(a) * 0.04, -0.52 + i * 0.033, sin(a) * 0.04), [Vector2(0.004, 0.0), Vector2(0.026, 0.01), Vector2(0.033, 0.028), Vector2(0.022, 0.046), Vector2(0.005, 0.06)], Vector3.ONE, Vector3.ZERO, i, 8)
