## Works out everyone's steadier standing, walking and running (world/steady.gd) and writes
## world/data/moves/<model>.res. Run after making or changing a person's model:
## godot --headless --path . --script res://tools/bake_moves.gd [-- part/of]
extends SceneTree

func _init() -> void:
	DirAccess.make_dir_recursive_absolute("res://world/data/moves")
	var a := OS.get_cmdline_user_args()
	var part := Vector2i(int(a[0].get_slice("/", 0)) - 1, int(a[0].get_slice("/", 1))) if a.size() > 0 else Vector2i(0, 1)
	var files := Array(DirAccess.get_files_at("res://assets/people")).filter(func(f): return f.ends_with(".glb"))
	for i in files.size():
		if i % part.y != part.x or OS.get_environment("ONLY") != "" and not files[i].get_basename() in OS.get_environment("ONLY").split(","):
			continue
		var model := (load("res://assets/people/" + files[i]) as PackedScene).instantiate()
		var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
		var ap: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
		var clips := {}
		for clip: String in ["idle"] + Steady.GAITS:
			for k in ap.get_animation_list():
				if k.get_file() == clip:
					clips[clip] = ap.get_animation(k)
		var lib := Steady.library(sk, clips)
		lib.set_meta("outfit", OutfitForm.measure(model, sk))
		if OS.get_environment("SAY") != "":
			print(lib.get_meta("outfit"))
		ResourceSaver.save(lib, Steady.path_of(files[i]), ResourceSaver.FLAG_COMPRESS)
		print(files[i], " ", clips.keys())
		model.free()
	quit()
