## Lays the work of tools/people/make_morphs.py into the game: how every point of the heroes' models moves
## under each slider of "Make your hero", in the game's own order of points. Run after make_morphs.py:
## godot --headless --path . --script res://tools/bake_looks.gd -- <folder with man, woman and pieces>
extends SceneTree

const OUT := "res://assets/people/looks"
const NEAR := 0.00012

func _init() -> void:
	DirAccess.make_dir_recursive_absolute(OUT)
	var from: String = OS.get_cmdline_user_args()[0]
	for body: String in HeroShape.BODIES:
		_body(from.path_join(body), body, HeroShape.BODIES[body].model)
		_body(from.path_join("bare_" + body), "bare_" + body, HeroLook.PIECES.path_join("bare_%s.glb" % body))      # (hobbits' bare feet)
	_pieces(from.path_join("pieces"))
	quit()

var _head: Dictionary
var _raw: PackedByteArray
var _start := 0
var _at := {}

func _open(path: String) -> void:
	_raw = FileAccess.get_file_as_bytes(path)
	var n := _raw.decode_u32(0)
	_head = JSON.parse_string(_raw.slice(4, 4 + n).get_string_from_utf8())
	_start = 4 + n
	_at = {}
	for b: Dictionary in _head.blocks:
		_at[b.name] = b

func _numbers(name: String, wide: int) -> Variant:
	var b: Dictionary = _at[name]
	var part := _raw.slice(_start + int(b.at), _start + int(b.at) + int(b.count) * wide * 4)
	return part.to_int32_array() if b.kind == "i" else part.to_float32_array()

func _points(name: String) -> PackedVector3Array:
	var f: PackedFloat32Array = _numbers(name, 3)
	var out := PackedVector3Array()
	out.resize(f.size() / 3)
	for i in out.size():
		out[i] = Vector3(f[i * 3], f[i * 3 + 1], f[i * 3 + 2])
	return out

static func _cell(p: Vector3) -> Vector3i:
	return Vector3i((p / (NEAR * 2.0)).floor())

## For each point of the game's mesh, the model file's point in the same place (and lit the same way).
func _match(pts: PackedVector3Array, nors: PackedVector3Array, theirs: PackedVector3Array, their_nors: PackedVector3Array) -> PackedInt32Array:
	var grid := {}
	for i in theirs.size():
		var c := _cell(theirs[i])
		if not grid.has(c):
			grid[c] = []
		grid[c].append(i)
	var out := PackedInt32Array()
	var lost := 0
	for i in pts.size():
		var best := -1
		var score := INF
		var c := _cell(pts[i])
		for x in range(-1, 2):
			for y in range(-1, 2):
				for z in range(-1, 2):
					for j: int in grid.get(c + Vector3i(x, y, z), []):
						var far := pts[i].distance_to(theirs[j])
						if far < NEAR * 2.0:
							var s := far / NEAR + (1.0 - nors[i].dot(their_nors[j]) if not nors.is_empty() and not their_nors.is_empty() else 0.0)
							if s < score:
								score = s
								best = j
		lost += int(best < 0)
		out.append(maxi(best, 0))
	if lost > 0:
		push_error("%d of %d points not found" % [lost, pts.size()])
	return out

func _mesh_of(root: Node, called: String) -> MeshInstance3D:
	for m: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		if String(m.name) == called.validate_node_name() or String(m.name) == called.replace(".", "_"):
			return m
	return null

func _body(path: String, body: String, file: String) -> void:
	_open(path)
	var model := (load(file) as PackedScene).instantiate()
	var look := {"parts": {}, "head": {"at": _points("head/at"), "ends": {}}, "bones": {}, "now": _head.now, "ends": _head.ends}
	for e: String in _head.bones:
		look.bones[e] = {}
		for b: String in _head.bones[e]:
			var v: Array = _head.bones[e][b]
			look.bones[e][b] = Vector3(v[0], v[1], v[2])
	for e: String in _head.ends:
		if _at.has("head/%s/i" % e):
			look.head.ends[e] = [_numbers("head/%s/i" % e, 1), _points("head/%s/p" % e)]
	for n in _head.parts.size():
		var mi := _mesh_of(model, _head.parts[n].name)
		if mi == null:
			push_error("%s: no %s" % [body, _head.parts[n].name])
			continue
		var arr := mi.mesh.surface_get_arrays(0)
		var to := _match(arr[Mesh.ARRAY_VERTEX], arr[Mesh.ARRAY_NORMAL], _points("part/%d/at" % n), _points("part/%d/nor" % n))
		var of := {}      # the model file's point -> the game's
		for i in to.size():
			if not of.has(to[i]):
				of[to[i]] = PackedInt32Array()
			of[to[i]].append(i)
		var ends := {}
		for e: String in _head.ends:
			var tag := "part/%d/%s" % [n, e]
			if not _at.has(tag + "/i"):
				continue
			var idx: PackedInt32Array = _numbers(tag + "/i", 1)
			var p := _points(tag + "/p")
			var nor := _points(tag + "/n")
			var i2 := PackedInt32Array()
			var p2 := PackedVector3Array()
			var n2 := PackedVector3Array()
			for k in idx.size():
				for v: int in of.get(idx[k], PackedInt32Array()):
					i2.append(v)
					p2.append(p[k])
					n2.append(nor[k])
			ends[e] = [i2, p2, n2]
		look.parts[String(mi.name)] = ends
		print(body, " ", mi.name, " ", to.size(), " points, ", ends.size(), " ends")
	model.free()
	_save(look, body)

func _pieces(path: String) -> void:
	_open(path)
	var look := {"head": _points("head/at"), "pieces": {}}
	for p: Dictionary in _head.pieces:
		var model := (load("res://assets/people/pieces/%s.glb" % p.name) as PackedScene).instantiate()
		var meshes := {}
		for n in p.meshes.size():
			var mi := _mesh_of(model, p.meshes[n])
			if mi == null:
				push_error("%s: no %s" % [p.name, p.meshes[n]])
				continue
			var tag := "%s/%d/" % [p.name, n]
			var to := _match(mi.mesh.surface_get_arrays(0)[Mesh.ARRAY_VERTEX], PackedVector3Array(), _points(tag + "at"), PackedVector3Array())
			var on: PackedInt32Array = _numbers(tag + "on", 3)
			var w: PackedFloat32Array = _numbers(tag + "w", 3)
			var on2 := PackedInt32Array()
			var w2 := PackedFloat32Array()
			for j in to:
				for k in 3:
					on2.append(on[j * 3 + k])
					w2.append(w[j * 3 + k])
			meshes[String(mi.name)] = [on2, w2]
		look.pieces[p.name] = meshes
		model.free()
	_save(look, "pieces")

func _save(look: Dictionary, name: String) -> void:
	var r := Resource.new()
	r.set_meta("look", look)
	var file := OUT.path_join(name + ".res")
	ResourceSaver.save(r, file, ResourceSaver.FLAG_COMPRESS)
	print("saved ", file, " ", FileAccess.get_file_as_bytes(file).size() / 1000, " kB")
