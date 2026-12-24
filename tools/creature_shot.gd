## The farm animals in a row, to check them by eye:
## godot --path . --resolution 1600x700 --script res://tools/creature_shot.gd -- out.png [yaw in degrees] [seconds into the move] [move] [feed 0..1] [any word: hens and dogs, close to]
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var root := Node3D.new()
	get_root().add_child(root)
	await process_frame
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
	sun.rotation_degrees = Vector3(-40, 25, 0)
	sun.light_energy = 1.6
	root.add_child(sun)
	var x := -2.6
	var close := a.size() > 5
	for kind: String in (["hen", "hen", "hen", "dog", "dog", "dog"] if close else ["hen", "cat", "dog", "sheep", "cow"]):
		var one := FarmAnimal.new()
		root.add_child(one)
		one.setup(kind, get_root().get_child_count() + int(x * 10.0))
		one.position.x = x
		one.rotation.y = deg_to_rad(float(a[1]) if a.size() > 1 else 90.0)
		one.pose(a[3] if a.size() > 3 else "idle", float(a[2]) if a.size() > 2 else 0.0, float(a[4]) if a.size() > 4 else 0.0)
		x += {"hen": 0.55 if close else 0.8, "cat": 1.0, "dog": 0.8 if close else 1.4, "sheep": 2.0}.get(kind, 0.0)
	var cam := Camera3D.new()
	cam.fov = 40.0
	root.add_child(cam)
	cam.position = Vector3(-1.0, 0.8, 2.6) if close else Vector3(0, 1.0, 5.2)
	cam.look_at(Vector3(-0.6, 0.3, 0) if close else Vector3(0, 0.6, 0))
	for k in 4:
		await process_frame
	get_root().get_texture().get_image().save_png(a[0])
	quit()
