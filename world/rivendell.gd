## Rivendell: the house of Elrond on its shelf above the Loudwater's east bank, in the hidden
## valley (core: WorldLayout.RIVENDELL_*). A long hall with a pillared porch facing the river, two
## wings, terraces with low walls, a narrow bridge without a parapet over the stream, and streams
## falling down the valley's sides. Windows glow at night. Built in code from CC0 textures.
class_name Rivendell
extends Node3D

var hm: HeightMap
var sky: SkyRig
var _mats := {}
var _windows: Array[StandardMaterial3D] = []
var _falls: Array[StandardMaterial3D] = []
var _lamps: Array[OmniLight3D] = []

const FLOOR_Y := WorldLayout.LOUDWATER_LEVEL + 7.0

func setup(heights: HeightMap, the_sky: SkyRig) -> void:
	hm = heights
	sky = the_sky
	_mats["stone"] = _tex("plastered_wall_02", 0.35, Color(0.84, 0.8, 0.72))
	_mats["dark_stone"] = _tex("stacked_stone_wall", 0.3, Color(0.92, 0.9, 0.84))
	_mats["roof"] = _tex("roof_slates_02", 0.4, Color(0.4, 0.44, 0.4))
	_mats["wood"] = _tex("oak_wood_planks", 0.5, Color(0.85, 0.78, 0.68))
	_build_house()
	_build_bridge()
	_build_falls()

func _tex(n: String, scale: float, tint: Color) -> StandardMaterial3D:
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

## The house's own frame: x along its front (south to north), z out toward the river (west).
static func frame() -> Transform3D:
	var h := WorldLayout.RIVENDELL_HOUSE
	var rx := WorldLayout.loudwater_x(h.y)
	var to_river := Vector2(rx - h.x, 0.0).normalized()
	var yaw := atan2(to_river.x, to_river.y)       # local +Z faces the river
	return Transform3D(Basis(Vector3.UP, yaw), Vector3(h.x, FLOOR_Y, h.y))

func _box(local: Vector3, size: Vector3, mat: String, solid := true) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mats[mat] if _mats.has(mat) else null
	mi.transform = frame() * Transform3D(Basis(), local)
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

## A pitched roof: a prism along local x, `w` long, `d` deep, rising `rise` over the walls' top.
func _roof(local: Vector3, w: float, d: float, rise: float) -> void:
	var pm := PrismMesh.new()
	pm.size = Vector3(d + 1.2, rise, w + 1.2)
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = _mats["roof"]
	mi.transform = frame() * Transform3D(Basis(Vector3.UP, PI * 0.5), local + Vector3(0, rise * 0.5, 0))
	add_child(mi)

## Tall, narrow arched windows: dark by day, warm lamplight at night.
func _windows_on(local: Vector3, w: float, count: int, face_z: float, height: float) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.08, 0.07, 0.06)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.72, 0.4)
	m.emission_energy_multiplier = 0.0
	_windows.append(m)
	var out := signf(face_z)
	for k in count:
		var x := -w * 0.5 + w * (k + 0.5) / count
		var c := local + Vector3(x, height, face_z)
		var mi := _box(c, Vector3(0.9, 2.2, 0.12), "", false)
		mi.material_override = m
		# The arch over it, a pale stone surround, and a sill.
		var arch := _disc(c + Vector3(0, 1.1, 0), 0.45, 0.12)
		arch.material_override = m
		var ring := _disc(c + Vector3(0, 1.1, -out * 0.02), 0.62, 0.1)
		ring.material_override = _mats["dark_stone"]
		for side: float in [-1.0, 1.0]:
			_box(c + Vector3(side * 0.56, 0, -out * 0.02), Vector3(0.22, 2.2, 0.1), "dark_stone", false)
		_box(c + Vector3(0, -1.18, out * 0.05), Vector3(1.3, 0.12, 0.26), "dark_stone", false)

## A thin disc facing along local z (an arch's round head, a ring of stone), in the house's frame.
func _disc(local: Vector3, r: float, t: float) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = t
	cm.radial_segments = 24
	mi.mesh = cm
	mi.transform = frame() * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), local)
	add_child(mi)
	return mi

## Dressed work on a block of walls (centre `c`, size `size`): a plinth at the foot, a string
## course at `courses` heights, and slim pilasters at the corners.
func _dress(c: Vector3, size: Vector3, courses: Array) -> void:
	var foot := c.y - size.y * 0.5
	_box(Vector3(c.x, foot + 0.3, c.z), Vector3(size.x + 0.3, 0.6, size.z + 0.3), "dark_stone", false)
	for y: float in courses:
		_box(Vector3(c.x, foot + y, c.z), Vector3(size.x + 0.16, 0.18, size.z + 0.16), "dark_stone", false)
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			_box(Vector3(c.x + cx * size.x * 0.5, c.y, c.z + cz * size.z * 0.5), Vector3(0.5, size.y, 0.5), "dark_stone", false)

func _build_house() -> void:
	# The great hall: long and high, its front to the river.
	_box(Vector3(0, 3.5, 0), Vector3(24, 7, 12), "stone")
	_dress(Vector3(0, 3.5, 0), Vector3(24, 7, 12), [6.9])
	_roof(Vector3(0, 7, 0), 24, 12, 8.0)
	# A gallery along the hall's front, over the porch: a walk with a carved rail.
	_box(Vector3(0, 6.0, 6.9), Vector3(24, 0.25, 1.8), "wood", false)
	for k in 25:
		_box(Vector3(-12.0 + k, 6.55, 7.7), Vector3(0.08, 0.85, 0.08), "wood", false)
	_box(Vector3(0, 7.0, 7.7), Vector3(24, 0.1, 0.12), "wood", false)
	# Steep gables over the porch's two ends and its middle.
	for x in [-8.0, 0.0, 8.0]:
		_roof(Vector3(x, 5.8, 8.6), 3.0, 5.4, 3.0)
	_windows_on(Vector3(0, 0, 0), 22, 7, 6.02, 3.6)
	_windows_on(Vector3(0, 0, 0), 22, 7, -6.02, 3.6)
	# The porch along its front, slender pillars under a flat roof, and the steps down.
	_box(Vector3(0, 0.15, 8.5), Vector3(24, 0.3, 5), "dark_stone")
	_box(Vector3(0, 5.6, 8.6), Vector3(24.6, 0.4, 5.4), "wood", false)
	for k in 8:
		var x := -11.0 + k * 22.0 / 7.0
		var col := MeshInstance3D.new()
		var cm := CylinderMesh.new()
		cm.top_radius = 0.22
		cm.bottom_radius = 0.26
		cm.height = 5.4
		col.mesh = cm
		col.material_override = _mats["stone"]
		col.transform = frame() * Transform3D(Basis(), Vector3(x, 2.85, 10.6))
		add_child(col)
		# A carved base and a capital where it meets the porch roof.
		_box(Vector3(x, 0.45, 10.6), Vector3(0.7, 0.3, 0.7), "dark_stone", false)
		_box(Vector3(x, 5.3, 10.6), Vector3(0.62, 0.22, 0.62), "dark_stone", false)
	# Two wings, set back, lower.
	for side in [-1.0, 1.0]:
		var c := Vector3(side * 17.5, 2.8, -3.0)
		_box(c, Vector3(11, 5.6, 10), "stone")
		_dress(c, Vector3(11, 5.6, 10), [5.5])
		_roof(c + Vector3(0, 2.8, 0), 11, 10, 6.5)
		_windows_on(c - Vector3(0, 2.8, 0), 9, 3, 5.02, 3.0)
	# A tower at the north end, slim, with a high roof: a look-out over the valley.
	_box(Vector3(24.5, 6.5, -4.0), Vector3(5, 13, 5), "stone")
	_dress(Vector3(24.5, 6.5, -4.0), Vector3(5, 13, 5), [6.5, 12.9])
	_roof(Vector3(24.5, 13.0, -4.0), 5, 5, 7.0)
	_windows_on(Vector3(24.5, 0, -4.0), 3, 2, 2.52, 9.5)
	# Terraces: a paved walk before the porch, and low walls round the shelf's river side.
	_box(Vector3(0, 0.05, 16), Vector3(40, 0.1, 10), "dark_stone", false)
	_box(Vector3(0, 0.45, 21.2), Vector3(40, 0.9, 0.5), "dark_stone")
	for side in [-1.0, 1.0]:
		_box(Vector3(side * 20.2, 0.45, 11.5), Vector3(0.5, 0.9, 19), "dark_stone")
	# Lamps in the porch.
	for k in 3:
		var l := OmniLight3D.new()
		l.light_color = Color(1.0, 0.75, 0.45)
		l.omni_range = 12.0
		l.light_energy = 0.0
		l.transform = frame() * Transform3D(Basis(), Vector3(-8.0 + k * 8.0, 4.6, 8.5))
		add_child(l)
		_lamps.append(l)

## The narrow bridge over the stream below the house: one span of stone, no parapet.
func _build_bridge() -> void:
	var z := WorldLayout.RIVENDELL_HOUSE.y + 30.0
	var rx := WorldLayout.loudwater_x(z)
	var half := WorldLayout.LOUDWATER_WIDTH * 0.5 + 6.0
	var w := Vector2(rx - half, z)
	var e := Vector2(rx + half, z)
	var y := maxf(hm.height(w.x, w.y), hm.height(e.x, e.y)) + 0.1
	var deck := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = Vector3(half * 2.0 + 2.0, 0.5, 1.6)
	deck.mesh = bm
	deck.material_override = _mats["dark_stone"]
	deck.position = Vector3(rx, y - 0.25, z)
	add_child(deck)
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = bm.size
	cs.shape = bs
	body.add_child(cs)
	deck.add_child(body)
	# A slender arch of stone under the deck, built from short stones along a curve.
	var n := 14
	var rise := 2.4
	for i in n:
		var t0 := float(i) / n
		var t1 := float(i + 1) / n
		var a := Vector3(rx - half + t0 * half * 2.0, y - 0.5 - rise * pow(2.0 * t0 - 1.0, 2.0), z)
		var b := Vector3(rx - half + t1 * half * 2.0, y - 0.5 - rise * pow(2.0 * t1 - 1.0, 2.0), z)
		var seg := MeshInstance3D.new()
		var sm := BoxMesh.new()
		sm.size = Vector3(a.distance_to(b) + 0.15, 0.55, 1.3)
		seg.mesh = sm
		seg.material_override = _mats["dark_stone"]
		var mid := (a + b) * 0.5
		seg.position = mid
		seg.rotation = Vector3(0.0, 0.0, atan2(b.y - a.y, b.x - a.x))
		add_child(seg)

## Streams falling down the valley's sides, white over the rock.
func _build_falls() -> void:
	for spot: Vector2 in [Vector2(-70.0, -60.0), Vector2(-75.0, 70.0), Vector2(85.0, 120.0)]:
		var z := WorldLayout.RIVENDELL_HOUSE.y + spot.y
		var x := WorldLayout.loudwater_x(z) + spot.x
		var top := hm.height(x, z)
		var foot_x := WorldLayout.loudwater_x(z) + signf(spot.x) * 32.0
		var foot := hm.height(foot_x, z)
		var m := StandardMaterial3D.new()
		m.albedo_color = Color(0.92, 0.95, 1.0, 0.75)
		m.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		m.emission_enabled = true
		m.emission = Color(0.5, 0.55, 0.6)
		m.emission_energy_multiplier = 0.15
		m.albedo_texture = load("res://assets/textures/rocky_terrain_02/rocky_terrain_02_rough.jpg")
		m.uv1_scale = Vector3(1.0, 4.0, 1.0)
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_falls.append(m)
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var a := Vector3(x, top + 0.3, z)
		var b := Vector3(foot_x, foot + 0.2, z)
		var across := Vector3(0, 0, 1.4)
		var quad := [a - across, a + across, b + across, a - across, b + across, b - across]
		var uvs := [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]
		for k in 6:
			st.set_uv(uvs[k])
			st.add_vertex(quad[k] + Vector3(0, 0.6, 0))
		st.generate_normals()
		var mi := MeshInstance3D.new()
		mi.mesh = MeshKit.finish(st)
		mi.material_override = m
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		add_child(mi)

func _process(dt: float) -> void:
	for m in _falls:
		m.uv1_offset.y -= dt * 1.2
	var hour := sky.clock.hour if sky else 12.0
	var night := 1.0 - smoothstep(6.0, 8.0, hour) + smoothstep(17.5, 19.5, hour)
	night = clampf(night, 0.0, 1.0)
	for m in _windows:
		m.emission_energy_multiplier = 2.5 * night
	for l in _lamps:
		l.light_energy = 2.2 * night
