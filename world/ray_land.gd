## The solid land round the player as a ray-tracing card wants it: each mesh of houses, walls, trunks and
## ground once (a "bottom level"), and where each one stands (the "top level"). Gathered on the main
## thread a little at a time, built on the drawing thread by world/ray_shade.gd. Only used, and only
## costs anything, while ray tracing is on.
class_name RayLand
extends RefCounted

const SEEN := 70.0           # metres round the camera
const MOST := 4000           # things in the top level
const SMALL := 1.3           # metres: weeds, flowers and tussocks by the thousand are left out
const EVERY := 0.4           # seconds between two looks round

var lock := Mutex.new()
var fresh := {}              # mesh id -> [[points, indices], ...], read here and not yet built
var places: Array = []       # [mesh id, Transform3D]
var stamp := 0               # goes up whenever `places` changed
var _known := {}             # mesh id -> 1 has something solid, 0 has not
var _waiting: Array[Mesh] = []
var _multi := {}             # MultiMesh id -> its transforms
var _since := 99.0
var _solid := {}             # material or shader id -> bool

## Looks round now and then, and reads one new mesh a frame.
func step(dt: float, world: World3D, eye: Vector3) -> void:
	_since += dt
	if _since >= EVERY:
		_since = 0.0
		_look(world, eye)
	if not _waiting.is_empty():
		read(_waiting.pop_front())

## Whether everything seen so far has been read (for pictures and tests).
func ready() -> bool:
	return _since < EVERY and _waiting.is_empty() and not places.is_empty()

func _look(world: World3D, eye: Vector3) -> void:
	var box := AABB(eye - Vector3.ONE * SEEN, Vector3.ONE * SEEN * 2.0)
	var found: Array = []
	var used := {}
	_waiting.clear()
	for id: int in RenderingServer.instances_cull_aabb(box, world.scenario):
		var node := instance_from_id(id) as GeometryInstance3D
		if node == null or not is_blocking(node):
			continue
		var mesh: Mesh = null
		var spots: Array = [node.global_transform]
		if node is MeshInstance3D:
			mesh = (node as MeshInstance3D).mesh
		elif node is MultiMeshInstance3D and (node as MultiMeshInstance3D).multimesh:
			var mm := (node as MultiMeshInstance3D).multimesh
			mesh = mm.mesh
			if mesh == null or mesh.get_aabb().size.length() < SMALL:
				continue
			spots = _near(node, mm, eye)
		if mesh == null or spots.is_empty():
			continue
		var key := mesh.get_instance_id()
		if not _known.has(key):
			_known[key] = _parts(mesh, node).size()
		if _known[key] == 0:
			continue
		if not used.has(key):
			used[key] = true
			if _known[key] > 0:
				_waiting.append(mesh)
		for x: Transform3D in spots:
			found.append([key, x])
	if found.size() > MOST:
		found.sort_custom(func(a: Array, b: Array) -> bool: return a[1].origin.distance_squared_to(eye) < b[1].origin.distance_squared_to(eye))
		found.resize(MOST)
	if found != places:
		lock.lock()
		places = found
		stamp += 1
		lock.unlock()

func _near(node: Node3D, mm: MultiMesh, eye: Vector3) -> Array:
	var id := mm.get_instance_id()
	if not _multi.has(id):
		var all: Array[Transform3D] = []
		for i in mm.instance_count:
			all.append(mm.get_instance_transform(i))
		_multi[id] = all
	var at := node.global_transform
	var spots: Array = []
	for x: Transform3D in _multi[id]:
		var w := at * x
		if w.origin.distance_squared_to(eye) < SEEN * SEEN:
			spots.append(w)
	return spots

## What stands still and is solid: not people and beasts (they have bones), not what is drawn only for its
## shadow or only from far off, not grass, leaves, water, smoke or glass one sees through.
static func is_blocking(node: GeometryInstance3D) -> bool:
	if not node.is_visible_in_tree() or node.visibility_range_begin > 0.5 or node.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY:
		return false
	if node is MeshInstance3D and ((node as MeshInstance3D).skin or (node as MeshInstance3D).get_blend_shape_count() > 0):
		return false
	if node is MultiMeshInstance3D:      # what flies about, and the grass that follows the player, is written anew each frame
		var mm := (node as MultiMeshInstance3D).multimesh
		return mm != null and mm.visible_instance_count < 0
	return node is MeshInstance3D

func _parts(mesh: Mesh, node: GeometryInstance3D = null) -> PackedInt32Array:
	var out := PackedInt32Array()
	for i in mesh.get_surface_count():
		var mat := mesh.surface_get_material(i)
		if node and node.material_override:
			mat = node.material_override
		elif node is MeshInstance3D and (node as MeshInstance3D).get_surface_override_material(i):
			mat = (node as MeshInstance3D).get_surface_override_material(i)
		if is_solid(mat) and (not (mesh is ArrayMesh) or (mesh as ArrayMesh).surface_get_primitive_type(i) == Mesh.PRIMITIVE_TRIANGLES):
			out.append(i)
	return out

func is_solid(mat: Material) -> bool:
	if mat == null:
		return true
	if mat is BaseMaterial3D:
		return (mat as BaseMaterial3D).transparency == BaseMaterial3D.TRANSPARENCY_DISABLED
	if mat is ShaderMaterial and (mat as ShaderMaterial).shader:
		var s := (mat as ShaderMaterial).shader
		if not _solid.has(s):
			_solid[s] = not (s.code.contains("ALPHA") or s.code.contains("discard"))
		return _solid[s]
	return false

func read(mesh: Mesh) -> void:
	var key := mesh.get_instance_id()
	var out: Array = []
	for i in _parts(mesh):
		var arr := mesh.surface_get_arrays(i)
		var points: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var index: PackedInt32Array = arr[Mesh.ARRAY_INDEX] if arr[Mesh.ARRAY_INDEX] != null else PackedInt32Array()
		if index.is_empty():
			index = PackedInt32Array(range(points.size()))
		if index.size() >= 12:      # (a lone card casts no shade worth having, and some drivers fall over it)
			out.append([points, index])
	_known[key] = 0 if out.is_empty() else -1      # (-1: read)
	if not out.is_empty():
		lock.lock()
		fresh[key] = out
		lock.unlock()

## The drawing thread has let go of these: they are read anew if one comes back.
func forget(keys: Array) -> void:
	for k: int in keys:
		_known.erase(k)
	if _multi.size() > 400:
		_multi.clear()
