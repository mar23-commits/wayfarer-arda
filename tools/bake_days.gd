## Works out the townsfolk's days (core/day_plan.gd) and writes world/data/days_<town>.bin.
## Run after changing a town's plan, the height map or DayPlan:
## godot --headless --path . --script res://tools/bake_days.gd [-- town,town...]
extends SceneTree

func _init() -> void:
	var hm := HeightMap.new()
	hm.load_baked()
	var a := OS.get_cmdline_user_args()
	for id: String in (a[0].split(",") if a.size() > 0 else PackedStringArray(DayPlan.places())):
		var t0 := Time.get_ticks_msec()
		var days := DayPlan.make(id, hm, TownLife.people_of(id), TownLife.children_of(id))
		DayPlan.save_days(id, days)
		var trades := {}
		for f: Dictionary in days.folk:
			trades[f.trade] = int(trades.get(f.trade, 0)) + 1
		print("%s: %d people, %d things, %.1f s, %d kB %s" % [id, days.folk.size(), days.things.size(), (Time.get_ticks_msec() - t0) / 1000.0, FileAccess.get_file_as_bytes(DayPlan.path_of(id)).size() / 1024, trades])
	quit()
