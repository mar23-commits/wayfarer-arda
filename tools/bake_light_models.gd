## Thins the scanned stones, stumps and logs (assets/models) to what a game can draw by the hundred,
## and saves each as <name>_light.res beside its model; Flora.model_mesh puts the pictures back on.
## Also the finest of the furniture (world/furniture.gd). Run after adding or changing such a model:
##   godot --headless --path . --script res://tools/bake_light_models.gd
extends SceneTree

const TRIANGLES := {"boulder_01": 1300, "rock_moss_set_01": 2200, "rock_moss_set_02": 2200, "tree_stump_01": 1500, "dead_tree_trunk": 1500,
	"wooden_candlestick": 1500, "spinning_wheel_01": 12000, "wicker_basket_01": 5000, "wicker_basket_02": 5000}

func _init() -> void:
	for n: String in TRIANGLES:
		var whole := Flora.scanned_mesh(n)
		var light := ArrayMesh.new()
		for s in whole.get_surface_count():
			_thin(whole.surface_get_arrays(s), int(TRIANGLES[n]) / whole.get_surface_count(), light)
		var err := ResourceSaver.save(light, Flora.light_path(n), ResourceSaver.FLAG_COMPRESS)
		print("%s: %d triangles (was %d) %s" % [n, Flora.triangles(light), Flora.triangles(whole), error_string(err)])
	quit()

## Adds a surface of `arrays` with about `wanted` triangles to `into`, without the corners no longer used.
func _thin(arrays: Array, wanted: int, into: ArrayMesh) -> void:
	var im := ImporterMesh.new()
	im.add_surface(Mesh.PRIMITIVE_TRIANGLES, arrays)
	im.generate_lods(60.0, 60.0, [])
	var idx: PackedInt32Array = arrays[Mesh.ARRAY_INDEX]
	for l in im.get_surface_lod_count(0):
		var fewer := im.get_surface_lod_indices(0, l)
		if absi(fewer.size() / 3 - wanted) < absi(idx.size() / 3 - wanted):
			idx = fewer
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var norms: PackedVector3Array = arrays[Mesh.ARRAY_NORMAL]
	var uvs: PackedVector2Array = arrays[Mesh.ARRAY_TEX_UV]
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in idx:
		st.set_normal(norms[i])
		st.set_uv(uvs[i])
		st.add_vertex(verts[i])
	st.index()
	st.generate_tangents()
	st.commit(into)
