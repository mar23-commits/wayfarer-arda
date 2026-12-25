## The player's graphics choices: a preset (Low to Ultra, world/quality.gd) and, for each part of the
## picture, a choice of its own that is kept over the preset's. Shown by world/graphics_page.gd.
class_name Graphics
extends RefCounted

## key -> {part, name, help, choices, preset: the choice at Low, Medium, High and Ultra}. A single
## number for `preset` is a choice the presets leave alone. The first choice of a costly part is always
## the cheapest one.
const OPTIONS := {
	"vsync": {"part": "Picture", "name": "Vertical sync", "choices": ["Off", "On", "Adaptive"], "preset": 1,
		"help": "Shows only whole frames, so that the picture never tears. Adaptive lets go when the game runs slower than the screen."},
	"fps": {"part": "Picture", "name": "Frame rate limit", "choices": ["None", "30", "60", "90", "120", "144"], "preset": 0,
		"help": "A steady 30 or 60 often feels better than a rate that jumps, and keeps a laptop cool."},
	"scale": {"part": "Picture", "name": "Resolution scale", "choices": ["50 %", "59 %", "67 %", "77 %", "85 %", "100 %"], "preset": [1, 3, 5, 5],
		"help": "The land is drawn with this share of the screen's dots and then enlarged. The strongest single way to win speed."},
	"aa": {"part": "Picture", "name": "Anti-aliasing", "choices": ["Off", "FXAA", "SMAA", "TAA", "FSR 2", "MSAA 4x"], "preset": [4, 4, 3, 3],
		"help": "Smooths jagged edges. FSR 2 is best together with a lower resolution scale. MSAA is sharp but heavy."},
	"sharp": {"part": "Picture", "name": "Sharpening", "choices": ["Soft", "Normal", "Strong"], "preset": 1,
		"help": "How crisp the enlarged picture is made. Only for FSR (a resolution scale below 100 %, or FSR 2)."},
	"hdr": {"part": "Picture", "name": "HDR screen", "choices": ["Off", "On"], "preset": 0,
		"help": "Brighter suns and fires on a screen that has HDR, when Windows has it turned on. Does nothing on other screens."},
	"tone": {"part": "Picture", "name": "Tone mapping", "choices": ["AgX", "ACES", "Filmic"], "preset": 0,
		"help": "How bright light is brought down to what a screen can show. AgX is soft and true, ACES has strong contrast like many films and games."},

	"shadows": {"part": "Light and shadow", "name": "Soft shadows", "choices": ["Low", "Medium", "High", "Ultra"], "preset": [0, 1, 2, 3],
		"help": "How sharp shadows are close by, how softly they fade, and how far off they are drawn."},
	"ray": {"part": "Light and shadow", "name": "Ray tracing", "choices": ["Off", "Low", "High"], "preset": 0,
		"help": "Ambient occlusion from real rays: soft shade under eaves, in lanes and round trunks. Made for RTX cards and others with ray tracing hardware: very slow on a GTX card."},
	"gi": {"part": "Light and shadow", "name": "Bounced light", "choices": ["Off", "Screen", "Full", "Full, far"], "preset": [0, 1, 2, 3],
		"help": "Global illumination: light that comes back from grass and walls. Screen uses only what is in view, Full (SDFGI) all that is near."},
	"ao": {"part": "Light and shadow", "name": "Ambient occlusion", "choices": ["Off", "Low", "Medium", "High"], "preset": [0, 1, 2, 3],
		"help": "Soft shade in corners, in grass and where things meet the ground."},
	"reflections": {"part": "Light and shadow", "name": "Reflections", "choices": ["Sky only", "Water", "Water and wet ground", "Fine"], "preset": [0, 1, 2, 3],
		"help": "Screen-space reflections: banks, bridges and trees mirrored in the water, and in the wet ground after rain."},
	"caustics": {"part": "Light and shadow", "name": "Water caustics", "choices": ["Off", "On"], "preset": [0, 1, 1, 1],
		"help": "The net of sunlight that moves over the bed in clear shallows."},
	"fog": {"part": "Light and shadow", "name": "Volumetric fog", "choices": ["Off", "Low", "Medium", "High"], "preset": [0, 1, 2, 3],
		"help": "Mist with sunbeams in it, thickest at dawn and in the woods."},
	"bloom": {"part": "Light and shadow", "name": "Bloom", "choices": ["Off", "On"], "preset": 1,
		"help": "The glow round fires, lamps and the sun."},

	"grass": {"part": "Detail", "name": "Grass", "choices": ["Low", "Medium"], "preset": [0, 1, 1, 1],
		"help": "How thick the grass stands, and whether it is drawn far off."},
	"far": {"part": "Detail", "name": "View distance", "choices": ["Low", "Medium", "High", "Ultra"], "preset": [0, 1, 2, 3],
		"help": "How far off trees are drawn, how soon things are simplified, and whether houses have their ivy and yards."},
	"filter": {"part": "Detail", "name": "Texture filtering", "choices": ["2x", "4x", "8x", "16x"], "preset": [1, 2, 3, 3],
		"help": "Anisotropic filtering: keeps the ground sharp where one looks along it. Costs next to nothing."},
	"skin": {"part": "Detail", "name": "Skin", "choices": ["Low", "Medium", "High"], "preset": [0, 1, 1, 2],
		"help": "Subsurface scattering: light that sinks into skin and makes a face look alive."},

	"blur": {"part": "Camera", "name": "Motion blur", "choices": ["Off", "Low", "High"], "preset": 0,
		"help": "Smears what moves fast, as a film camera does. Turn it off if it makes you unwell."},
	"dof": {"part": "Camera", "name": "Depth of field", "choices": ["Off", "In talk"], "preset": [0, 1, 1, 1],
		"help": "Softens the land behind the one you talk with."},
	"grain": {"part": "Camera", "name": "Film grain", "choices": ["Off", "On"], "preset": 0,
		"help": "A fine, living grain like old film."},
	"vignette": {"part": "Camera", "name": "Vignette", "choices": ["Off", "On"], "preset": 0,
		"help": "Darkens the corners of the view a little."},
	"fringe": {"part": "Camera", "name": "Chromatic aberration", "choices": ["Off", "On"], "preset": 0,
		"help": "Colours part a little at the edges of the view, as in a real lens."},
}
const SCALES := [0.5, 0.59, 0.67, 0.77, 0.85, 1.0]
const RATES := [0, 30, 60, 90, 120, 144]
const BRIGHT := "brightness"      # its own slider, 0.6 to 1.6

static var brightness := 1.0      # read by world/sky_rig.gd
static var talk_blur := true      # read by world/hero.gd
static var effects: CameraEffects
static var ray: RayShade

static func preset_value(key: String, level: int) -> int:
	var p: Variant = OPTIONS[key].preset
	return int(p[level]) if p is Array else int(p)

## Every choice as it stands: the player's own where there is one, else the preset's.
static func values(level: int) -> Dictionary:
	var v := {}
	for key: String in OPTIONS:
		var own := int(SettingsStore.get_value("gfx_" + key, -1))
		v[key] = own if own >= 0 and own < (OPTIONS[key].choices as Array).size() else preset_value(key, level)
	return v

## Whether any part the presets rule has been chosen apart from them.
static func is_custom(level: int) -> bool:
	var v := values(level)
	return OPTIONS.keys().any(func(k: String) -> bool: return OPTIONS[k].preset is Array and v[k] != preset_value(k, level))

static func choose(key: String, choice: int, level: int) -> void:
	SettingsStore.set_value("gfx_" + key, -1 if OPTIONS[key].preset is Array and choice == preset_value(key, level) else choice)

## A preset was picked: it rules again over all that presets rule.
static func forget_own() -> void:
	for key: String in OPTIONS:
		if OPTIONS[key].preset is Array:
			SettingsStore.set_value("gfx_" + key, -1)

## The preset's own values, whatever the player has chosen (for pictures and tests).
static func of_preset(level: int) -> Dictionary:
	var v := {}
	for key: String in OPTIONS:
		v[key] = preset_value(key, level)
	return v

static func apply(v: Dictionary, env: Environment, sun: DirectionalLight3D, vp: Viewport) -> void:
	var rs := RenderingServer
	# Light that bounces. SDFGI is the heaviest effect of all.
	env.sdfgi_enabled = v.gi >= 2
	env.sdfgi_cascades = 4 if v.gi <= 2 else 6
	env.sdfgi_min_cell_size = 0.8 if v.gi <= 2 else 0.4
	env.ssil_enabled = v.gi == 1
	env.ssao_enabled = v.ao >= 1
	rs.environment_set_ssao_quality([rs.ENV_SSAO_QUALITY_VERY_LOW, rs.ENV_SSAO_QUALITY_LOW, rs.ENV_SSAO_QUALITY_MEDIUM, rs.ENV_SSAO_QUALITY_HIGH][v.ao], true, 0.5, 2, 50, 300)
	env.volumetric_fog_enabled = v.fog >= 1
	rs.environment_set_volumetric_fog_volume_size([64, 64, 96, 128][v.fog], [48, 64, 96, 128][v.fog])
	env.glow_enabled = v.bloom == 1
	env.tonemap_mode = [Environment.TONE_MAPPER_AGX, Environment.TONE_MAPPER_ACES, Environment.TONE_MAPPER_FILMIC][v.tone]
	env.tonemap_white = [1.0, 6.0, 6.0][v.tone]
	# Shadows.
	rs.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][v.shadows], true)
	var soft: int = [rs.SHADOW_QUALITY_SOFT_VERY_LOW, rs.SHADOW_QUALITY_SOFT_LOW, rs.SHADOW_QUALITY_SOFT_MEDIUM, rs.SHADOW_QUALITY_SOFT_HIGH][v.shadows]
	rs.directional_soft_shadow_filter_set_quality(soft)
	rs.positional_soft_shadow_filter_set_quality(soft)
	sun.directional_shadow_max_distance = [220.0, 320.0, 450.0, 600.0][v.shadows]
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if v.shadows == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	# Reflections: the water follows its own rays (shaders/water.gdshader), wet ground uses the engine's.
	WaterLook.set_quality([0, 14, 18, 32][v.reflections], v.caustics == 1)
	env.ssr_enabled = v.reflections >= 2
	env.ssr_max_steps = 32 if v.reflections == 2 else 64
	rs.environment_set_ssr_half_size(v.reflections == 2)
	rs.sub_surface_scattering_set_quality([rs.SUB_SURFACE_SCATTERING_QUALITY_LOW, rs.SUB_SURFACE_SCATTERING_QUALITY_MEDIUM, rs.SUB_SURFACE_SCATTERING_QUALITY_HIGH][v.skin])
	# The picture's dots: how many are drawn, and how edges are smoothed.
	var scale: float = SCALES[v.scale]
	vp.scaling_3d_scale = scale
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if v.aa == 4 else Viewport.SCALING_3D_MODE_FSR if scale < 1.0 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.fsr_sharpness = [1.2, 0.4, 0.0][v.sharp]
	vp.use_taa = v.aa == 3      # (FSR 2 smooths over time by itself)
	vp.screen_space_aa = Viewport.SCREEN_SPACE_AA_FXAA if v.aa == 1 else Viewport.SCREEN_SPACE_AA_SMAA if v.aa == 2 else Viewport.SCREEN_SPACE_AA_DISABLED
	vp.msaa_3d = Viewport.MSAA_4X if v.aa == 5 else Viewport.MSAA_DISABLED
	vp.mesh_lod_threshold = [4.0, 2.0, 1.0, 1.0][v.far]
	vp.anisotropic_filtering_level = [Viewport.ANISOTROPY_2X, Viewport.ANISOTROPY_4X, Viewport.ANISOTROPY_8X, Viewport.ANISOTROPY_16X][v.filter]
	# The camera.
	talk_blur = v.dof == 1
	brightness = float(SettingsStore.get_value(BRIGHT, 1.0))
	if effects:
		effects.set_choices(v.blur, v.fringe == 1, v.vignette == 1, v.grain == 1)
	if ray:
		ray.set_level(v.ray, v.aa == 5)

## The window's own choices, not for tests and pictures.
static func apply_window(v: Dictionary, window: Window) -> void:
	Engine.max_fps = RATES[v.fps]
	if DisplayServer.get_name() == "headless":
		return
	DisplayServer.window_set_vsync_mode([DisplayServer.VSYNC_DISABLED, DisplayServer.VSYNC_ENABLED, DisplayServer.VSYNC_ADAPTIVE][v.vsync])
	var hdr: bool = v.hdr == 1 and hdr_can()
	window.use_hdr_2d = hdr
	window.hdr_output_requested = hdr

static func hdr_can() -> bool:
	return DisplayServer.get_name() != "headless" and DisplayServer.window_is_hdr_output_supported()

## Whether this card and driver can follow rays at all.
static func ray_can() -> bool:
	var rd := RenderingServer.get_rendering_device()
	return rd != null and rd.has_feature(RenderingDevice.SUPPORTS_RAYTRACING_PIPELINE)
