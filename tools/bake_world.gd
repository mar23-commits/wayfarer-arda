## Bakes the world data the game loads at start:
##   world/data/height.f32      terrain heights, 2049 x 2049 samples, 2 m apart (float32)
##   world/data/ground_mask.png 2048 x 2048: R = road, G = town ground, B = woodland
## Run: godot --headless --path . --script res://tools/bake_world.gd
extends SceneTree

var _th: TerrainHeight
var _out: PackedFloat32Array

func _row(j: int) -> void:
	var res := HeightMap.RES
	for i in range(res):
		var w := HeightMap.grid_to_world(i, j)
		_out[j * res + i] = _th.height(w.x, w.y)

func _init() -> void:
	var t0 := Time.get_ticks_msec()
	_th = TerrainHeight.new()
	_out = PackedFloat32Array()
	_out.resize(HeightMap.RES * HeightMap.RES)
	var task := WorkerThreadPool.add_group_task(_row, HeightMap.RES, 4)
	WorkerThreadPool.wait_for_group_task_completion(task)
	var hm := HeightMap.new()
	hm.data = _out
	hm.save_baked(ProjectSettings.globalize_path(HeightMap.path_heights()))
	print("heights: %d samples in %d ms" % [_out.size(), Time.get_ticks_msec() - t0])
	t0 = Time.get_ticks_msec()
	var img := GroundMask.bake(_th)
	img.save_png(ProjectSettings.globalize_path(GroundMask.PATH))
	print("ground mask in %d ms" % [Time.get_ticks_msec() - t0])
	quit()
