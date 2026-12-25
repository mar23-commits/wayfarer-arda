## Renders a Person moving (to check springs on hair and skirts, and the animation in motion).
## godot --path . --script res://tools/motion_shot.gd -- res://assets/people/x.glb out.png speed seconds [yaw,yaw,...] [work]
## (Only the last moment is drawn, once from each side.)
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var root := Node3D.new()
	get_root().add_child(root)
	var env := Environment.new()
	env.background_mode = Environment.BG_COLOR
	env.background_color = Color(0.55, 0.62, 0.7)
	env.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	env.ambient_light_color = Color(0.6, 0.65, 0.72)
	env.ambient_light_energy = 0.6
	env.tonemap_mode = Environment.TONE_MAPPER_AGX
	var we := WorldEnvironment.new()
	we.environment = env
	root.add_child(we)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-35, 30 if OS.get_environment("SUN") == "" else float(OS.get_environment("SUN")), 0)
	sun.light_energy = 2.0
	sun.shadow_enabled = true
	root.add_child(sun)
	var fill := DirectionalLight3D.new()      # (a little light on the other side)
	fill.rotation_degrees = sun.rotation_degrees + Vector3(0, 180, 0)
	fill.light_energy = 0.7
	root.add_child(fill)
	var holder := Node3D.new()
	root.add_child(holder)
	var p := Person.new()
	p.model_path = a[0]
	if OS.get_environment("WHO") != "":   # that person's own colours
		p.tints = PersonLook.tints_of(OS.get_environment("WHO"))
	holder.add_child(p)
	var speed := float(a[2])
	var secs := float(a[3])
	var yaws := Array((a[4] if a.size() > 4 else "90").split(","))
	var yaw := deg_to_rad(float(yaws[0]))
	p.work = a[5] if a.size() > 5 else ""
	p.rotation.y = yaw
	var cam := Camera3D.new()
	cam.fov = 30.0
	root.add_child(cam)
	cam.current = true
	var dir := Vector3(-sin(yaw), 0, -cos(yaw))
	var t := 0.0
	var dt := 1.0 / 60.0
	Outfit.threads = false      # (every moment is worked out before it is drawn; run with --fixed-fps 60)
	await process_frame
	if OS.get_environment("HIDE") != "":   # look under a cloak: HIDE=Cloak
		for m in p.find_children(OS.get_environment("HIDE") + "*", "MeshInstance3D", true, false):
			m.visible = false
	RenderingServer.render_loop_enabled = false
	# A blow: ACT=attack_quick:0.3 is drawn 0.3 seconds into it.
	var act := OS.get_environment("ACT")
	var struck := false
	while t < secs:
		if act != "" and not struck and t >= secs - float(act.get_slice(":", 1)):
			struck = true
			p.play_action(act.get_slice(":", 0), 1.0, 0.1, true)
		p.animate(dt, speed, false, true)
		if OS.get_environment("TURN") != "" and t > secs - 0.35:      # TURN=4: turns so quickly (radians a second) at the end
			var by := float(OS.get_environment("TURN")) * dt
			p.rotation.y += by
			dir = dir.rotated(Vector3.UP, by)
			yaw += by
		holder.position += dir * speed * dt
		await process_frame
		t += dt
	RenderingServer.render_loop_enabled = true
	var sheet: Image = null
	for i in yaws.size():
		var round_ := yaw - deg_to_rad(float(yaws[i]))
		var near := OS.get_environment("CLOSE").split(",") if OS.get_environment("CLOSE") != "" else PackedStringArray(["4.6", "0.95"])      # how far off, at what height
		cam.position = holder.position + Vector3(0, float(near[1]) - 0.95, 0) + Vector3(sin(round_), 0.22, cos(round_)) * float(near[0])
		cam.look_at(holder.position + Vector3(0, float(near[1]), 0))
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
		var img := get_root().get_texture().get_image()
		if sheet == null:
			sheet = Image.create(img.get_width() * yaws.size(), img.get_height(), false, img.get_format())
		sheet.blit_rect(img, Rect2i(Vector2i.ZERO, img.get_size()), Vector2i(i * img.get_width(), 0))
	sheet.save_png(a[1])
	print("saved ", a[1])
	quit()
