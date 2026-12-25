## A town's days as JSON, for tools/days_map.py: -- town out.json
extends SceneTree

func _init() -> void:
	var a := OS.get_cmdline_user_args()
	var hm := HeightMap.new()
	hm.load_baked()
	var t := DayPlan.town(a[0], hm)
	var days := DayPlan.load_days(a[0])
	var pt := func(p: Vector2) -> Array: return [p.x, p.y]
	var line := func(l: Variant) -> Array: return Array(l).map(pt)
	var walks: Array = []
	var stops: Array = []
	for f: Dictionary in days.folk:
		for s: Dictionary in f.slots:
			for q: Dictionary in s.stops:
				walks.append(line.call(q.way))
				if q.do != "inside":
					stops.append(pt.call(q.pos))
			for w: PackedVector2Array in s.enter:
				walks.append(line.call(w))
	var out := {"box": [t.box.position.x, t.box.position.y, t.box.size.x, t.box.size.y], "ways": t.ways.map(func(w): return {"pts": line.call(w.pts), "half": w.half}),
		"blocks": t.blocks.map(func(b): return line.call(TownPlan.corners(b))), "fences": t.fences.map(func(f): return [pt.call(f[0]), pt.call(f[1])]),
		"things": days.things.map(func(q): return pt.call(q.pos)), "walks": walks, "stops": stops}
	FileAccess.open(a[1], FileAccess.WRITE).store_string(JSON.stringify(out))
	quit()
