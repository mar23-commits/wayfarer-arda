## Pictures of the bare land (ground, grass, flowers, sky; no trees, houses or people), for tuning
## how it looks: it loads far faster than the whole game.
## godot --path . --script res://tools/land_shot.gd -- views.txt out [quality 0-3] [day]
## views.txt is as for main.gd's --tour: "name x,z look_x,look_z height hour" on each line.
## TREES=1 adds the trees; HOUSES=1 adds the houses of Bree and the villages, and the hobbit-holes. A view may then start from house number i of a
## place instead: "name bree:i metres,side 1.7 hour" stands that far before its door, looking at it.
## FOLK=1 adds the townsfolk (TownLife) as they are at each view's hour; a view may then start from one of
## them: "name folk:town:trade[:number] metres,degrees 1.5 hour" stands that far off, that much round from their front.
## WATER=1 adds the rivers with their bridges, the marsh and the sea.
## BIRDS=1 adds the birds and the smaller beasts of the wilds that are about at that hour.
## Pictures are saved as out_<name>.png, and the triangles drawn are printed.
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var level := int(a[2]) if a.size() > 2 else 1
	var hm := HeightMap.new()
	if not hm.load_baked():
		print("no baked land")
		quit(1)
		return
	var root := Node3D.new()
	get_root().add_child(root)
	await process_frame
	var sky := SkyRig.new()
	root.add_child(sky)
	sky.clock.running = false
	var land := TerrainWorld.new()
	root.add_child(land)
	land.setup(hm)
	var grass := GrassField.new()
	root.add_child(grass)
	grass.setup(hm, load(GroundMask.PATH), land.material.get_shader_parameter("macro_noise"))
	var seasons := SeasonRig.new()
	seasons.grass = grass
	seasons.ground = land.material
	seasons.sky = sky
	root.add_child(seasons)
	seasons.apply(int(a[3]) if a.size() > 3 else sky.clock.day_of_year)
	Quality.apply(level, sky.env, sky.sun, get_root())
	CameraEffects.steady = true
	grass.set_quality(level)
	if OS.get_environment("HOUSES") != "":
		var bree := Bree.new()
		root.add_child(bree)
		bree.setup(hm)
		bree.set_quality(level)
		var west := WestLand.new()    # (the Water and its pool, the Brandywine)
		root.add_child(west)
		west.setup(hm)
		var shire := Shire.new()      # (the hobbit-holes)
		root.add_child(shire)
		shire.setup(hm)
		var east := EastLand.new()
		root.add_child(east)
		east.setup(hm)
		var riv := Rivendell.new()
		root.add_child(riv)
		riv.setup(hm, sky)
	if OS.get_environment("WATER") != "":      # the rivers and bridges, the Gulf and the Havens
		var east := EastLand.new()
		root.add_child(east)
		east.setup(hm)
		var west := WestLand.new()
		root.add_child(west)
		west.setup(hm)
		var far := FarWest.new()
		root.add_child(far)
		far.setup(hm, sky)
	if OS.get_environment("TREES") != "":
		var flora := Flora.new()
		root.add_child(flora)
		flora.setup(hm, (load(GroundMask.PATH) as Texture2D).get_image())
	var life: TownLife = null
	var hero := Node3D.new()
	root.add_child(hero)
	if OS.get_environment("FOLK") != "":
		life = TownLife.new()
		root.add_child(life)
		life.setup(hm, hero, DayPlan.places())
		life.set_physics_process(false)
	var birds: Birds = null       # BIRDS=1: the birds, and the smaller beasts of the wilds
	var beasts := Node3D.new()
	root.add_child(beasts)
	if OS.get_environment("BIRDS") != "":
		birds = Birds.new()
		root.add_child(birds)
		birds.set_process(false)
		birds.setup(hm, hero, sky.clock)
	var rain := Rain.new()
	root.add_child(rain)
	rain.setup(sky)
	var cam := Camera3D.new()
	cam.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	cam.far = 6000.0
	cam.fov = 70.0
	root.add_child(cam)
	cam.make_current()
	for line in FileAccess.get_file_as_string(a[0]).split("\n", false):
		var w := line.strip_edges().split(" ", false)
		if w.size() < 5 or w[0].begins_with("#"):
			continue
		var to := w[2].split_floats(",")
		var at: PackedFloat64Array
		sky.clock.hour = float(w[4])
		sky.forced = w[5] if w.size() > 5 else "fair"      # (a sixth word: the weather, core/weather.gd)
		sky._weather(0.0)
		var who: Dictionary = {}
		if w[1].begins_with("folk:") and life:
			life.hour = float(w[4])
			life.step(0.0)
			var bits := w[1].split(":")
			var fits := life.folk.filter(func(o): return o.town == bits[1] and o.trade == bits[2] and not life._indoors(o))
			if fits.is_empty():
				print(w[0], ": no ", w[1], " about")
				continue
			who = fits[int(bits[3]) % fits.size() if bits.size() > 3 else 0]
			var way := Vector2(-sin(float(who.face)), -cos(float(who.face))).rotated(deg_to_rad(to[1]))
			var eye: Vector2 = who.pos + way * to[0]
			at = PackedFloat64Array([eye.x, eye.y])
			to = PackedFloat64Array([who.pos.x, who.pos.y])
		elif w[1].contains(":"):
			var id := w[1].get_slice(":", 0)
			var list: Array = TownPlan.houses(hm) if id == "bree" else VillagePlan.houses(hm, id) if id in VillagePlan.VILLAGES else ShirePlan.cottages(hm, id)
			var h: Dictionary = list[int(w[1].get_slice(":", 1))]
			var fwd := Vector2(sin(h.facing), cos(h.facing))
			var eye: Vector2 = h.pos + fwd * (h.size.y * 0.5 + to[0]) + Vector2(fwd.y, -fwd.x) * to[1]
			at = PackedFloat64Array([eye.x, eye.y])
			to = PackedFloat64Array([h.pos.x, h.pos.y])
			print(w[0], " ", h.kind, " ", h.roof, " ", h.size, " storeys ", h.storeys)
		else:
			at = w[1].split_floats(",")
		cam.position = Vector3(at[0], hm.height(at[0], at[1]) + float(w[3]), at[1])
		cam.look_at(Vector3(to[0], hm.height(to[0], to[1]) + (2.0 if who.is_empty() else 0.9), to[1]))
		hero.position = cam.position
		land.focus = cam.position
		while not land.near_ready():
			await process_frame
		if life:      # the folk about at that hour, some seconds into what they do
			life.hour = float(w[4])
			life._last_hour = -1.0
			for i in 30:
				life.step(1.0 / 30.0)
		if birds:
			for b in beasts.get_children():
				b.queue_free()
			birds._was = Vector2.INF
			for i in 60:
				birds.step(0.2, Vector2(at[0], at[1]), float(w[4]), BirdLife.month_of(sky.clock.day_of_year))
			var mid := Vector2i(((Vector2(at[0], at[1]) - WorldLayout.MIN) / Quarry.SMALL_GRID).floor())
			for k in 49:
				var small := Quarry.small_in(mid + Vector2i(k % 7 - 3, k / 7 - 3))
				if not small.is_empty() and Quarry.is_out(small.kind, float(w[4])):
					for i in int(small.count):
						var b := Beast.new()
						beasts.add_child(b)
						b.setup(small.kind, hm, small.pos + Vector2.from_angle(TAU * i / float(small.count)) * 2.5, hash(small.id) + i, small.id)
		# A seventh word: graphics choices of its own (world/graphics.gd), and pan=2 turns the camera 2 degrees a frame.
		var picked := Graphics.of_preset(level)
		var pan := 0.0
		if w.size() > 6:
			for one: String in w[6].split(","):
				if one.begins_with("pan="):
					pan = float(one.get_slice("=", 1))
				else:
					picked[one.get_slice("=", 0)] = int(one.get_slice("=", 1))
		Graphics.apply(picked, sky.env, sky.sun, get_root())
		if picked.ray > 0:
			for i in 3000:
				sky.ray.land.step(0.5 if i == 0 else 0.0, land.get_world_3d(), cam.global_position)
				if sky.ray.land.ready() and i > 0:
					break
			var most := {}
			for one: Array in sky.ray.land.places:
				most[one[0]] = most.get(one[0], 0) + 1
			for k: int in most:
				var m: Mesh = instance_from_id(k)
				if most[k] > 100:
					print("rays: ", most[k], " of ", m.resource_path, " ", m.resource_name, " ", m.get_faces().size() / 3, " ", m.surface_get_material(0))
			print("rays: ", sky.ray.land.places.size(), " things, ", sky.ray.land.fresh.size(), " new meshes")
		for i in 8 if sky.rain == 0.0 else 30:
			cam.rotate_y(deg_to_rad(pan))
			await process_frame
		if picked.ray > 0:
			print("rays: ", sky.ray._blas.size(), " meshes built", " fault " + sky.ray.fault if sky.ray.fault != "" else "")
		get_root().get_texture().get_image().save_png("%s_%s.png" % [a[1], w[0]])
		print("saved ", w[0], ", triangles drawn: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
			", draws: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), ", objects: ", RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_OBJECTS_IN_FRAME))
		if OS.get_environment("COUNT") != "":      # what each part of the world costs here
			for part in root.get_children():
				if not part is Node3D or part is Camera3D or not part.visible:
					continue
				var was := [RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)]
				part.visible = false
				for i in 3:
					await process_frame
				print("    ", part.get_script().get_global_name() if part.get_script() else part.name, ": ", int(was[0]) - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME), " draws, ", int(was[1]) - RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME), " triangles")
				part.visible = true
				for i in 3:
					await process_frame
	quit()
