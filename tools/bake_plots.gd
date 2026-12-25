## Lays out the plots and paths of every town, village and farm (core/plot_plan.gd) into
## world/data/plots.bin, and paints the paths (core/path_map.gd). Run after changing a town's plan, the
## height map or PlotPlan, and before tools/bake_days.gd:
## godot --headless --path . --script res://tools/bake_plots.gd [-- town,town...]
extends SceneTree

func _init() -> void:
	var hm := HeightMap.new()
	hm.load_baked()
	var a := OS.get_cmdline_user_args()
	var all := {}
	if a.size() > 0:
		PlotPlan.of("")
		all = PlotPlan._all
	var jobs: Array = Array(a[0].split(",")) if a.size() > 0 else DayPlan.places()
	for id: String in jobs:
		var t0 := Time.get_ticks_msec()
		all[id] = PlotPlan.make(DayPlan.town(id, hm, true), hm)
		var o: Dictionary = all[id]
		print("%s: %d things, %d beds, %d trees, %d beasts, %d paths, %.1f s" % [id, o.things.size(), o.beds.size(), o.trees.size(), o.beasts.size(), o.paths.size(), (Time.get_ticks_msec() - t0) / 1000.0])
	all.erase("none")
	PlotPlan.save(all)
	PathMap.bake(all)
	quit()
