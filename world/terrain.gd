## The land: chunked meshes built from the baked height map, with levels of detail,
## and one height-field collider for the whole region.
class_name TerrainWorld
extends Node3D

const CHUNK := 256.0
const CHUNKS_X := int(WorldLayout.EXTENT.x / CHUNK)
const CHUNKS_Z := int(WorldLayout.EXTENT.y / CHUNK)
## Grid steps (in height-map samples, 2 m each) and the distances each is shown at.
const LODS := [
	{"step": 1, "begin": 0.0, "end": 420.0},
	{"step": 2, "begin": 420.0, "end": 1100.0},
	{"step": 4, "begin": 1100.0, "end": 0.0},
]
## The two finer levels are streamed: built for chunks within "build" metres of the focus, freed
## again beyond "free". Only the coarsest level is kept for the whole land, so memory stays the
## same however large the land grows.
const STREAMED := [
	{"build": 560.0, "free": 820.0},
	{"build": 1400.0, "free": 1700.0},
]
const SKIRT := 4.0

var heights: HeightMap
var material: ShaderMaterial
var _near := [{}, {}, {}]  # per level: Vector2i -> MeshInstance3D (the last level always full)
var _pending := {}     # Vector3i(cx, cz, level) -> task id
var _results := {}     # Vector3i(cx, cz, level) -> Array (mesh arrays), filled by worker threads
var _mutex := Mutex.new()
var focus := Vector3.ZERO

func setup(hm: HeightMap) -> void:
	heights = hm
	material = _make_material()
	for cz in range(CHUNKS_Z):
		for cx in range(CHUNKS_X):
			var li := LODS.size() - 1
			_near[li][Vector2i(cx, cz)] = _add_chunk_instance(Vector2i(cx, cz), li, _build_arrays(Vector2i(cx, cz), LODS[li].step))
	_add_collision()

func _make_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/terrain.gdshader")
	var t := "res://assets/textures/"
	var layers := {"grass": "leafy_grass", "forest": "forest_leaves_03", "moss": "forrest_ground_01", "rock": "rocky_terrain_02", "mud": "brown_mud_02", "road": "muddy_tracks"}
	for key in layers:
		var n: String = layers[key]
		m.set_shader_parameter(key + "_alb", load(t + n + "/" + n + "_diff.jpg"))
		m.set_shader_parameter(key + "_nrm", load(t + n + "/" + n + "_nor.jpg"))
	m.set_shader_parameter("ground_mask", load(GroundMask.PATH))
	PathMap.give(m)
	var nt := NoiseTexture2D.new()
	nt.width = 512
	nt.height = 512
	nt.seamless = true
	nt.generate_mipmaps = true
	var fn := FastNoiseLite.new()
	fn.frequency = 0.008
	fn.fractal_octaves = 4
	nt.noise = fn
	m.set_shader_parameter("macro_noise", nt)
	m.set_shader_parameter("world_min", WorldLayout.MIN)
	m.set_shader_parameter("world_extent", WorldLayout.EXTENT)
	return m

## Mesh arrays for one chunk at one grid step, with a skirt round the edge to hide cracks
## between levels of detail. Normals always come from the finest grid so shading matches.
func _build_arrays(c: Vector2i, step: int) -> Array:
	var per := int(CHUNK / HeightMap.SPACING)        # samples per chunk side (128)
	var n := per / step + 1
	var i0 := c.x * per
	var j0 := c.y * per
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tangents := PackedFloat32Array()
	verts.resize(n * n)
	norms.resize(n * n)
	uvs.resize(n * n)
	var ox := c.x * CHUNK + WorldLayout.MIN.x
	var oz := c.y * CHUNK + WorldLayout.MIN.y
	for b in range(n):
		for a in range(n):
			var gi := i0 + a * step
			var gj := j0 + b * step
			var k := b * n + a
			var h := heights.at(gi, gj)
			verts[k] = Vector3(a * step * HeightMap.SPACING, h, b * step * HeightMap.SPACING)
			var nx := heights.at(gi - 1, gj) - heights.at(gi + 1, gj)
			var nz := heights.at(gi, gj - 1) - heights.at(gi, gj + 1)
			norms[k] = Vector3(nx, 2.0 * HeightMap.SPACING, nz).normalized()
			uvs[k] = Vector2(ox + verts[k].x, oz + verts[k].z)
	var idx := PackedInt32Array()
	for b in range(n - 1):
		for a in range(n - 1):
			var k := b * n + a
			idx.append_array([k, k + 1, k + n, k + 1, k + n + 1, k + n])
	# Skirt: a strip hanging down from each edge.
	var edges := [[], [], [], []]
	for a in range(n):
		edges[0].append(a)                 # north edge
		edges[1].append((n - 1) * n + a)   # south edge
		edges[2].append(a * n)             # west edge
		edges[3].append(a * n + n - 1)     # east edge
	for e in range(4):
		var ring: Array = edges[e]
		var base := verts.size()
		for k in ring:
			verts.append(verts[k] - Vector3(0, SKIRT, 0))
			norms.append(norms[k])
			uvs.append(uvs[k])
		for q in range(ring.size() - 1):
			var t0: int = ring[q]
			var t1: int = ring[q + 1]
			var s0 := base + q
			var s1 := base + q + 1
			# Both windings so the skirt shows from either side.
			idx.append_array([t0, s0, t1, t1, s0, s1, t0, t1, s0, t1, s1, s0])
	tangents.resize(verts.size() * 4)
	for k in range(verts.size()):
		tangents[k * 4] = 1.0
		tangents[k * 4 + 1] = 0.0
		tangents[k * 4 + 2] = 0.0
		tangents[k * 4 + 3] = 1.0
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TANGENT] = tangents
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	return arr

func _add_chunk_instance(c: Vector2i, li: int, arr: Array) -> MeshInstance3D:
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	mesh.surface_set_material(0, material)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.position = Vector3(c.x * CHUNK + WorldLayout.MIN.x, 0.0, c.y * CHUNK + WorldLayout.MIN.y)
	var lod: Dictionary = LODS[li]
	mi.visibility_range_begin = lod.begin if li == 0 else 0.0   # _cover sets it once finer levels come
	mi.visibility_range_end = lod.end
	# No margins: a margin gives each level its own hysteresis, and a chunk near the hand-over
	# distance could then be hidden at both levels at once (seen as a missing square of land).
	mi.visibility_range_begin_margin = 0.0
	mi.visibility_range_end_margin = 0.0
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if li <= 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	return mi

func _add_collision() -> void:
	var body := StaticBody3D.new()
	body.name = "Ground"
	var shape := HeightMapShape3D.new()
	shape.map_width = HeightMap.RES_X
	shape.map_depth = HeightMap.RES_Z
	shape.map_data = heights.data
	var cs := CollisionShape3D.new()
	cs.shape = shape
	cs.scale = Vector3(HeightMap.SPACING, 1.0, HeightMap.SPACING)
	var mid := WorldLayout.MIN + WorldLayout.EXTENT * 0.5     # a height-map shape is centred on its node
	cs.position = Vector3(mid.x, 0.0, mid.y)
	body.add_child(cs)
	add_child(body)

func chunk_centre(c: Vector2i) -> Vector3:
	var x := (c.x + 0.5) * CHUNK + WorldLayout.MIN.x
	var z := (c.y + 0.5) * CHUNK + WorldLayout.MIN.y
	return Vector3(x, heights.height(x, z), z)

func _build_task(k: Vector3i) -> void:
	var arr := _build_arrays(Vector2i(k.x, k.y), LODS[k.z].step)
	_mutex.lock()
	_results[k] = arr
	_mutex.unlock()

## Stream the finer levels in and out around the focus point (the camera).
func _process(_dt: float) -> void:
	if heights == null:
		return
	var f2 := Vector2(focus.x, focus.z)
	for cz in range(CHUNKS_Z):
		for cx in range(CHUNKS_X):
			var c := Vector2i(cx, cz)
			var cc := chunk_centre(c)
			var d := f2.distance_to(Vector2(cc.x, cc.z))
			for li in range(STREAMED.size()):
				var k := Vector3i(cx, cz, li)
				var have: Dictionary = _near[li]
				if d < STREAMED[li].build and not have.has(c) and not _pending.has(k):
					_pending[k] = WorkerThreadPool.add_task(_build_task.bind(k))
				elif d > STREAMED[li].free and have.has(c):
					have[c].queue_free()
					have.erase(c)
					_cover(c)
	_mutex.lock()
	var got := _results.duplicate()
	_results.clear()
	_mutex.unlock()
	for k: Vector3i in got:
		WorkerThreadPool.wait_for_task_completion(_pending[k])
		_pending.erase(k)
		_near[k.z][Vector2i(k.x, k.y)] = _add_chunk_instance(Vector2i(k.x, k.y), k.z, got[k])
		_cover(Vector2i(k.x, k.y))

## Where a finer level of a chunk is not built (yet, or any more), the next coarser one that is
## built is shown from the camera outwards, so the land never has a hole in it.
func _cover(c: Vector2i) -> void:
	var shown_to := 0.0   # how far out the finer levels already built reach
	for li in range(LODS.size()):
		var mi: MeshInstance3D = _near[li].get(c)
		if mi == null:
			continue
		mi.visibility_range_begin = shown_to
		shown_to = LODS[li].end

## True once every chunk the focus needs is built at each streamed level (for the loading screen).
func near_ready() -> bool:
	var f2 := Vector2(focus.x, focus.z)
	for cz in range(CHUNKS_Z):
		for cx in range(CHUNKS_X):
			var c := Vector2i(cx, cz)
			var cc := chunk_centre(c)
			var d := f2.distance_to(Vector2(cc.x, cc.z))
			for li in range(STREAMED.size()):
				if d < STREAMED[li].build and not _near[li].has(c):
					return false
	return true
