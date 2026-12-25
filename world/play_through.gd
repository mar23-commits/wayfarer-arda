## Plays the game from a list of steps, with real key presses, and takes pictures on the way: for
## looking at how things move and what a player meets, without a person at the keyboard.
## `godot --fixed-fps 20 --path . -- --shot=out.png --play=steps.txt [--lite]`. One step a line:
##   go x,z [look_x,look_z]    stand there          hour 14.5          the time of day
##   hold key,key secs         keys held down       tap key            one key pressed
##   mouse left|right down|up                       turn degrees       look round (left is +)
##   pitch degrees             look up (+)          zoom metres        0 is first person
##   wait secs                                      shot name          saves <out>_<name>.png
##   meet person|i             stand before a person of the tales, or the i-th of the townsfolk
##   use                       what E offers, used  say n              the n-th answer in a talk
##   tale n, quest id stage, flag id      the tale at that beat, a quest at that stage, a flag set
##   save                      the game saved (as "play"; --take=play:hand starts from it)
##   hud on|off                the bars and lines on the glass
##   mem                       prints what memory it uses
##   ride                      up on one's own horse, here
##   found id x,z, travel id    a place found, and the way back to it by the map
##   weather kind              storm, rain, mist, clear or fair (at once)
##   strike metres degrees     a stroke of lightning, so far off, that way round from where you look (+ is right)
##   breath n                  so much Breath left
##   hurt n                    a blow taken
##   wear id                   given a piece of gear, and it is put on
##   skill id n                so much of a skill
##   trade shop                a trader's board (core/traders.gd)
##   do [effects]              effects of the tale, as JSON (core/quest_state.gd)
##   who                       prints how the friends and the foes near by stand
##   band id [metres]          the night's own at a haunt (core/night_bands.gd), and the hero so far off
##   deep x,z [look x,z]      under the ruined keep, at a spot of the plan (core/deep_plan.gd)
##   rouse, health n           all foes near by have seen the hero; the hero's health
##   foe [metres]              turn to the nearest foe, or go and stand that far from it
class_name PlayThrough

const KEYS := {"w": KEY_W, "a": KEY_A, "s": KEY_S, "d": KEY_D, "shift": KEY_SHIFT, "space": KEY_SPACE, "e": KEY_E, "r": KEY_R,
	"b": KEY_B, "c": KEY_C, "alt": KEY_ALT, "j": KEY_J, "esc": KEY_ESCAPE, "m": KEY_M, "v": KEY_V, "h": KEY_H, "q": KEY_Q, "p": KEY_P, "y": KEY_Y, "i": KEY_I, "k": KEY_K, "g": KEY_G, "enter": KEY_ENTER,
	"1": KEY_1, "2": KEY_2, "3": KEY_3, "4": KEY_4, "5": KEY_5}

static func run(main: Node, path: String, out: String) -> void:
	var tree := main.get_tree()
	var hero: Hero = main.walker
	Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
	for line: String in FileAccess.get_file_as_string(path).split("\n"):
		var w := line.strip_edges().split(" ", false)
		if w.is_empty() or w[0].begins_with("#"):
			continue
		var a := w[1] if w.size() > 1 else ""
		var b := w[2] if w.size() > 2 else ""
		match w[0]:
			"go":
				_out(main)
				var at := a.split_floats(",")
				hero.flying = false
				hero.velocity = Vector3.ZERO
				hero.global_position = Vector3(at[0], main.heights.height(at[0], at[1]) + 0.05, at[1])
				if b != "":
					var to := b.split_floats(",")
					_look(hero, Vector3(to[0], 0, to[1]))
				main.terrain.focus = hero.global_position
				while not main.terrain.near_ready():
					await tree.process_frame
				await _wait(main, 0.5)
			"meet":
				var p: Node3D = await main._townsperson(int(a)) if a.is_valid_int() else main.story._people[a]
				var f := -p.global_basis.z.normalized() * float(b if b != "" else "1.8")
				hero.global_position = p.global_position + Vector3(f.x, 0.05, f.z)
				_look(hero, p.global_position)
				await _wait(main, 0.5)
			"weather":
				main.sky.forced = a
				main.sky._weather(0.0)
			"strike":
				main.find_children("*", "Thunder", false, false)[0].strike(float(a), -hero.yaw + deg_to_rad(float(b)))
				await _wait(main, 0.05)
			"hour":
				main.sky.clock.hour = float(a)
			"hold":
				for k in a.split(","):
					_key(k, true)
				await _wait(main, float(b))
				for k in a.split(","):
					_key(k, false)
			"tap":
				_key(a, true)
				await _wait(main, 0.1)
				_key(a, false)
			"mouse":
				var m := InputEventMouseButton.new()
				m.button_index = MOUSE_BUTTON_LEFT if a == "left" else MOUSE_BUTTON_RIGHT
				m.pressed = b == "down"
				Input.parse_input_event(m)
			"turn":
				hero.yaw += deg_to_rad(float(a))
			"pitch":
				hero.pitch = deg_to_rad(float(a))
			"zoom":
				hero.zoom = float(a)
			"wait":
				await _wait(main, float(a))
			"use":
				print("play: E offers '", hero.use_prompt, "'")
				_key("e", true)
				await _wait(main, 0.2)
				_key("e", false)
			"say":
				_key(a, true)
				await _wait(main, 0.2)
				_key(a, false)
			"do":
				main.story.state.apply(JSON.parse_string(line.strip_edges().trim_prefix("do ")))
				await _wait(main, 0.2)
			"who":
				print("play: hero health %.0f of %.0f, clock %.1f" % [hero.fighter.health, hero.fighter.health_max, main.sky.clock.hour])
				for f: Follower in main.fellows.made.values():
					print("play: %s at %.1f of the hero, health %.0f/%.0f, act %d, at %s" % [f.id, f.global_position.distance_to(hero.global_position), f.fighter.health, f.fighter.health_max, f.fighter.act, f.target])
				for f: Node3D in main.fights.foes:
					if f.global_position.distance_to(hero.global_position) < 80.0:
						print("play: foe %s (%s) %.1f off, health %.0f, prey %d, alerted %s" % [f.name, f.kind if f is Foe else "wolf", f.global_position.distance_to(hero.global_position), f.fighter.health, f.get_meta("prey", -1), f.alerted])
			"band":      # the night's own at a haunt, whatever night it is, with the hero this far off: band shaws_troll 12
				var h: Dictionary = NightBands.HAUNTS.filter(func(x: Dictionary) -> bool: return x.id == a)[0]
				_out(main)
				var by := (h.pos as Vector2) + Vector2(float(b if b != "" else "12"), 0)
				hero.global_position = Vector3(by.x, main.heights.height(by.x, by.y) + 0.05, by.y)
				_look(hero, Vector3(h.pos.x, 0, h.pos.y))
				main.terrain.focus = hero.global_position
				while not main.terrain.near_ready():
					await tree.process_frame
				if not main.night_tale.live.has(h.id):
					main.night_tale.come(h, NightBands.night_of(main.story.state.time))
			"deep":      # under the ruined keep, at a spot of the plan (core/deep_plan.gd): deep x,z [look x,z]
				main.deep.set_in(true)
				var dp := a.split_floats(",")
				hero.global_position = main.deep.world_point(Vector2(dp[0], dp[1]), 0.05)
				hero.velocity = Vector3.ZERO
				if b != "":
					var dl := b.split_floats(",")
					_look(hero, main.deep.world_point(Vector2(dl[0], dl[1])))
				main.deep._friends_to(Vector2(dp[0], dp[1]))
				await _wait(main, 0.4)
			"rouse":
				for f: Node3D in main.fights.foes:
					if f.global_position.distance_to(hero.global_position) < 60.0:
						f.alerted = true
						f.awareness = Awareness.SEEN
			"health":
				hero.fighter.health_max = float(a)
				hero.fighter.health = float(a)
			"foe":
				var best: Node3D
				for f: Node3D in main.fights.foes if main.fights else []:
					if best == null or f.global_position.distance_to(hero.global_position) < best.global_position.distance_to(hero.global_position):
						best = f
				if best:
					if a != "":
						_out(main)
						var away := (hero.global_position - best.global_position) * Vector3(1, 0, 1)
						hero.global_position = best.global_position + away.normalized() * float(a) + Vector3.UP * 0.3
						hero.global_position.y = maxf(hero.global_position.y, main.heights.height(hero.global_position.x, hero.global_position.z) + 0.05)
						main.terrain.focus = hero.global_position
						while not main.terrain.near_ready():
							await tree.process_frame
					_look(hero, best.global_position)
					if hero.riding:
						hero.steed.facing = hero.yaw
			"ride":      # up on one's own horse, wherever one is
				main.story.state.flags["own_horse"] = true
				main.give_horse(Vector2(hero.global_position.x, hero.global_position.z), hero.yaw)
				await _wait(main, 0.2)
				hero.get_on(hero.steed)
			"travel":      # as by the map; "found id x,z" first
				await main._travel(a)
			"found":
				var spot := b.split_floats(",")
				main.hud.found_ids[a] = Vector2(spot[0], spot[1])
			"breath":
				hero.fighter.breath = float(a)
			"hurt":        # a blow as heavy as said
				hero.on_received(hero.fighter.receive(Fighter.Blow.POWER, float(a) / Fighter.DAMAGE[Fighter.Blow.POWER]))
			"wear":
				main.story.state.apply([{"give": a}])
				Gear.put_on(a, main.story.state.items, main.story.state.worn)
				hero.refresh()
			"skill":
				main.story.state.skills[a] = float(b)
				hero.refresh()
			"trade":
				main.story.state.trades.append(a)
				await _wait(main, 0.3)
			"tale":
				main.story.state.flags["tale"] = int(a)
			"flag":
				main.story.state.flags[a] = true
			"quest":
				main.story.state.apply([{"quest": a, "stage": b}])
			"hud":
				main.hud.visible = a != "off"
			"save":
				print("play: saved the game: ", main.saves.not_now(), " ", SaveGame.write(main.saves.data(), "play", "hand"))
			"mem":
				print("play: pictures %d MB, meshes and buffers %d MB, all on the card %d MB; the game's own %d MB, %d nodes" % [
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TEXTURE_MEM_USED) >> 20, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_BUFFER_MEM_USED) >> 20,
					RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_VIDEO_MEM_USED) >> 20, OS.get_static_memory_usage() >> 20, tree.get_node_count()])
			"shot":
				if DisplayServer.get_name() != "headless":      # (without a screen it only says how things stand)
					await RenderingServer.frame_post_draw
					main.get_viewport().get_texture().get_image().save_png("%s_%s.png" % [out.trim_suffix(".png"), a])
				print("play: saved %s at %.1f,%.2f,%.1f act %d health %.0f breath %.0f" % [a, hero.global_position.x, hero.global_position.y, hero.global_position.z, hero.fighter.act, hero.fighter.health, hero.fighter.breath], " '%s'" % main.hud._line.text if "hud" in main else "")
			_:
				push_error("play: no step called " + w[0])

## Out of whatever room it is in, as by its door.
static func _out(main: Node) -> void:
	for room: Variant in [main.story.pony, main.homes.room if main.homes else null]:
		if room and room.is_in:
			room.set_in(false)

static func _look(hero: Hero, at: Vector3) -> void:
	var d := at - hero.global_position
	hero.yaw = atan2(-d.x, -d.z)
	hero.body_yaw = hero.yaw
	hero.pitch = -0.05

static func _key(k: String, down: bool) -> void:
	var e := InputEventKey.new()
	e.physical_keycode = KEYS[k]
	e.keycode = KEYS[k]
	e.pressed = down
	Input.parse_input_event(e)

static func _wait(main: Node, secs: float) -> void:
	var left := secs
	while left > 0.0:
		await main.get_tree().process_frame
		left -= main.get_process_delta_time()
		main.terrain.focus = main.walker.cam.global_position
