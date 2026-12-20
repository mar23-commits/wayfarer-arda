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
const NEAR_BUILD := 560.0     # build the finest level for chunks this close
const NEAR_FREE := 820.0      # free it again beyond this
const SKIRT := 4.0

var heights: HeightMap
var material: ShaderMaterial
var _near := {}        # Vector2i -> MeshInstance3D (finest level)
var _pending := {}     # Vector2i -> task id
var _results := {}     # Vector2i -> Array (mesh arrays), filled by worker threads
var _mutex := Mutex.new()
var focus := Vector3.ZERO

func setup(hm: HeightMap) -> void:
	heights = hm
	material = _make_material()
	for cz in range(CHUNKS_Z):
		for cx in range(CHUNKS_X):
			for li in range(1, LODS.size()):
				_add_chunk_instance(Vector2i(cx, cz), li, _build_arrays(Vector2i(cx, cz), LODS[li].step))
	_add_collision()

func _make_material() -> ShaderMaterial:
	var m := ShaderMaterial.new()
	m.shader = load("res://shaders/terrain.gdshader")
	var t := "res://assets/textures/"
	var layers := {"grass": "leafy_grass", "forest": "forest_ground_04", "rock": "rocky_terrain_02", "mud": "brown_mud_02", "road": "muddy_tracks"}
	for key in layers:
		var n: String = layers[key]
		m.set_shader_parameter(key + "_alb", load(t + n + "/" + n + "_diff.jpg"))
		m.set_shader_parameter(key + "_nrm", load(t + n + "/" + n + "_nor.jpg"))
	m.set_shader_parameter("ground_mask", load(GroundMask.PATH))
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
	mi.visibility_range_begin = lod.begin
	mi.visibility_range_end = lod.end
	mi.visibility_range_begin_margin = 20.0
	mi.visibility_range_end_margin = 20.0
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

func _build_task(c: Vector2i) -> void:
	var arr := _build_arrays(c, LODS[0].step)
	_mutex.lock()
	_results[c] = arr
	_mutex.unlock()

## Stream the finest level in and out around the focus point (the camera).
func _process(_dt: float) -> void:
	if heights == null:
		return
	var f2 := Vector2(focus.x, focus.z)
	for cz in range(CHUNKS_Z):
		for cx in range(CHUNKS_X):
			var c := Vector2i(cx, cz)
			var cc := chunk_centre(c)
			var d := f2.distance_to(Vector2(cc.x, cc.z))
			if d < NEAR_BUILD and not _near.has(c) and not _pending.has(c):
				_pending[c] = WorkerThreadPool.add_task(_build_task.bind(c))
			elif d > NEAR_FREE and _near.has(c):
				_near[c].queue_free()
				_near.erase(c)
	_mutex.lock()
	var done := _results.keys()
	var got := {}
	for c in done:
		got[c] = _results[c]
	_results.clear()
	_mutex.unlock()
	for c in got:
		WorkerThreadPool.wait_for_task_completion(_pending[c])
		_pending.erase(c)
		_near[c] = _add_chunk_instance(c, 0, got[c])

## True once every chunk the focus needs at full detail is built (used for the loading screen).
func near_ready() -> bool:
	var f2 := Vector2(focus.x, focus.z)
	for cz in range(CHUNKS_Z):
		for cx in range(CHUNKS_X):
			var c := Vector2i(cx, cz)
			var cc := chunk_centre(c)
			if f2.distance_to(Vector2(cc.x, cc.z)) < NEAR_BUILD and not _near.has(c):
				return false
	return true
