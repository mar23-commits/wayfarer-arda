## Renders a character model in daylight for checking how it looks.
## godot --path . --script res://tools/portrait.gd -- model.glb out.png [yaw_degrees] [full]
extends SceneTree

func _init() -> void:
	Outfit.threads = false
	var a := OS.get_cmdline_user_args()
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(a[0], st) != OK:
		print("load failed")
		quit(1)
		return
	var model := doc.generate_scene(st) as Node3D
	var root := Node3D.new()
	get_root().add_child(root)
	root.add_child(model)
	model.rotation_degrees.y = float(a[2]) if a.size() > 2 else 20.0
	var p := Person.new()   # only for its default colours
	var tints: Dictionary = p.tints
	p.free()
	var who := OS.get_environment("WHO")   # WHO=gandalf: that person's own colours
	if who != "" and not PersonLook.tints_of(who).is_empty():
		tints = PersonLook.tints_of(who)
	PersonLook.apply(model, tints)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.65, 0.72)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	env.ssao_enabled = true
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 2.0
	sun.shadow_enabled = true
	root.add_child(sun)
	var cam := Camera3D.new()
	var full := a.size() > 3 and a[3] == "full"
	var hands := a.size() > 3 and a[3] == "hands"
	cam.fov = 30.0 if full else 20.0
	cam.position = Vector3(0, 1.0, 4.6) if full else Vector3(0, float(OS.get_environment("FACE_Y")) if OS.get_environment("FACE_Y") != "" else 1.62, float(OS.get_environment("FACE_DIST")) if OS.get_environment("FACE_DIST") != "" else 1.35)
	if hands:
		cam.position = Vector3(0, 1.0, 2.0)
	root.add_child(cam)
	await process_frame
	cam.look_at(Vector3(0, 0.95 if full or hands else (float(OS.get_environment("FACE_Y")) - 0.02 if OS.get_environment("FACE_Y") != "" else 1.6), 0))
	if not full and not hands and OS.get_environment("FACE_Y") == "":
		# Frame the face wherever it is (hobbits, tall Men): from the head bone.
		var sks := model.find_children("*", "Skeleton3D", true, false)
		if not sks.is_empty():
			var sk := sks[0] as Skeleton3D
			var hb := sk.find_bone("Head")
			if hb >= 0:
				var fy := (sk.global_transform * sk.get_bone_global_pose(hb)).origin.y + 0.02
				cam.position.y = fy + 0.02
				cam.look_at(Vector3(0, fy, 0))
	cam.current = true
	if a.size() > 4:
		var ap: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
		print("animations: ", ap.get_animation_list())
		ap.play(a[4])
		ap.seek(float(a[5]) if a.size() > 5 else 0.3, true)
		ap.pause()
	for i in range(8):
		await process_frame
	if OS.get_environment("BONE_DUMP") != "":
		var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
		for n in ["Hips", "LeftUpLeg", "LeftLeg", "LeftFoot", "LeftArm", "LeftForeArm", "LeftHand", "Head"]:
			var i := sk.find_bone(n)
			print("BONE ", n, " ", sk.get_bone_global_pose(i).origin, " rest ", sk.get_bone_global_rest(i).origin)
	get_root().get_texture().get_image().save_png(a[1])
	print("saved ", a[1])
	quit()
