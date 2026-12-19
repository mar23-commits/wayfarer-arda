## The player's settings, saved in user://settings.cfg.
class_name SettingsStore
extends RefCounted

const PATH := "user://settings.cfg"

static func get_value(key: String, default: Variant) -> Variant:
	var cfg := ConfigFile.new()
	if cfg.load(PATH) == OK:
		return cfg.get_value("settings", key, default)
	return default

static func set_value(key: String, value: Variant) -> void:
	var cfg := ConfigFile.new()
	cfg.load(PATH)
	cfg.set_value("settings", key, value)
	cfg.save(PATH)
