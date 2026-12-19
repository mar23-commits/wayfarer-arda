## Graphics quality levels. F5 cycles them in game; the choice is saved.
## Medium is the default: it should run smoothly on most gaming PCs.
class_name Quality
extends RefCounted

const NAMES := ["Low", "Medium", "High", "Ultra"]
const PATH := "user://settings.cfg"

static func load_level() -> int:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		# Older builds saved it under [graphics].
		var old: int = int(cfg.get_value("graphics", "quality", 1))
		return clampi(int(cfg.get_value("settings", "quality", old)), 0, 3)
	return 1

static func save_level(level: int) -> void:
	SettingsStore.set_value("quality", level)

static func apply(level: int, env: Environment, sun: DirectionalLight3D, vp: Viewport) -> void:
	# Global light bouncing (SDFGI) is the most expensive effect: High and Ultra only.
	env.sdfgi_enabled = level >= 2
	env.sdfgi_cascades = 4 if level == 2 else 6
	env.sdfgi_min_cell_size = 0.8 if level == 2 else 0.4
	env.volumetric_fog_enabled = level >= 1
	env.ssao_enabled = level >= 1
	env.ssil_enabled = level == 1   # cheap bounce light stand-in on Medium
	env.glow_enabled = true
	RenderingServer.environment_set_volumetric_fog_volume_size([64, 64, 96, 128][level], [48, 64, 96, 128][level])
	RenderingServer.environment_set_ssao_quality([RenderingServer.ENV_SSAO_QUALITY_VERY_LOW, RenderingServer.ENV_SSAO_QUALITY_LOW, RenderingServer.ENV_SSAO_QUALITY_MEDIUM, RenderingServer.ENV_SSAO_QUALITY_HIGH][level], true, 0.5, 2, 50, 300)
	RenderingServer.directional_shadow_atlas_set_size([2048, 4096, 4096, 8192][level], true)
	RenderingServer.directional_soft_shadow_filter_set_quality([RenderingServer.SHADOW_QUALITY_SOFT_VERY_LOW, RenderingServer.SHADOW_QUALITY_SOFT_LOW, RenderingServer.SHADOW_QUALITY_SOFT_MEDIUM, RenderingServer.SHADOW_QUALITY_SOFT_HIGH][level])
	sun.directional_shadow_max_distance = [220.0, 320.0, 450.0, 600.0][level]
	sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS if level == 0 else DirectionalLight3D.SHADOW_PARALLEL_4_SPLITS
	# Render below screen size and upscale with FSR 2 on the lower levels.
	vp.scaling_3d_mode = Viewport.SCALING_3D_MODE_FSR2 if level <= 1 else Viewport.SCALING_3D_MODE_BILINEAR
	vp.scaling_3d_scale = [0.59, 0.77, 1.0, 1.0][level]
	vp.use_taa = level >= 2   # FSR 2 does its own anti-aliasing
	vp.mesh_lod_threshold = [4.0, 2.0, 1.0, 1.0][level]
