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
	var hedge := SurfaceTool.new()
	hedge.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 11
	var z := WorldLayout.BUCKLAND_Z.x
	var wall_from := z
	while z < WorldLayout.BUCKLAND_Z.y:
		var x := WorldLayout.high_hay_x(z)
		var in_gate := absf(z - HAY_GATE_Z) < HAY_GATE_HALF
		if in_gate:
			if wall_from < z - 0.5:
				_wall(wall_from, z)
			wall_from = HAY_GATE_Z + HAY_GATE_HALF
			z += 1.1
			continue
		var y := hm.height(x, z)
		for k in range(6):
			var centre := Vector3(x + rng.randf_range(-1.4, 1.4), y + rng.randf_range(0.6, HAY_HEIGHT - 0.8), z + rng.randf_range(-0.6, 0.6))
			var out := Vector3(1.0 if rng.randf() < 0.5 else -1.0, rng.randf_range(-0.2, 0.5), rng.randf_range(-0.4, 0.4)).normalized()
			TreeFactory._card(hedge, rng, centre, rng.randf_range(1.4, 2.1), out)
		z += 1.1
	_wall(wall_from, WorldLayout.BUCKLAND_Z.y)
	var m := MeshKit.finish(hedge)
	m.surface_set_material(0, TreeFactory.leaf_material(TreeFactory.Kind.OAK))
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.name = "HighHay"
	add_child(mi)

## Unseen walls inside the Hay from z0 to z1, in short straight pieces along its line.
func _wall(z0: float, z1: float) -> void:
	var z := z0
	while z < z1:
		var zn := minf(z + 16.0, z1)
		var a := Vector2(WorldLayout.high_hay_x(z), z)
		var b := Vector2(WorldLayout.high_hay_x(zn), zn)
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
		z = zn
