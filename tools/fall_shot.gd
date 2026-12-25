## Renders someone falling and lying on a slope, seen as the hero's camera sees them (Hero.FALLEN_*):
## godot --path . --script res://tools/fall_shot.gd -- who out.png [slope in degrees] [yaw in degrees] [seconds]
extends SceneTree

func _init() -> void:
	Outfit.threads = false
	var a := OS.get_cmdline_user_args()
	var slope := deg_to_rad(float(a[2]) if a.size() > 2 else 0.0)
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
	sun.rotation_degrees = Vector3(-45, 40, 0)
	sun.light_energy = 1.6
	sun.shadow_enabled = true
	root.add_child(sun)
	var hill := StaticBody3D.new()
	hill.rotation.z = slope
	root.add_child(hill)
	var size := Vector3(20, 1, 20)
	var box := BoxShape3D.new()
	box.size = size
	var shape := CollisionShape3D.new()
	shape.shape = box
	shape.position.y = -0.5
	hill.add_child(shape)
	var turf := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	turf.mesh = mesh
	turf.position.y = -0.5
	var green := StandardMaterial3D.new()
	green.albedo_color = Color(0.3, 0.36, 0.2)
	turf.material_override = green
	hill.add_child(turf)
	var p := Person.new()
	var story: Dictionary = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/story.json"))
	var info: Dictionary = story[a[0]] if story.has(a[0]) else {"model": "res://assets/people/%s.glb" % a[0], "tints": {}}
	p.model_path = info.model
	p.tints = Townsfolk.to_tints(info.tints)
	root.add_child(p)
	p.rotation.y = deg_to_rad(float(a[3]) if a.size() > 3 else 0.0)
	p.give_sword()
	p.set_drawn(true)
	var cam := Camera3D.new()
	root.add_child(cam)
	cam.position = Vector3(0, Hero.FALLEN_EYE, 0) + Basis(Vector3.RIGHT, Hero.FALLEN_PITCH) * Vector3(0, 0, Hero.FALLEN_ZOOM)
	cam.rotation.x = Hero.FALLEN_PITCH
	cam.make_current()
	for i in 5:
		p.animate(1.0 / 30.0, 0.0, false, true)
		await physics_frame
	p.play_action("fall", 1.0, 0.1, true)
	var left := float(a[4]) if a.size() > 4 else 2.0
	while left > 0.0:
		await physics_frame
		p.animate(1.0 / 60.0, 0.0, false, true)
		left -= 1.0 / 60.0
	await process_frame
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(a[1])
	print("saved ", a[1], " lift ", p._lying._lift, " slope ", p._lying._slope)
	quit()
