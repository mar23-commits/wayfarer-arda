## A small world to try fights, friends and quests in: the land, the hero, the tale, the ruins and no towns, so
## that it stands in under a minute where the whole game takes six. Played with the same steps as the game
## (world/play_through.gd):  godot --fixed-fps 20 --path . res://tools/yard.tscn -- --shot=out.png --play=steps.txt [--hero=look.json] [--grass]
extends Node3D

var heights := HeightMap.new()
var sky: SkyRig
var terrain: TerrainWorld
var walker: Hero
var fights: FightDirector
var story: Story
var hud: GameHud
var talk_page: TalkPage
var trade_page: TradePage
var bag: BagPage
var skills_page: SkillsPage
var fellows: FellowsTale
var night_tale: NightTale
var deep: Deep
var wilds: Wilds
var townsfolk = null
var homes = null
var saves = null

func _ready() -> void:
	HudLook.fit(get_window())
	var args := {}
	for a in OS.get_cmdline_user_args():
		var kv := a.trim_prefix("--").split("=", true, 1)
		args[kv[0]] = kv[1] if kv.size() > 1 else ""
	if args.has("hero"):
		SaveKeeper.look = JSON.parse_string(FileAccess.get_file_as_string(args.hero))
	heights.load_baked()
	sky = SkyRig.new()
	add_child(sky)
	terrain = TerrainWorld.new()
	add_child(terrain)
	terrain.setup(heights)
	if args.has("grass"):
		var grass := GrassField.new()
		add_child(grass)
		grass.setup(heights, load(GroundMask.PATH), terrain.material.get_shader_parameter("macro_noise"))
	Quality.apply(0, sky.env, sky.sun, get_viewport())
	walker = Hero.new()
	add_child(walker)
	fights = FightDirector.new()
	add_child(fights)
	fights.hero = walker
	fights.sky = sky
	fights.hm = heights
	var arrows := Arrows.new()
	arrows.hm = heights
	arrows.director = fights
	arrows.sky = sky
	add_child(arrows)
	walker.arrows = arrows
	walker.hm = heights
	walker.director = fights
	walker.world_root = self
	story = Story.new()
	story.state.set_out(SaveKeeper.look.get("people", "men"), SaveKeeper.look.get("calling", "wanderer"))
	walker.state = story.state
	add_child(story)
	story.arrows = arrows
	story.setup(heights, walker, fights)
	story.sky = sky
	story.pony.sky = sky
	wilds = Wilds.new()
	add_child(wilds)
	wilds.setup(heights, story)
	hud = GameHud.new()
	hud.story = story
	hud.director = fights
	hud.hero = walker
	hud.sky = sky
	add_child(hud)
	story.hud = hud
	talk_page = TalkPage.new()
	add_child(talk_page)
	story.talk_page = talk_page
	talk_page.closed.connect(func(_f: String):
		walker.end_talk()
		hud.visible = true)
	fellows = FellowsTale.new()
	add_child(fellows)
	fellows.setup(heights, walker, story, arrows, hud, sky)
	fellows.gear_page = FellowGearPage.new()
	# Orcs, wargs and trolls, in the dark of the eastern lands.
	night_tale = NightTale.new()
	add_child(night_tale)
	night_tale.setup(heights, walker, fights, story.state, sky)
	# Under the ruined keep.
	deep = Deep.new()
	add_child(deep)
	deep.setup(heights, walker, story, fights, sky, hud, fellows, [terrain, wilds])
	bag = BagPage.new()
	skills_page = SkillsPage.new()
	trade_page = TradePage.new()
	for page: OpenPage in [bag, skills_page, trade_page, fellows.gear_page]:
		page.hud = hud
		page.hero = walker
		page.state = story.state
		add_child(page)
	story.trade_page = trade_page
	walker.bag_requested.connect(func(): bag.open())
	walker.skills_requested.connect(func(): skills_page.open())
	_more()
	var s := WorldLayout.FORSAKEN_INN + Vector2(20, 20)
	walker.global_position = Vector3(s.x, heights.height(s.x, s.y) + 0.1, s.y)
	walker.spawn = walker.global_position
	sky.clock.running = false
	sky.clock.hour = 11.0
	terrain.focus = walker.global_position
	while not terrain.near_ready():
		await get_tree().process_frame
	print("[yard] ready at ", Time.get_ticks_msec(), " ms")
	await PlayThrough.run(self, String(args.play), String(args.shot))
	get_tree().quit()

## Parts of the world that are still to be built are tried out here first.
func _more() -> void:
	pass
