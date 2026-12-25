## Draws a place's plan from above, to check core/plot_plan.gd at a glance: houses brown, works grey,
## walls dark, beds green, trees dark green, things blue, beasts red, paths yellow, streets pale.
## godot --headless --path . --script res://tools/plot_map.gd -- town out.png [x,z,metres across] [pixels a metre]
extends SceneTree

func _init() -> void:
	var hm := HeightMap.new()
	hm.load_baked()
	var a := OS.get_cmdline_user_args()
	var t := DayPlan.town(a[0], hm)
	var box: Rect2 = t.box
	if a.size() > 2:
		var v := a[2].split_floats(",")
		box = Rect2(Vector2(v[0], v[1]) - Vector2.ONE * v[2] * 0.5, Vector2.ONE * v[2])
	var k := float(a[3]) if a.size() > 3 else 2.0
	var img := Image.create(int(box.size.x * k), int(box.size.y * k), false, Image.FORMAT_RGB8)
	img.fill(Color(0.32, 0.42, 0.25))
	var dot := func(p: Vector2, r: float, c: Color) -> void:
		var q := (p - box.position) * k
		var n := maxi(1, int(r * k * 2.0))
		img.fill_rect(Rect2i(int(q.x - n * 0.5), int(q.y - n * 0.5), n, n), c)
	var line := func(p: Vector2, q: Vector2, r: float, c: Color) -> void:
		for i in int(p.distance_to(q) * k) + 1:
			dot.call(p.move_toward(q, i / k), r, c)
	var fill := func(b: Dictionary, c: Color) -> void:
		for i in int(b.size.y * k) + 1:
			line.call(DayPlan._off(b.pos, b.facing, -b.size.x * 0.5, i / k - b.size.y * 0.5), DayPlan._off(b.pos, b.facing, b.size.x * 0.5, i / k - b.size.y * 0.5), 0.4, c)
	for w: Dictionary in t.ways:
		for i in w.pts.size() - 1:
			line.call(w.pts[i], w.pts[i + 1], w.half, Color(0.72, 0.68, 0.58))
	for b: Dictionary in t.beds:
		fill.call(b, Color(0.5, 0.75, 0.3) if b.has("crop") else Color(0.35, 0.6, 0.35))
	for p: Dictionary in t.plots.paths:
		for i in p.pts.size() - 1:
			line.call(p.pts[i], p.pts[i + 1], p.half, Color(0.95, 0.85, 0.35))
	for b: Dictionary in t.blocks:
		fill.call(b, Color(0.5, 0.28, 0.18) if b.kind == "house" else Color(0.5, 0.5, 0.52))
	for h: Dictionary in t.get("holes", []):
		dot.call(h.pos, 1.5, Color(0.1, 0.3, 0.1))
	for f: Array in t.fences:
		line.call(f[0], f[1], 0.2, Color(0.12, 0.1, 0.1))
	for r: Dictionary in t.trees:
		dot.call(r.pos, 1.2, Color(0.08, 0.25, 0.08))
	for r: Dictionary in t.ricks:
		dot.call(r.pos, r.size.x * 0.5, Color(0.8, 0.7, 0.3))
	for r: Dictionary in t.plots.things:
		fill.call({"pos": r.pos, "size": PlotPlan.SIZES[r.kind] * r.scale, "facing": r.facing}, Color(0.25, 0.4, 0.95))
	for r: Dictionary in t.plots.beasts:
		dot.call(r.pos, 0.6, Color(0.95, 0.2, 0.2))
	img.save_png(a[1])
	print("saved ", a[1])
	quit()
