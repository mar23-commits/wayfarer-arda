## Motion blur, chromatic aberration, vignette and film grain, drawn over the finished light by
## shaders/camera.glsl. Off (and costing nothing) unless one of them is chosen in the graphics settings.
class_name CameraEffects
extends CompositorEffect

const TILE := 24
const SHUTTERS := [0.0, 0.35, 0.8]      # the share of a frame the shutter stands open: Off, Low, High

var _shutter := 0.0
var _fringe := 0.0
var _vignette := 0.0
var _grain := 0.0
static var steady := false      # the shutter as at a good frame rate, however slow it is drawn (for pictures)
var _rd: RenderingDevice
var _was := Transform3D()      # the camera a frame ago
var _seen := -10
var _back := PackedFloat32Array()
var _lens := Vector2.ONE
var _cut := true
var _shader := RID()
var _pipe := RID()
var _near_far: RID      # sampler: nearest
var _smooth: RID        # sampler: linear

func _init() -> void:
	effect_callback_type = CompositorEffect.EFFECT_CALLBACK_TYPE_POST_TRANSPARENT
	enabled = false

func set_choices(blur: int, fringe: bool, vignette: bool, grain: bool) -> void:
	_shutter = SHUTTERS[blur]
	_fringe = 0.012 if fringe else 0.0
	_vignette = 0.45 if vignette else 0.0
	_grain = 0.10 if grain else 0.0
	needs_motion_vectors = blur > 0
	enabled = blur > 0 or fringe or vignette or grain

func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE and _rd:
		for r: RID in [_shader, _near_far, _smooth]:      # (the pipeline goes with its shader)
			if r.is_valid():
				_rd.free_rid(r)

func _make() -> bool:
	if _rd:
		return _pipe.is_valid()
	_rd = RenderingServer.get_rendering_device()
	if _rd == null:
		return false
	var file: RDShaderFile = load("res://shaders/camera.glsl")
	_shader = _rd.shader_create_from_spirv(file.get_spirv())
	if _shader.is_valid():
		_pipe = _rd.compute_pipeline_create(_shader)
	var s := RDSamplerState.new()
	_near_far = _rd.sampler_create(s)
	s.min_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	s.mag_filter = RenderingDevice.SAMPLER_FILTER_LINEAR
	_smooth = _rd.sampler_create(s)
	return _pipe.is_valid()

func _render_callback(_type: int, data: RenderData) -> void:
	var buffers := data.get_render_scene_buffers() as RenderSceneBuffersRD
	if buffers == null or not _make():
		return
	var size := buffers.get_internal_size()
	if size.x < 8 or size.y < 8:
		return
	const USE := RenderingDevice.TEXTURE_USAGE_SAMPLING_BIT | RenderingDevice.TEXTURE_USAGE_STORAGE_BIT
	const HALF4 := RenderingDevice.DATA_FORMAT_R16G16B16A16_SFLOAT
	var tiles := Vector2i(ceili(float(size.x) / TILE), ceili(float(size.y) / TILE))
	var kept := buffers.create_texture("wayfarer", "kept", HALF4, USE, RenderingDevice.TEXTURE_SAMPLES_1, size, 1, 1, true, false)
	var fastest := buffers.create_texture("wayfarer", "fastest", HALF4, USE, RenderingDevice.TEXTURE_SAMPLES_1, tiles, 1, 1, true, false)
	var around := buffers.create_texture("wayfarer", "around", HALF4, USE, RenderingDevice.TEXTURE_SAMPLES_1, tiles, 1, 1, true, false)
	var colour := buffers.get_color_texture()
	var depth := buffers.get_depth_texture()
	var speed := buffers.get_velocity_texture() if _shutter > 0.0 else kept
	if not speed.is_valid():
		speed = kept
	var scene := data.get_render_scene_data()
	var near := absf(scene.get_cam_projection().get_z_near())      # (the engine turns the view round)
	_lens = scene.get_cam_projection().get_viewport_half_extents().abs() / near
	var cam := scene.get_cam_transform()
	var frame := Engine.get_frames_drawn()
	_cut = frame - _seen > 2 or cam.origin.distance_to(_was.origin) > 4.0      # another view altogether: nothing moved
	var m := _was.affine_inverse() * cam
	_back = PackedFloat32Array([m.basis.x.x, m.basis.y.x, m.basis.z.x, m.origin.x, m.basis.x.y, m.basis.y.y, m.basis.z.y, m.origin.y, m.basis.x.z, m.basis.y.z, m.basis.z.z, m.origin.z])
	_was = cam
	_seen = frame
	_rd.draw_command_begin_label("Camera effects", Color.WHITE)
	_pass(0, size, near, colour, depth, speed, around, kept, size)
	var moves := _shutter > 0.0 and speed != kept and not _cut
	if moves:
		_pass(1, size, near, kept, depth, speed, around, fastest, tiles)
		_pass(2, size, near, kept, depth, speed, fastest, around, tiles)
	_pass(3, size, near, kept, depth, speed, around, colour, size, moves)
	_rd.draw_command_end_label()

func _pass(no: int, size: Vector2i, near: float, colour: RID, depth: RID, speed: RID, tile: RID, out: RID, over: Vector2i, blur := true) -> void:
	var uses: Array[RDUniform] = []
	for t: Array in [[0, _smooth, colour], [1, _near_far, depth], [2, _near_far, speed], [3, _near_far, tile]]:
		var u := RDUniform.new()
		u.uniform_type = RenderingDevice.UNIFORM_TYPE_SAMPLER_WITH_TEXTURE
		u.binding = t[0]
		u.add_id(t[1])
		u.add_id(t[2])
		uses.append(u)
	var o := RDUniform.new()
	o.uniform_type = RenderingDevice.UNIFORM_TYPE_IMAGE
	o.binding = 4
	o.add_id(out)
	uses.append(o)
	# On a slow frame things have gone far: the shutter never stands open longer than at 30 frames a second.
	var open := _shutter * (1.0 if steady else minf(1.0, Engine.get_frames_per_second() / 30.0)) if blur else 0.0
	var push := PackedFloat32Array([size.x, size.y, 0.0, 0.0, open, _fringe, _vignette, _grain, fmod(Time.get_ticks_msec() / 1000.0, 1000.0), near, _lens.x, _lens.y] + Array(_back)).to_byte_array()
	push.encode_s32(8, no)
	push.encode_s32(12, TILE)
	var list := _rd.compute_list_begin()
	_rd.compute_list_bind_compute_pipeline(list, _pipe)
	_rd.compute_list_bind_uniform_set(list, UniformSetCacheRD.get_cache(_shader, 0, uses), 0)
	_rd.compute_list_set_push_constant(list, push, push.size())
	_rd.compute_list_dispatch(list, ceili(over.x / 8.0), ceili(over.y / 8.0), 1)
	_rd.compute_list_end()
