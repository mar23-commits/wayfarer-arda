## What stands and lies on the west (core/world_layout.gd, 21 Dec 2026): the Brandywine and the
## Brandywine Bridge, the Water and Bywater's pool, and the High Hay, the great hedge between
## Buckland and the Old Forest, with its one gate. Built once at start.
class_name WestLand
extends Node3D

const HAY_HEIGHT := 5.5         # the High Hay: tall and thick, far over a man's head
const HAY_GATE_Z := 640.0       # the gate in the Hay, where a path goes into the Old Forest
const HAY_GATE_HALF := 3.0

var hm: HeightMap
var th: TerrainHeight
var _mats := {}

func setup(heights: HeightMap) -> void:
	hm = heights
	th = TerrainHeight.new()
	_mats["stone"] = _tex_mat("stacked_stone_wall", 0.35, Color(0.8, 0.78, 0.72))
	_mats["old_stone"] = _tex_mat("stacked_stone_wall", 0.3, Color(0.66, 0.65, 0.6))
	_mats["water"] = _water_mat()
	_build_brandywine()
	_build_the_water()
	_build_bridge()
	_build_high_hay()

func _tex_mat(n: String, scale: float, tint: Color) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var p := "res://assets/textures/%s/%s" % [n, n]
	m.albedo_texture = load(p + "_diff.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(p + "_nor.jpg")
	m.roughness_texture = load(p + "_rough.jpg")
	m.metallic_specular = 0.2   # earth, stone, wood and thatch do not glare against the sun
	m.uv1_triplanar = true
	m.uv1_world_triplanar = true
	m.uv1_scale = Vector3.ONE * scale
	return m

func _water_mat() -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.17, 0.21, 0.19, 0.86)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.15
	m.roughness = 0.06
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

func _add(st: SurfaceTool, name_: String) -> void:
	var mi := MeshInstance3D.new()
	mi.mesh = MeshKit.finish(st)
	mi.material_override = _mats["water"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = name_
	add_child(mi)

## The Brandywine: a broad, slow strip of water from the north rim to the south, on to the horizon.
func _build_brandywine() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var y := WorldLayout.BRANDYWINE_LEVEL - 0.4
	var half := WorldLayout.BRANDYWINE_WIDTH * 0.5 + 7.0
	var step := 16.0
	var z := WorldLayout.MIN.y - Horizon.REACH
	while z < WorldLayout.MAX.y + Horizon.REACH:
		var x0 := WorldLayout.brandywine_x(z)
		var x1 := WorldLayout.brandywine_x(z + step)
		var a := Vector3(x0 - half, y, z)
		var b := Vector3(x0 + half, y, z)
		var c := Vector3(x1 - half, y, z + step)
		var d := Vector3(x1 + half, y, z + step)
		for v in [a, b, c, b, d, c]:
			st.add_vertex(v)
		z += step
	_add(st, "Brandywine")

## The Water: a narrow strip falling with the stream from its source to the Brandywine, and
## Bywater's pool, round and still.
func _build_the_water() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	st.set_normal(Vector3.UP)
	var half := WorldLayout.WATER_WIDTH * 0.5 + 2.5
	var total := WorldLayout.water_length()
	var step := 6.0
	var s := 0.0
	while s < total:
		var p0 := TerrainHeight._water_point(s)
		var p1 := TerrainHeight._water_point(minf(s + step, total))
		var dir := (p1 - p0).normalized()
		var across := Vector2(-dir.y, dir.x) * half
		var y0 := th.water_level(s) - 0.15
		var y1 := th.water_level(minf(s + step, total)) - 0.15
		var a := Vector3(p0.x - across.x, y0, p0.y - across.y)
		var b := Vector3(p0.x + across.x, y0, p0.y + across.y)
		var c := Vector3(p1.x - across.x, y1, p1.y - across.y)
		var d := Vector3(p1.x + across.x, y1, p1.y + across.y)
		for v in [a, b, c, b, d, c]:
			st.add_vertex(v)
		s += step
	_add(st, "TheWater")
	var pool := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = WorldLayout.BYWATER_POOL_RADIUS + 1.5
	cm.bottom_radius = WorldLayout.BYWATER_POOL_RADIUS + 1.5
	cm.height = 0.02
	cm.radial_segments = 48
	pool.mesh = cm
	pool.material_override = _mats["water"]
	pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	pool.position = Vector3(WorldLayout.BYWATER_POOL.x, th.pool_level() - 0.15, WorldLayout.BYWATER_POOL.y)
	pool.name = "BywaterPool"
	add_child(pool)

## The Brandywine Bridge: long, of stone, on three arches, level with the Road at both ends.
func _build_bridge() -> void:
	var c := WorldLayout.brandywine_bridge()
	var half := WorldLayout.BRANDYWINE_BRIDGE_HALF
	var rx := WorldLayout.brandywine_x(c.y)
	var west: Vector2 = WorldLayout.road_closest(Vector2(rx - half, c.y))[1]
	var east: Vector2 = WorldLayout.road_closest(Vector2(rx + half, c.y))[1]
	var deck_y := maxf(hm.height(west.x, west.y), hm.height(east.x, east.y)) + 0.1
	StoneBridge.build(self, west, east, deck_y, WorldLayout.BRANDYWINE_LEVEL, _mats["stone"], _mats["old_stone"], 7.5, WorldLayout.BRANDYWINE_WIDTH * 0.5)

## The High Hay: a great hedge running south along Buckland's east side, tall and thick, with one
## gate where a path goes into the Old Forest. Unseen walls in it keep the hero to the gate.
func _build_high_hay() -> void:
	var points: Array = []
	var z := WorldLayout.BUCKLAND_Z.x
	while z < WorldLayout.BUCKLAND_Z.y:
		if absf(z - HAY_GATE_Z) >= HAY_GATE_HALF:
			points.append(Vector2(WorldLayout.high_hay_x(z), z))
		z += 1.1
	for line: Array in Hedge.lines(points):
		Hedge.grow(self, hm, line, HAY_HEIGHT, 3.6, 11, "HighHay")
	_wall(WorldLayout.BUCKLAND_Z.x, HAY_GATE_Z - HAY_GATE_HALF)
	_wall(HAY_GATE_Z + HAY_GATE_HALF, WorldLayout.BUCKLAND_Z.y)
	_build_hay_north()

## The Hay's north end, from its corner to the river, and Buckland's gate in it: two stone posts, a
## beam over them and the leaves standing open. Unseen walls keep the hero to the gate.
func _build_hay_north() -> void:
	var gate := FarmPlan.HAY_NORTH_GATE
	for b: Dictionary in FarmPlan.hay_boxes():
		var line: Array = []
		var x: float = b.pos.x - b.size.x * 0.5
		var end: float = b.pos.x + b.size.x * 0.5
		var at := x
		while at < end:
			line.append(Vector2(at, gate.y))
			at += 1.1
		line.append(Vector2(end, gate.y))
		Hedge.grow(self, hm, line, HAY_HEIGHT, FarmPlan.HAY_THICK, 13, "HighHayNorth")
		while x < end:
			var xn := minf(x + 16.0, end)
			_unseen(Vector2(x, gate.y), Vector2(xn, gate.y))
			x = xn
	var oak := _tex_mat("oak_wood_planks", 0.6, Color(0.8, 0.72, 0.62))
	var root := Node3D.new()
	root.name = "BucklandGate"
	root.position = Vector3(gate.x, hm.height(gate.x, gate.y), gate.y)
	add_child(root)
	const HALF := FarmPlan.HAY_NORTH_GAP - 0.5
	for side: float in [-1.0, 1.0]:
		_block(root, _mats["old_stone"], Vector3(side * HALF, 1.6, 0.0), Vector3(1.1, 4.4, 1.1))
		var leaf := Node3D.new()      # hung on its post, swung in toward Buckland
		leaf.position = Vector3(side * (HALF - 0.6), 0.15, 0.4)
		leaf.rotation.y = side * 1.35
		root.add_child(leaf)
		_block(leaf, oak, Vector3(-side * 1.45, 1.3, 0.0), Vector3(2.9, 2.5, 0.12))
		for y: float in [0.45, 2.1]:
			_block(leaf, oak, Vector3(-side * 1.45, y, 0.09), Vector3(2.9, 0.2, 0.1))
	_block(root, oak, Vector3(0.0, 3.95, 0.0), Vector3(HALF * 2.0 + 1.6, 0.35, 0.45))

func _block(to: Node3D, mat: Material, at: Vector3, size: Vector3) -> void:
	var mi := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = size
	mi.mesh = box
	mi.material_override = mat
	mi.position = at
	to.add_child(mi)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	mi.add_child(body)

## Unseen walls inside the Hay from z0 to z1, in short straight pieces along its line.
func _wall(z0: float, z1: float) -> void:
	var z := z0
	while z < z1:
		var zn := minf(z + 16.0, z1)
		var a := Vector2(WorldLayout.high_hay_x(z), z)
		var b := Vector2(WorldLayout.high_hay_x(zn), zn)
		_unseen(a, b)
		z = zn

func _unseen(a: Vector2, b: Vector2) -> void:
	var mid := (a + b) * 0.5
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = Vector3(2.0, HAY_HEIGHT + 6.0, a.distance_to(b) + 0.6)
	cs.shape = bs
	body.add_child(cs)
	body.position = Vector3(mid.x, hm.height(mid.x, mid.y) + HAY_HEIGHT * 0.5, mid.y)
	body.rotation.y = atan2(b.x - a.x, b.y - a.y)
	add_child(body)
