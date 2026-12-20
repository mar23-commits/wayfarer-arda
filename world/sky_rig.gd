## Light and air: the sky, the sun and moon lights, haze, fog and the camera's colour curve,
## all following the world's clock.
class_name SkyRig
extends Node3D

var clock := SkyClock.new()
var env: Environment
var sky_mat: ShaderMaterial
var sun: DirectionalLight3D
var moon: DirectionalLight3D
const FOG := 0.00045
var indoors := false     # inside a building: no sun or moon, a dim warm room light, no fog
var moon_phase := 0.62   # waxing gibbous: in the books the moon was growing when the hobbits reached Bree

func _ready() -> void:
	sky_mat = ShaderMaterial.new()
	sky_mat.shader = load("res://shaders/sky.gdshader")
	var nt := NoiseTexture2D.new()
	nt.width = 1024
	nt.height = 1024
	nt.seamless = true
	nt.generate_mipmaps = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.004
	fn.fractal_octaves = 5
	fn.fractal_gain = 0.55
	nt.noise = fn
	sky_mat.set_shader_parameter("cloud_noise", nt)
	var sky := Sky.new()
	sky.sky_material = sky_mat
	sky.radiance_size = Sky.RADIANCE_SIZE_256
	sky.process_mode = Sky.PROCESS_MODE_REALTIME

	env = Environment.new()
	env.background_mode = Environment.BG_SKY
	env.sky = sky
	env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	env.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.tonemap_exposure = 1.0
	env.ssao_enabled = true
	env.ssao_radius = 1.6
	env.ssao_intensity = 2.0
	env.sdfgi_enabled = true
	env.sdfgi_use_occlusion = true
	env.sdfgi_cascades = 6
	env.sdfgi_min_cell_size = 0.4
	env.glow_enabled = true
	env.glow_intensity = 0.6
	env.glow_bloom = 0.05
	env.glow_hdr_threshold = 1.2
	env.fog_enabled = true
	env.fog_mode = Environment.FOG_MODE_EXPONENTIAL
	env.fog_density = FOG
	env.fog_aerial_perspective = 0.65
	env.fog_sky_affect = 0.25
	env.volumetric_fog_enabled = true
	env.volumetric_fog_density = 0.004
	env.volumetric_fog_length = 160.0
	env.volumetric_fog_anisotropy = 0.6
	env.adjustment_enabled = true
	env.adjustment_saturation = 1.05
	env.adjustment_contrast = 1.04
	var we := WorldEnvironment.new()
	we.environment = env
	add_child(we)

	sun = DirectionalLight3D.new()
	sun.name = "Sun"
	sun.shadow_enabled = true
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	sun.directional_shadow_max_distance = 450.0
	sun.directional_shadow_split_1 = 0.04
	sun.directional_shadow_split_2 = 0.14
	sun.directional_shadow_split_3 = 0.4
	sun.directional_shadow_blend_splits = true
	sun.shadow_blur = 1.2
	sun.light_angular_distance = 0.5
	sun.light_volumetric_fog_energy = 1.2
	add_child(sun)

	moon = DirectionalLight3D.new()
	moon.name = "Moon"
	moon.shadow_enabled = true
	moon.directional_shadow_max_distance = 200.0
	moon.light_color = Color(0.62, 0.7, 0.95)
	moon.light_volumetric_fog_energy = 0.4
	add_child(moon)
	update_now()

func _process(dt: float) -> void:
	clock.advance(dt)
	update_now()

func update_now() -> void:
	var sd := clock.sun_direction()
	var md := clock.moon_direction(moon_phase)
	_point(sun, sd)
	_point(moon, md)
	var sun_h := sd.y
	var day := smoothstep(-0.1, 0.2, sun_h)
	var warm := 1.0 - smoothstep(0.05, 0.4, sun_h)
	sun.light_color = Color(1.0, 0.96, 0.9).lerp(Color(1.0, 0.62, 0.35), warm)
	sun.light_energy = smoothstep(-0.04, 0.12, sun_h) * 2.2
	sun.visible = sun_h > -0.06
	var lit := 1.0 - absf(moon_phase - 0.5) * 2.0
	moon.light_energy = smoothstep(-0.02, 0.1, md.y) * (1.0 - day) * (0.06 + 0.16 * lit)
	moon.visible = md.y > 0.0 and day < 0.9
	sky_mat.set_shader_parameter("sun_dir", sd)
	sky_mat.set_shader_parameter("moon_dir", md)
	sky_mat.set_shader_parameter("moon_phase", moon_phase)
	env.ambient_light_energy = lerpf(0.25, 1.0, day)
	var fog_day := Color(0.66, 0.74, 0.84)
	var fog_dusk := Color(0.78, 0.56, 0.42)
	var fog_night := Color(0.03, 0.04, 0.07)
	var fc := fog_night.lerp(fog_day, day)
	fc = fc.lerp(fog_dusk, warm * day * 0.6)
	env.fog_light_color = fc
	env.volumetric_fog_albedo = fc.lerp(Color.WHITE, 0.5)
	# Mist at dawn: thicker volumetric fog in the early morning hours.
	var dawn_mist := 1.0 - clampf(absf(clock.hour - 6.5) / 2.0, 0.0, 1.0)
	env.volumetric_fog_density = 0.003 + dawn_mist * 0.012
	env.tonemap_exposure = lerpf(1.6, 1.0, day)
	if indoors:
		sun.visible = false
		moon.visible = false
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_color = Color(0.42, 0.33, 0.25)
		env.ambient_light_energy = 0.35
		env.fog_density = 0.0
		env.volumetric_fog_density = 0.0
		env.tonemap_exposure = 1.25
	else:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		env.fog_density = FOG

func _point(light: DirectionalLight3D, dir: Vector3) -> void:
	if dir.length() < 0.001:
		return
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.FORWARD
	light.global_transform = Transform3D(Basis.looking_at(-dir, up), Vector3.ZERO)
