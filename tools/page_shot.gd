## Pictures of the pages as a player sees them: the bag, the skills, a trader's board, and the page where a hero begins.
## xvfb-run -a godot --path . --resolution 1700x1080 --script res://tools/page_shot.gd -- out_folder [bag,skills,trade,creator] [people] [calling]
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	Outfit.threads = false
	HudLook.fit(get_root())
	var people: String = a[2] if a.size() > 2 else "dwarves"
	var calling: String = a[3] if a.size() > 3 else "smith"
	await process_frame
	var s := QuestState.new(QuestBook.QUESTS)
	s.set_out(people, calling)
	s.gold = 41
	for id: String in ["mail_shirt", "round_shield", "salve", "pasty", "deer_hide", "wolf_pelt", "wolf_pelt", "ranger_letter", "hare_foot", "iron_bracers", "broad_sword", "leather_coat", "arrow_sheaf"]:
		s.items[id] = int(s.items.get(id, 0)) + 1
	for id: String in ["mail_shirt", "round_shield"]:
		Gear.put_on(id, s.items, s.worn)
	s.skills.blades = 52.3
	s.skills.speech = 27.0
	for page: String in (a[1] if a.size() > 1 else "bag,skills,trade,creator").split(","):
		var shown: Node
		if page == "creator":
			var c := Creator.new()
			c.look = Creator.plain("man", people, calling)
			get_root().add_child(c)
			shown = c
		else:
			var hero := Hero.new()
			SaveKeeper.look = Creator.plain("man", people, calling)
			if page == "bag":
				get_root().add_child(hero)
				hero.state = s
				hero.process_mode = Node.PROCESS_MODE_DISABLED
			var p: OpenPage = {"bag": BagPage, "skills": SkillsPage, "trade": TradePage}[page].new()
			p.state = s
			p.hero = hero if page == "bag" else null
			get_root().add_child(p)
			if page == "trade":
				p.trade("bree_market")
				p._say("quilted_jack")
			else:
				p.open()
				if page == "bag":
					p._show_what("broad_sword")
			shown = p
		RenderingServer.render_loop_enabled = false
		for i in 60:
			await process_frame
		RenderingServer.render_loop_enabled = true
		for i in 3:
			await RenderingServer.frame_post_draw
		get_root().get_texture().get_image().save_png(a[0].path_join(page + ".png"))
		get_root().remove_child(shown)
		shown.queue_free()
		await process_frame
	quit()
