## The country beyond the land's edges, out to the horizon: a coarse mesh of the same land rules
## (core/terrain_height.gd keeps going past the edges: the downs, the heath, the Trollshaws), with
## far trees where the woods run on, and an unseen wall at the edge that keeps the hero in.
class_name Horizon
extends Node3D

const STEP := 64.0             # metres between the mesh's points (the land's size is a multiple)
const REACH := STEP * 78.0     # about 5 km past each edge
const PATH := "res://world/data/horizon.f32"
const TREES_PATH := "res://world/data/horizon_trees.f32"
const TREE_REACH := 1600.0     # far trees this far past the edge
const TREE_STEP := 30.0

func setup(terrain_material: Material) -> void:
	var th := TerrainHeight.new()
	_build_land(th, terrain_material)
	_build_trees(th, _crown_mesh())
	_build_walls()

## A far-off tree is only a crown seen across a mile of air: a few dozen faces, not a model.
## (A full tree here was 1,600 triangles each, 24 million for the woods past the edge.)
func _crown_mesh() -> Mesh:
	var m := SphereMesh.new()
	m.radius = 3.4
	m.height = 6.0
	m.radial_segments = 7
	m.rings = 4
	var mat := StandardMaterial3D.new()
	mat.albedo_color = Color(0.15, 0.21, 0.1)
	mat.roughness = 1.0
	m.material = mat
	return m

static func grid_size() -> Vector2i:
	return Vector2i(int(round((WorldLayout.EXTENT.x + REACH * 2.0) / STEP)) + 1, int(round((WorldLayout.EXTENT.y + REACH * 2.0) / STEP)) + 1)

static func _outside(p: Vector2) -> bool:
	return p.x < WorldLayout.MIN.x or p.y < WorldLayout.MIN.y or p.x > WorldLayout.MAX.x or p.y > WorldLayout.MAX.y

## Heights of the country past the edges (points inside the land are left low: never drawn).
static func bake_heights(th: TerrainHeight) -> PackedFloat32Array:
	var g := grid_size()
	var lo := WorldLayout.MIN - Vector2.ONE * REACH
	var out := PackedFloat32Array()
	out.resize(g.x * g.y)
	for j in g.y:
		for i in g.x:
			var p := lo + Vector2(i, j) * STEP
			out[j * g.x + i] = th.height(p.x, p.y) if _outside(p) or absf(WorldLayout.rim_distance(p)) < 1.0 else -60.0
	return out

static func load_heights(th: TerrainHeight) -> PackedFloat32Array:
	var g := grid_size()
	if FileAccess.file_exists(PATH):
		var data := FileAccess.get_file_as_bytes(PATH).to_float32_array()
		if data.size() == g.x * g.y:
			return data
	return bake_heights(th)

func _build_land(th: TerrainHeight, mat: Material) -> void:
	var lo := WorldLayout.MIN - Vector2.ONE * REACH
	var g := grid_size()
	var nx := g.x
	var nz := g.y
	var hs := load_heights(th)
	var verts := PackedVector3Array()
	var norms := PackedVector3Array()
	var uvs := PackedVector2Array()
	var tangents := PackedFloat32Array()
	verts.resize(nx * nz)
	norms.resize(nx * nz)
	uvs.resize(nx * nz)
	tangents.resize(nx * nz * 4)
	for j in nz:
		for i in nx:
			var p := lo + Vector2(i, j) * STEP
			var k := j * nx + i
			verts[k] = Vector3(p.x, hs[k], p.y)
			var hl := hs[j * nx + maxi(i - 1, 0)]
			var hr := hs[j * nx + mini(i + 1, nx - 1)]
			var hd := hs[maxi(j - 1, 0) * nx + i]
			var hu := hs[mini(j + 1, nz - 1) * nx + i]
			norms[k] = Vector3(hl - hr, 2.0 * STEP, hd - hu).normalized() if hl > -50.0 and hr > -50.0 and hd > -50.0 and hu > -50.0 else Vector3.UP
			uvs[k] = p
			tangents[k * 4] = 1.0
			tangents[k * 4 + 3] = 1.0
	var idx := PackedInt32Array()
	for j in nz - 1:
		for i in nx - 1:
			var c := lo + Vector2(i + 0.5, j + 0.5) * STEP
			if not _outside(c):
				continue   # a cell inside the land: the terrain covers it
			var k := j * nx + i
			idx.append_array([k, k + 1, k + nx, k + 1, k + nx + 1, k + nx])
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = verts
	arr[Mesh.ARRAY_NORMAL] = norms
	arr[Mesh.ARRAY_TANGENT] = tangents
	arr[Mesh.ARRAY_TEX_UV] = uvs
	arr[Mesh.ARRAY_INDEX] = idx
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Horizon"
	add_child(mi)

## Where the far trees stand: x, y, z, size, turn for each (baked with the land).
static func bake_trees(th: TerrainHeight) -> PackedFloat32Array:
	var rng := RandomNumberGenerator.new()
	rng.seed = 7071
	var out := PackedFloat32Array()
	var lo := WorldLayout.MIN - Vector2.ONE * TREE_REACH
	var hi := WorldLayout.MAX + Vector2.ONE * TREE_REACH
	var z := lo.y
	while z < hi.y:
		var x := lo.x
		while x < hi.x:
			var p := Vector2(x + rng.randf_range(-12, 12), z + rng.randf_range(-12, 12))
			if _outside(p) and WorldLayout.rim_distance(p) < -20.0:
				var dens := WorldLayout.forest_density(p, th.wood_noise(p.x, p.y))
				if rng.randf() < dens * 0.8:
					out.append_array([p.x, th.height(p.x, p.y), p.y, rng.randf_range(0.8, 1.25), rng.randf() * TAU])
			x += TREE_STEP
		z += TREE_STEP
	return out

func _build_trees(th: TerrainHeight, tree: Mesh) -> void:
	var data := PackedFloat32Array()
	if FileAccess.file_exists(TREES_PATH):
		data = FileAccess.get_file_as_bytes(TREES_PATH).to_float32_array()
	if data.is_empty():
		data = bake_trees(th)
	var xs: Array[Transform3D] = []
	for k in range(0, data.size() - 4, 5):
		var b := Basis(Vector3.UP, data[k + 4]).scaled(Vector3.ONE * data[k + 3])
		xs.append(Transform3D(b, Vector3(data[k], data[k + 1] + 4.5, data[k + 2])))
	if xs.is_empty():
		return
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = tree
	mm.instance_count = xs.size()
	for i in xs.size():
		mm.set_instance_transform(i, xs[i])
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mmi.name = "HorizonTrees"
	add_child(mmi)

## Unseen walls just inside the edge: the tale lies along the Road, and the land past here is for
## later chapters.
func _build_walls() -> void:
	var inset := WorldLayout.EDGE_WALL
	var mid := WorldLayout.MIN + WorldLayout.EXTENT * 0.5
	var walls := [
		[Vector2(WorldLayout.MIN.x + inset - 5.0, mid.y), Vector3(10.0, 2000.0, WorldLayout.EXTENT.y)],
		[Vector2(WorldLayout.MAX.x - inset + 5.0, mid.y), Vector3(10.0, 2000.0, WorldLayout.EXTENT.y)],
		[Vector2(mid.x, WorldLayout.MIN.y + inset - 5.0), Vector3(WorldLayout.EXTENT.x, 2000.0, 10.0)],
		[Vector2(mid.x, WorldLayout.MAX.y - inset + 5.0), Vector3(WorldLayout.EXTENT.x, 2000.0, 10.0)],
	]
	for w in walls:
		var body := StaticBody3D.new()
		body.name = "EdgeWall"
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = w[1]
		cs.shape = bs
		body.add_child(cs)
		body.position = Vector3(w[0].x, 0.0, w[0].y)
		add_child(body)
