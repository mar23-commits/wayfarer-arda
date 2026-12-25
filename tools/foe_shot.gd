## Pictures of the foes of world/foe.gd, side by side, blade out.
## xvfb-run godot --path . --resolution 1500x800 --script res://tools/foe_shot.gd -- out.png [yaw]
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	Outfit.threads = false
	var stage := HeroStage.new()
	get_root().add_child(stage)
	await process_frame
	stage.show_hero(HeroShape.plain("man", HeroLook.now("man")))
	var x := 0.0
	var all: Array = Townsfolk.read_list("res://assets/people/orcs.json")
	for i in all.size():
		var info: Dictionary = all[i]
		var k := FoeKinds.of(info.foe)
		var p := Person.new()
		p.model_path = info.model
		p.tints = Townsfolk.to_tints(info.tints)
		stage.add_child(p)
		x -= 0.75 + 0.45 * float(k.size)
		p.position = Vector3(x, 0, 0)
		p.rotation.y = PI + deg_to_rad(float(a[1]) if a.size() > 1 else 15.0)
		p.scale = Vector3.ONE * float(k.size)
		p.give_sword(k.blade)
		if k.get("shield", false):
			p.give_shield(WeaponFactory.shield(true))
		p.stoop(0.3 if info.foe != "troll" else 0.2)
		p.set_drawn(true)
		for f in 3:
			p.animate(0.03, 0.0, false, true)
	stage.look_at_part("Body", true)
	RenderingServer.render_loop_enabled = false
	for i in 80:
		await process_frame
	RenderingServer.render_loop_enabled = true
	var cam := get_root().get_camera_3d()
	cam.top_level = true
	cam.look_at_from_position(Vector3(x * 0.5, 1.6, 6.2), Vector3(x * 0.5, 1.35, 0))
	cam.fov = 42.0
	await RenderingServer.frame_post_draw
	await RenderingServer.frame_post_draw
	get_root().get_texture().get_image().save_png(a[0])
	quit()
