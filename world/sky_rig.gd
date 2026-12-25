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
const POLE := Vector3(0.0, 0.766, -0.643)      # fifty degrees up in the north
var ray: RayShade        # ray tracing, off unless chosen
var indoors := false     # inside a building: no sun or moon, a dim warm room light, no fog
var rain := 0.0          # the weather now (core/weather.gd): rain, cloud, how grey the light is, mist, wet ground
var cloud := 0.42
var grey := 0.0
var mist := 0.0
var wet := 0.0
var storm := 0.0         # thunder about (world/thunder.gd)
var forced := ""         # this kind of weather, whatever the day's is (pictures)
var daylight := 1.0
var _look_up := 0.0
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
	var effects := CameraEffects.new()
	Graphics.effects = effects
	we.compositor = Compositor.new()
	ray = RayShade.new()
	Graphics.ray = ray
	we.compositor.compositor_effects = [ray, effects]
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
	_weather(0.0)
	update_now()

func _exit_tree() -> void:
	Graphics.effects = null
	Graphics.ray = null

func _process(dt: float) -> void:
	clock.advance(dt)
	_look_up -= dt
	if _look_up <= 0.0:
		_look_up = 0.25
		_weather(0.25)
	update_now()
	var cam := get_viewport().get_camera_3d()
	if ray.enabled and cam:
		ray.land.step(dt, get_world_3d(), cam.global_position)

## The day's weather coming on: no faster than a sky changes, unless `dt` is 0 (set at once).
func _weather(dt: float) -> void:
	var now: Dictionary = Weather.KINDS[forced] if forced != "" else Weather.at(clock.day_of_year, clock.held, clock.hour)
	var most := dt / 20.0 if dt > 0.0 else INF
	rain = move_toward(rain, now.rain, most)
	storm = move_toward(storm, now.get("storm", 0.0), most)
	cloud = move_toward(cloud, now.cloud, most)
	grey = move_toward(grey, now.grey, most)
	mist = move_toward(mist, now.mist, most)
	wet = move_toward(wet, clampf(rain * 1.5, 0.0, 1.0) if forced != "" else Weather.wetness(clock.day_of_year, clock.held, clock.hour), most)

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
	# After sunset the whole sky still lights the land, and it goes dark slowly: the ground was black
	# under a rosy sky (seen at the Havens, 25 Dec 2026).
	var twilight := smoothstep(-0.3, 0.02, sun_h)
	env.ambient_light_energy = lerpf(0.25, 1.0, twilight)
	sky_mat.set_shader_parameter("star_turn", Basis(POLE, clock.hour / 24.0 * TAU))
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
	# Under cloud the sun is a pale brightness and the light comes from the whole sky, cool and even;
	# rain and mist close the distance in.
	daylight = day
	sun.light_energy *= 1.0 - 0.93 * grey
	sun.light_color = sun.light_color.lerp(Color(0.8, 0.86, 0.95), grey * 0.8)
	sun.shadow_opacity = 1.0 - 0.55 * grey
	sun.light_specular = 1.0 - grey      # (no glint of a hidden sun on the water)
	moon.light_energy *= 1.0 - 0.85 * grey
	env.ambient_light_energy *= 1.0 + 0.25 * grey - 0.1 * rain
	env.fog_light_color = env.fog_light_color.lerp(Color(0.58, 0.62, 0.66) * lerpf(0.05, 1.0, day) * (1.0 - 0.5 * storm), maxf(grey, mist) * 0.85)
	sun.light_energy *= 1.0 - 0.6 * storm
	env.ambient_light_energy *= 1.0 - 0.25 * storm
	env.volumetric_fog_albedo = env.fog_light_color.lerp(Color.WHITE, 0.5)
	env.volumetric_fog_density += 0.004 * rain + 0.02 * mist
	WaterLook.set_weather(smoothstep(0.0, 0.3, sun_h) * (1.0 - grey), rain)
	sky_mat.set_shader_parameter("cloud_cover", cloud)
	sky_mat.set_shader_parameter("grey", grey)
	sky_mat.set_shader_parameter("gloom", storm)
	sky_mat.set_shader_parameter("mist", clampf(mist * 0.75 + rain * 0.2, 0.0, 1.0))
	if indoors:
		sun.visible = false
		moon.visible = false
		env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
		env.ambient_light_sky_contribution = 0.0
		env.ambient_light_color = Color(0.4, 0.36, 0.32)
		env.ambient_light_energy = 0.55
		env.fog_density = 0.0
		env.volumetric_fog_density = 0.0
		env.tonemap_exposure = 1.25
	else:
		env.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
		# A part of the light in the shade comes back from grass, earth and walls: shade is not blue.
		env.ambient_light_sky_contribution = 0.72
		# With the sun gone the eye opens to what is left: dusk is dim and violet, a night of stars alone is
		# blue and dark, but the way before one's feet is never black.
		var dim := (Color(0.055, 0.075, 0.12)).lerp(Color(0.2, 0.185, 0.225), twilight) * (1.0 - 0.3 * grey)
		var fill := (Color(0.62, 0.6, 0.55) * 0.28).lerp(dim, 1.0 - smoothstep(0.0, 0.5, day))
		env.ambient_light_color = fill / ((1.0 - env.ambient_light_sky_contribution) * env.ambient_light_energy)
		env.fog_density = FOG * (1.0 + 1.2 * grey + 4.0 * rain) + 0.011 * mist * mist
		env.fog_sky_affect = lerpf(0.25, 0.9, mist)
	env.tonemap_exposure *= Graphics.brightness
	ray.sun = sd * (1.0 - grey) if sun.visible and sd.y > 0.0 else Vector3.ZERO
	ray.indoors = indoors

func _point(light: DirectionalLight3D, dir: Vector3) -> void:
	if dir.length() < 0.001:
		return
	var up := Vector3.UP if absf(dir.y) < 0.99 else Vector3.FORWARD
	light.global_transform = Transform3D(Basis.looking_at(-dir, up), Vector3.ZERO)
