## Stage 1: a test landscape of Bree-land, to judge the look before anything else is built.
extends Node3D

var heights := HeightMap.new()
var sky: SkyRig
var terrain: TerrainWorld
var walker: Hero
var bree: Bree
var east: EastLand
var far_west: FarWest
var wilds: Wilds
var shire: Shire
var marsh: Midgewater
var horizon: Horizon
var townsfolk: TownLife
var shirefolk: Townsfolk
const SHIREFOLK := "res://assets/people/shirefolk.json"
var fights: FightDirector
const WOLF_MODEL := "res://assets/creatures/wolf.glb"
const WOLVES := 4
var _overlay: Label
var _loading: Label
var _show_stats := false
var _ready_done := false
var grass: GrassField
var flora: Flora
var quality := 1
var menu: GameMenu
var hud: GameHud
var talk_page: TalkPage
var story: Story
var homes: Homes
var journal: JournalPage
var herds: Herds
var birds: Birds
var saves: SaveKeeper
var map: MapPage
var bag: BagPage
var skills_page: SkillsPage
var trade_page: TradePage
var fellows: FellowsTale
var night_tale: NightTale
var deep: Deep

const OPENING := "The twenty-fifth of September, in the year 3018. After many days on the road you see the smoke of Bree ahead. There is an inn there, the Prancing Pony, and in an inn there is always work for someone who asks."

## A person at the game is asked which tale to go on with; a run for tests or pictures is not.
func _wants_title() -> bool:
	if Array(OS.get_cmdline_user_args()).has("--title"):      # (a play run that begins as a player does)
		_press_on()
		return true
	return not TitlePage.chosen and DisplayServer.get_name() != "headless" and not Array(OS.get_cmdline_user_args()).any(func(a: String) -> bool: return a.begins_with("--shot"))

## Enter, again and again until the tale is begun (the first page, then the page where the hero is made).
func _press_on() -> void:
	while not TitlePage.chosen:
		await get_tree().create_timer(2.0).timeout
		print("[main] enter")
		PlayThrough._key("enter", true)
		PlayThrough._key("enter", false)

func _ready() -> void:
	HudLook.fit(get_window())
	_build_ui()
	print("[main] start")
	for a in OS.get_cmdline_user_args():      # --take=journey:kind, that save without asking
		if a.begins_with("--take="):
			SaveKeeper.start = SaveGame.read(a.trim_prefix("--take=").get_slice(":", 0), a.get_slice(":", 1))
			SaveKeeper.look = SaveKeeper.start.get("look", {})
		if a.begins_with("--hero="):      # --hero=file.json: with this hero (core/hero_shape.gd), for pictures and trials
			SaveKeeper.look = JSON.parse_string(FileAccess.get_file_as_string(a.trim_prefix("--hero=")))
	if _wants_title():
		await TitlePage.ask(self)
	await get_tree().process_frame
	await get_tree().process_frame
	if not heights.load_baked():
		_loading.text = "World data missing: run tools/bake_world.gd"
		return
	var mask_tex: Texture2D = load(GroundMask.PATH)
	var mask_img := mask_tex.get_image()
	if mask_img.is_compressed():
		mask_img.decompress()
	sky = SkyRig.new()
	add_child(sky)
	var saved: Dictionary = SaveKeeper.start
	if not saved.is_empty():
		SaveGame.put_clock(sky.clock, saved.clock)
	terrain = TerrainWorld.new()
	add_child(terrain)
	terrain.setup(heights)
	grass = GrassField.new()
	add_child(grass)
	grass.setup(heights, mask_tex, terrain.material.get_shader_parameter("macro_noise"))
	flora = Flora.new()
	add_child(flora)
	flora.setup(heights, mask_img)
	horizon = Horizon.new()
	add_child(horizon)
	horizon.setup(terrain.material)
	bree = Bree.new()
	add_child(bree)
	bree.setup(heights)
	for c: Vector2i in bree.tree_solids:   # the town's trees are solid like the wild ones
		flora.solids[c] = flora.solids.get(c, []) + bree.tree_solids[c]
	east = EastLand.new()
	add_child(east)
	east.setup(heights)
	var west := WestLand.new()
	add_child(west)
	west.setup(heights)
	# The Bonfire Glade inside the Old Forest, a little way in from the gate in the Hay.
	var glade := BonfireGlade.new()
	add_child(glade)
	glade.setup(heights)
	shire = Shire.new()
	add_child(shire)
	shire.setup(heights)
	quality = Quality.load_level()
	apply_quality()
	walker = Hero.new()
	add_child(walker)
	shire.on_ferry = func(by: Node3D, to: Vector2) -> void:
		if by is Hero:
			hud.say("The ferry-raft is poled out over the slow brown water, and grounds on the far side.", 4.0)
			by.global_position = Vector3(to.x, maxf(heights.height(to.x, to.y), WorldLayout.BRANDYWINE_LEVEL + 0.6) + 0.4, to.y)
			if story and story.state:
				story.state.fire(QuestBook.TRIGGERS, "ferry", "bucklebury")
	var solids := Solids.new()
	solids.flora = flora
	solids.focus = walker
	add_child(solids)
	# The folk of Bree and its villages, each with a home, a trade and a day of their own.
	# Before anything that hums or crackles.
	var sounds := Sounds.new()
	add_child(sounds)
	sounds.setup(heights, walker, sky, mask_tex)
	townsfolk = TownLife.new()
	add_child(townsfolk)
	townsfolk.setup(heights, walker, DayPlan.places())
	# The hobbits who live in the Shire's villages: the same crowd code, their own list and places.
	shirefolk = Townsfolk.new()
	add_child(shirefolk)
	var shire_list := Townsfolk.read_list(SHIREFOLK)
	shirefolk.setup(heights, walker, SHIREFOLK, ShirePlan.folk_plan(heights, shire_list.size()))
	# Stage 3: a band of brigands lying in wait by the Road west of Bree.
	fights = FightDirector.new()
	add_child(fights)
	fights.hero = walker
	fights.sky = sky
	fights.add_pack(self, WOLF_MODEL, WOLVES, WorldLayout.wolf_den(), heights)
	var arrows := Arrows.new()
	arrows.hm = heights
	arrows.director = fights
	arrows.sky = sky
	add_child(arrows)
	walker.arrows = arrows
	walker.hm = heights
	walker.director = fights
	walker.world_root = self
	# Chapter 1: the story's people, Ulbert's band in the Chetwood, and the quests.
	story = Story.new()
	if not saved.is_empty():      # before anything of the story is built from it
		SaveGame.put_story(story.state, saved.story)
		fights.fallen = SaveGame.whole(saved.get("fallen", {}))
	else:
		story.state.set_out(SaveKeeper.look.get("people", "men"), SaveKeeper.look.get("calling", "wanderer"))
	walker.state = story.state
	add_child(story)
	story.arrows = arrows
	story.setup(heights, walker, fights)
	sounds.state = story.state
	story.sky = sky
	story.pony.sky = sky
	# The small places in the wilds: ruins, huts, cairns, milestones.
	wilds = Wilds.new()
	add_child(wilds)
	wilds.setup(heights, story)
	# Travellers on the East Road now and then: dwarves going west, a peddler, a Ranger.
	var travellers := RoadTravellers.new()
	add_child(travellers)
	travellers.setup(heights, story)
	story.pony.outdoors = [terrain, grass, flora, bree, townsfolk, shirefolk, shire, east, horizon, wilds]   # (the marsh is added once built)
	var guests := InnGuests.new()
	add_child(guests)
	guests.setup(story.pony, townsfolk, "bree")
	var rain := Rain.new()
	add_child(rain)
	rain.setup(sky)
	var thunder := Thunder.new()
	add_child(thunder)
	thunder.setup(sky, walker, heights)
	homes = Homes.new()
	add_child(homes)
	homes.story = story
	homes.setup(heights, walker, [townsfolk], fights, sky, story.pony.outdoors)
	hud = GameHud.new()
	hud.story = story
	hud.director = fights
	hud.hero = walker
	hud.sky = sky
	add_child(hud)
	# Stage 5: E on a townsperson opens the talk page; time stops while you talk.
	talk_page = TalkPage.new()
	add_child(talk_page)
	for crowd: Node3D in [townsfolk, shirefolk]:
		crowd.talk_requested.connect(func(t: Talk):
			hud.visible = false     # a page hides the HUD
			talk_page.open(t))
	story.hud = hud
	homes.hud = hud
	story.talk_page = talk_page
	# Hunting and the hearth: deer and boar on the land, cooking at fires, Q to eat.
	herds = Herds.new()
	add_child(herds)
	herds.setup(heights, walker, fights, story.state)
	herds.hud = hud
	# The birds in the sky, on the fields and on the water.
	birds = Birds.new()
	add_child(birds)
	birds.setup(heights, walker, sky.clock)
	story.pony.outdoors.append(birds)
	# Chapter 2: the Midgewater's reeds, plank way, lamps and midges; Cobb Fenn on his step.
	marsh = Midgewater.new()
	add_child(marsh)
	marsh.setup(heights, walker, story.state)
	story.marsh = marsh
	story.place_fenn()
	story.place_maggot()
	story.pony.outdoors.append(marsh)
	# The night of 3 October: flashes over Weathertop, and its signs the morning after.
	var wt := WeathertopLights.new()
	add_child(wt)
	wt.setup(heights, walker, story.state, sky)
	wt.on_crown_entered = func() -> void: story._event("enter", "weathertop_crown")
	story.place_weathertop_signs()
	# The barrow with the fallen door-stone, on the north end of the Barrow-downs.
	story.place_fallen_barrow()
	# The night of 6 October: the camp in the dell and the five black shapes; the empty camp after.
	var wn := WeathertopNight.new()
	add_child(wn)
	wn.setup(heights, walker, story.state, sky, story._story_info)
	wn.hud = hud
	wn.on_dell_entered = func() -> void: story._event("enter", "weathertop_dell")
	story.place_dell_signs()
	# 8 to 11 October: the black riders on the Last Bridge; the white rider; the stone he leaves.
	var lb := LastBridgeRiders.new()
	add_child(lb)
	lb.setup(heights, walker, story.state, sky, story._story_info)
	lb.hud = hud
	lb.on_stone = func() -> void: story._event("pickup", "bridge_stone")
	# 13 October on: the Ranger's party crosses the bridge; the Trollshaws and the stone trolls.
	var tw := TrollshawsWorld.new()
	add_child(tw)
	tw.setup(heights, walker, story.state, sky, story._story_info)
	tw.hud = hud
	tw.on_event = func(on: String, key: String) -> void: story._event(on, key)
	story.place_troll_signs()
	# The far west: the Gulf, the Elf-towers on the Tower Hills, and the Grey Havens.
	far_west = FarWest.new()
	add_child(far_west)
	far_west.setup(heights, sky)
	story.pony.outdoors.append(far_west)
	# The last ship: Bag End's gate as Frodo and Sam ride out, the quay at the Havens, the feast.
	var havens := HavensTale.new()
	add_child(havens)
	havens.setup(heights, walker, story, far_west)
	havens.feast = FeastPage.new()
	add_child(havens.feast)
	# Side quests on the far west's land: Dwarves on the Far Downs.
	var fwt := FarWestTale.new()
	add_child(fwt)
	fwt.setup(heights, walker, story)
	story.pony.outdoors.append(fwt)
	# The Fight at Bree (autumn 3019): the West-gate held at dusk.
	var bft := BreeFightTale.new()
	add_child(bft)
	bft.setup(heights, walker, story)
	# A Pony Comes Home (spring 3019): the stray at the Chetwood's edge.
	var pht := PonyHomeTale.new()
	add_child(pht)
	pht.setup(heights, walker, story)
	# Rivendell: the house of Elrond in its hidden valley, and the Elves of the house.
	var riv := Rivendell.new()
	add_child(riv)
	riv.setup(heights, sky)
	story.place_rivendell_folk()
	# 24 and 25 October: the little one wakes; the Council, which the hero is never at.
	var cd := CouncilDays.new()
	add_child(cd)
	cd.setup(walker, story.state, sky, story)
	cd.hud = hud
	# 25 December: the Company sets out at dusk; the hero only watches.
	var co := CompanySetsOut.new()
	add_child(co)
	co.setup(heights, walker, story.state, sky, story._story_info)
	co.hud = hud
	# The year turning: leaves turn and fall, the grass goes to straw, flowers come and go.
	var seasons := SeasonRig.new()
	seasons.sky = sky
	seasons.grass = grass
	seasons.ground = terrain.material
	seasons.shire = shire
	add_child(seasons)
	# January 3019: the Chief's Men in the Shire; the gatherers; word to the Tooks.
	var shire_tale := ShireTale.new()
	add_child(shire_tale)
	shire_tale.setup(heights, walker, story)
	# 20 October: the flight to the Ford of Bruinen, and the flood.
	var ff := FordFlightWorld.new()
	add_child(ff)
	ff.setup(heights, walker, story.state, sky, story._story_info)
	ff.hud = hud
	# Those who walk with the hero.
	fellows = FellowsTale.new()
	add_child(fellows)
	fellows.setup(heights, walker, story, arrows, hud, sky)
	story.pony.outdoors.append(fellows)
	# Orcs, wargs and trolls, in the dark of the eastern lands.
	night_tale = NightTale.new()
	add_child(night_tale)
	night_tale.setup(heights, walker, fights, story.state, sky)
	# Under the ruined keep.
	deep = Deep.new()
	add_child(deep)
	deep.setup(heights, walker, story, fights, sky, hud, fellows, story.pony.outdoors)
	journal = JournalPage.new()
	journal.story = story
	add_child(journal)
	walker.journal_requested.connect(func():
		if not talk_page.is_open() and not menu.is_open():
			journal.toggle())
	map = MapPage.new()
	map.hud = hud
	map.hero = walker
	map.story = story
	map.may_travel = _may_travel
	map.travel.connect(_travel)
	add_child(map)
	walker.map_requested.connect(func():
		if not talk_page.is_open() and not menu.is_open() and not journal.is_open():
			map.toggle())
	bag = BagPage.new()
	bag.eat = herds.eat
	skills_page = SkillsPage.new()
	trade_page = TradePage.new()
	fellows.gear_page = FellowGearPage.new()
	for page: OpenPage in [bag, skills_page, trade_page, fellows.gear_page]:
		page.hud = hud
		page.hero = walker
		page.state = story.state
		add_child(page)
	story.trade_page = trade_page
	walker.bag_requested.connect(func():
		if not talk_page.is_open() and not menu.is_open():
			bag.open())
	walker.skills_requested.connect(func():
		if not talk_page.is_open() and not menu.is_open():
			skills_page.open())
	talk_page.trade_asked.connect(func(shop: String): story.state.trades.append(shop))
	walker.came_to.connect(_come_to)
	walker.swam.connect(func(from: Vector2, to: Vector2):
		if story and story.state and from.distance_to(to) < 200.0 and signf(from.x - WorldLayout.brandywine_x(from.y)) != signf(to.x - WorldLayout.brandywine_x(to.y)):
			story.state.fire(QuestBook.TRIGGERS, "swam", "brandywine"))
	talk_page.closed.connect(func(farewell: String):
		walker.end_talk()
		hud.visible = true
		if farewell != "":
			hud.say(farewell))
	walker.cam.fov = float(SettingsStore.get_value("fov", 70.0))
	walker.mouse_sensitivity = float(SettingsStore.get_value("sensitivity", 1.0))
	if bool(SettingsStore.get_value("fullscreen", false)):
		DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	menu = GameMenu.new()
	add_child(menu)
	menu.quality_changed.connect(func(l):
		quality = l
		Quality.save_level(l)
		apply_quality())
	menu.fov_changed.connect(func(f):
		walker.cam.fov = f
		SettingsStore.set_value("fov", f))
	menu.sensitivity_changed.connect(func(s):
		walker.mouse_sensitivity = s
		SettingsStore.set_value("sensitivity", s))
	walker.menu_requested.connect(func():
		menu.sync(quality, walker.cam.fov, walker.mouse_sensitivity)
		menu.open_settings())
	walker.keys_requested.connect(func(): menu.open_keys())
	walker.pause_requested.connect(menu.toggle_pause)
	var s := WorldLayout.start_position()
	walker.global_position = Vector3(s.x, heights.height(s.x, s.y) + 1.0, s.y)
	walker.spawn = walker.global_position
	# Look east along the Road toward Bree and the hill.
	var to := WorldLayout.TOWN_CENTRE - s
	walker.yaw = atan2(-to.x, -to.y)
	walker.body_yaw = walker.yaw
	saves = SaveKeeper.new()
	add_child(saves)
	saves.setup(self)
	saves.set_process(false)
	if not saved.is_empty():
		saves.put_hero(saved)
	menu.save_asked.connect(func():
		var why := saves.not_now()
		if why == "":
			why = "Saved: " + SaveGame.line(saves.data()) if saves.save("hand") else "The save could not be written. Is the disk full?"
		menu.say(why))
	menu.hero_asked.connect(func():
		var why := saves.not_now()
		if why == "" and (walker.riding or walker.swimming.on):
			why = "Not from the saddle." if walker.riding else "Not in the water."
		if why != "":
			menu.say(why)
			return
		var made: Dictionary = await Creator.ask(self, SaveKeeper.look.merged({"people": story.state.people, "calling": story.state.calling}, true) if not SaveKeeper.look.is_empty() else {}, "So be it", false)
		if not made.is_empty():
			SaveKeeper.look = made
			walker.put_on(made))
	menu.title_asked.connect(func():
		saves.save("auto")
		SaveKeeper.leave(get_tree()))
	menu.leave_asked.connect(func():
		saves.save("auto")
		get_tree().quit())
	terrain.focus = walker.global_position
	print("[main] world built")
	while not terrain.near_ready():
		await get_tree().process_frame
	_loading.visible = false
	if TitlePage.chosen:
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
		var card := HintCard.new()
		card.hero = walker
		card.director = fights
		card.story = story
		hud.add_child(card)
	if saved.is_empty():
		hud.say(OPENING, 14.0)
	_ready_done = true
	saves.set_process(TitlePage.chosen)      # (a run for pictures leaves the player's saves alone)
	_maybe_screenshot()

## The hero's own horse, standing at p.
func give_horse(p: Vector2, facing: float) -> void:
	if walker.steed == null:
		walker.steed = Steed.make(self, heights, walker, p, facing)

## Bought from Brannock (core/quest_book.gd): it is led out to stand before his stable.
func _bought_horse() -> void:
	if walker.steed == null and story.state.flags.has("own_horse") and not story.stable.is_empty():
		var out := Vector2(sin(story.stable.facing), cos(story.stable.facing))
		var side := Vector2(out.y, -out.x)
		give_horse(story.stable.pos + out * 4.2 - side * 1.6, atan2(-side.x, -side.y))

## Why the hero cannot set out on a long walk now, or "".
func _may_travel() -> String:
	if fights.any_fighting() or walker.fighter.act == Fighter.Act.DOWN:
		return "Not with a fight on your heels."
	if sky.indoors:
		return "Go outside first."
	return ""

## Back on foot to a place already found (core/travels.gd): the walk is not played, but its hours pass.
func _travel(id: String) -> void:
	if _may_travel() != "" or not hud.found_ids.has(id):
		return
	var here := Vector2(walker.global_position.x, walker.global_position.z)
	var to: Vector2 = hud.found_ids[id]
	var mounted := walker.riding
	await _dark(1.0)
	Travels.pass_time(sky.clock, Travels.hours(here, to, mounted))
	if mounted:
		walker.get_off()
	await _stand(to)
	if mounted:
		walker.steed.global_position = walker.global_position
		walker.get_on(walker.steed)
	# Facing the place.
	for pl: Dictionary in Places.all():
		if pl.id == id:
			var look: Vector2 = pl.pos - to
			if look.length() > 1.0:
				walker.yaw = atan2(-look.x, -look.y)
				walker.body_yaw = walker.yaw
				if mounted:
					walker.steed.facing = walker.yaw
			hud.say("%s to %s." % ["You come in the %s" % SaveGame.part_of_day(sky.clock.hour) if SaveGame.part_of_day(sky.clock.hour) != "night" else "You come at night", pl.name], 5.0)
	await _dark(0.0)

## After a fall: found by the wayside and carried to the nearest place with folk that the hero knows.
func _come_to() -> void:
	var p := Vector2(walker.global_position.x, walker.global_position.z)
	var to := Travels.shelter(p, hud.found_ids)
	var drowned := Waters.depth(p, heights.height(p.x, p.y)) > Waters.STANDS and walker.sky_over() and walker.global_position.y < Waters.level_at(p)
	await _dark(1.0)
	Travels.pass_time(sky.clock, 8.0)
	await _stand(Vector2(walker.spawn.x, walker.spawn.z) if to.is_empty() else hud.found_ids[to.id])
	var by := "" if to.is_empty() else " to %s" % to.name
	hud.say(("You wake by the way%s, soaked through and coughing up water. Somebody has pulled you out, and gone on." if drowned
		else "You wake with an aching head by the way%s. Somebody has bound your hurts and gone on, and left you your things.") % by, 8.0)
	await _dark(0.0)

func _stand(p: Vector2) -> void:
	if deep.is_in:
		deep.set_in(false)
	p = Waters.ashore(p, heights)
	walker.velocity = Vector3.ZERO
	walker.global_position = Vector3(p.x, heights.height(p.x, p.y) + 0.1, p.y)
	terrain.focus = walker.global_position
	await get_tree().process_frame
	while not terrain.near_ready():
		await get_tree().process_frame

var _curtain: ColorRect
func _dark(a: float) -> void:
	if _curtain == null:
		var layer := CanvasLayer.new()
		layer.layer = 4
		add_child(layer)
		_curtain = ColorRect.new()
		_curtain.color = Color(0, 0, 0, 0)
		_curtain.mouse_filter = Control.MOUSE_FILTER_IGNORE
		_curtain.set_anchors_preset(Control.PRESET_FULL_RECT)
		layer.add_child(_curtain)
	var tw := create_tween()
	tw.tween_property(_curtain, "color:a", a, 0.4)
	await tw.finished

## For checking the look without a person at the keys:
## Someone of Bree or its villages, wherever this hour has them (--folk=i).
func _townsperson(i: int) -> Node3D:
	var one: Dictionary = townsfolk.folk[i]
	walker.position = Vector3(one.pos.x, heights.height(one.pos.x, one.pos.y) + 1.0, one.pos.y + 3.0)
	while one.body == null:
		await get_tree().physics_frame
	return one.body

## godot --path . -- --shot=out.png --hour=10 --at=x,z --look=x,z --height=1.7 [--fly] [--zoom=0 --pitch=-60] [--drawn] [--sneak] [--bow] [--draw] [--shoot=frame] [--art=slot,frame] [--folk=i] [--e=frame] [--flash]
func _maybe_screenshot() -> void:
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if not args.has("shot"):
		return
	if args.has("lite"):
		# Software rendering in the build workspace is slow: use the lowest effects.
		quality = 0
		apply_quality()
	if args.has("nosolids"):
		for c in get_children():
			if c is Solids:
				c.queue_free()
	if args.has("ponies"):   # --ponies=stage: Ponies off the Tether at that stage (lead: thieves down, ponies led)
		story.state.apply([{"quest": "ponies", "stage": args.ponies}])
		if args.ponies == "lead":
			story.state.flags["pony_thieves_down"] = true
			story._lead_ponies(walker)
	if args.has("squint"):   # --squint=stage: The Squint-eyed Man already at that stage
		story.state.apply([{"quest": "squint_eyed", "stage": args.squint}])
	if args.has("archet"):   # --archet=stage: The Wolves at Archet at that stage
		story.state.apply([{"quest": "archet_wolves", "stage": args.archet}])
	if args.get("place", "") == "farm":   # in the farmyard at Archet, looking north to the fields
		walker.global_position = story._nat_farm + Vector3(-2.5, 0.1, 3.0)
		var fld: Vector2 = story._wolf_field()
		walker.yaw = atan2(-(fld.x - walker.global_position.x), -(fld.y - walker.global_position.z))
		walker.body_yaw = walker.yaw
	elif args.get("place", "") == "pony_door":   # on the step outside the Pony, facing its door
		walker.global_position = story.pony.outside_point() + Vector3(0, 0.1, 0)
		walker.yaw = float(story.pony.house.facing)
		walker.body_yaw = walker.yaw
	elif args.has("place"):   # --place=ferny_garden: stand 5 m from a story place, looking at it
		var pp: Vector3 = story.place_pos(args.place)
		var at := Vector3(pp.x + 3.5, 0, pp.z + 3.5)
		walker.global_position = Vector3(at.x, heights.height(at.x, at.z) + 0.1, at.z)
		walker.yaw = atan2(-(pp.x - at.x), -(pp.z - at.z))
		walker.body_yaw = walker.yaw
	if args.has("inside"):   # --inside: start in the Pony's common room, just inside the door (--inside=barrow: the barrow)
		var room: Inside = story.barrow if String(args.inside) == "barrow" else story.pony
		room.set_in(true)
		walker.global_position = room.world_point(room.plan.arrive, 0.05)
		walker.yaw = room.world_facing(0.0)
		walker.body_yaw = walker.yaw
	if args.has("home"):   # --home=x,z: just inside the home whose door is nearest there
		var by: PackedStringArray = String(args.home).split(",")
		var h := homes.nearest(Vector2(float(by[0]), float(by[1])), 40.0)
		homes.build(h)
		homes.room.set_in(true)
		walker.global_position = homes.room.world_point(homes.room.plan.arrive, 0.05)
		walker.yaw = homes.room.world_facing(0.0)
		walker.body_yaw = walker.yaw
	if args.has("dread"):   # --dread=seconds: the black shapes at Weathertop start this far on (pictures)
		WeathertopNight.start_at = float(args.dread)
	if args.has("white"):   # --white=seconds: the white rider at the Last Bridge starts this far on (pictures)
		LastBridgeRiders.start_at = float(args.white)
	if args.has("ford"):   # --ford=seconds: the flight to the Ford starts this far on (pictures)
		FordFlightWorld.start_at = float(args.ford)
	if args.has("party"):   # --party=seconds: the party at the Last Bridge starts this far on (pictures)
		TrollshawsWorld.start_at = float(args.party)
	if args.has("company"):   # --company=seconds: the Company that far along their way (pictures)
		CompanySetsOut.start_at = float(args.company)
	if args.has("flash"):   # --flash: Weathertop's flashes held bright, for pictures of the night of 3 October
		WeathertopLights.held = true
	if args.has("tale"):   # --tale=2: start with the main tale at that beat (core/tale.gd: 2 = the hobbits are here)
		story.args_tale = int(args.tale)
	if args.has("day"):   # --day=272: the day of the year (272 = 29 September)
		sky.clock.day_of_year = int(args.day)
	if args.has("weather"):   # --weather=rain: this weather, whatever the day's is (core/weather.gd, KINDS)
		sky.forced = String(args.weather)
		sky._weather(0.0)
	if args.has("hour"):
		sky.clock.hour = float(args.hour)
	sky.clock.running = false
	if args.has("at"):
		var at := (args.at as String).split(",")
		var x := float(at[0])
		var z := float(at[1])
		var up := float(args.get("height", "1.7"))
		walker.flying = args.has("fly")
		walker.global_position = Vector3(x, heights.height(x, z) + up - 1.65, z)
	if args.has("look"):
		var lk := (args.look as String).split(",")
		var target := Vector3(float(lk[0]), 0, float(lk[1]))
		target.y = heights.height(target.x, target.z) + float(args.get("look_up", "2"))
		var d := target - (walker.global_position + Vector3(0, 1.65, 0))
		walker.yaw = atan2(-d.x, -d.z)
		walker.body_yaw = walker.yaw
		walker.pitch = atan2(d.y, Vector2(d.x, d.z).length())
	if args.has("zoom"):   # 0 is first person
		walker.zoom = float(args.zoom)
		walker._zoom_smooth = walker.zoom
	if args.has("drawn"):  # sword in hand
		walker._body.set_drawn(true)
	if args.has("sneak"):
		walker.sneaking = true
	if args.has("pitch"):  # degrees, negative looks down
		walker.pitch = deg_to_rad(float(args.pitch))
	if args.has("bow"):    # the bow out; --shoot looses a full-drawn arrow; --draw holds a draw
		walker._body.set_bow_out(true)
	if args.has("health"):   # --health=n: start hurt, to see the bars
		walker.fighter.health = float(args.health)
	if args.has("folk") or args.has("person"):   # --folk=i or --person=barliman: stand in front of them
		var p: Node3D = await _townsperson(int(args.folk)) if args.has("folk") else story._people[args.person]
		if p.get_parent() == story.pony:
			story.pony.set_in(true)
		var fwd := -p.global_transform.basis.z
		if p is Foe:
			fwd = Vector3(-sin(p.facing), 0, -cos(p.facing))
		var at := p.global_position + Vector3(fwd.x, 0, fwd.z).normalized() * 2.2
		var ground_y := p.global_position.y if story.pony.is_in else heights.height(at.x, at.z)
		walker.global_position = Vector3(at.x, ground_y + 0.1, at.z)
		var to := p.global_position - walker.global_position
		walker.yaw = atan2(-to.x, -to.z)
		walker.body_yaw = walker.yaw
	terrain.focus = walker.global_position
	while not terrain.near_ready():   # after a jump, let the land round the new spot build first
		await get_tree().process_frame
	var shoot_at := int(args.get("shoot", "-1"))
	for i in range(int(args.get("wait", "90"))):
		await get_tree().process_frame
		terrain.focus = walker.cam.global_position
		if i % 10 == 0:
			print("frame ", i, " t=", Time.get_ticks_msec())
		if i == shoot_at:
			walker._press_bow()
			walker._draw_time = Archery.FULL_DRAW
			walker.draw_amount = 1.0
			walker._release_bow()
			print("loosed; quiver ", walker.quiver, " flying ", walker.arrows.flying_count())
		if i == 3:
			walker.sneaking = args.has("sneak")   # (the window may report a Ctrl press as it opens)
		if args.has("draw") and i == 4:
			walker._press_bow()
		if args.has("quest") and i == 2:   # --quest=stage (the first quest) or --quest=id:stage
			var qs := String(args.quest).split(":")
			if qs.size() == 3 and qs[1] == "done":   # --quest=id:done:outcome
				story.state.apply([{"quest": qs[0], "stage": "picture"}, {"quest": qs[0], "complete": qs[2]}])
			elif qs.size() == 2:
				story.state.apply([{"quest": qs[0], "stage": qs[1]}])
			else:
				story.state.apply([{"quest": "chetwood_thieves", "stage": args.quest}])
		if args.has("e") and i == int(args.e):   # --e=frame presses E
			print("prompt: ", walker.use_prompt)
			if walker.current_use:
				walker.current_use.use(walker)
		if args.has("art") and i == int(String(args.art).get_slice(",", 1)):   # --art=slot,frame
			walker._use_art(int(String(args.art).get_slice(",", 0)))
			print("art note: ", walker.last_art_note, " spirit ", walker.arts.spirit)
	if args.has("play"):   # --play=steps.txt: the game played from a list of steps (world/play_through.gd)
		await PlayThrough.run(self, String(args.play), String(args.shot))
		get_tree().quit()
		return
	if args.has("tour"):   # --tour=views.txt: many pictures in one run (one load), see _tour
		await _tour(String(args.tour), String(args.shot), int(args.get("tour_wait", "40")))
		get_tree().quit()
		return
	var img := get_viewport().get_texture().get_image()
	img.save_png(args.shot)
	print("saved ", args.shot, " sneaking ", walker.sneaking, " act ", walker.fighter.act, " bow out ", walker._body.is_bow_out(), " action ", walker._body.action, " bow parent ", walker._body.bow.get_parent().name if walker._body.bow else "none", " drawing ", walker._drawing)
	if fights:
		for f in fights.foes:
			print("foe %s at %s mind %d act %d health %.0f" % [f.get_class() if not f.get_script() else f.get_script().get_global_name(), f.position, f.mind, f.fighter.act, f.fighter.health])
	get_tree().quit()

## A tour for checking the look: each line of the file is "name x,z look_x,look_z height hour"
## (# starts a comment). Each picture is saved beside --shot as <shot without .png>_<name>.png.
func _tour(path: String, shot: String, wait: int) -> void:
	var f := FileAccess.open(path, FileAccess.READ)
	if f == null:
		push_error("no tour file " + path)
		return
	var base := shot.trim_suffix(".png")
	while not f.eof_reached():
		var line := f.get_line().strip_edges()
		if line == "" or line.begins_with("#"):
			continue
		var w := line.split(" ", false)
		if w.size() < 5:
			continue
		var at := w[1].split(",")
		var lk := w[2].split(",")
		var up := float(w[3])
		sky.clock.hour = float(w[4])
		var x := float(at[0])
		var z := float(at[1])
		walker.flying = up > 3.0
		walker.global_position = Vector3(x, heights.height(x, z) + up - 1.65, z)
		var target := Vector3(float(lk[0]), 0, float(lk[1]))
		target.y = heights.height(target.x, target.z) + 2.0
		var d := target - (walker.global_position + Vector3(0, 1.65, 0))
		walker.yaw = atan2(-d.x, -d.z)
		walker.body_yaw = walker.yaw
		walker.pitch = atan2(d.y, Vector2(d.x, d.z).length())
		terrain.focus = walker.global_position
		while not terrain.near_ready():
			await get_tree().process_frame
		for i in wait:
			await get_tree().process_frame
			terrain.focus = walker.cam.global_position
		get_viewport().get_texture().get_image().save_png("%s_%s.png" % [base, w[0]])
		print("tour saved ", w[0], ", triangles drawn: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))

func _process(_dt: float) -> void:
	if not _ready_done:
		return
	terrain.focus = walker.cam.global_position
	_bought_horse()
	var night := 1.0 - smoothstep(-0.08, 0.06, sky.clock.sun_direction().y)
	bree.set_night(night)
	shire.set_night(night)
	if wilds:
		wilds.set_night(night)
	townsfolk.hour = sky.clock.hour
	townsfolk.rain = sky.rain
	shirefolk.hour = sky.clock.hour
	var inn := FarmPlan.bridge_inn_up(Tale.beat(story.state))
	bree.set_bridge_inn(inn)
	townsfolk.gone = [] if inn else ["bridge_inn"]
	if _show_stats:
		_overlay.text = "%d fps   %.1f ms   draw calls %d   objects %d   %s   quality %s (F5)\n%s   time %s%s" % [
			Engine.get_frames_per_second(),
			1000.0 / maxf(1.0, Engine.get_frames_per_second()),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME),
			RenderingServer.get_video_adapter_name(),
			Quality.NAMES[quality],
			"pos %.0f, %.0f, %.0f" % [walker.global_position.x, walker.global_position.y, walker.global_position.z],
			sky.clock.time_label(),
			"" if sky.clock.running else " (paused)"]

func apply_quality() -> void:
	Quality.apply(quality, sky.env, sky.sun, get_viewport())
	grass.set_quality(quality)
	flora.set_quality(quality)
	bree.set_quality(quality)

func _unhandled_input(e: InputEvent) -> void:
	if not (e is InputEventKey and e.pressed):
		return
	match e.physical_keycode:
		KEY_BRACKETLEFT:
			sky.clock.hour = fmod(sky.clock.hour + 23.5, 24.0)
		KEY_BRACKETRIGHT:
			sky.clock.hour = fmod(sky.clock.hour + 0.5, 24.0)
		KEY_Y:      # for trying things out: the weather, whatever the day's own is
			var kinds := ["", "storm", "rain", "mist", "clear"]
			sky.forced = kinds[(kinds.find(sky.forced) + 1) % kinds.size()]
			hud.say("The weather: %s." % {"": "the day's own again", "storm": "a thunderstorm comes up", "rain": "rain", "mist": "mist", "clear": "clear skies"}[sky.forced], 3.0)
		KEY_T:
			sky.clock.running = not sky.clock.running
		KEY_F5:
			quality = (quality + 1) % Quality.NAMES.size()
			Quality.save_level(quality)
			apply_quality()
		KEY_F3:
			_show_stats = not _show_stats
			_overlay.visible = _show_stats
		KEY_F11:
			var full := DisplayServer.window_get_mode() == DisplayServer.WINDOW_MODE_FULLSCREEN
			DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_WINDOWED if full else DisplayServer.WINDOW_MODE_FULLSCREEN)
			SettingsStore.set_value("fullscreen", not full)
		KEY_Q:
			if herds:
				herds.eat_best()

func _build_ui() -> void:
	var layer := CanvasLayer.new()
	add_child(layer)
	_loading = Label.new()
	_loading.text = "Wayfarer: Arda\nLoading Bree-land…"
	_loading.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	_loading.vertical_alignment = VERTICAL_ALIGNMENT_CENTER
	_loading.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading.add_theme_font_size_override("font_size", 32)
	_loading.add_theme_font_override("font", HudLook.serif())
	_loading.add_theme_color_override("font_color", HudLook.GOLD)
	var bg := ColorRect.new()
	bg.color = Color(0.06, 0.05, 0.04)
	bg.set_anchors_preset(Control.PRESET_FULL_RECT)
	_loading.add_child(bg)
	bg.show_behind_parent = true
	if ResourceLoader.exists(TitlePage.PICTURE):
		var pic := TextureRect.new()
		pic.texture = load(TitlePage.PICTURE)
		pic.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		pic.stretch_mode = TextureRect.STRETCH_KEEP_ASPECT_COVERED
		pic.set_anchors_preset(Control.PRESET_FULL_RECT)
		pic.modulate = Color(0.32, 0.3, 0.28)
		bg.add_child(pic)
	layer.add_child(_loading)
	_overlay = Label.new()
	_overlay.position = Vector2(12, 10)
	_overlay.visible = false
	_overlay.add_theme_color_override("font_shadow_color", Color.BLACK)
	layer.add_child(_overlay)
