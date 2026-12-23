## The first scene: loads the people pack (the Windows build ships the game's people in a second
## pack beside the main one, so each download stays under the shared folder's 500 MB limit), then
## opens the world. In the editor and in tests the people are already there and nothing is loaded.
class_name Boot
extends Node

const PEOPLE_PACK := "WayfarerArda-people.pck"
const MAIN := "res://scenes/main.tscn"
const PROBE := "res://assets/people/story.json"

func _ready() -> void:
	if not FileAccess.file_exists(PROBE) and not _load_people():
		OS.alert("%s is missing. Unzip every part of the download into the same folder as the game." % PEOPLE_PACK, "Wayfarer: Arda")
		get_tree().quit(1)
		return
	get_tree().change_scene_to_file.call_deferred(MAIN)

## Beside the game's .exe, beside a main pack given with --main-pack, or in the folder it was started from.
static func pack_places() -> Array:
	var out := [OS.get_executable_path().get_base_dir()]
	var args := OS.get_cmdline_args()
	var k := args.find("--main-pack")
	if k >= 0 and k + 1 < args.size():
		out.append(String(args[k + 1]).get_base_dir())
	if OS.get_environment("PWD") != "":   # the folder the game was started from (checks here)
		out.append(OS.get_environment("PWD"))
	return out

func _load_people() -> bool:
	for dir: String in pack_places():
		var path := dir.path_join(PEOPLE_PACK)
		if FileAccess.file_exists(path) and ProjectSettings.load_resource_pack(path, false):
			return FileAccess.file_exists(PROBE)
	return false
