## Renders a rider on a horse, as the Last Bridge sets them (world/last_bridge_riders.gd), from the
## side, for checking the seat: godot --path . --script res://tools/ride_shot.gd -- who out.png [yaw] [rate] [horse size] [seat] [back] [frames] [move] [frames of it]
extends SceneTree

class StillHorse extends Pony:
	func _physics_process(_dt: float) -> void:
		pass

func _init() -> void:
	Outfit.threads = false
	var a := OS.get_cmdline_user_args()
	var who := a[0]
	var root := Node3D.new()
	get_root().add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.65, 0.72)
	env.ambient_light_energy = 0.7
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30, 0)
	sun.light_energy = 2.0
	sun.shadow_enabled = true
	root.add_child(sun)
	var horse := StillHorse.new()
	horse.size = float(a[4]) if a.size() > 4 else 1.0
	root.add_child(horse)
	horse.facing = deg_to_rad(float(a[2]) if a.size() > 2 else 90.0)
	horse.rotation.y = horse.facing
	horse._apply_tint()
	var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	var info: Dictionary = story[who] if story.has(who) else {"model": "res://assets/people/%s.glb" % who, "tints": {}}
	var rider := Person.new()
	rider.model_path = info.model
	rider.tints = Townsfolk.to_tints(info.tints)
	rider.stance = "ride"
	root.add_child(rider)
	var back := -horse.forward() * (float(a[6]) if a.size() > 6 else Mounts.SEAT_BACK)
	rider.position = Vector3(back.x, float(a[5]) if a.size() > 5 else Mounts.SEAT, back.y)
	rider.scale = Vector3.ONE * float(info.get("scale", 1.0))
	rider.rotation.y = horse.facing
	var rate := float(a[3]) if a.size() > 3 else 0.15
	var cam := Camera3D.new()
	cam.fov = 24.0
	cam.position = Vector3(0, 1.5, 6.5)
	root.add_child(cam)
	await process_frame
	if rate > 0.05:
		horse._play("run" if rate > 1.2 else "canter" if rate > 0.5 else "walk", 1.0)
	Saddle.put_on(horse)
	Reins.on(horse, rider)
	cam.look_at(Vector3(0, 1.3, 0))
	if a.size() > 8:      # [move] made in the saddle, that many frames from its start
		rider.give_sword()
		rider.set_drawn(true)
		rider.stance = "ride"
	for i in int(a[7]) if a.size() > 7 else 40:
		rider.animate(1.0 / 30.0, rate, false, true)
		await process_frame
	if a.size() > 8 and a[8] != "":
		rider.play_action(a[8], 1.0, 0.08)
		for i in int(a[9]):
			rider.animate(1.0 / 30.0, rate, false, true)
			await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(a[1])
	print("saved ", a[1])
	quit()
