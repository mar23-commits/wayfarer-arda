## Renders a model from the side, front, top and three-quarter, to check a downloaded model.
## godot --path . --script res://tools/model_views.gd -- model.glb out.png [size]
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var doc := GLTFDocument.new()
	var st := GLTFState.new()
	if doc.append_from_file(a[0], st) != OK:
		print("cannot read ", a[0])
		quit()
		return
	var model := doc.generate_scene(st) as Node3D
	var root := Node3D.new()
	get_root().add_child(root)
	root.add_child(model)
	var size := float(a[2]) if a.size() > 2 else 2.0
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.7, 0.72, 0.75)
	env.ambient_light_energy = 0.8
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 30, 0)
	sun.light_energy = 1.5
	root.add_child(sun)
	var cam := Camera3D.new()
	cam.projection = Camera3D.PROJECTION_ORTHOGONAL
	cam.size = size
	root.add_child(cam)
	cam.current = true
	var c := Vector3(0, size * 0.3, 0)
	var views := [Vector3(5, 0, 0), Vector3(0, 0, 5), Vector3(0, 5, 0.01), Vector3(3.5, 2.5, 3.5)]
	var sheet: Image = null
	for i in views.size():
		cam.position = c + views[i]
		cam.look_at(c)
		for k in range(3):
			await process_frame
		var img := get_root().get_texture().get_image()
		img.convert(Image.FORMAT_RGB8)
		if sheet == null:
			sheet = Image.create(img.get_width() * 2, img.get_height() * 2, false, Image.FORMAT_RGB8)
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i((i % 2) * img.get_width(), (i / 2) * img.get_height()))
	sheet.save_png(a[1])
	print("saved ", a[1])
	quit()
