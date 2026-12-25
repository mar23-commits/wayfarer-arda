## Pictures of the insides (core/home_plan.gd, core/inside_plan.gd), without the land:
## godot --path . --script res://tools/inside_shot.gd -- list.txt out_dir
## Each line of the list: name town:number[+] hour [x,z look_x,look_z] ("pony" for the Pony's room;
## number: which of the town's homes; "+": all its folk at home; the camera in the room's own metres).
extends SceneTree

func _init() -> void:
	_go.call_deferred()

func _go() -> void:
	var a := OS.get_cmdline_user_args()
	var hm := HeightMap.new()
	hm.load_baked()
	var sky := SkyRig.new()
	get_root().add_child(sky)
	var cam := Camera3D.new()
	cam.fov = 72.0
	get_root().add_child(cam)
	var towns := {}
	for line: String in FileAccess.get_file_as_string(a[0]).split("\n", false):
		var w := line.split(" ", false)
		sky.clock.hour = float(w[2])
		var room: Inside
		var homes: Homes = null
		if w[1] == "pony":
			room = Inside.new()
			room.sky = sky
			get_root().add_child(room)
			room.setup(InsidePlan.pony(), TownPlan.inn(), hm)
		else:
			var id := w[1].get_slice(":", 0)
			if not towns.has(id):
				var life := TownLife.new()
				get_root().add_child(life)
				life.setup(hm, null, [id])
				towns[id] = life
			var life: TownLife = towns[id]
			life.hour = float(w[2])
			for one: Dictionary in life.folk:
				life._settle(one)
			homes = Homes.new()
			get_root().add_child(homes)
			homes.hm = hm
			homes.sky = sky
			homes.life = life
			var h: Dictionary = life.homes[int(w[1].get_slice(":", 1).trim_suffix("+")) % life.homes.size()].merged({"life": life})
			if w[1].ends_with("+"):
				for i: int in h.folk:
					var o: Dictionary = life.folk[i]
					for k in o.slots.size():
						if not o.slots[k].inn and o.slots[k].stops[0].do == "inside":
							o.slot = k
							o.stop = 0
							o.way = PackedVector2Array()
			homes.build(h)
			room = homes.room
			print(w[0], " ", room.plan.size, " folk ", homes.folk.size(), " of ", h.folk.size())
		room.set_in(true)
		var s: Vector3 = room.plan.size
		var at := Vector2(room.plan.door.x, s.z * 0.5 - 0.35)
		var to := Vector2(s.x * 0.12, -s.z * 0.2)
		if w.size() > 4:
			at = Vector2(float(w[3].get_slice(",", 0)), float(w[3].get_slice(",", 1)))
			to = Vector2(float(w[4].get_slice(",", 0)), float(w[4].get_slice(",", 1)))
		cam.global_position = room.world_point(at, 1.62 if not room.plan.get("small", false) else 1.45)
		cam.look_at(room.world_point(to, 0.95))
		cam.current = true
		for i in 40:
			await process_frame
		get_root().get_texture().get_image().save_png(a[1].path_join(w[0] + ".png"))
		print("saved ", w[0])
		if homes:
			homes.queue_free()
		else:
			room.queue_free()
		await process_frame
	quit()
