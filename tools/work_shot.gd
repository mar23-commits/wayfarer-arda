## A sheet of people at their daily work, to check the moves by eye (WorkMoves, WorkThings).
## godot --path . --resolution 1800x1000 --script res://tools/work_shot.gd -- model.glb out.png "hoe,sweep,..." [share of the move, default 0.4] [yaw in degrees]
extends SceneTree

const STAND := {"chop": ["block", 0.95], "hammer": ["anvil", 0.62], "wash": ["tub", 0.62], "wares": ["stall_bread", 0.95]}

func _init() -> void:
	Outfit.threads = false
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
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, 25, 0)
	sun.light_energy = 1.8
	sun.shadow_enabled = true
	root.add_child(sun)
	var floor_ := MeshInstance3D.new()
	floor_.mesh = PlaneMesh.new()
	(floor_.mesh as PlaneMesh).size = Vector2(60, 60)
	var fm := StandardMaterial3D.new()
	fm.albedo_color = Color(0.4, 0.42, 0.33)
	floor_.material_override = fm
	root.add_child(floor_)
	var moves := a[2].split(",")
	var share := float(a[3]) if a.size() > 3 else 0.4
	var yaw := deg_to_rad(float(a[4])) if a.size() > 4 else deg_to_rad(145.0)
	var per := int(ceilf(moves.size() / 2.0)) if moves.size() > 5 else moves.size()
	var people: Array = []
	for i in moves.size():
		var p := Person.new()
		p.model_path = "res://assets/people/%s" % a[0]
		p.position = Vector3((i % per - (per - 1) * 0.5) * 1.75, 0, -2.6 * (i / per))
		p.rotation.y = yaw
		root.add_child(p)
		p.work = moves[i]
		people.append(p)
		var fwd := Vector3(-sin(yaw), 0, -cos(yaw))
		if STAND.has(moves[i]):
			var t := WorkThings.thing_node(STAND[moves[i]][0])
			t.position = p.position + fwd * STAND[moves[i]][1]
			t.rotation.y = yaw + PI
			root.add_child(t)
		if WorkMoves.is_seated(moves[i]):
			var b := WorkThings.thing_node("stool")
			b.position = p.position
			b.scale = Vector3.ONE * p.skeleton().get_bone_global_rest(p.skeleton().find_bone("Hips")).origin.y / 0.88
			root.add_child(b)
	var cam := Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	cam.current = true
	var rows := 2 if moves.size() > per else 1
	cam.position = Vector3(0, 2.0 + 1.2 * (rows - 1), per * 1.55 + 1.6)
	cam.look_at(Vector3(0, 0.9, -1.2 * (rows - 1)))
	if OS.get_environment("CLOSE") != "":
		cam.position = Vector3(0, 1.3, per * 0.62 + 2.2)
		cam.look_at(Vector3(0, 0.75, 0))
	for f in (60 if OS.get_environment("LONG") != "" else 34):      # (past the blend from standing)
		for k in people.size():
			var p: Person = people[k]
			p.animate(1.0 / 60.0, 1.1 if WorkMoves.is_walk(moves[k]) else 0.0, false, true)
			var pl: AnimationPlayer = p._player
			if f > 24 and pl.current_animation != "":
				pl.seek(pl.current_animation_length * share, true)
				pl.speed_scale = 0.0
		await process_frame
	get_root().get_texture().get_image().save_png(a[1])
	print("saved ", a[1])
	quit()
