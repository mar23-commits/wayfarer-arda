## Writes what a village's plan has laid out (core/village_plan.gd) as JSON, for tools/plan_map.py to
## draw from above: godot --headless --path . --script res://tools/plan_dump.gd -- out.json id [id...]
extends SceneTree

func _init() -> void:
	var args := OS.get_cmdline_user_args()
	var out := {"ways": [], "boxes": [], "fences": [], "trees": [], "water": [], "round": [], "areas": []}
	var xy := func(p: Vector2) -> Array: return [snappedf(p.x, 0.1), snappedf(p.y, 0.1)]
	var box := func(h: Dictionary, what: String) -> void:
		out.boxes.append([what, xy.call(h.pos), xy.call(h.size), h.facing])
	for w: Dictionary in VillagePlan.ways() + FarmPlan.ways():
		out.ways.append([w.kind, w.half, Array(w.pts).map(xy)])
	for id: String in args.slice(1):
		if FarmPlan.has(id):
			var f := FarmPlan.place(id)
			for q: Dictionary in f.plots:
				box.call(q, "plot")
			for q: Dictionary in f.houses:
				box.call(q, q.kind)
			for q: Dictionary in f.works:
				box.call(q, "work")
			for q: Dictionary in f.beds:
				box.call(q, "bed")
			for q: Array in f.fences:
				out.fences.append([q[2], xy.call(q[0]), xy.call(q[1])])
			for q: Dictionary in f.trees:
				out.trees.append([xy.call(q.pos), q.size])
			for q: Array in f.fields:
				out.areas.append([q[0], Array(q[1]).map(xy)])
			for q: Dictionary in ShirePlan.holes():
				if q.village == id:
					box.call(FarmPlan._mound(q), "hole")
			for q: Array in FarmPlan.story_spots(id):
				box.call({"pos": q[0], "size": Vector2.ONE * float(q[1]) * 2.0, "facing": 0.0}, "story")
			continue
		for p: Dictionary in VillagePlan.plots(id):
			box.call(p, "plot")
		for h: Dictionary in VillagePlan.houses(null, id):
			box.call(h, h.kind)
		for h: Dictionary in VillagePlan.works(id):
			box.call(h, "work")
		for h: Dictionary in VillagePlan.story_ground(id):
			box.call(h, "story")
		for f: Array in VillagePlan.fences(id):
			out.fences.append([f[2], xy.call(f[0]), xy.call(f[1])])
		for t: Dictionary in VillagePlan.trees(id):
			out.trees.append([xy.call(t.pos), t.size])
		for kind: String in ["green", "orchard", "pasture", "field"]:
			for a: PackedVector2Array in VillagePlan.areas(id, kind):
				out.areas.append([kind, Array(a).map(xy)])
		print("%s: %d houses, %d works, %d plots, %d holes" % [id, VillagePlan.houses(null, id).size(), VillagePlan.works(id).size(), VillagePlan.plots(id).size(), VillagePlan.holes().filter(func(h): return h.village == id).size()])
	for h: Dictionary in VillagePlan.holes():
		if h.village in args:
			var sh := ShirePlan.hole_shape(h)
			box.call({"pos": h.pos - Vector2(sin(h.facing), cos(h.facing)) * float(sh.rz) * 0.5, "size": Vector2(float(sh.rx) * 2.0, sh.rz), "facing": h.facing}, "hole")
	for b: Dictionary in VillagePlan.bridges():
		box.call({"pos": b.pos, "size": Vector2(b.width, float(b.half) * 2.0), "facing": atan2(b.dir.x, b.dir.y)}, "bridge")
	out.water.append(Array(WorldLayout.THE_WATER).map(xy))
	out.round.append([xy.call(WorldLayout.BYWATER_POOL), WorldLayout.BYWATER_POOL_RADIUS])
	out.water.append(range(int(-400), int(1300), 20).map(func(z): return [WorldLayout.brandywine_x(z), z]))
	out.ways.append(["road", 4.5, WorldLayout.ROAD.map(xy)])
	var file := FileAccess.open(args[0], FileAccess.WRITE)
	file.store_string(JSON.stringify(out))
	quit()
