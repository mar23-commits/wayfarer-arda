## Graphics presets. F5 cycles them in game; the choice is saved. Medium is the default: it should run
## smoothly on most gaming PCs. What each preset holds, and the player's own choices: world/graphics.gd.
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
	Graphics.forget_own()

## A preset just as it is, whatever the player has chosen (for pictures and tests).
static func apply(level: int, env: Environment, sun: DirectionalLight3D, vp: Viewport) -> void:
	Graphics.apply(Graphics.of_preset(level), env, sun, vp)
