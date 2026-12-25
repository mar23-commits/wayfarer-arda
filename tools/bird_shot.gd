## Every bird on the wing, to check them by eye:
## godot --path . --resolution 1600x900 --script res://tools/bird_shot.gd -- out.png [seconds]
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var root := Node3D.new()
	get_root().add_child(root)
	await process_frame
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.62, 0.7, 0.8)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.75, 0.8)
	env.ambient_light_energy = 0.7
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-50, 25, 0)
	sun.light_energy = 1.3
	root.add_child(sun)
	var i := 0
	for kind: String in BirdLife.KINDS:
		for view in 2:
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.use_custom_data = true
			mm.use_colors = true
			mm.mesh = BirdMesh.of(kind)
			mm.instance_count = 1
			var b := Basis.from_euler(Vector3(-0.3, 0.9, 0.0) if view == 0 else Vector3(PI * 0.5, 0.0, 0.0))
			mm.set_instance_transform(0, Transform3D(b, Vector3((i % 7) * 2.4 - 7.2, 3.4 - (i / 7) * 4.6 - view * 2.2, 0)))
			mm.set_instance_color(0, Color.WHITE)
			mm.set_instance_custom_data(0, Color(i * 0.13, BirdLife.KINDS[kind].beat, 1.0 if view == 1 else 0.0, 0))
			var mi := MultiMeshInstance3D.new()
			mi.multimesh = mm
			root.add_child(mi)
		i += 1
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = 9.8
	root.add_child(cam)
	cam.position = Vector3(0, 0, 8)
	for k in 6:
		await process_frame
	get_root().get_texture().get_image().save_png(a[0])
	quit()
