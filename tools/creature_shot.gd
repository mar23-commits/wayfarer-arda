## The animals in a row, to check them by eye (world/creature_model.gd):
## godot --path . --resolution 1600x700 --script res://tools/creature_shot.gd -- out.png [yaw in degrees] [seconds into the move] [move] [feed 0..1] [kinds, by commas]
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
	var kinds: PackedStringArray = a[5].split(",") if a.size() > 5 else PackedStringArray(["hen", "cat", "dog", "sheep", "cow"])
	var made: Array = []
	var wide := 0.0
	for i in kinds.size():
		var one := CreatureModel.new()
		root.add_child(one)
		var rng := RandomNumberGenerator.new()
		rng.seed = i
		one.setup(kinds[i], rng)
		one.rotation.y = deg_to_rad(float(a[1]) if a.size() > 1 else 90.0)
		var clip: String = a[3] if a.size() > 3 else "idle"
		var at := float(a[2]) if a.size() > 2 else 0.0
		if one.player and one.player.has_animation(clip):
			one.player.play(clip)
			one.player.seek(at, true)
			one.player.pause()
		elif clip in ["walk", "run"]:
			for k in 40:
				one.go(2.0 if clip == "run" else 0.6, clip == "run", 0.01 + at * 0.005)
		else:
			one.feed_at(float(a[4]) if a.size() > 4 else 0.0)
		var long := 0.0
		for mi: MeshInstance3D in one.find_children("*", "MeshInstance3D", true, false):
			long = maxf(long, mi.get_aabb().size.z * one.get_child(0).scale.z)
		one.position.x = wide + long * 0.6
		wide += long * 1.2 + 0.05
		made.append(one)
	for one: Node3D in made:
		one.position.x -= wide * 0.5
	var cam := Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	var back := maxf(wide * 0.5 / (tan(deg_to_rad(15.0)) * 1600.0 / 700.0), 0.8)
	cam.position = Vector3(0, back * 0.2, back)
	cam.look_at(Vector3(0, back * 0.06, 0))
	for k in 4:
		await process_frame
	get_root().get_texture().get_image().save_png(a[0])
	quit()
