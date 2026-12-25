## Fields of grass that wrap round the camera (one draw call each).
class_name GrassField
extends Node3D

## Blade heights in metres before each blade's own variation. The tallest blade is TALLEST times
## this, so no grass reaches a Man's knee (or hides a hobbit). A test holds that.
const NEAR_HEIGHT := 0.25
const FAR_HEIGHT := 0.28
const FLOWER_HEIGHT := 0.27
const FERN_HEIGHT := 0.5
const FERN_FIELD := 84.0   # metres across
const FERNS := -1   # as a field's number of blades
const BLADE_MAX := 1.15     # the tallest blade in a clump (clump_mesh)
const TALLEST := BLADE_MAX * 1.3     # times the tallest clump (0.7 + r * 0.6 in grass.gdshader)

var _tone: Texture2D
var _mask: Image       # the ground mask, to know when a wood is near
var _ferns: MultiMeshInstance3D
var _mats: Array[ShaderMaterial] = []
var _fields: Array[MultiMeshInstance3D] = []
var _sizes: Array[float] = []      # how wide each field is
const BOX_STEP := 12.0
var _boxed_at := Vector3.INF

## Quality: 0 low (near field only, thinner), 1 medium, 2 high and above.
func set_quality(level: int) -> void:
	if _fields.size() < 2:
		return
	_fields[1].visible = level >= 1
	_fields[0].multimesh.visible_instance_count = int(_fields[0].multimesh.instance_count * (0.6 if level == 0 else 1.0))

## The share of blades gone to straw (core/season.gd).
func set_dryness(amount: float) -> void:
	for m in _mats:
		m.set_shader_parameter("dryness", amount)

## Whether the meadows' wild flowers are out (core/season.gd).
func set_blooms(on: bool) -> void:
	for m in _mats:
		m.set_shader_parameter("bloom", 1.0 if on else 0.0)

## `tone` is the noise that varies the ground's colour (world/terrain.gd): the blades follow it.
func setup(hm: HeightMap, mask: Texture2D, tone: Texture2D) -> void:
	_tone = tone
	_mask = mask.get_image()
	if _mask.is_compressed():
		_mask.decompress()
	var img := Image.create_from_data(HeightMap.RES_X, HeightMap.RES_Z, false, Image.FORMAT_RF, hm.data.to_byte_array())
	var htex := ImageTexture.create_from_image(img)
	var wind := NoiseTexture2D.new()
	wind.seamless = true
	wind.generate_mipmaps = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	wind.noise = fn
	# Near: dense, fine blades. Far: sparser clumps so distant meadows still read as grass; they
	# only stand where the near field thins out, or they poke up tall among the fine blades.
	_add_field(htex, mask, wind, 50.0, 0.25, 5, NEAR_HEIGHT, 3, 0.0)
	_add_field(htex, mask, wind, 240.0, 1.45, 7, FAR_HEIGHT, 2, 14.0)
	_add_field(htex, mask, wind, 70.0, 0.9, 0, FLOWER_HEIGHT, 0, 0.0)   # 0 blades: wild flowers
	_add_field(htex, mask, wind, FERN_FIELD, 1.5, FERNS, FERN_HEIGHT, 0, 0.0)   # on the woodland floor

func _add_field(htex: Texture2D, mask: Texture2D, wind: Texture2D, size: float, spacing: float, blades: int, height: float, segs: int, inner: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/grass.gdshader") if blades != FERNS else _fern_shader()
	if blades == FERNS:
		mat.set_shader_parameter("frond", LeafAtlas.frond())
	mat.set_shader_parameter("macro_noise", _tone)
	mat.set_shader_parameter("height_map", htex)
	mat.set_shader_parameter("ground_mask", mask)
	PathMap.give(mat)
	mat.set_shader_parameter("wind_noise", wind)
	mat.set_shader_parameter("world_min", WorldLayout.MIN)
	mat.set_shader_parameter("world_extent", WorldLayout.EXTENT)
	mat.set_shader_parameter("hm_res", Vector2(HeightMap.RES_X, HeightMap.RES_Z))
	mat.set_shader_parameter("field_size", size)
	mat.set_shader_parameter("blade_height", height)
	mat.set_shader_parameter("inner_radius", inner)
	mat.set_shader_parameter("river_x", WorldLayout.RIVER_X)
	mat.set_shader_parameter("river_half", WorldLayout.RIVER_WIDTH * 0.5)
	mat.set_shader_parameter("water_level", WorldLayout.RIVER_LEVEL)
	mat.set_shader_parameter("loud_x", WorldLayout.LOUDWATER_X)
	mat.set_shader_parameter("loud_half", WorldLayout.LOUDWATER_WIDTH * 0.5)
	mat.set_shader_parameter("loud_level", WorldLayout.LOUDWATER_LEVEL)
	mat.set_shader_parameter("bw_x", WorldLayout.BRANDYWINE_X)
	mat.set_shader_parameter("bw_half", WorldLayout.BRANDYWINE_WIDTH * 0.5)
	mat.set_shader_parameter("bw_level", WorldLayout.BRANDYWINE_LEVEL)
	var wp := PackedVector2Array()
	for q: Vector2 in WorldLayout.THE_WATER:
		wp.append(q)
	mat.set_shader_parameter("water_pts", wp)
	var box := Rect2(wp[0], Vector2.ZERO)
	for q in wp:
		box = box.expand(q)
	box = box.grow(WorldLayout.WATER_WIDTH + 10.0)
	mat.set_shader_parameter("water_box", Vector4(box.position.x, box.position.y, box.end.x, box.end.y))
	mat.set_shader_parameter("flowers", blades == 0)
	mat.set_shader_parameter("water_half", WorldLayout.WATER_WIDTH * 0.5)
	mat.set_shader_parameter("pool", Vector3(WorldLayout.BYWATER_POOL.x, WorldLayout.BYWATER_POOL.y, WorldLayout.BYWATER_POOL_RADIUS))
	var paved := PackedVector3Array()
	for v: Vector3 in WorldLayout.paved_spots():
		paved.append(v)
	while paved.size() < 4:
		paved.append(Vector3(0.0, 0.0, -10.0))   # unused: a negative radius clears nothing
	mat.set_shader_parameter("paved", paved)
	_mats.append(mat)
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = clump_mesh(blades, segs, 2.4 if inner > 0.0 else 1.0) if blades > 0 else (fern_mesh() if blades == FERNS else flower_mesh())
	var n := int(size / spacing)
	mm.instance_count = n * n
	var rng := RandomNumberGenerator.new()
	rng.seed = int(size * 100)
	# Shuffled order, so drawing only the first part of the list (lower quality) thins the
	# field evenly instead of cutting a band out of it.
	var order := range(n * n)
	for k in range(order.size() - 1, 0, -1):
		var r := rng.randi_range(0, k)
		var tmp: int = order[k]
		order[k] = order[r]
		order[r] = tmp
	for j in range(n):
		for i in range(n):
			var x := (i + rng.randf()) * spacing - size * 0.5
			var z := (j + rng.randf()) * spacing - size * 0.5
			mm.set_instance_transform(order[j * n + i], Transform3D(Basis(), Vector3(x, 0, z)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.material_override = mat
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.custom_aabb = AABB(Vector3(WorldLayout.MIN.x, -100, WorldLayout.MIN.y), Vector3(WorldLayout.EXTENT.x, 1200, WorldLayout.EXTENT.y))
	add_child(mmi)
	_fields.append(mmi)
	_sizes.append(size)
	if blades == FERNS:
		_ferns = mmi

## A clump of tapered, gently curved blades. UV.y runs 0 at the root to 1 at the tip. Each blade is
## `segs` pieces ending in a point, with shared corners: the shader reads the land per corner, so
## fewer corners is what makes grass cheap. `wide`: broader blades for the far, sparser field.
static func clump_mesh(blades: int, segs: int, wide := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var first := 0
	for b in range(blades):
		var ang := rng.randf() * TAU
		var off := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
		var dir := Vector3(cos(ang), 0, sin(ang))
		var side := Vector3(-dir.z, 0, dir.x)
		var lean := rng.randf_range(0.06, 0.2)
		var hgt := rng.randf_range(0.7, BLADE_MAX)
		var w := rng.randf_range(0.007, 0.013) * wide
		for s in range(segs + 1):
			var t := float(s) / segs
			var centre := off + dir * lean * t * t + Vector3(0, hgt * t, 0)
			var nrm := (dir * hgt - Vector3.UP * 2.0 * lean * t).normalized()
			for k: float in ([0.0] if s == segs else [-1.0, 1.0]):
				st.set_normal(nrm)
				st.set_uv(Vector2(0.5, t))
				st.add_vertex(centre + side * k * w * (1.0 - t * 0.85))
			if s > 0:
				var l := first + (s - 1) * 2
				for i: int in ([l, l + 1, l + 2] if s == segs else [l, l + 1, l + 2, l + 1, l + 3, l + 2]):
					st.add_index(i)
		first += segs * 2 + 1
	return MeshKit.finish(st)

## A few wild flowers on thin stems, each with a small domed head. UV.x is 1 on the heads.
static func flower_mesh() -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	for b in 4:
		var foot := Vector3(rng.randf_range(-0.2, 0.2), 0.0, rng.randf_range(-0.2, 0.2))
		var top := foot + Vector3(rng.randf_range(-0.06, 0.06), rng.randf_range(0.7, BLADE_MAX - 0.05), rng.randf_range(-0.06, 0.06))
		for v: Array in [[foot - Vector3(0.004, 0, 0), 0.0], [foot + Vector3(0.004, 0, 0), 0.0], [top, 0.8]]:
			st.set_normal(Vector3.UP)
			st.set_uv(Vector2(0.5, v[1]))
			st.add_vertex(v[0])
		var wide := rng.randf_range(0.014, 0.024)
		for k in 4:
			for v: Vector3 in [Vector3(0, 0.05, 0), Vector3(cos(k * TAU / 4) * wide, 0, sin(k * TAU / 4) * wide), Vector3(cos((k + 1) * TAU / 4) * wide, 0, sin((k + 1) * TAU / 4) * wide)]:
				st.set_normal(Vector3(v.x, 0.03, v.z).normalized())
				st.set_uv(Vector2(1.0, 1.0))
				st.add_vertex(top + v)
	return MeshKit.finish(st)

## Whether any wood stands within the ferns' field round `p`: out in the open they cost nothing.
static func wood_near(mask: Image, p: Vector2) -> bool:
	const STEPS := 3
	for j in range(-STEPS, STEPS + 1):
		for i in range(-STEPS, STEPS + 1):
			var px := GroundMask.world_to_px(p + Vector2(i, j) * FERN_FIELD * 0.5 / STEPS)
			if mask.get_pixel(clampi(int(px.x), 0, mask.get_width() - 1), clampi(int(px.y), 0, mask.get_height() - 1)).b > 0.25:
				return true
	return false

## The grass shader, told to stand ferns in the woods instead (its FERNS parts).
static func _fern_shader() -> Shader:
	var s := Shader.new()
	s.code = (load("res://shaders/grass.gdshader") as Shader).code.replace("shader_type spatial;", "shader_type spatial;\n#define FERNS")
	return s

## One fern, 1 high (the shader scales it): fronds rising from one root and arching over. UV.y runs
## 0 at the root to 1 at the tip, as on the blades.
static func fern_mesh() -> ArrayMesh:
	const PIECES := 4
	var rng := RandomNumberGenerator.new()
	rng.seed = 23
	var fronds: Array = []
	var top := 0.0
	for k in 10:
		var ang := k * 2.39996 + rng.randf_range(-0.25, 0.25)
		var dir := Vector3(cos(ang), 0, sin(ang))
		var length := rng.randf_range(0.8, 1.15)
		var from := rng.randf_range(0.95, 1.3)   # how steeply it rises, then falls (radians)
		var to := rng.randf_range(-0.7, -0.1)
		var line: Array = []
		var p := dir * 0.03
		for s in PIECES + 1:
			var a := lerpf(from, to, float(s) / PIECES)
			line.append([p, Vector3.UP * cos(a) - dir * sin(a)])
			p += (dir * cos(a) + Vector3.UP * sin(a)) * length / PIECES
			top = maxf(top, p.y)
		fronds.append([line, Vector3(-dir.z, 0, dir.x) * length * 0.17])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for f in fronds.size():
		var line: Array = fronds[f][0]
		for s in PIECES + 1:
			for k: float in [-1.0, 1.0]:
				st.set_normal(line[s][1])
				st.set_uv(Vector2(0.5 + 0.5 * k, float(s) / PIECES))
				st.add_vertex(((line[s][0] as Vector3) + (fronds[f][1] as Vector3) * k) / top)
			if s > 0:
				var l := (f * (PIECES + 1) + s - 1) * 2
				for i: int in [l, l + 1, l + 2, l + 1, l + 3, l + 2]:
					st.add_index(i)
	return MeshKit.finish(st)

func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	var at := cam.global_position
	_ferns.visible = wood_near(_mask, Vector2(at.x, at.z))
	for m in _mats:
		m.set_shader_parameter("centre", at)
	# Each field's box goes with the camera: with one as wide as the land the sun's shadow maps would
	# take in everything there is.
	if at.distance_to(_boxed_at) > BOX_STEP:
		_boxed_at = at
		for i in _fields.size():
			var half := _sizes[i] * 0.5 + BOX_STEP + 1.0
			_fields[i].custom_aabb = AABB(at - Vector3(half, 300.0, half), Vector3(half * 2.0, 600.0, half * 2.0))
