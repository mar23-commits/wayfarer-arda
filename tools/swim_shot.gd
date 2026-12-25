## Renders the hero in deep water at moments of a stroke, for checking the pose by eye:
## godot --path . --script res://tools/swim_shot.gd -- out.png swim|tread [yaw in degrees] [height] [clear]
extends SceneTree

func _init() -> void:
	Outfit.threads = false
	var a := OS.get_cmdline_user_args()
	var world := Node3D.new()
	get_root().add_child(world)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.65, 0.72)
	env.ambient_light_energy = 0.8
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	world.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-45, 40, 0)
	sun.light_energy = 1.6
	world.add_child(sun)
	if a.size() < 5:
		var water := MeshInstance3D.new()
		var plane := PlaneMesh.new()
		plane.size = Vector2(60, 60)
		water.mesh = plane
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.12, 0.2, 0.2, 0.72)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.roughness = 0.1
		water.material_override = m
		world.add_child(water)
	var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	var laid := 1.0 if a[1] == "swim" else 0.0
	await process_frame
	for i in 5:
		var p := Person.new()
		p.model_path = "res://assets/people/hero.glb"
		world.add_child(p)
		p.give_sword()
		p.give_bow()
		p.work = a[1]
		p.animate(0.03, 0.0, false, true)
		var tilt := lerpf(Swimming.UPRIGHT, Swimming.LAID, laid)
		var turn := Basis(Vector3.UP, deg_to_rad(float(a[2]) if a.size() > 2 else 90.0)) * Basis(Vector3.RIGHT, -tilt)
		var chest := Vector3((i - 2) * 1.9, -Waters.SINK + Swimming.CHEST - 0.06 * laid, 0.0)
		p.transform = Transform3D(turn, chest - turn * Vector3(0.0, Swimming.CHEST, 0.0))
		p._player.play(p._player.current_animation, 0.0)
		p._player.seek(p._player.current_animation_length * i / 5.0, true)
		p._player.speed_scale = 0.0
	var cam := Camera3D.new()
	world.add_child(cam)
	cam.position = Vector3(0, float(a[3]) if a.size() > 3 else 1.2, 5.2)
	cam.look_at(Vector3(0, -0.15, 0))
	cam.fov = 40.0
	cam.make_current()
	for k in 30:
		await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(a[0])
	print("saved")
	quit()
