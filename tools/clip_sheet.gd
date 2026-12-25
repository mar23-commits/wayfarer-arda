## Renders one animation clip at several moments side by side, to judge a move at a glance.
## godot --path . --script res://tools/clip_sheet.gd -- model.glb out.png clip yaw t1,t2,t3...
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	doc.append_from_file(a[0], st)
	var model := doc.generate_scene(st) as Node3D
	var root := Node3D.new()
	get_root().add_child(root)
	root.add_child(model)
	model.rotation_degrees.y = float(a[3])
	var beast: bool = a[0].contains("pony") or a[0].contains("deer") or a[0].contains("boar")
	if beast:
		model.scale = Vector3.ONE * (1.0 if a[0].contains("boar") else 0.55)   # beasts keep their own materials
	elif a[0].contains("creatures"):
		WolfLook.apply(model, Color(1, 1, 1))
	else:
		PersonLook.apply(model, {"tunic": Color(0.5, 0.5, 0.33), "breeches": Color(0.55, 0.47, 0.38)})
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.65, 0.72)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 2.0
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.fov = 34.0
	cam.position = Vector3(0, 1.0, 4.6)
	root.add_child(cam)
	await process_frame
	cam.look_at(Vector3(0, 0.9, 0))
	cam.current = true
	var ap: AnimationPlayer = model.find_children("*", "AnimationPlayer", true, false)[0]
	Steady.put(ap, a[0])      # (as the game plays them)
	var sk: Skeleton3D = model.find_children("*", "Skeleton3D", true, false)[0]
	var grip := WeaponFactory.GRIP_XFORM()
	if a.size() > 5:   # x,y,z degrees then x,y,z metres
		var g := (a[5] as String).split(",")
		grip = Transform3D(Basis.from_euler(Vector3(deg_to_rad(float(g[0])), deg_to_rad(float(g[1])), deg_to_rad(float(g[2])))), Vector3(float(g[3]), float(g[4]), float(g[5])))
	if a[2].begins_with("bow"):
		var bxf := WeaponFactory.BOW_XFORM()
		if a.size() > 5:
			bxf = grip
		WeaponFactory.put_in_left_hand(sk, WeaponFactory.bow(), bxf)
	elif sk.find_bone("RightHand") >= 0 and OS.get_environment("BARE") == "":
		WeaponFactory.put_in_hand(sk, WeaponFactory.sword(), grip)
	var times := (a[4] as String).split(",")
	var sheet: Image = null
	for i in times.size():
		ap.play(a[2])
		ap.seek(float(times[i]), true)
		ap.pause()
		for k in range(3):
			await process_frame
		var img := get_root().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		var w := img.get_width() / 2
		var x0 := w / 2
		if beast:   # a beast is long: keep the whole frame
			w = img.get_width()
			x0 = 0
		var part := img.get_region(Rect2i(x0, 0, w, img.get_height()))
		if sheet == null:
			sheet = Image.create(w * times.size(), img.get_height(), false, Image.FORMAT_RGB8)
		sheet.blit_rect(part, Rect2i(0, 0, w, img.get_height()), Vector2i(i * w, 0))
	sheet.save_png(a[1])
	print("saved ", a[1])
	quit()
