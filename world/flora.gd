## Trees, bushes and stones placed by Scatter, drawn with one MultiMesh per kind per cell,
## with a near and a far version of each tree.
class_name Flora
extends Node3D

const TREE_NEAR_END := 300.0
const TREE_FAR_END := 1700.0
const PROP_END := 260.0

var _tree_near := {}   # [kind, variant] -> Mesh
var _tree_far := {}
var _props := {}       # kind -> Mesh
## Solid trunks and rocks per scatter cell, for world/solids.gd: Vector2i -> [[pos: Vector3, radius]]
var solids := {}

const PROP_MODELS := {
	Scatter.Item.BOULDER: ["boulder_01"],
	Scatter.Item.MOSSY_ROCKS: ["rock_moss_set_01", "rock_moss_set_02"],
	Scatter.Item.STUMP: ["tree_stump_01"],
	Scatter.Item.DEAD_TRUNK: ["dead_tree_trunk"],
}

## A scanned stone, stump or log, thinned (tools/bake_light_models.gd): the scans themselves have up
## to 100,000 triangles each.
static func model_mesh(name: String) -> Mesh:
	var whole := scanned_mesh(name)
	if whole == null or not ResourceLoader.exists(light_path(name)):
		return whole
	var light: ArrayMesh = load(light_path(name))
	for s in light.get_surface_count():
		light.surface_set_material(s, whole.surface_get_material(s))
	return light

static func light_path(name: String) -> String:
	return "res://assets/models/%s/%s_light.res" % [name, name]

static func triangles(mesh: Mesh) -> int:
	var n := 0
	for s in mesh.get_surface_count():
		var a := mesh.surface_get_arrays(s)
		var idx: Variant = a[Mesh.ARRAY_INDEX]
		n += ((a[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() if idx == null or idx.is_empty() else idx.size()) / 3
	return n

static func scanned_mesh(name: String) -> Mesh:
	var scene: PackedScene = load("res://assets/models/%s/%s.gltf" % [name, name])
	if scene == null:
		return null
	var root := scene.instantiate()
	var mesh: Mesh = null
	var stack: Array = [root]
	while not stack.is_empty():
		var n: Node = stack.pop_back()
		if n is MeshInstance3D and mesh == null:
			mesh = (n as MeshInstance3D).mesh
		stack.append_array(n.get_children())
	root.free()
	return mesh

func setup(hm: HeightMap, mask: Image) -> void:
	var kinds := {Scatter.Item.OAK: TreeFactory.Kind.OAK, Scatter.Item.ASH: TreeFactory.Kind.ASH, Scatter.Item.PINE: TreeFactory.Kind.PINE}
	for item in kinds:
		for age: int in TreeFactory.Age.values():
			_tree_near[[item, age]] = TreeFactory.build(kinds[item], 100 * item + age, 1, age)
			if age != TreeFactory.Age.SAPLING:   # saplings are too small to see from afar
				_tree_far[[item, age]] = TreeFactory.build(kinds[item], 100 * item + age, 0, age)
	for item in PROP_MODELS:
		var meshes: Array = []
		for n in PROP_MODELS[item]:
			var m := model_mesh(n)
			if m:
				meshes.append(m)
		_props[item] = meshes
	_props[Scatter.Item.SHRUB] = [TreeFactory.bush(41), TreeFactory.bush(42), TreeFactory.bush(43)]
	var cc := Scatter.cell_count()
	for cz in range(cc.y):
		for cx in range(cc.x):
			_build_cell(hm, mask, Vector2i(cx, cz))

func _build_cell(hm: HeightMap, mask: Image, c: Vector2i) -> void:
	var groups := {}
	var solid: Array = []
	for pl in Scatter.cell(hm, mask, c):
		var r := Scatter.solid_radius(pl.kind, pl.scale, pl.variant if Scatter.is_tree(pl.kind) else 2)
		if r > 0.0:
			solid.append([pl.pos, r])
		var key: Array
		if Scatter.is_tree(pl.kind):
			key = [pl.kind, pl.variant]
		else:
			var meshes: Array = _props.get(pl.kind, [])
			if meshes.is_empty():
				continue
			key = [pl.kind, pl.variant % meshes.size()]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(pl)
	solids[c] = solid
	for key in groups:
		var list: Array = groups[key]
		if Scatter.is_tree(key[0]):
			_add_mm(_tree_near[key], list, 0.0, TREE_NEAR_END, true)
			if _tree_far.has(key):
				_add_mm(_tree_far[key], list, TREE_NEAR_END, TREE_FAR_END, false)
		else:
			_add_mm(_props[key[0]][key[1]], list, 0.0, PROP_END, key[0] == Scatter.Item.BOULDER or key[0] == Scatter.Item.MOSSY_ROCKS)

## Quality: how far trees are drawn and whether near trees cast shadows.
func set_quality(level: int) -> void:
	var far_end: float = [900.0, 1300.0, 1700.0, 2200.0][level]
	for c in get_children():
		var mmi := c as MultiMeshInstance3D
		if mmi == null:
			continue
		if mmi.visibility_range_begin > 0.0:
			mmi.visibility_range_end = far_end

func _add_mm(mesh: Mesh, list: Array, begin: float, end: float, shadows: bool) -> void:
	var mm := MultiMesh.new()
	mm.transform_format = MultiMesh.TRANSFORM_3D
	mm.mesh = mesh
	mm.instance_count = list.size()
	var centre := Vector3.ZERO
	for pl in list:
		centre += pl.pos
	centre /= list.size()
	for i in range(list.size()):
		var pl: Dictionary = list[i]
		var b := Basis(Vector3.UP, pl.rot).scaled(Vector3.ONE * pl.scale)
		mm.set_instance_transform(i, Transform3D(b, pl.pos - centre + Vector3(0, -0.15, 0)))
	var mmi := MultiMeshInstance3D.new()
	mmi.multimesh = mm
	mmi.position = centre
	mmi.visibility_range_begin = begin
	mmi.visibility_range_end = end
	# No margins: with them the near and far trees each keep their own hysteresis and both can be
	# hidden at the hand-over distance (the same rule as the terrain's levels).
	mmi.visibility_range_begin_margin = 0.0
	mmi.visibility_range_end_margin = 0.0
	mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if shadows else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mmi)
