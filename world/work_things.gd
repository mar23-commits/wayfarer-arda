## The things of daily work, made in code: what is held in the hand (hoe, broom, mug, pails...) and
## what stands where people work (an anvil, a chopping block, a stall, a bench). A tool points along
## +Y to its working end and its blade looks along +Z; a thing that stands has its front to +Z.
class_name WorkThings
extends RefCounted

const WOOD := Color(0.5, 0.37, 0.24)
const OLD_WOOD := Color(0.42, 0.35, 0.28)
const IRON := Color(0.2, 0.2, 0.21)
const STRAW := Color(0.72, 0.6, 0.36)
const LINEN := Color(0.74, 0.68, 0.56)
const LEATHER := Color(0.32, 0.2, 0.12)
const PEWTER := Color(0.42, 0.42, 0.42)

## What each move holds: [thing, where]: "grip" in the right hand as the move holds it, "hang"
## upright under a hand, "hug" before the belly, "back" over the shoulder.
const HELD := {
	"hoe": [["hoe", "grip"]], "rake": [["rake", "grip"]], "sweep": [["broom", "grip"]], "stir": [["ladle", "grip"]],
	"chop": [["axe", "grip"]], "hammer": [["hammer", "grip"]], "watch": [["staff", "grip"]],
	"sit_drink": [["mug", "grip"]], "sit_pipe": [["clay_pipe", "grip"]], "sit_fish": [["rod", "grip"]],
	"sit_read": [["book", "grip"]], "pipe": [["whistle", "grip"]], "carry_tool": [["hoe", "grip"]],
	"carry_pails": [["pail", "hang_R"], ["pail", "hang_L"]], "carry_light": [["lantern", "hang_R"]],
	"carry_basket": [["basket", "hug"]], "carry_sack": [["sack", "back"]],
}

static func put_down(p: Person) -> void:
	for n: Node in p.get_meta("held", []):
		n.queue_free()
	p.set_meta("held", [])

static func hold(p: Person, move: String, grip: Transform3D) -> void:
	put_down(p)
	var sk := p.skeleton()
	var held: Array = []
	for h: Array in HELD.get(move, []):
		var at := BoneAttachment3D.new()
		at.bone_name = {"hang_L": "LeftHand", "hug": "Hips", "back": "Spine1"}.get(h[1], "RightHand")
		sk.add_child(at)
		held.append(at)
		var thing := thing_node(h[0])
		if h[1] == "grip":
			# (tools are made to the measure of those who use them)
			thing.transform = grip * Transform3D(Basis.from_scale(Vector3.ONE * clampf(sk.get_bone_global_rest(sk.find_bone("Hips")).origin.y / 0.976, 0.6, 1.05)), Vector3.ZERO)
			at.add_child(thing)
		else:
			var up := Upright.new()
			up.who = p
			up.offset = {"hug": Vector3(0.0, 0.05, -0.3), "back": Vector3(0.15, -0.06, 0.17)}.get(h[1], Vector3(0.0, -0.08, 0.0))
			at.add_child(up)
			up.add_child(thing)
	p.set_meta("held", held)

## Keeps what hangs or is carried level, however the bone it follows is turned.
class Upright extends Node3D:
	var who: Node3D
	var offset := Vector3.ZERO     # in the person's own frame, which faces -z
	func _process(_dt: float) -> void:
		var b := who.global_transform.basis
		global_transform = Transform3D(b, (get_parent() as Node3D).global_position + b * offset)

# ---- making them -------------------------------------------------------------------------------

static var _meshes := {}
static var _mats := {}

static func thing_node(kind: String) -> Node3D:
	var n := MeshInstance3D.new()
	n.mesh = mesh(kind)
	n.name = kind
	n.visibility_range_end = seen(kind)
	n.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
	if kind in ["lantern", "lamp_post"]:
		n.add_child(lamp_light(kind == "lamp_post"))
	return n

## How far off a thing is drawn.
static func seen(kind: String) -> float:
	return 60.0 if not kind in STANDING else 90.0 if kind in HOUSEHOLD and not kind in ["lamp_post", "privy", "sty"] else 160.0

static func lamp_light(on_post: bool) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.name = "Light"
	lamp.light_color = Color(1.0, 0.72, 0.4)
	lamp.light_energy = 1.6
	lamp.omni_range = 11.0 if on_post else 9.0
	lamp.position = Vector3(0, 2.02, 0.42) if on_post else Vector3(0, -0.18, 0)
	lamp.distance_fade_enabled = true
	lamp.distance_fade_begin = 60.0
	lamp.distance_fade_length = 20.0
	return lamp

const STANDING := ["anvil", "forge", "block", "tub", "bench", "table", "stool", "stall_bread", "stall_greens", "stall_pots", "stall_cloth", "crate_apples", "logs", "washing", "cart"] + HOUSEHOLD
## What stands about by the houses (core/day_plan.gd sets it out).
const HOUSEHOLD := ["privy", "sty", "compost", "sawhorse", "trough", "hurdle", "barrel", "flowerpots", "sacks", "barrow", "skeps", "coop", "grindstone", "pumpkins", "hay", "woodstack", "lamp_post"]
## The lamps on posts are lit at dusk (world/town_life.gd): their glass is one material.
const LAMP_HOURS := [Vector2(16.8, 23.6), Vector2(5.4, 7.2)]
static var lamp_glass: StandardMaterial3D

static func lamps_lit(hour: float) -> bool:
	return LAMP_HOURS.any(func(h): return hour >= h.x and hour < h.y)

static func _mat(c: Color, rough := 0.9, metal := 0.0, glow := 0.0) -> StandardMaterial3D:
	var id := [c, rough, metal, glow]
	if not _mats.has(id):
		var m := StandardMaterial3D.new()
		m.albedo_color = c
		m.roughness = rough
		m.metallic = metal
		if c in [WOOD, OLD_WOOD]:      # planks' grain, by place, so no part needs its own mapping
			m.albedo_texture = load("res://assets/textures/oak_wood_planks/oak_wood_planks_diff.jpg")
			m.albedo_color = c * 1.9
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 0.9
		elif c == LINEN or c.s > 0.3 and metal == 0.0 and rough == 1.0:
			m.normal_enabled = true
			m.normal_texture = load("res://assets/textures/rough_linen/rough_linen_nor.jpg")
			m.uv1_triplanar = true
			m.uv1_scale = Vector3.ONE * 5.0
		if glow > 0.0:
			m.emission_enabled = true
			m.emission = c
			m.emission_energy_multiplier = glow
		_mats[id] = m
	return _mats[id]

## A thing is made of parts, each a shape with a material, gathered into one mesh.
class Parts:
	var by := {}       # material -> SurfaceTool
	static var _shades := []
	static func shades(planks: bool) -> StandardMaterial3D:
		if _shades.is_empty():
			for k in 2:
				var m := StandardMaterial3D.new()
				m.vertex_color_use_as_albedo = true
				m.vertex_color_is_srgb = true
				m.roughness = 0.9
				if k == 1:
					m.albedo_texture = load("res://assets/textures/oak_wood_planks/oak_wood_planks_diff.jpg")
					m.albedo_color = Color(1.9, 1.9, 1.9)
					m.uv1_triplanar = true
					m.uv1_scale = Vector3.ONE * 0.9
				_shades.append(m)
		return _shades[1 if planks else 0]
	static func shade_of(m: Material) -> StandardMaterial3D:
		var s := m as StandardMaterial3D
		if s == null or s.emission_enabled or s.normal_enabled or s.metallic > 0.0 or s.roughness < 0.6 or s.vertex_color_use_as_albedo:
			return null
		if s.albedo_texture == null:
			return shades(false)
		return shades(true) if s.albedo_texture.resource_path.contains("oak_wood_planks") and s.uv1_scale == Vector3.ONE * 0.9 else null
	func put(shape: Mesh, m: Material, xf: Transform3D) -> void:
		if not by.has(m):
			by[m] = SurfaceTool.new()
			(by[m] as SurfaceTool).begin(Mesh.PRIMITIVE_TRIANGLES)
		(by[m] as SurfaceTool).append_from(shape, 0, xf)
	func box(m: Material, at: Vector3, size: Vector3, turn := Vector3.ZERO) -> void:
		var b := BoxMesh.new()
		b.size = size
		put(b, m, Transform3D(Basis.from_euler(turn * (PI / 180.0)), at))
	func rod(m: Material, a: Vector3, b: Vector3, r0: float, r1 := -1.0, sides := 8) -> void:
		var c := CylinderMesh.new()
		c.bottom_radius = r0
		c.top_radius = r1 if r1 >= 0.0 else r0
		c.height = a.distance_to(b)
		c.radial_segments = sides
		c.rings = 1
		var y := (b - a).normalized()
		var x := y.cross(Vector3.FORWARD if absf(y.z) < 0.9 else Vector3.RIGHT).normalized()
		put(c, m, Transform3D(Basis(x, y, x.cross(y)), (a + b) * 0.5))
	func ball(m: Material, at: Vector3, size: Vector3, sides := 10) -> void:
		var s := SphereMesh.new()
		s.radius = 0.5
		s.height = 1.0
		s.radial_segments = sides
		s.rings = maxi(4, sides / 2)
		put(s, m, Transform3D(Basis.from_scale(size), at))
	## A round body turned from a profile of (radius, height), smooth, a little uneven, and squashed by `size`.
	func turned(m: Material, at: Vector3, profile: Array, size: Vector3, lean: Vector3, seed_no: int, sides := 16) -> void:
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var top: float = profile[-1].y
		for q: Vector2 in profile:
			for i in sides:
				var a := TAU * i / sides
				var r := q.x * (1.0 + 0.07 * sin(a * 3.0 + seed_no) + 0.04 * sin(a * 5.0 + q.y * 9.0 + seed_no * 2.0))
				st.set_uv(Vector2(float(i) / sides, q.y))
				st.add_vertex(at + Vector3(cos(a) * r, q.y, sin(a) * r) * size + lean * pow(q.y / top, 2.0))
		for k in profile.size() - 1:
			for i in sides:
				var j := (i + 1) % sides
				for v: int in [k * sides + i, k * sides + j, (k + 1) * sides + i, k * sides + j, (k + 1) * sides + j, (k + 1) * sides + i]:
					st.add_index(v)
		put(MeshKit.finish(st), m, Transform3D())
	## One surface of plain colours and one of planks, whatever their shades (each shade is in the vertex
	## colours), and one for each other material: so a yard full of things takes few draws.
	func done() -> ArrayMesh:
		var out: ArrayMesh = null
		for shared: Material in [shades(false), shades(true)]:
			var st := SurfaceTool.new()
			var some := false
			for m: Material in by.keys():
				if shade_of(m) != shared:
					continue
				var a := (by[m] as SurfaceTool).commit_to_arrays()
				var c := PackedColorArray()
				c.resize((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size())
				c.fill((m as StandardMaterial3D).albedo_color * (1.0 / 1.9 if m.albedo_texture else 1.0))
				a[Mesh.ARRAY_COLOR] = c
				var one := ArrayMesh.new()
				one.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a)
				if not some:
					st.begin(Mesh.PRIMITIVE_TRIANGLES)
				some = true
				st.append_from(one, 0, Transform3D())
				by.erase(m)
			if some:
				by[shared] = st
		for m: Material in by:
			out = MeshKit.finish(by[m], out)
			out.surface_set_material(out.get_surface_count() - 1, m)
		return out

static func mesh(kind: String) -> ArrayMesh:
	if not _meshes.has(kind):
		var p := Parts.new()
		_shape(kind, p)
		_meshes[kind] = p.done()
	return _meshes[kind]

static func _shape(kind: String, p: Parts) -> void:
	var wood := _mat(WOOD, 0.8)
	var old := _mat(OLD_WOOD)
	var iron := _mat(IRON, 0.5, 0.8)
	var straw := _mat(STRAW)
	var linen := _mat(LINEN, 1.0)
	var rng := RandomNumberGenerator.new()
	rng.seed = kind.hash()
	match kind:
		"hoe":
			p.rod(wood, Vector3(0, -0.5, 0), Vector3(0, 0.84, 0), 0.016, 0.014)
			p.rod(iron, Vector3(0, 0.8, 0), Vector3(0, 0.86, 0.04), 0.02)
			p.box(iron, Vector3(0, 0.84, 0.11), Vector3(0.17, 0.008, 0.15), Vector3(-14, 0, 0))
		"rake":
			p.rod(wood, Vector3(0, -0.5, 0), Vector3(0, 0.95, 0), 0.016, 0.014)
			p.rod(wood, Vector3(-0.26, 0.95, 0), Vector3(0.26, 0.95, 0), 0.016)
			for i in 9:
				p.rod(wood, Vector3(-0.24 + i * 0.06, 0.95, 0), Vector3(-0.24 + i * 0.06, 0.94, 0.08), 0.006, 0.004, 5)
		"broom":
			p.rod(wood, Vector3(0, -0.45, 0), Vector3(0, 0.62, 0), 0.015)
			p.rod(_mat(LEATHER), Vector3(0, 0.56, 0), Vector3(0, 0.62, 0), 0.032)
			for i in 26:
				var a := TAU * i / 26.0
				var r := 0.07 + 0.03 * rng.randf()
				p.rod(straw, Vector3(cos(a) * 0.022, 0.58, sin(a) * 0.022), Vector3(cos(a) * r, 0.98 + rng.randf() * 0.05, sin(a) * r * 0.7), 0.007, 0.003, 4)
		"ladle":
			p.rod(wood, Vector3(0, -0.1, 0), Vector3(0, 0.36, 0), 0.009, 0.011)
			p.ball(wood, Vector3(0, 0.38, 0.0), Vector3(0.07, 0.05, 0.07))
		"axe":
			p.rod(wood, Vector3(0, -0.42, 0), Vector3(0, 0.36, 0), 0.017, 0.016)
			p.box(iron, Vector3(0, 0.32, 0.03), Vector3(0.035, 0.09, 0.12))
			p.box(iron, Vector3(0, 0.32, 0.11), Vector3(0.012, 0.15, 0.07))
		"hammer":
			p.rod(wood, Vector3(0, -0.12, 0), Vector3(0, 0.22, 0), 0.015)
			p.box(iron, Vector3(0, 0.23, 0.0), Vector3(0.055, 0.055, 0.14))
		"staff":
			p.rod(wood, Vector3(0, -1.1, 0), Vector3(0, 0.72, 0), 0.019, 0.016)
			p.rod(iron, Vector3(0, 0.7, 0), Vector3(0, 0.76, 0), 0.02)
			p.rod(iron, Vector3(0, 0.76, 0), Vector3(0, 1.0, 0), 0.024, 0.002, 4)
		"mug":
			p.rod(old, Vector3(0, -0.07, 0.05), Vector3(0, 0.07, 0.05), 0.046, 0.042, 12)
			p.rod(iron, Vector3(0, -0.05, 0.05), Vector3(0, -0.035, 0.05), 0.048, 0.048, 12)
			p.rod(iron, Vector3(0, 0.035, 0.05), Vector3(0, 0.05, 0.05), 0.046, 0.046, 12)
			p.rod(linen, Vector3(0, 0.066, 0.05), Vector3(0, 0.074, 0.05), 0.038, 0.03, 12)
		"clay_pipe":
			p.rod(wood, Vector3(0, -0.12, 0), Vector3(0, 0.08, 0), 0.005)
			p.rod(wood, Vector3(0, 0.08, 0.01), Vector3(0, 0.09, -0.04), 0.012, 0.018)
		"rod":
			p.rod(wood, Vector3(0, -0.35, 0), Vector3(0, 1.3, 0), 0.014, 0.008)
			p.rod(wood, Vector3(0, 1.3, 0), Vector3(0, 2.6, 0.0), 0.008, 0.003, 5)
		"book":
			p.box(_mat(LEATHER), Vector3(0.12, 0.0, 0.02), Vector3(0.36, 0.25, 0.012))
			p.box(linen, Vector3(0.03, 0.0, 0.0), Vector3(0.16, 0.23, 0.025), Vector3(0, 8, 0))
			p.box(linen, Vector3(0.21, 0.0, 0.0), Vector3(0.16, 0.23, 0.025), Vector3(0, -8, 0))
		"whistle":
			p.rod(wood, Vector3(0, -0.2, 0), Vector3(0, 0.24, 0), 0.009, 0.012)
		"pail":
			p.rod(iron, Vector3(-0.13, -0.24, 0), Vector3(0, 0.0, 0), 0.005, 0.005, 5)
			p.rod(iron, Vector3(0.13, -0.24, 0), Vector3(0, 0.0, 0), 0.005, 0.005, 5)
			p.rod(old, Vector3(0, -0.5, 0), Vector3(0, -0.24, 0), 0.11, 0.14, 14)
			p.rod(iron, Vector3(0, -0.45, 0), Vector3(0, -0.43, 0), 0.119, 0.12, 14)
			p.rod(iron, Vector3(0, -0.31, 0), Vector3(0, -0.29, 0), 0.137, 0.138, 14)
			p.rod(_mat(Color(0.12, 0.16, 0.17), 0.05), Vector3(0, -0.245, 0), Vector3(0, -0.238, 0), 0.125, 0.125, 14)
		"lantern":
			p.rod(iron, Vector3(0, -0.08, 0), Vector3(0, 0.0, 0), 0.004, 0.004, 5)
			p.rod(iron, Vector3(0, -0.13, 0), Vector3(0, -0.08, 0), 0.075, 0.01, 6)
			p.rod(iron, Vector3(0, -0.29, 0), Vector3(0, -0.27, 0), 0.07, 0.07, 6)
			p.rod(_mat(Color(1.0, 0.75, 0.42), 0.6, 0.0, 3.0), Vector3(0, -0.27, 0), Vector3(0, -0.13, 0), 0.055, 0.055, 6)
		"basket":
			p.rod(straw, Vector3(0, -0.1, 0), Vector3(0, 0.1, 0), 0.15, 0.21, 14)
			for i in 14:
				var a := TAU * i / 14.0
				p.rod(old, Vector3(cos(a) * 0.152, -0.1, sin(a) * 0.152), Vector3(cos(a) * 0.214, 0.11, sin(a) * 0.214), 0.006, 0.006, 4)
			_heap(p, rng, Vector3(0, 0.1, 0), 0.14, 12, 0.075, [Color(0.55, 0.16, 0.08), Color(0.6, 0.5, 0.16)])
		"sack":
			# Slung over a shoulder: the mouth twisted shut in the fist before it, the bag down the back.
			var hemp := _mat(Color(0.42, 0.34, 0.23), 1.0)
			var bag := [Vector2(0.02, 0.0), Vector2(0.12, 0.015), Vector2(0.18, 0.07), Vector2(0.2, 0.17), Vector2(0.185, 0.29), Vector2(0.15, 0.4), Vector2(0.095, 0.49), Vector2(0.055, 0.55), Vector2(0.045, 0.6)]
			p.turned(hemp, Vector3(0, -0.42, 0.06), bag, Vector3(1.0, 1.0, 0.72), Vector3(0, 0, -0.11), 2)
			p.rod(hemp, Vector3(0, 0.16, -0.055), Vector3(0, 0.2, -0.15), 0.05, 0.038, 10)
			p.rod(hemp, Vector3(0, 0.2, -0.15), Vector3(0.0, 0.12, -0.31), 0.038, 0.03, 10)
			p.rod(hemp, Vector3(0, 0.12, -0.31), Vector3(0.0, 0.03, -0.35), 0.03, 0.05, 10)
		"anvil":
			p.rod(old, Vector3(0, 0, 0), Vector3(0, 0.5, 0), 0.27, 0.25, 12)
			p.box(iron, Vector3(0, 0.54, 0), Vector3(0.36, 0.08, 0.2))
			p.box(iron, Vector3(0, 0.63, 0), Vector3(0.2, 0.12, 0.13))
			p.box(iron, Vector3(0, 0.74, 0), Vector3(0.44, 0.12, 0.16))
			p.rod(iron, Vector3(0.2, 0.745, 0), Vector3(0.46, 0.77, 0), 0.055, 0.01)
			p.box(_mat(Color(1.0, 0.42, 0.12), 0.6, 0.0, 2.5), Vector3(-0.1, 0.81, 0), Vector3(0.2, 0.022, 0.03))
		"forge":
			var stone := StandardMaterial3D.new()
			stone.albedo_texture = load("res://assets/textures/stacked_stone_wall/stacked_stone_wall_diff.jpg")
			stone.normal_enabled = true
			stone.normal_texture = load("res://assets/textures/stacked_stone_wall/stacked_stone_wall_nor.jpg")
			stone.uv1_triplanar = true
			stone.uv1_scale = Vector3.ONE * 0.8
			p.box(stone, Vector3(0, 0.42, 0), Vector3(1.3, 0.84, 0.95))
			p.box(iron, Vector3(0, 0.85, 0), Vector3(1.0, 0.05, 0.7))
			for i in 30:
				p.ball(_mat(Color(1.0, 0.3, 0.06), 0.8, 0.0, 2.2) if i % 3 == 0 else _mat(Color(0.06, 0.055, 0.05)), Vector3(rng.randf_range(-0.38, 0.38), 0.89, rng.randf_range(-0.25, 0.25)), Vector3.ONE * rng.randf_range(0.07, 0.13), 6)
		"block":
			p.rod(_mat(Color(0.36, 0.27, 0.19)), Vector3(0, 0, 0), Vector3(0, 0.44, 0), 0.24, 0.23, 12)
			p.rod(_mat(Color(0.66, 0.5, 0.32)), Vector3(0, 0.44, 0), Vector3(0, 0.45, 0), 0.215, 0.215, 12)
			p.rod(_mat(Color(0.62, 0.46, 0.3)), Vector3(0, 0.45, 0), Vector3(0, 0.75, 0), 0.075, 0.07, 6)
			for i in 11:
				var a := rng.randf() * TAU
				var at := Vector3(cos(a), 0, sin(a)) * rng.randf_range(0.4, 0.85) + Vector3(0, 0.06, 0)
				var d := Vector3.RIGHT.rotated(Vector3.UP, rng.randf() * TAU) * 0.15
				p.rod(_mat(Color(0.62, 0.46, 0.3)), at - d, at + d, 0.06, 0.055, 5)
		"logs":
			for r in 4:
				for i in 7 - r:
					var x := (i - (6 - r) * 0.5) * 0.19
					p.rod(_mat(Color(0.36, 0.27, 0.19)), Vector3(x, 0.09 + r * 0.165, -0.32), Vector3(x, 0.09 + r * 0.165, 0.32), 0.09 + rng.randf() * 0.012, -1.0, 8)
					p.rod(_mat(Color(0.66, 0.5, 0.32)), Vector3(x, 0.09 + r * 0.165, -0.325), Vector3(x, 0.09 + r * 0.165, 0.325), 0.076, -1.0, 8)
		"tub":
			p.rod(old, Vector3(0, 0, 0), Vector3(0, 0.5, 0), 0.3, 0.36, 16)
			p.rod(iron, Vector3(0, 0.1, 0), Vector3(0, 0.13, 0), 0.316, 0.32, 16)
			p.rod(iron, Vector3(0, 0.38, 0), Vector3(0, 0.41, 0), 0.351, 0.355, 16)
			p.rod(_mat(Color(0.5, 0.55, 0.56), 0.1), Vector3(0, 0.49, 0), Vector3(0, 0.505, 0), 0.33, 0.33, 16)
			p.ball(linen, Vector3(0.1, 0.52, 0.04), Vector3(0.3, 0.16, 0.24))
			p.box(wood, Vector3(0, 0.6, 0.12), Vector3(0.24, 0.4, 0.025), Vector3(24, 0, 0))
		"bench":
			p.box(wood, Vector3(0, SEAT_TOP - 0.03, 0), Vector3(1.7, 0.06, 0.34))
			for x: float in [-0.68, 0.68]:
				p.box(old, Vector3(x, (SEAT_TOP - 0.06) * 0.5, 0), Vector3(0.07, SEAT_TOP - 0.06, 0.28))
			p.box(old, Vector3(0, 0.2, 0), Vector3(1.36, 0.06, 0.04))
		"stool":
			p.rod(wood, Vector3(0, SEAT_TOP - 0.05, 0), Vector3(0, SEAT_TOP, 0), 0.18, 0.18, 12)
			for i in 3:
				var a := TAU * i / 3.0
				p.rod(old, Vector3(cos(a) * 0.2, 0, sin(a) * 0.2), Vector3(cos(a) * 0.1, SEAT_TOP - 0.04, sin(a) * 0.1), 0.02)
		"table":
			for i in 4:
				p.box(wood, Vector3(0, 0.74, (i - 1.5) * 0.2), Vector3(1.9, 0.05, 0.19))
			for x: float in [-0.72, 0.72]:
				p.box(old, Vector3(x, 0.36, 0), Vector3(0.08, 0.72, 0.09))
				p.box(old, Vector3(x, 0.05, 0), Vector3(0.1, 0.09, 0.66))
				p.box(old, Vector3(x, 0.69, 0), Vector3(0.08, 0.06, 0.7))
			p.box(old, Vector3(0, 0.3, 0), Vector3(1.44, 0.1, 0.05))
			for i in 3:
				p.rod(old, Vector3(-0.5 + i * 0.5, 0.765, 0.1 - 0.2 * (i % 2)), Vector3(-0.5 + i * 0.5, 0.9, 0.1 - 0.2 * (i % 2)), 0.045, 0.042, 12)
		"crate_apples":
			for y in 3:
				for side in 2:
					p.box(old, Vector3(0, 0.06 + y * 0.12, (side * 2 - 1) * 0.2), Vector3(0.62, 0.1, 0.02))
					p.box(old, Vector3((side * 2 - 1) * 0.3, 0.06 + y * 0.12, 0), Vector3(0.02, 0.1, 0.4))
			p.box(old, Vector3(0, 0.22, 0), Vector3(0.58, 0.02, 0.38))
			_heap(p, rng, Vector3(0, 0.3, 0), 0.2, 34, 0.08, [Color(0.55, 0.14, 0.07), Color(0.6, 0.48, 0.14), Color(0.44, 0.5, 0.16)], 1.4)
		"washing":       # a line between two poles, with what hangs on it
			for x: float in [-1.5, 1.5]:
				p.rod(old, Vector3(x, 0, 0), Vector3(x * 0.98, 1.75, 0), 0.035, 0.028)
			for i in 8:
				var x0 := -1.47 + i * 0.3675
				p.rod(linen, Vector3(x0, 1.7 - 0.09 * sin(PI * i / 8.0), 0), Vector3(x0 + 0.3675, 1.7 - 0.09 * sin(PI * (i + 1) / 8.0), 0), 0.006, 0.006, 4)
			for i in 4:
				var c: Color = [LINEN, Color(0.42, 0.24, 0.2), LINEN, Color(0.28, 0.36, 0.42)][i]
				var w := rng.randf_range(0.42, 0.62)
				var long := rng.randf_range(0.6, 0.95)
				for j in 6:      # it hangs in soft folds
					p.box(_mat(c, 1.0), Vector3(-1.02 + i * 0.68 + (j - 2.5) * w / 6.0, 1.64 - long * 0.5, 0.02 * sin(j * 1.9)), Vector3(w / 5.6, long, 0.012), Vector3(0, 22.0 * cos(j * 1.9), 0))
		"cart":          # a two-wheeled handcart, its shafts on the ground
			var tip := Basis(Vector3.RIGHT, 0.16)
			for i in 5:
				p.put(_box_mesh(Vector3(0.21, 0.04, 1.7)), wood, Transform3D(tip, tip * Vector3((i - 2) * 0.22, 0.72, 0)))
			for side: float in [-1.0, 1.0]:
				p.put(_box_mesh(Vector3(0.04, 0.3, 1.7)), old, Transform3D(tip, tip * Vector3(side * 0.56, 0.9, 0)))
				p.rod(old, tip * Vector3(side * 0.4, 0.68, 0.8), tip * Vector3(side * 0.34, 0.68, 2.2), 0.035, 0.03)
				for j in 16:
					var a := TAU * j / 16.0
					var b := TAU * (j + 1) / 16.0
					p.rod(old, Vector3(side * 0.7, 0.5 + 0.47 * sin(a), -0.05 + 0.47 * cos(a)), Vector3(side * 0.7, 0.5 + 0.47 * sin(b), -0.05 + 0.47 * cos(b)), 0.035, 0.035, 5)
					if j % 2 == 0:
						p.rod(old, Vector3(side * 0.7, 0.5, -0.05), Vector3(side * 0.7, 0.5 + 0.46 * sin(a), -0.05 + 0.46 * cos(a)), 0.02, 0.018, 5)
				p.rod(iron, Vector3(side * 0.62, 0.5, -0.05), Vector3(side * 0.77, 0.5, -0.05), 0.07)
			p.put(_box_mesh(Vector3(1.12, 0.3, 0.04)), old, Transform3D(tip, tip * Vector3(0, 0.9, -0.84)))
			for i in 4:
				p.ball(linen, tip * Vector3(-0.28 + 0.52 * (i % 2), 0.94, -0.45 + 0.6 * (i / 2)), Vector3(0.5, 0.42, 0.62), 10)
		"barrel":        # a rain-butt under the eaves
			for i in 6:
				var y0 := i * 0.15
				p.rod(old, Vector3(0, y0, 0), Vector3(0, y0 + 0.15, 0), 0.27 + 0.055 * sin(PI * i / 6.0), 0.27 + 0.055 * sin(PI * (i + 1) / 6.0), 16)
			for y: float in [0.1, 0.3, 0.6, 0.8]:
				p.rod(iron, Vector3(0, y - 0.02, 0), Vector3(0, y + 0.02, 0), 0.278 + 0.055 * sin(PI * y / 0.9), -1.0, 16)
			p.rod(_mat(Color(0.1, 0.13, 0.13), 0.08), Vector3(0, 0.9, 0), Vector3(0, 0.903, 0), 0.245, 0.245, 16)
		"flowerpots":
			var clay := _mat(Color(0.5, 0.28, 0.17), 0.95)
			for i in 3:
				var at := Vector3((i - 1) * 0.42, 0, rng.randf_range(-0.06, 0.1))
				var h := [0.28, 0.36, 0.22][i] as float
				p.rod(clay, at, at + Vector3.UP * h, h * 0.42, h * 0.58, 14)
				p.rod(clay, at + Vector3.UP * (h - 0.05), at + Vector3.UP * h, h * 0.62, h * 0.64, 14)
				p.rod(_mat(Color(0.12, 0.09, 0.06)), at + Vector3.UP * h, at + Vector3.UP * (h + 0.004), h * 0.55, h * 0.55, 14)
				var leaf := _mat([Color(0.2, 0.29, 0.1), Color(0.16, 0.25, 0.11), Color(0.26, 0.32, 0.14)][i])
				var bloom := _mat([Color(0.78, 0.42, 0.08), Color(0.5, 0.34, 0.6), Color(0.72, 0.66, 0.5)][i], 0.8)
				for k in 20:
					var a := rng.randf() * TAU
					var out_by := h * rng.randf_range(0.3, 0.85)
					var tip := at + Vector3(cos(a) * out_by, h + rng.randf_range(0.08, 0.26), sin(a) * out_by)
					p.rod(leaf, at + Vector3(cos(a) * 0.04, h, sin(a) * 0.04), tip, 0.004, 0.012, 4)
					p.ball(leaf, tip.lerp(at + Vector3.UP * h, 0.3), Vector3(0.05, 0.02, 0.07), 5)
					if k % 2 == 0:
						p.ball(bloom, tip, Vector3(0.05, 0.03, 0.05), 5)
		"sacks":
			var hemp := _mat(Color(0.42, 0.34, 0.23), 1.0)
			for i in 3:      # full and slumped, the necks tied and flopped over
				var at: Vector3 = [Vector3(-0.27, 0, 0), Vector3(0.25, 0, 0.05), Vector3(0.0, 0, 0.4)][i]
				var tall: float = [0.6, 0.68, 0.46][i]
				var lean: float = [0.05, -0.04, 0.03][i]
				var bag := [Vector2(0.14, 0.0), Vector2(0.21, 0.03), Vector2(0.25, 0.12), Vector2(0.255, 0.25), Vector2(0.235, 0.4), Vector2(0.2, 0.52), Vector2(0.13, 0.6), Vector2(0.06, 0.645), Vector2(0.055, 0.66), Vector2(0.09, 0.71), Vector2(0.085, 0.76), Vector2(0.02, 0.74)]
				p.turned(hemp, at, bag, Vector3(1.0, tall / 0.68, 0.84), Vector3(lean * 2.4, 0, 0.04), i * 3 + 1)
				p.rod(_mat(Color(0.2, 0.14, 0.08)), at + Vector3(lean * 1.7, tall * 0.945, 0.03), at + Vector3(lean * 1.7, tall * 0.975, 0.03), 0.066, 0.064, 10)
		"barrow":        # a wheelbarrow with leaves in it, stood on its legs
			var tray := Basis(Vector3.RIGHT, -0.1)
			p.put(_box_mesh(Vector3(0.56, 0.03, 0.8)), wood, Transform3D(tray, Vector3(0, 0.4, 0)))
			for side: float in [-1.0, 1.0]:
				p.put(_box_mesh(Vector3(0.03, 0.26, 0.86)), old, Transform3D(tray * Basis(Vector3.BACK, -side * 0.22), Vector3(side * 0.31, 0.51, 0)))
				p.rod(old, Vector3(side * 0.12, 0.27, 0.78), Vector3(side * 0.3, 0.52, -1.05), 0.026, 0.022)
				p.rod(old, Vector3(side * 0.24, 0, -0.36), Vector3(side * 0.24, 0.42, -0.3), 0.024)
			p.put(_box_mesh(Vector3(0.6, 0.26, 0.03)), old, Transform3D(tray * Basis(Vector3.RIGHT, 0.3), Vector3(0, 0.56, 0.42)))
			for j in 14:
				var a := TAU * j / 14.0
				var b := TAU * (j + 1) / 14.0
				p.rod(old, Vector3(0, 0.22 + 0.2 * sin(a), 0.74 + 0.2 * cos(a)), Vector3(0, 0.22 + 0.2 * sin(b), 0.74 + 0.2 * cos(b)), 0.026, 0.026, 5)
				if j % 3 == 0:
					p.rod(old, Vector3(0, 0.22, 0.74), Vector3(0, 0.22 + 0.2 * sin(a), 0.74 + 0.2 * cos(a)), 0.014, 0.014, 5)
			p.rod(iron, Vector3(-0.16, 0.22, 0.74), Vector3(0.16, 0.22, 0.74), 0.018)
			for i in 90:
				var at := Vector3(rng.randf_range(-0.24, 0.24), 0.46, rng.randf_range(-0.34, 0.34))
				at.y += 0.14 * (1.0 - at.length_squared() * 1.2) * rng.randf()
				p.box(_mat([Color(0.42, 0.24, 0.08), Color(0.5, 0.34, 0.1), Color(0.3, 0.19, 0.1)][i % 3]), at, Vector3(0.08, 0.004, 0.06), Vector3(rng.randf_range(-40, 40), rng.randf() * 360.0, rng.randf_range(-40, 40)))
		"skeps":         # two straw beehives on a plank
			p.box(wood, Vector3(0, 0.44, 0), Vector3(1.3, 0.05, 0.46))
			for x: float in [-0.5, 0.5]:
				for z: float in [-0.15, 0.15]:
					p.rod(old, Vector3(x, 0, z), Vector3(x, 0.42, z), 0.035)
			for x: float in [-0.32, 0.32]:
				for i in 9:
					var u := i / 9.0
					var r := 0.21 * sqrt(1.0 - pow(u, 2.4)) + 0.015
					p.rod(_mat(STRAW.darkened(0.2 + 0.1 * (i % 2))), Vector3(x, 0.465 + i * 0.045, 0), Vector3(x, 0.515 + i * 0.045, 0), r, r * 0.97, 16)
				p.box(_mat(Color(0.05, 0.04, 0.03)), Vector3(x, 0.49, 0.215), Vector3(0.09, 0.035, 0.02))
		"coop":          # a hen-coop: a slatted box under a little roof, and its plank to walk up
			for i in 9:
				p.box(old, Vector3(-0.52 + i * 0.13, 0.52, 0.34), Vector3(0.05, 0.5, 0.02))
			p.box(old, Vector3(0, 0.52, -0.34), Vector3(1.1, 0.5, 0.025))
			for x: float in [-0.55, 0.55]:
				p.box(old, Vector3(x, 0.55, 0), Vector3(0.025, 0.58, 0.68))
				for z: float in [-0.32, 0.32]:
					p.box(old, Vector3(x, 0.4, z), Vector3(0.05, 0.8, 0.05))
			p.box(wood, Vector3(0, 0.27, 0), Vector3(1.12, 0.03, 0.7))
			for side: float in [-1.0, 1.0]:
				for i in 3:
					p.box(wood, Vector3(0, 0.98 - i * 0.085, side * (0.09 + i * 0.16)), Vector3(1.3, 0.025, 0.2), Vector3(side * 28.0, 0, 0))
			p.box(straw, Vector3(0, 0.31, 0), Vector3(1.0, 0.06, 0.6))
			p.box(wood, Vector3(0.36, 0.14, 0.66), Vector3(0.2, 0.025, 0.72), Vector3(24, 0, 0))
			for i in 5:
				p.box(old, Vector3(0.36, 0.05 + i * 0.05, 0.86 - i * 0.12), Vector3(0.2, 0.02, 0.025), Vector3(24, 0, 0))
		"privy":         # a narrow boarded closet with a lean-to roof, a gap over its door
			var grey := [_mat(Color(0.33, 0.29, 0.25)), _mat(Color(0.28, 0.24, 0.2)), _mat(Color(0.37, 0.32, 0.26))]
			for i in 7:      # upright boards, weathered each in its own way
				for x: float in [-0.5, 0.5]:
					p.box(grey[(i * 2 + int(x > 0.0)) % 3], Vector3(x, 0.98 - (i % 3) * 0.008, -0.44 + i * 0.147), Vector3(0.03 + (i % 2) * 0.012, 1.94, 0.138))
				p.box(grey[(i + 1) % 3], Vector3(-0.44 + i * 0.147, 0.9 - (i % 2) * 0.01, -0.5), Vector3(0.138, 1.8, 0.03 + (i % 2) * 0.012))
			for x: float in [-0.52, 0.52]:
				p.box(grey[1], Vector3(x, 0.5, 0), Vector3(0.05, 0.1, 1.0))
				p.box(grey[1], Vector3(x, 1.5, 0), Vector3(0.05, 0.1, 1.0))
			for x: float in [-0.43, 0.43]:
				p.box(grey[0], Vector3(x, 1.02, 0.5), Vector3(0.14, 2.04, 0.05))
			for i in 5:
				p.box(grey[(i * 2) % 3], Vector3(-0.285 + i * 0.142, 0.9, 0.51), Vector3(0.136, 1.66, 0.03))
			for y: float in [0.35, 1.4]:
				p.box(grey[0], Vector3(0, y, 0.535), Vector3(0.68, 0.09, 0.02))
			p.box(grey[0], Vector3(0, 1.98, 0.5), Vector3(0.74, 0.12, 0.05))
			p.rod(iron, Vector3(0.26, 0.95, 0.53), Vector3(0.26, 0.95, 0.58), 0.018)
			for i in 6:
				p.box(grey[i % 3], Vector3(-0.55 + i * 0.22, 2.08, 0.0), Vector3(0.215, 0.03, 1.34), Vector3(9, 0, 0))
			p.box(_mat(Color(0.3, 0.29, 0.26)), Vector3(0, 0.03, 0.72), Vector3(0.7, 0.07, 0.4))
		"sty":           # a low boarded pen, a thatched shelter across its back, mud and straw
			var hw := 1.65
			var hd := 1.95
			for y: float in [0.22, 0.46, 0.7]:
				for x: float in [-hw, hw]:
					p.box(old, Vector3(x, y, 0.0), Vector3(0.04, 0.17, hd * 2.0))
				p.box(old, Vector3(0, y, -hd), Vector3(hw * 2.0, 0.17, 0.04))
				p.box(old, Vector3(-0.95, y, hd), Vector3(hw * 2.0 - 1.9, 0.17, 0.04))
				p.box(old, Vector3(1.32, y, hd), Vector3(0.66, 0.17, 0.04))
				p.box(wood, Vector3(0.4, y, hd + 0.05), Vector3(1.2, 0.12, 0.035))
			p.box(wood, Vector3(0.4, 0.46, hd + 0.08), Vector3(1.24, 0.09, 0.03), Vector3(0, 0, 24))
			for x: float in [-hw, -0.25, 1.0, hw]:
				p.rod(old, Vector3(x, 0, hd), Vector3(x, 0.95, hd), 0.05)
			for x: float in [-hw, hw]:
				p.rod(old, Vector3(x, 0, -0.35), Vector3(x, 1.3, -0.35), 0.055)
				p.rod(old, Vector3(x, 0, -hd), Vector3(x, 0.95, -hd), 0.055)
				p.box(old, Vector3(x, 0.8, -1.15), Vector3(0.035, 0.6, 1.6))
			p.box(old, Vector3(0, 0.75, -hd), Vector3(hw * 2.0, 0.5, 0.03))
			p.box(Roofing.thatch(Roofing.NEW * 1.2, 0.9), Vector3(0, 1.21, -1.15), Vector3(hw * 2.0 + 0.4, 0.17, 1.95), Vector3(12, 0, 0))
			p.box(_mat(Color(0.17, 0.13, 0.1)), Vector3(0, 0.02, 0.7), Vector3(hw * 1.95, 0.05, 2.4))
			p.box(straw, Vector3(0, 0.05, -1.15), Vector3(hw * 1.9, 0.08, 1.45))
			for i in 26:
				var at := Vector3(rng.randf_range(-1.4, 1.4), 0.06, rng.randf_range(-0.3, 1.7))
				var way := Vector3(cos(i * 2.4), 0.1, sin(i * 2.4)) * 0.11
				p.rod(straw, at - way, at + way, 0.008, 0.005, 3)
		"compost":       # three sides of split boards, and the heap that feeds the beds
			for y: float in [0.14, 0.38, 0.62]:
				p.box(old, Vector3(0, y, -0.68), Vector3(1.8, 0.18, 0.035))
				for x: float in [-0.9, 0.9]:
					p.box(old, Vector3(x, y, -0.05), Vector3(0.035, 0.18, 1.28))
			for x: float in [-0.9, 0.9]:
				for z: float in [-0.68, 0.58]:
					p.rod(old, Vector3(x, 0, z), Vector3(x, 0.82, z), 0.045)
			for i in 7:
				p.ball(_mat([Color(0.16, 0.12, 0.08), Color(0.21, 0.16, 0.1), Color(0.25, 0.22, 0.11)][i % 3], 1.0), Vector3([0.0, -0.45, 0.42, 0.1, -0.2, 0.55, -0.6][i], [0.16, 0.1, 0.12, 0.04, 0.3, 0.0, 0.02][i], [-0.2, 0.0, -0.15, 0.4, -0.3, 0.35, 0.4][i]), Vector3(1.0, [0.9, 0.7, 0.75, 0.42, 0.6, 0.3, 0.32][i], 0.9), 12)
			for i in 40:
				var a := rng.randf() * TAU
				var at := Vector3(cos(a) * 0.7 * rng.randf(), 0.46, sin(a) * 0.45 * rng.randf() - 0.15)
				p.box(_mat([Color(0.3, 0.36, 0.16), Color(0.5, 0.42, 0.2), Color(0.36, 0.24, 0.12)][i % 3]), at, Vector3(0.1, 0.012, 0.05), Vector3(rng.randf() * 50, rng.randf() * 360, rng.randf() * 50))
		"sawhorse":      # two crossed pairs of legs, a log lying in them half sawn through
			for x: float in [-0.38, 0.38]:
				for z: float in [-1.0, 1.0]:
					p.rod(old, Vector3(x, 0, z * 0.32), Vector3(x, 0.86, -z * 0.16), 0.032)
			p.rod(old, Vector3(-0.38, 0.3, 0.2), Vector3(0.38, 0.3, 0.2), 0.02)
			p.rod(_mat(Color(0.33, 0.25, 0.18)), Vector3(-0.85, 0.71, 0), Vector3(0.75, 0.73, 0), 0.1, 0.09, 10)
			p.rod(_mat(Color(0.62, 0.47, 0.3)), Vector3(-0.853, 0.71, 0), Vector3(-0.84, 0.71, 0), 0.088, 0.088, 10)
			p.rod(_mat(Color(0.62, 0.47, 0.3)), Vector3(0.74, 0.73, 0), Vector3(0.753, 0.73, 0), 0.08, 0.08, 10)
			p.box(iron, Vector3(0.12, 0.85, 0.05), Vector3(0.004, 0.13, 0.7), Vector3(8, 0, 0))
			p.rod(wood, Vector3(0.12, 0.84, 0.38), Vector3(0.12, 0.98, 0.42), 0.018)
			for i in 14:
				var at := Vector3(rng.randf_range(-0.6, 0.6), 0.015, rng.randf_range(-0.4, 0.4))
				p.box(_mat(Color(0.66, 0.52, 0.34)), at, Vector3(0.12, 0.012, 0.07), Vector3(0, rng.randf() * 360, 0))
		"trough":        # hollowed from one log
			p.box(old, Vector3(0, 0.17, 0), Vector3(1.5, 0.06, 0.4))
			for z: float in [-0.21, 0.21]:
				p.box(old, Vector3(0, 0.29, z), Vector3(1.6, 0.26, 0.06))
			for x: float in [-0.76, 0.76]:
				p.box(old, Vector3(x, 0.27, 0), Vector3(0.07, 0.26, 0.4))
				p.box(old, Vector3(x * 0.7, 0.07, 0), Vector3(0.14, 0.14, 0.5))
			p.box(_mat(Color(0.09, 0.1, 0.09), 0.08), Vector3(0, 0.34, 0), Vector3(1.45, 0.01, 0.37))
		"hurdle":        # a length of split-hazel fence between two stakes
			for x: float in [-0.95, 0.95]:
				p.rod(old, Vector3(x, 0, 0), Vector3(x, 1.02, 0), 0.03)
			for i in 6:
				p.rod(old, Vector3(-0.98, 0.14 + i * 0.145, 0.018 * (1 if i % 2 else -1)), Vector3(0.98, 0.15 + i * 0.145, -0.018 * (1 if i % 2 else -1)), 0.017, 0.013, 5)
			for x: float in [-0.48, 0.0, 0.48]:
				p.rod(old, Vector3(x, 0.05, 0.0), Vector3(x, 0.95, 0.0), 0.018)
			p.rod(old, Vector3(-0.9, 0.15, 0.03), Vector3(0.9, 0.85, 0.03), 0.014, 0.012, 5)
		"grindstone":
			for x: float in [-0.17, 0.17]:
				for z: float in [-1.0, 1.0]:
					p.rod(old, Vector3(x, 0, z * 0.34), Vector3(x, 0.72, z * 0.05), 0.03)
				p.box(old, Vector3(x, 0.3, 0), Vector3(0.05, 0.06, 0.52))
			p.rod(_mat(Color(0.4, 0.38, 0.34)), Vector3(-0.055, 0.72, 0), Vector3(0.055, 0.72, 0), 0.31, 0.31, 28)
			p.rod(iron, Vector3(-0.2, 0.72, 0), Vector3(0.3, 0.72, 0), 0.016)
			p.rod(iron, Vector3(0.3, 0.72, 0), Vector3(0.3, 0.54, 0.02), 0.014)
			p.rod(wood, Vector3(0.28, 0.54, 0.02), Vector3(0.42, 0.54, 0.02), 0.02)
			p.box(old, Vector3(0, 0.38, 0), Vector3(0.24, 0.14, 0.5))
		"pumpkins":
			for i in 5:
				var at: Vector3 = [Vector3(-0.3, 0, 0), Vector3(0.22, 0, 0.08), Vector3(-0.02, 0, 0.36), Vector3(0.62, 0, -0.08), Vector3(-0.05, 0.24, 0.1)][i]
				var r: float = [0.2, 0.23, 0.15, 0.14, 0.13][i]
				var skin := _mat([Color(0.62, 0.3, 0.07), Color(0.66, 0.36, 0.1), Color(0.42, 0.42, 0.2), Color(0.6, 0.42, 0.16), Color(0.6, 0.28, 0.06)][i], 0.6)
				for k in 9:      # its ribs
					var a := TAU * k / 9.0
					p.ball(skin, at + Vector3(cos(a) * r * 0.5, r * 0.72, sin(a) * r * 0.5), Vector3(r * 1.05, r * 1.44, r * 1.05), 10)
				p.rod(_mat(Color(0.24, 0.24, 0.12)), at + Vector3.UP * r * 1.3, at + Vector3(0.03, r * 1.75, 0.02), 0.022, 0.014, 6)
		"hay":
			var hay := Roofing.thatch(Roofing.NEW * 2.0, 0.9)      # (fresh hay is paler than any roof)
			for i in 7:
				p.ball(hay, Vector3([0.0, -0.42, 0.45, 0.12, -0.14, 0.62, -0.62][i], [0.24, 0.12, 0.14, 0.08, 0.1, 0.02, 0.03][i], [0.0, 0.1, -0.1, 0.42, -0.4, 0.2, -0.15][i]), Vector3(1.15, [0.95, 0.66, 0.62, 0.5, 0.5, 0.3, 0.3][i], 1.0), 14)
			for i in 420:
				var a := rng.randf() * TAU
				var u := rng.randf()
				var at := Vector3(cos(a) * 1.0 * sqrt(u), 0.7 * pow(1.0 - u, 0.8) + 0.02, sin(a) * 0.85 * sqrt(u))
				var d := Vector3(cos(a) + rng.randf_range(-1, 1), rng.randf_range(-0.7, 0.4), sin(a) + rng.randf_range(-1, 1)).normalized() * 0.12
				p.rod(_mat(STRAW.darkened(0.1 + 0.12 * (i % 3))), at - d, at + d, 0.005, 0.003, 3)
			p.rod(wood, Vector3(0.3, 0.4, 0.1), Vector3(0.62, 1.55, 0.22), 0.016, 0.018)      # the fork left in it
		"woodstack":     # split logs between two posts, a plank over them against the rain
			for x: float in [-0.82, 0.82]:
				p.rod(old, Vector3(x, 0, 0), Vector3(x, 1.1, 0), 0.035)
			for r in 6:
				for i in 11 - r % 2:
					var x := (i - (10 - r % 2) * 0.5) * 0.142
					var thick := rng.randf_range(0.062, 0.076)
					var sticks := rng.randf_range(-0.03, 0.03)
					p.rod(_mat(Color(0.36, 0.27, 0.19)), Vector3(x, 0.09 + r * 0.128, -0.2 + sticks), Vector3(x, 0.09 + r * 0.128, 0.2 + sticks), thick, -1.0, 6)
					p.rod(_mat([Color(0.66, 0.5, 0.32), Color(0.58, 0.42, 0.26)][rng.randi() % 2]), Vector3(x, 0.09 + r * 0.128, -0.204 + sticks), Vector3(x, 0.09 + r * 0.128, 0.204 + sticks), thick * 0.86, -1.0, 6)
			p.box(old, Vector3(0, 0.88, 0), Vector3(1.8, 0.03, 0.56), Vector3(7, 0, 0))
		"lamp_post":     # a post with an arm, and a lantern of horn hung from it
			p.box(old, Vector3(0, 1.2, 0), Vector3(0.12, 2.4, 0.12))
			p.box(old, Vector3(0, 2.32, 0.24), Vector3(0.07, 0.08, 0.6))
			p.rod(old, Vector3(0, 1.95, 0.05), Vector3(0, 2.29, 0.36), 0.026)
			p.rod(iron, Vector3(0, 2.2, 0.42), Vector3(0, 2.29, 0.42), 0.006, -1.0, 5)
			p.rod(iron, Vector3(0, 2.12, 0.42), Vector3(0, 2.2, 0.42), 0.12, 0.015, 6)
			p.rod(iron, Vector3(0, 1.86, 0.42), Vector3(0, 1.89, 0.42), 0.105, 0.105, 6)
			if lamp_glass == null:
				lamp_glass = _mat(Color(1.0, 0.75, 0.42), 0.61, 0.0, 3.0)
			p.rod(lamp_glass, Vector3(0, 1.89, 0.42), Vector3(0, 2.12, 0.42), 0.08, 0.08, 6)
			for i in 6:
				var a := TAU * i / 6.0 + PI / 6.0
				p.rod(iron, Vector3(cos(a) * 0.092, 1.88, 0.42 + sin(a) * 0.092), Vector3(cos(a) * 0.092, 2.13, 0.42 + sin(a) * 0.092), 0.007, -1.0, 4)
		_:
			if kind.begins_with("stall_"):
				_stall(kind.trim_prefix("stall_"), p, rng)

const SEAT_TOP := DayPlan.SEAT_TOP

static func _box_mesh(size: Vector3) -> BoxMesh:
	var b := BoxMesh.new()
	b.size = size
	return b

static func _heap(p: Parts, rng: RandomNumberGenerator, at: Vector3, wide: float, count: int, size: float, colours: Array, long := 1.0) -> void:
	for i in count:
		var a := rng.randf() * TAU
		var r := sqrt(rng.randf()) * wide
		p.ball(_mat(colours[rng.randi() % colours.size()], 0.55), at + Vector3(cos(a) * r * long, (wide - r) * 0.45, sin(a) * r), Vector3.ONE * size * rng.randf_range(0.85, 1.15), 7)

## A market stall: a board on trestles under a cloth, and its wares. The seller stands behind it (-z).
static func _stall(wares: String, p: Parts, rng: RandomNumberGenerator) -> void:
	var wood := _mat(WOOD, 0.8)
	var old := _mat(OLD_WOOD)
	var linen := _mat(LINEN, 1.0)
	var cover: Color = {"bread": Color(0.62, 0.5, 0.3), "greens": Color(0.3, 0.38, 0.24), "pots": Color(0.5, 0.3, 0.2), "cloth": Color(0.28, 0.34, 0.45)}[wares]
	var cloth := _mat(cover, 1.0)
	for i in 4:
		p.box(wood, Vector3(0, 0.86, (i - 1.5) * 0.21), Vector3(2.5, 0.045, 0.2))
	for x: float in [-0.95, 0.95]:
		for z: float in [-1.0, 1.0]:
			p.rod(old, Vector3(x, 0, z * 0.36), Vector3(x, 0.85, z * 0.08), 0.03)
	for x: float in [-1.28, 1.28]:
		p.rod(old, Vector3(x, 0, -0.62), Vector3(x, 2.32, -0.62), 0.035)
		p.rod(old, Vector3(x, 0, 0.58), Vector3(x, 2.02, 0.58), 0.035)
		p.rod(old, Vector3(x, 2.32, -0.66), Vector3(x, 2.0, 0.72), 0.028)
	# The cloth: a slope in strips that sag a little between its poles, and a hem.
	var n := 10
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		var x0 := lerpf(-1.4, 1.4, u0)
		var x1 := lerpf(-1.4, 1.4, u1)
		var sag0 := -0.1 * sin(PI * u0)
		var sag1 := -0.1 * sin(PI * u1)
		var roll := rad_to_deg(atan2(sag1 - sag0, x1 - x0))
		var m := cloth if i % 2 == 0 else linen
		p.box(m, Vector3((x0 + x1) * 0.5, 2.19 + (sag0 + sag1) * 0.5, 0.0), Vector3(x1 - x0 + 0.004, 0.012, 1.5), Vector3(13.2, 0, roll))
		p.box(m, Vector3((x0 + x1) * 0.5, 1.93 + (sag0 + sag1) * 0.5, 0.735), Vector3(x1 - x0, 0.17, 0.012))
	match wares:
		"bread":
			p.box(linen, Vector3(0, 0.888, 0), Vector3(2.3, 0.01, 0.76))
			for i in 24:
				var round_: bool = i % 3 == 0
				p.ball(_mat(Color(0.55, 0.34, 0.15).lightened(rng.randf() * 0.12), 0.9), Vector3(-1.02 + (i % 8) * 0.29, 0.94, -0.24 + (i / 8) * 0.24), Vector3(0.21, 0.13, 0.2) if round_ else Vector3(0.25, 0.11, 0.13), 10)
		"greens":
			for i in 4:
				var x := -0.93 + i * 0.62
				p.box(old, Vector3(x, 0.92, 0.0), Vector3(0.54, 0.08, 0.7))
				_heap(p, rng, Vector3(x, 0.98, 0.0), 0.2, 20, [0.1, 0.15, 0.09, 0.17][i], [[Color(0.55, 0.14, 0.07), Color(0.6, 0.46, 0.14)], [Color(0.3, 0.42, 0.16), Color(0.38, 0.5, 0.22)], [Color(0.7, 0.36, 0.1), Color(0.66, 0.4, 0.14)], [Color(0.72, 0.62, 0.46), Color(0.6, 0.48, 0.3)]][i])
		"pots":
			for i in 13:
				var x := -1.0 + (i % 7) * 0.33
				var z := -0.2 if i < 7 else 0.18
				var h := rng.randf_range(0.13, 0.27)
				var glaze := _mat([Color(0.46, 0.25, 0.14), Color(0.36, 0.3, 0.2), Color(0.52, 0.4, 0.26)][i % 3], 0.45)
				p.rod(glaze, Vector3(x, 0.885, z), Vector3(x, 0.885 + h * 0.6, z), 0.055, 0.1, 12)
				p.rod(glaze, Vector3(x, 0.885 + h * 0.6, z), Vector3(x, 0.885 + h, z), 0.1, 0.06, 12)
				p.rod(_mat(Color(0.05, 0.04, 0.03)), Vector3(x, 0.885 + h, z), Vector3(x, 0.888 + h, z), 0.05, 0.05, 12)
		"cloth":
			for i in 12:
				var c := _mat([Color(0.45, 0.18, 0.14), Color(0.25, 0.36, 0.22), Color(0.24, 0.3, 0.44), Color(0.6, 0.45, 0.2), Color(0.5, 0.44, 0.36)][i % 5], 1.0)
				p.rod(c, Vector3(-0.96 + (i % 6) * 0.38, 0.95 + (0.0 if i < 6 else 0.12), -0.32), Vector3(-0.96 + (i % 6) * 0.38, 0.95 + (0.0 if i < 6 else 0.12), 0.32), 0.068, -1.0, 12)
