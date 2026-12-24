## Bakes the world data the game loads at start:
##   world/data/height.f32      terrain heights, HeightMap.RES_X x RES_Z samples, 2 m apart (float32 to 1/256 m, zstd)
##   world/data/ground_mask.png GroundMask.RES_X x RES_Z: R = road, G = town ground, B = woodland
##   world/data/horizon.f32     the country past the edges (Horizon.grid_size(), Horizon.STEP apart)
##   world/data/horizon_trees.f32  the far trees there (x, y, z, size, turn)
## Run: godot --headless --path . --script res://tools/bake_world.gd
## After a change that touches only part of the land, `-- --only=x0,z0,x1,z1` bakes the heights in
## that rectangle again and keeps the rest (and the horizon), and the whole ground mask; add
## --nomask to leave the mask. The tests check that the baked heights match the rules.
extends SceneTree

var _th: TerrainHeight
var _out: PackedFloat32Array
var _only := Rect2(WorldLayout.MIN, WorldLayout.EXTENT)

func _row(j: int) -> void:
	var res := HeightMap.RES_X
	for i in range(res):
		var w := HeightMap.grid_to_world(i, j)
		if _only.size != WorldLayout.EXTENT and not _only.has_point(w):
			continue
		_out[j * res + i] = _th.height(w.x, w.y)

func _init() -> void:
	var t0 := Time.get_ticks_msec()
	_th = TerrainHeight.new()
	WorldLayout.road_path()   # build the Road's line once, before the worker threads read it
	_th.water_level(0.0)      # and the Water's levels
	_th.hole_floors()         # and the floors of the hobbit-holes
	WorldLayout.town_ellipse(Vector2.ZERO)
	WorldLayout.dike_line()
	WorldLayout.streets()
	VillagePlan.near_village(Vector2.ZERO)
	VillagePlan.water_distance(WorldLayout.COMBE)
	_th.lay_lanes()
	_th.path_levels()        # and the path down into Rivendell
	_th.lay_footings()        # and the level ground under the houses
	var mask := true
	_out = PackedFloat32Array()
	_out.resize(HeightMap.RES_X * HeightMap.RES_Z)
	for a: String in OS.get_cmdline_user_args():
		if a.begins_with("--only="):
			var v := a.trim_prefix("--only=").split_floats(",")
			_only = Rect2(v[0], v[1], v[2] - v[0], v[3] - v[1])
			var before := HeightMap.new()
			if not before.load_baked():
				push_error("nothing baked to keep")
				quit(1)
				return
			_out = before.data
		elif a == "--nomask":
			mask = false
	var task := WorkerThreadPool.add_group_task(_row, HeightMap.RES_Z, -1, true)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var hm := HeightMap.new()
	hm.data = _out
	hm.save_baked(ProjectSettings.globalize_path(HeightMap.path_heights()))
	print("heights: %d samples in %d ms" % [_out.size(), Time.get_ticks_msec() - t0])
	t0 = Time.get_ticks_msec()
	if mask:
		var img := GroundMask.bake(_th)
		img.save_png(ProjectSettings.globalize_path(GroundMask.PATH))
		print("ground mask in %d ms" % [Time.get_ticks_msec() - t0])
	if _only.size != WorldLayout.EXTENT:
		quit()
		return
	t0 = Time.get_ticks_msec()
	var hz := Horizon.bake_heights(_th)
	var f := FileAccess.open(ProjectSettings.globalize_path(Horizon.PATH), FileAccess.WRITE)
	f.store_buffer(hz.to_byte_array())
	f.close()
	f = FileAccess.open(ProjectSettings.globalize_path(Horizon.TREES_PATH), FileAccess.WRITE)
	f.store_buffer(Horizon.bake_trees(_th).to_byte_array())
	f.close()
	print("horizon in %d ms" % [Time.get_ticks_msec() - t0])
	quit()
