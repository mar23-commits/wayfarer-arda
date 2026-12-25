## Plays the hero on the bare land with real keys, by the steps of world/play_through.gd (those that need
## no tale: go, hold, tap, turn, zoom, wait, shot, hour, weather, strike, hurt). It takes a seventh of the
## memory of the whole game, and loads in half a minute.
## godot --fixed-fps 20 --path . --script res://tools/land_play.gd -- steps.txt out.png [quality 0-3] [hero.json]
extends SceneTree

class SmallWorld extends Node3D:
	var heights := HeightMap.new()
	var sky := SkyRig.new()
	var terrain := TerrainWorld.new()
	var walker := Hero.new()
	var fights: FightDirector = null
	var story := {"pony": null}
	var homes := {"room": null}

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var level := int(a[2]) if a.size() > 2 else 0
	if a.size() > 3:
		SaveKeeper.look = JSON.parse_string(FileAccess.get_file_as_string(a[3]))
	var w := SmallWorld.new()
	get_root().add_child(w)
	await process_frame
	w.heights.load_baked()
	w.add_child(w.sky)
	w.sky.clock.running = false
	w.add_child(w.terrain)
	w.terrain.setup(w.heights)
	var grass := GrassField.new()
	w.add_child(grass)
	grass.setup(w.heights, load(GroundMask.PATH), w.terrain.material.get_shader_parameter("macro_noise"))
	var seasons := SeasonRig.new()
	seasons.grass = grass
	seasons.ground = w.terrain.material
	seasons.sky = w.sky
	w.add_child(seasons)
	seasons.apply(w.sky.clock.day_of_year)
	for land: Node3D in [WestLand.new(), EastLand.new()]:      # (the rivers)
		w.add_child(land)
		land.setup(w.heights)
	grass.visible = level > 0      # (level 0: no grass, three times as quick)
	grass.set_process(level > 0)
	Quality.apply(level, w.sky.env, w.sky.sun, get_root())
	grass.set_quality(level)
	w.add_child(w.walker)
	w.walker.hm = w.heights
	w.walker.world_root = w
	var sounds := Sounds.new()
	w.add_child(sounds)
	sounds.setup(w.heights, w.walker, w.sky, load(GroundMask.PATH))
	var rain := Rain.new()
	w.add_child(rain)
	rain.setup(w.sky)
	var thunder := Thunder.new()
	w.add_child(thunder)
	thunder.setup(w.sky, w.walker, w.heights)
	w.walker.swam.connect(func(from: Vector2, to: Vector2): print("play: swam from ", from, " to ", to))
	print("play: ready")
	await PlayThrough.run(w, a[0], a[1])
	print("play: done")
	quit()
