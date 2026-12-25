## Ray-traced ambient occlusion: shade under eaves, in lanes, under bridges and round trunks, found by
## following real rays through the land (world/ray_land.gd, shaders/rays.glsl). The engine has the way to
## the card's ray tracing but no effect that uses it, so this is our own. Off unless chosen.
class_name RayShade
extends CompositorEffect

const RAYS := [0, 2, 6]
const REACH := 8.0            # metres outdoors
const REACH_INDOORS := 1.4    # in a room every wall is near: only its corners
const STRENGTH := 0.85
const KEPT := 40              # rebuilds a mesh is kept for after it was last near

var land := RayLand.new()
var sun := Vector3.ZERO
var indoors := false
var fault := ""               # why it does not run, if it does not
var _level := 0
var _rd: RenderingDevice
var _trace := RID()
var _pipe := RID()
var _sbt := RID()
var _hits := 0
var _built := false          # the land has been handed over and stands
var _smooth := RID()
var _smooth_pipe := RID()
var _nearest := RID()
var _blas := {}               # mesh id -> {blas, own: [buffers], last}
var _tlas := RID()
var _room := 0
var _stamp := -1
var _round := 0
var _turn := 0
var _far_end := 0.0

func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_OPAQUE
	needs_normal_roughness = true
	enabled = false

func set_level(level: int, msaa: bool) -> void:
	_level = level if Graphics.ray_can() else 0
	# With MSAA the picture is only whole after the last pass.
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT if msaa else CompositorEffect.EFFECT_CALLBACK_TYPE_POST_OPAQUE
	access_resolved_depth = msaa
	enabled = _level > 0

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		if _tlas.is_valid():
			_rd.free_rid(_tlas)
		for k: int in _blas:      # (its own functions can no longer be called here)
			_rd.free_rid(_blas[k].blas)
			for r: RID in _blas[k].own:
				_rd.free_rid(r)
		for r: RID in [_sbt, _pipe, _trace, _smooth, _nearest]:
			if r.is_valid():
				_rd.free_rid(r)

func _drop(b: Dictionary) -> void:
	_rd.free_rid(b.blas)
	for r: RID in b.own:
		_rd.free_rid(r)

func _make() -> bool:
	if _rd:
		return _sbt.is_valid() and _smooth_pipe.is_valid()
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return false
	_trace = _rd.shader_create_from_spirv((load("res://shaders/rays.glsl") as RDShaderFile).get_spirv())
	_smooth = _rd.shader_create_from_spirv((load("res://shaders/rays_smooth.glsl") as RDShaderFile).get_spirv())
	if not _trace.is_valid() or not _smooth.is_valid():
		fault = "shader"
		return false
	_smooth_pipe = _rd.compute_pipeline_create(_smooth)
	var one := RDPipelineShader.new()
	one.shader = _trace
	var hit := RDHitGroup.new()
	hit.closest_hit_shader = one
	_pipe = _rd.raytracing_pipeline_create([one], [one], [hit], 1)
	if not _pipe.is_valid():
		fault = "pipeline"
		return false
	_sbt = _rd.hit_sbt_create(_pipe, 1)
	_hits = _rd.hit_sbt_range_alloc(_sbt, 1)
	_rd.hit_sbt_range_update(_sbt, _hits, 0, PackedInt32Array([0]))
	_nearest = _rd.sampler_create(RDSamplerState.new())
	return true

func _build() -> void:
	land.lock.lock()
	var fresh := land.fresh
	var stamp := land.stamp
	var places := land.places
	land.fresh = {}
	land.lock.unlock()
	if fresh.is_empty() and stamp == _stamp:
		return
	_stamp = stamp
	_round += 1
	const USE := RenderingDevice.BUFFER_CREATION_DEVICE_ADDRESS_BIT | RenderingDevice.BUFFER_CREATION_ACCELERATION_STRUCTURE_BUILD_INPUT_READ_ONLY_BIT
	for key: int in fresh:
		if _blas.has(key):
			continue
		var parts: Array[RDAccelerationStructureGeometry] = []
		var own: Array[RID] = []
		for part: Array in fresh[key]:
			var g := RDAccelerationStructureGeometry.new()
			var points := (part[0] as PackedVector3Array).to_byte_array()
			var index := (part[1] as PackedInt32Array).to_byte_array()
			g.flags = RenderingDevice.ACCELERATION_STRUCTURE_GEOMETRY_OPAQUE_BIT
			g.vertex_buffer = _rd.vertex_buffer_create(points.size(), points, USE)
			g.vertex_count = part[0].size()
			g.vertex_stride = 12
			g.vertex_format = RenderingDevice.DATA_FORMAT_R32G32B32_SFLOAT
			g.index_buffer = _rd.index_buffer_create(part[1].size(), RenderingDevice.INDEX_BUFFER_FORMAT_UINT32, index, false, USE)
			g.index_count = part[1].size()
			own.append_array([g.vertex_buffer, g.index_buffer])
			parts.append(g)
		var blas := _rd.blas_create(parts, RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT)
		if not blas.is_valid():
			fault = "mesh"
			continue
		_rd.blas_build(blas)
		_blas[key] = {"blas": blas, "own": own, "last": _round}
	var stand: Array[RDAccelerationStructureInstance] = []
	for one: Array in places:
		if not _blas.has(one[0]):
			continue
		_blas[one[0]].last = _round
		var i := RDAccelerationStructureInstance.new()
		i.blas = _blas[one[0]].blas
		i.transform = one[1]
		i.hit_sbt_range = _hits
		i.flags = RenderingDevice.ACCELERATION_STRUCTURE_INSTANCE_TRIANGLE_FACING_CULL_DISABLE_BIT
		stand.append(i)
	if stand.is_empty():
		return
	if not _tlas.is_valid() or stand.size() > _room:
		if _tlas.is_valid():
			_rd.free_rid(_tlas)
		_room = mini(RayLand.MOST, stand.size() * 2 + 64)
		_tlas = _rd.tlas_create(_room, RenderingDevice.ACCELERATION_STRUCTURE_PREFER_FAST_TRACE_BIT)
	_built = _rd.tlas_build(_tlas, stand) == OK
	if not _built:
		fault = "land"
	var gone: Array = _blas.keys().filter(func(k: int) -> bool: return _round - _blas[k].last > KEPT)
	for k: int in gone:
		_drop(_blas[k])
		_blas.erase(k)
	if not gone.is_empty():
		land.forget.call_deferred(gone)

func _uses(list: Array) -> Array[RDUniform]:
	var out: Array[RDUniform] = []
	for i in list.size():
		var u := RDUniform.new()
		u.binding = i
		u.uniform_type = list[i][0]
		if u.uniform_type == RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE:
			u.add_id(_nearest)
		u.add_id(list[i][1])
		out.append(u)
	return out

func _render_callback(_type: int, data: RenderData) -> void:
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if _level == 0 or buffers == null or not _make():
		return
	_build()
	if not _built:
		return
	var size := buffers.get_internal_size()
	if size.x < 8 or size.y < 8 or not buffers.has_texture("forward_clustered", "normal_roughness"):
		return
	const TEX := RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
	const IMG := RenderingDevice.UNIFORM_TYPE_IMAGE
	const USE := RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
	const HALF4 := RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	var half := Vector2i(ceili(size.x / 2.0), ceili(size.y / 2.0))
	var a := buffers.create_texture("wayfarer", "rays_a", HALF4, USE, RenderingDevice.TEXTURE_SAMPLES_1, half, 1, 1, true, false)
	var b := buffers.create_texture("wayfarer", "rays_b", HALF4, USE, RenderingDevice.TEXTURE_SAMPLES_1, half, 1, 1, true, false)
	var whole := buffers.create_texture("wayfarer", "rays_whole", HALF4, USE | RenderingDevice.TEXTURE_USAGE_CAN_COPY_FROM_BIT, RenderingDevice.TEXTURE_SAMPLES_1, size, 1, 1, true, false)
	var colour := buffers.get_color_texture()
	var depth := buffers.get_depth_texture()
	var normal := buffers.get_texture("forward_clustered", "normal_roughness")
	var scene := data.get_render_scene_data()
	var near := absf(scene.get_cam_projection().get_z_near())      # (the engine turns the view round)
	_far_end = near / maxf(absf(scene.get_cam_projection().get_z_far()), near * 2.0)
	var lens := scene.get_cam_projection().get_viewport_half_extents().abs() / near
	var c := scene.get_cam_transform()
	_turn = (_turn + 1) % 64
	_rd.draw_command_begin_label("Ray-traced occlusion", Color.WHITE)
	var push := PackedFloat32Array([
		c.basis.x.x, c.basis.y.x, c.basis.z.x, c.origin.x,
		c.basis.x.y, c.basis.y.y, c.basis.z.y, c.origin.y,
		c.basis.x.z, c.basis.y.z, c.basis.z.z, c.origin.z,
		lens.x, lens.y, near, REACH_INDOORS if indoors else REACH, sun.x, sun.y, sun.z, _turn, 0.0, RayLand.SEEN, _far_end, 0.0]).to_byte_array()
	push.encode_s32(80, RAYS[_level])
	var uses := _uses([[RenderingDevice.UNIFORM_TYPE_ACCELERATION_STRUCTURE, _tlas], [TEX, depth], [TEX, normal], [IMG, a]])
	var list := _rd.raytracing_list_begin()
	_rd.raytracing_list_bind_raytracing_pipeline(list, _pipe)
	_rd.raytracing_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_trace, 0, uses), 0)
	_rd.raytracing_list_set_push_constant(list, push, push.size())
	_rd.raytracing_list_trace_rays(list, 0, _sbt, half.x, half.y, 1)
	_rd.raytracing_list_end()
	_pass(1, half, near, [[TEX, a], [TEX, depth], [TEX, normal], [IMG, b]])
	_pass(2, half, near, [[TEX, b], [TEX, depth], [TEX, normal], [IMG, a]])
	_pass(0, size, near, [[TEX, a], [TEX, depth], [TEX, colour], [IMG, whole]])
	_pass(-1, size, near, [[TEX, a], [TEX, depth], [TEX, whole], [IMG, colour]])
	_rd.draw_command_end_label()

func _pass(no: int, over: Vector2i, near: float, what: Array) -> void:
	# (the last round only carries the picture back: nothing is within no metres)
	var push := PackedFloat32Array([over.x, over.y, 0.0, near, STRENGTH, 0.0 if no < 0 else RayLand.SEEN, _far_end, 0.0]).to_byte_array()
	push.encode_s32(8, maxi(no, 0))
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _smooth_pipe)
	_rd.compute_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_smooth, 0, _uses(what)), 0)
	_rd.compute_list_set_push_constant(list, push, push.size())
	_rd.compute_list_dispatch(list, ceili(over.x / 8.0), ceili(over.y / 8.0), 1)
	_rd.compute_list_end()
