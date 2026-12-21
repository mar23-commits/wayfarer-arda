## Fields of grass that wrap round the camera (one draw call each).
class_name GrassField
extends Node3D

var _mats: Array[ShaderMaterial] = []
var _fields: Array[MultiMeshInstance3D] = []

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

func setup(hm: HeightMap, mask: Texture2D) -> void:
	var img := Image.create_from_data(HeightMap.RES_X, HeightMap.RES_Z, false, Image.FORMAT_RF, hm.data.to_byte_array())
	var htex := ImageTexture.create_from_image(img)
	var wind := NoiseTexture2D.new()
	wind.seamless = true
	wind.generate_mipmaps = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.02
	wind.noise = fn
	# Near: dense, fine blades. Far: sparser, taller clumps so distant meadows still read as grass.
	_add_field(htex, mask, wind, 90.0, 0.4, 5, 0.42)
	_add_field(htex, mask, wind, 240.0, 1.7, 7, 0.5)

func _add_field(htex: Texture2D, mask: Texture2D, wind: Texture2D, size: float, spacing: float, blades: int, height: float) -> void:
	var mat := ShaderMaterial.new()
	mat.shader = load("res://shaders/grass.gdshader")
	mat.set_shader_parameter("height_map", htex)
	mat.set_shader_parameter("ground_mask", mask)
	mat.set_shader_parameter("wind_noise", wind)
	mat.set_shader_parameter("world_min", WorldLayout.MIN)
	mat.set_shader_parameter("world_extent", WorldLayout.EXTENT)
	mat.set_shader_parameter("hm_res", Vector2(HeightMap.RES_X, HeightMap.RES_Z))
	mat.set_shader_parameter("field_size", size)
	mat.set_shader_parameter("blade_height", height)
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
	mm.mesh = _clump_mesh(blades)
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

## A clump of tapered, gently curved blades. UV.y runs 0 at the root to 1 at the tip.
func _clump_mesh(blades: int) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 7
	var segs := 4
	for b in range(blades):
		var ang := rng.randf() * TAU
		var off := Vector3(rng.randf_range(-0.12, 0.12), 0, rng.randf_range(-0.12, 0.12))
		var dir := Vector3(cos(ang), 0, sin(ang))
		var side := Vector3(-dir.z, 0, dir.x)
		var lean := rng.randf_range(0.1, 0.35)
		var hgt := rng.randf_range(0.7, 1.15)
		var w := rng.randf_range(0.01, 0.018)
		var prev_l := Vector3.ZERO
		var prev_r := Vector3.ZERO
		for s in range(segs + 1):
			var t := float(s) / segs
			var centre := off + dir * lean * t * t + Vector3(0, hgt * t, 0)
			var half := w * (1.0 - t * 0.92)
			var l := centre - side * half
			var r := centre + side * half
			if s > 0:
				var nrm := (r - l).cross(prev_l - l).normalized()
				for v in [[prev_l, t - 1.0 / segs], [prev_r, t - 1.0 / segs], [l, t], [prev_r, t - 1.0 / segs], [r, t], [l, t]]:
					st.set_normal(nrm)
					st.set_uv(Vector2(0.5, v[1]))
					st.add_vertex(v[0])
			prev_l = l
			prev_r = r
	return MeshKit.finish(st)

func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam == null:
		return
	for m in _mats:
		m.set_shader_parameter("centre", cam.global_position)
