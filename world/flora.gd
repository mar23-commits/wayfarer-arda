## Trees, bushes and stones placed by Scatter, drawn with one MultiMesh per kind per cell.
##
## A wood is far too heavy to draw in full (47 million triangles deep in the Chetwood, 24 Dec 2026),
## so a tree is drawn in three ways: whole within TREE_NEAR of the camera, lighter beyond, and as a
## trunk with a few great sprays from TREE_MID on. A cell is wider than TREE_NEAR, so the cells round
## the camera are drawn in tiles instead, made as one comes near. Shadows are always cast by a
## lighter tree than the one that is seen.
class_name Flora
extends Node3D

const TREE_NEAR := 95.0
const TREE_MID := 520.0
const TILE := 64.0
const TILES_FROM := 100.0    # a cell this near is drawn in tiles; farther off, as a whole
const TILES_READY := 190.0   # and its tiles are made from here on, one each frame
const TILES_KEPT := 420.0
const SAPLING_END := 170.0
const TREE_FAR_END := 1700.0
const PROP_END := 260.0

var _tree_near := {}   # [kind, variant] -> Mesh
var _tree_far := {}
var _tree_faint := {}
var _woods := {}       # cell -> {key -> PackedFloat32Array of x, y, z, turn, scale for each tree}
var _whole := {}       # cell -> the node that draws all its trees at once
var _tiles := {}       # cell -> {root: Node3D, left: the tiles still to make}
var _tree_far_end := TREE_FAR_END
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
	make_models()
	var cc := Scatter.cell_count()
	for cz in range(cc.y):
		for cx in range(cc.x):
			_build_cell(hm, mask, Vector2i(cx, cz))

func make_models() -> void:
	var kinds := {Scatter.Item.OAK: TreeFactory.Kind.OAK, Scatter.Item.ASH: TreeFactory.Kind.ASH, Scatter.Item.PINE: TreeFactory.Kind.PINE}
	for item in kinds:
		for age: int in TreeFactory.Age.values():
			_tree_near[[item, age]] = TreeFactory.build(kinds[item], 100 * item + age, 1, age)
			if age != TreeFactory.Age.SAPLING:   # saplings are too small to see from afar
				_tree_far[[item, age]] = TreeFactory.build(kinds[item], 100 * item + age, 0, age)
				_tree_faint[[item, age]] = TreeFactory.build(kinds[item], 100 * item + age, -1, age)
	for item in PROP_MODELS:
		var meshes: Array = []
		for n in PROP_MODELS[item]:
			var m := model_mesh(n)
			if m:
				meshes.append(m)
		_props[item] = meshes
	_props[Scatter.Item.SHRUB] = [TreeFactory.bush(41), TreeFactory.bush(42), TreeFactory.bush(43)]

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
			var packed := PackedFloat32Array()
			for pl: Dictionary in list:
				packed.append_array([pl.pos.x, pl.pos.y, pl.pos.z, pl.rot, pl.scale])
			if not _woods.has(c):
				_woods[c] = {}
				_whole[c] = Node3D.new()
				add_child(_whole[c])
			_woods[c][key] = packed
			if _tree_far.has(key):
				_draw_trees(_whole[c], key, packed, false)
		else:
			_add_mm(_props[key[0]][key[1]], list, 0.0, PROP_END, key[0] == Scatter.Item.BOULDER or key[0] == Scatter.Item.MOSSY_ROCKS)

## Quality: how far trees are drawn.
func set_quality(level: int) -> void:
	_tree_far_end = [900.0, 1300.0, 1700.0, 2200.0][level]
	for whole: Node3D in _whole.values():
		for mmi: MultiMeshInstance3D in whole.get_children():
			if mmi.visibility_range_begin == TREE_MID:
				mmi.visibility_range_end = _tree_far_end

func _process(_dt: float) -> void:
	var cam := get_viewport().get_camera_3d()
	if cam:
		update_tiles(Vector2(cam.global_position.x, cam.global_position.z))

## How far `p` is from the nearest edge of a cell (0 inside it).
static func cell_distance(p: Vector2, c: Vector2i) -> float:
	var box := Rect2(WorldLayout.MIN + Vector2(c) * Scatter.CELL, Vector2.ONE * Scatter.CELL)
	return p.distance_to(p.clamp(box.position, box.end))

## Draws the cells round `eye` in tiles and the rest whole. Tiles are made one each call, ahead of
## need; after a leap to somewhere new, those needed now are made at once.
func update_tiles(eye: Vector2) -> void:
	for c: Vector2i in _tiles.keys():
		if cell_distance(eye, c) > TILES_KEPT:
			(_tiles[c].root as Node3D).queue_free()
			_tiles.erase(c)
			(_whole[c] as Node3D).visible = true
	var mid := Scatter.cell_of(eye)
	var made := false
	for dz in range(-1, 2):
		for dx in range(-1, 2):
			var c := mid + Vector2i(dx, dz)
			if not _woods.has(c):
				continue
			var d := cell_distance(eye, c)
			if d < TILES_READY and not _tiles.has(c):
				_tiles[c] = {"root": Node3D.new(), "left": _tiles_of(c)}
				(_tiles[c].root as Node3D).visible = false
				add_child(_tiles[c].root)
			if not _tiles.has(c):
				continue
			var left: Array = _tiles[c].left
			while not left.is_empty() and (d < TILES_FROM or not made):
				made = true
				var tile: Dictionary = left.pop_back()
				for key: Array in tile:
					_draw_trees(_tiles[c].root, key, tile[key], true)
			var near := d < TILES_FROM
			(_tiles[c].root as Node3D).visible = near
			(_whole[c] as Node3D).visible = not near

## A cell's trees parted into tiles: [{key -> PackedFloat32Array}]
func _tiles_of(c: Vector2i) -> Array:
	var tiles := {}
	for key: Array in _woods[c]:
		var all: PackedFloat32Array = _woods[c][key]
		for i in range(0, all.size(), 5):
			var at := Vector2i(int(floorf(all[i] / TILE)), int(floorf(all[i + 2] / TILE)))
			if not tiles.has(at):
				tiles[at] = {}
			if not tiles[at].has(key):
				tiles[at][key] = PackedFloat32Array()
			tiles[at][key].append_array(all.slice(i, i + 5))   # (a packed array in a dictionary is shared, not copied)
	return tiles.values()

## One kind and age of tree, for a tile or a whole cell. All the ways it is drawn share one box, so
## that where one ends the next begins: the engine measures from the box's middle.
func _draw_trees(parent: Node3D, key: Array, trees: PackedFloat32Array, tile: bool) -> void:
	var n := trees.size() / 5
	var centre := Vector3.ZERO
	for i in n:
		centre += Vector3(trees[i * 5], trees[i * 5 + 1], trees[i * 5 + 2])
	centre /= n
	var spots: Array[Transform3D] = []
	var tree: AABB = (_tree_near[key] as Mesh).get_aabb().grow(1.0)
	var box := AABB()
	for i in n:
		var b := Basis(Vector3.UP, trees[i * 5 + 3]).scaled(Vector3.ONE * trees[i * 5 + 4])
		var xf := Transform3D(b, Vector3(trees[i * 5], trees[i * 5 + 1], trees[i * 5 + 2]) - centre + Vector3(0, -0.15, 0))
		spots.append(xf)
		box = xf * tree if i == 0 else box.merge(xf * tree)
	const SEEN := GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	const SHADOW := GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	var ways: Array
	if not _tree_far.has(key):   # a sapling
		ways = [[_tree_near[key], 0.0, SAPLING_END, GeometryInstance3D.SHADOW_CASTING_SETTING_ON]]
	else:
		ways = [[_tree_far[key], TREE_NEAR if tile else 0.0, TREE_MID, SEEN], [_tree_faint[key], TREE_NEAR if tile else 0.0, TREE_MID, SHADOW]]
		if tile:
			ways.append_array([[_tree_near[key], 0.0, TREE_NEAR, SEEN], [_tree_far[key], 0.0, TREE_NEAR, SHADOW]])
		else:
			ways.append([_tree_faint[key], TREE_MID, _tree_far_end, SEEN])
	for w: Array in ways:
		var mm := MultiMesh.new()
		mm.transform_format = MultiMesh.TRANSFORM_3D
		mm.mesh = w[0]
		mm.instance_count = n
		for i in n:
			mm.set_instance_transform(i, spots[i])
		var mmi := MultiMeshInstance3D.new()
		mmi.multimesh = mm
		mmi.position = centre
		mmi.custom_aabb = box
		mmi.visibility_range_begin = w[1]
		mmi.visibility_range_end = w[2]
		mmi.visibility_range_begin_margin = 0.0
		mmi.visibility_range_end_margin = 0.0
		mmi.cast_shadow = w[3]
		parent.add_child(mmi)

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
