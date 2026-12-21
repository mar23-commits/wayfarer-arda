## What stands and lies on chapter 2's land east of Bree (core/world_layout.gd): the Midgewater's
## water, the Mitheithel and the Last Bridge over it, the roofless Forsaken Inn by the Road, and
## the broken ring of the old watch-tower on Weathertop's crown. Built once at start; stone and
## wood are Poly Haven textures (CC0), laid on in world space.
class_name EastLand
extends Node3D

var hm: HeightMap
var _mats := {}
var rng := RandomNumberGenerator.new()

func setup(heights: HeightMap) -> void:
	hm = heights
	rng.seed = 3019
	_mats["stone"] = _tex_mat("stacked_stone_wall", 0.35, Color(0.82, 0.8, 0.76))
	_mats["old_stone"] = _tex_mat("stacked_stone_wall", 0.3, Color(0.62, 0.62, 0.6))
	_mats["wood"] = _tex_mat("oak_wood_planks", 0.5, Color(0.5, 0.42, 0.34))
	_mats["water"] = _water_mat()
	_build_marsh_water()
	_build_river()
	_build_last_bridge()
	_build_forsaken_inn()
	_build_weathertop_ring()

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
	m.albedo_color = Color(0.16, 0.2, 0.19, 0.86)
	m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	m.metallic = 0.15
	m.roughness = 0.06
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## A box, drawn and (unless told not to) solid, turned by `yaw` about its centre.
func _box(centre: Vector3, size: Vector3, mat: String, yaw := 0.0, solid := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mats[mat]
	mi.position = centre
	mi.rotation.y = yaw
	add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		mi.add_child(body)
	return mi

func _ground(p: Vector2) -> float:
	return hm.height(p.x, p.y)

## The Midgewater's open water: one sheet at the marsh's level; the higher tussocks stand out of it.
func _build_marsh_water() -> void:
	var level := TerrainHeight.new().marsh_level()
	var mi := MeshInstance3D.new()
	var pm := PlaneMesh.new()
	pm.size = WorldLayout.MIDGEWATER_RADII * 2.0
	mi.mesh = pm
	mi.material_override = _mats["water"]
	mi.position = Vector3(WorldLayout.MIDGEWATER.x, level, WorldLayout.MIDGEWATER.y)
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Midgewater"
	add_child(mi)

## The Mitheithel: a winding strip of water from the north rim to the south.
func _build_river() -> void:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var y := WorldLayout.RIVER_LEVEL - 0.5
	var half := WorldLayout.RIVER_WIDTH * 0.5 + 6.0
	var z := WorldLayout.MIN.y - Horizon.REACH   # on past the edges, to the horizon
	var step := 16.0
	st.set_normal(Vector3.UP)
	while z < WorldLayout.MAX.y + Horizon.REACH:
		var x0 := WorldLayout.river_x(z)
		var x1 := WorldLayout.river_x(z + step)
		var a := Vector3(x0 - half, y, z)
		var b := Vector3(x0 + half, y, z)
		var c := Vector3(x1 - half, y, z + step)
		var d := Vector3(x1 + half, y, z + step)
		for v in [a, b, c, b, d, c]:
			st.add_vertex(v)
		z += step
	var mi := MeshInstance3D.new()
	mi.mesh = st.commit()
	mi.material_override = _mats["water"]
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	mi.name = "Mitheithel"
	add_child(mi)
	# The Loudwater, quick and clear over its stones.
	var lst := SurfaceTool.new()
	lst.begin(Mesh.PRIMITIVE_TRIANGLES)
	lst.set_normal(Vector3.UP)
	var ly := WorldLayout.LOUDWATER_LEVEL - 0.1
	var lhalf := WorldLayout.LOUDWATER_WIDTH * 0.5 + 5.0
	z = WorldLayout.MIN.y - Horizon.REACH
	while z < WorldLayout.MAX.y + Horizon.REACH:
		var lx0 := WorldLayout.loudwater_x(z)
		var lx1 := WorldLayout.loudwater_x(z + step)
		var la := Vector3(lx0 - lhalf, ly, z)
		var lb := Vector3(lx0 + lhalf, ly, z)
		var lc := Vector3(lx1 - lhalf, ly, z + step)
		var ld := Vector3(lx1 + lhalf, ly, z + step)
		for v in [la, lb, lc, lb, ld, lc]:
			lst.add_vertex(v)
		z += step
	var lmi := MeshInstance3D.new()
	lmi.mesh = lst.commit()
	lmi.material_override = _mats["water"]
	lmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	lmi.name = "Loudwater"
	add_child(lmi)

## The Last Bridge: a stone deck on three arches across the river, level with the Road at both
## ends, with low parapets. Solid, so the hero walks over it.
func _build_last_bridge() -> void:
	var c := WorldLayout.LAST_BRIDGE
	var rx := WorldLayout.river_x(c.y)
	var half_span := WorldLayout.BRIDGE_HALF_SPAN
	var west := Vector2(rx - half_span, WorldLayout.road_closest(Vector2(rx - half_span, c.y))[1].y)
	var east := Vector2(rx + half_span, WorldLayout.road_closest(Vector2(rx + half_span, c.y))[1].y)
	var deck_y := maxf(_ground(west), _ground(east)) + 0.1
	var mid := (west + east) * 0.5
	var length := west.distance_to(east) + 4.0
	var yaw := -atan2(east.y - west.y, east.x - west.x)
	var along := (east - west).normalized()
	var across := Vector2(-along.y, along.x)
	var bed := WorldLayout.RIVER_LEVEL - 2.5
	_box(Vector3(mid.x, deck_y - 0.6, mid.y), Vector3(length, 1.2, 7.0), "stone", yaw)
	for s in [-1.0, 1.0]:
		var p: Vector2 = mid + across * 3.3 * s
		_box(Vector3(p.x, deck_y + 0.45, p.y), Vector3(length, 0.9, 0.5), "stone", yaw)
	# Three arches: two piers in the stream and abutments on the banks; the spandrels above each arch.
	var span := length / 3.0
	for k in [-1.5, -0.5, 0.5, 1.5]:
		var p: Vector2 = mid + along * span * k
		var top := deck_y - 1.2
		var h := top - bed
		_box(Vector3(p.x, bed + h * 0.5, p.y), Vector3(3.2, h, 7.4), "old_stone", yaw)
	# Three segmental arches with open waterways under them: each a vault (the arch's underside)
	# and the walls on both faces filling the spandrels between the arch and the deck.
	var top := deck_y - 1.0
	var w := span - 3.2
	var rise := clampf(top - (WorldLayout.RIVER_LEVEL + 0.8), 1.5, w * 0.5)
	var big_r := (w * w * 0.25 + rise * rise) / (2.0 * rise)
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for k in [-1.0, 0.0, 1.0]:
		var p: Vector2 = mid + along * span * k
		var steps := 16
		for i in steps:
			var u0 := -w * 0.5 + w * i / steps
			var u1 := -w * 0.5 + w * (i + 1) / steps
			var y0 := top - big_r + sqrt(maxf(0.0, big_r * big_r - u0 * u0))
			var y1 := top - big_r + sqrt(maxf(0.0, big_r * big_r - u1 * u1))
			# The vault: from one face to the other, facing down into the waterway.
			var a0: Vector2 = p + along * u0 - across * 3.5
			var a1: Vector2 = p + along * u1 - across * 3.5
			var b0: Vector2 = p + along * u0 + across * 3.5
			var b1: Vector2 = p + along * u1 + across * 3.5
			_quad(st, Vector3(a0.x, y0, a0.y), Vector3(a1.x, y1, a1.y), Vector3(b1.x, y1, b1.y), Vector3(b0.x, y0, b0.y))
			# The spandrel walls: from the arch up to the deck, on both faces.
			for side in [-1.0, 1.0]:
				var c0: Vector2 = p + along * u0 + across * 3.5 * side
				var c1: Vector2 = p + along * u1 + across * 3.5 * side
				_quad(st, Vector3(c0.x, y0, c0.y), Vector3(c1.x, y1, c1.y), Vector3(c1.x, deck_y, c1.y), Vector3(c0.x, deck_y, c0.y))
	st.generate_normals()
	st.generate_tangents()
	var arches := MeshInstance3D.new()
	arches.mesh = st.commit()
	var m := (_mats["old_stone"] as BaseMaterial3D).duplicate() as BaseMaterial3D
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	m.uv1_triplanar = true
	arches.material_override = m
	arches.name = "BridgeArches"
	add_child(arches)

func _quad(st: SurfaceTool, a: Vector3, b: Vector3, c: Vector3, d: Vector3) -> void:
	for v in [a, b, c, a, c, d]:
		st.set_uv(Vector2(v.x + v.z, v.y) * 0.25)
		st.add_vertex(v)

## The Forsaken Inn: four broken walls of field-stone, a doorway on the Road side, no roof, a fallen
## chimney stack and the stumps of the stable posts.
func _build_forsaken_inn() -> void:
	var c := WorldLayout.FORSAKEN_INN
	var rc: Vector2 = WorldLayout.road_closest(c)[1]
	var to_road := (rc - c).normalized()
	var yaw := atan2(to_road.x, to_road.y)        # its front (local +Z) faces the Road
	var basis := Basis(Vector3.UP, yaw)
	var g := _ground(c)
	var w := 14.0
	var d := 9.0
	var t := 0.6
	# [local centre x, z, length, height, along x?]
	var walls := [
		[-w * 0.25 - 1.0, d * 0.5, w * 0.5 - 2.0, 3.2, true],    # front, left of the door
		[w * 0.25 + 1.0, d * 0.5, w * 0.5 - 2.0, 1.6, true],     # front, right of the door, broken low
		[0.0, -d * 0.5, w, 2.6, true],                            # back
		[-w * 0.5, 0.0, d, 4.4, false],                           # west gable, still standing to the eaves
		[w * 0.5, 1.5, d - 3.0, 1.2, false],                      # east wall, mostly fallen
	]
	for wl: Array in walls:
		var local := Vector3(wl[0], 0, wl[1])
		var size := Vector3(wl[2], wl[3], t) if wl[4] else Vector3(t, wl[3], wl[2])
		var p := basis * local
		_box(Vector3(c.x + p.x, g + float(wl[3]) * 0.5 - 0.3, c.y + p.z), size, "old_stone", yaw)
	# The chimney stack on the west gable, and its fallen top in the grass.
	var ch := basis * Vector3(-w * 0.5 + 0.4, 0, -1.5)
	_box(Vector3(c.x + ch.x, g + 3.0, c.y + ch.z), Vector3(1.4, 6.0, 1.6), "old_stone", yaw)
	var fall := basis * Vector3(-w * 0.5 - 3.0, 0, 2.0)
	var fallen := _box(Vector3(c.x + fall.x, g + 0.5, c.y + fall.z), Vector3(3.2, 1.0, 1.4), "old_stone", yaw + 0.6)
	fallen.rotation.z = 0.15
	# Stable posts, rotted to stumps.
	for k in 4:
		var sp := basis * Vector3(w * 0.5 + 4.0, 0, -3.0 + k * 2.2)
		_box(Vector3(c.x + sp.x, g + 0.5, c.y + sp.z), Vector3(0.3, 1.0 + rng.randf() * 0.6, 0.3), "wood", yaw, false)

## Weathertop's crown: a broken ring of the old tower's stones round a flat summit, and one flat
## stone near the middle (where, on 3 October, the grey rider leaves his mark).
func _build_weathertop_ring() -> void:
	var c := WorldLayout.WEATHERTOP
	var r := WorldLayout.WEATHERTOP_SUMMIT - 5.0
	var n := 22
	var rock := Flora.model_mesh("boulder_01")
	var rubble := Flora.model_mesh("rock_moss_set_01")
	for k in n:
		var a := TAU * k / n + rng.randf_range(-0.05, 0.05)
		var p := c + Vector2(cos(a), sin(a)) * r
		if rng.randf() < 0.3:
			# Where the ring has fallen: a low spill of mossy stones.
			if rubble:
				_rock(rubble, p + Vector2(rng.randf_range(-2, 2), rng.randf_range(-2, 2)), Vector3(1.4, 0.8, 1.4), rng.randf() * TAU, false)
			continue
		var size := Vector3(rng.randf_range(1.6, 2.8), rng.randf_range(1.0, 3.4), rng.randf_range(1.1, 1.8))
		if rock:
			_rock(rock, p, size, -a + PI * 0.5 + rng.randf_range(-0.2, 0.2), true)
		else:
			_box(Vector3(p.x, _ground(p) + size.y * 0.5 - 0.3, p.y), size, "old_stone", -a + PI * 0.5)
	var flat := c + Vector2(4.0, -3.0)
	if rock:
		_rock(rock, flat, Vector3(1.6, 0.5, 1.1), 0.4, true)

## A weathered stone from a CC0 rock model, stretched to `size` (metres), sunk a little into the
## ground and leaning a touch; solid stones get a box to walk into.
func _rock(mesh: Mesh, p: Vector2, size: Vector3, yaw: float, solid: bool) -> void:
	var aabb := mesh.get_aabb()
	var sc := Vector3(size.x / maxf(aabb.size.x, 0.01), size.y / maxf(aabb.size.y, 0.01), size.z / maxf(aabb.size.z, 0.01))
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	var g := _ground(p)
	var lean := Basis(Vector3(cos(yaw), 0, sin(yaw)), rng.randf_range(-0.08, 0.08))
	mi.basis = lean * Basis(Vector3.UP, yaw) * Basis.from_scale(sc)
	mi.position = Vector3(p.x, g - aabb.position.y * sc.y - size.y * 0.12, p.y)
	add_child(mi)
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size * Vector3(0.85, 1.0, 0.85)
		cs.shape = bs
		body.add_child(cs)
		body.position = Vector3(p.x, g + size.y * 0.4, p.y)
		body.rotation.y = yaw
		add_child(body)
