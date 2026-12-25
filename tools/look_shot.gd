## Pictures of heroes as "Make your hero" can make them, side by side.
## godot --path . --script res://tools/look_shot.gd -- looks.json out.png [face|full|both] [columns] [yaw]
## looks.json: a list of looks (core/hero_shape.gd; what is left out is as one of that people is made), or a number: so many by chance.
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	Outfit.threads = false
	var root := Node3D.new()
	get_root().add_child(root)
	var stage := HeroStage.new()
	root.add_child(stage)
	await process_frame
	var list = JSON.parse_string(FileAccess.get_file_as_string(a[0]) if FileAccess.file_exists(a[0]) else a[0])
	if not list is Array:
		var rng := RandomNumberGenerator.new()
		rng.seed = 7
		var n := int(list)
		list = []
		for i in n:
			list.append(HeroShape.by_chance("man" if i < n / 2 else "woman", rng))
	var views: Array = [a[2]] if a.size() > 2 and a[2] != "both" else ["face", "full"]
	var cols := int(a[3]) if a.size() > 3 else 6
	var tiles: Array = []
	for d: Dictionary in list:
		var body: String = d.get("body", "man")
		var t0 := Time.get_ticks_msec()
		var whole := HeroShape.plain_kin(body, d.get("people", "men"), HeroLook.now(body))
		whole.merge(d, true)
		stage.show_hero(HeroShape.sound(whole, HeroLook.now(body)))
		if d.has("worn"):      # {"worn": {"blade": "hand_axe", ...}, "drawn": true}: with this gear
			if stage.hero.sword == null:
				stage.hero.give_sword()
				stage.hero.give_bow()
			GearLook.dress(stage.hero, d.worn)
			stage.hero.set_drawn(d.get("drawn", false))
			if d.get("bow_out", false):
				stage.hero.set_bow_out(true)
		print("made in ", Time.get_ticks_msec() - t0, " ms")
		stage.turn = deg_to_rad(float(a[4]) if a.size() > 4 else 20.0)
		stage.over = float(OS.get_environment("OVER"))
		for v: String in views:
			stage.look_at_part("Head" if v == "face" else "Body", true)
			RenderingServer.render_loop_enabled = false
			for i in 110 if v == views[0] else 2:
				await process_frame
			RenderingServer.render_loop_enabled = true
			await RenderingServer.frame_post_draw
			await RenderingServer.frame_post_draw
			var img := get_root().get_texture().get_image()
			img.convert(Image.FORMAT_RGB8)
			tiles.append(img)
	var w: int = tiles[0].get_width()
	var h: int = tiles[0].get_height()
	var sheet := Image.create_empty(w * mini(cols, tiles.size()), h * ceili(tiles.size() / float(cols)), false, Image.FORMAT_RGB8)
	for i in tiles.size():
		sheet.blit_rect(tiles[i], Rect2i(0, 0, w, h), Vector2i(i % cols * w, i / cols * h))
	sheet.save_png(a[1])
	quit()
