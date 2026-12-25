## The far west (core: WorldLayout.FAR_DOWNS, TOWER_HILLS, ELF_TOWERS, MITHLOND, coast_x): the
## sea of the Gulf of Lhun along the land's western edge, an unseen wall a little way out from the
## shore, the three white Elf-towers on the Tower Hills, and the Grey Havens: stone quays out into
## the water, a sea wall, grey halls on the shelf above, and a white ship at the long quay.
## Built in code from CC0 textures.
class_name FarWest
extends Node3D

var hm: HeightMap
var sky: SkyRig
var _mats := {}
var _windows: Array[StandardMaterial3D] = []
var ship: Node3D                 # the white ship at the long quay (sails on 29 September 3021)
var ship_berth: Transform3D

const QUAY_TOP := WorldLayout.SEA_LEVEL + 1.7
const SHELF_Y := WorldLayout.SEA_LEVEL + 3.2
## The quays: [z offset from the Havens, length out from the shore, width]. The middle one is long
## and the ship lies along its south side.
const QUAYS := [[-60.0, 46.0, 7.0], [0.0, 80.0, 9.0], [60.0, 46.0, 7.0]]
const WALL_OUT := 55.0           # the unseen wall stands this far out from the shore
## The halls on the shelf: [offset from the Havens (x east, z south), size, turn].
const HALLS := [[Vector2(70.0, -55.0), Vector3(18.0, 9.0, 11.0), 0.0], [Vector2(78.0, 40.0), Vector3(22.0, 11.0, 12.0), 0.0],
	[Vector2(118.0, -5.0), Vector3(12.0, 8.0, 9.0), PI * 0.5]]

func setup(heights: HeightMap, the_sky: SkyRig) -> void:
	hm = heights
	sky = the_sky
	_mats["stone"] = _tex("plastered_wall_02", 0.3, Color(0.66, 0.68, 0.71))
	_mats["quay"] = _tex("stacked_stone_wall", 0.25, Color(0.72, 0.74, 0.76))
	_mats["tower"] = _tex("plastered_wall_02", 0.2, Color(1.05, 1.05, 1.05))
	_mats["roof"] = _tex("roof_slates_02", 0.4, Color(0.42, 0.46, 0.5))
	_mats["wood"] = _tex("oak_wood_planks", 0.5, Color(0.85, 0.82, 0.78))
	var sea := StandardMaterial3D.new()
	sea.albedo_color = Color(0.1, 0.17, 0.21, 0.92)
	sea.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	sea.metallic = 0.2
	sea.roughness = 0.08
	sea.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats["sea"] = sea
	var white := StandardMaterial3D.new()
	white.albedo_color = Color(0.93, 0.93, 0.9)
	white.roughness = 0.45
	_mats["white"] = white
	var sail := StandardMaterial3D.new()
	sail.albedo_color = Color(0.86, 0.87, 0.88)
	sail.roughness = 0.9
	sail.cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats["sail"] = sail
	_build_sea()
	_build_towers()
	_build_havens()
	_build_ship()

func _tex(n: String, scale: float, tint: Color) -> StandardMaterial3D:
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

func _box(at: Vector3, size: Vector3, mat: String, yaw := 0.0, solid := true, parent: Node3D = null) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	var bm := BoxMesh.new()
	bm.size = size
	mi.mesh = bm
	mi.material_override = _mats.get(mat)
	(parent if parent else self).add_child(mi)
	mi.position = at
	mi.rotation.y = yaw
	if solid:
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = size
		cs.shape = bs
		body.add_child(cs)
		mi.add_child(body)
	return mi

## The Gulf: one sheet of water from the shore out past the horizon, and an unseen wall a little
## way out, so the hero wades in the shallows and goes no further.
func _build_sea() -> void:
	var lo := Vector2(WorldLayout.MIN.x - Horizon.REACH, WorldLayout.MIN.y - Horizon.REACH)
	var hi := Vector2(WorldLayout.COAST_X + 160.0, WorldLayout.MAX.y + Horizon.REACH)
	var pm := PlaneMesh.new()
	pm.size = hi - lo
	var mi := MeshInstance3D.new()
	mi.mesh = pm
	mi.material_override = _mats["sea"]
	mi.position = Vector3((lo.x + hi.x) * 0.5, WorldLayout.SEA_LEVEL, (lo.y + hi.y) * 0.5)
	mi.name = "GulfOfLhun"
	mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(mi)
	var body := StaticBody3D.new()
	body.name = "SeaWall"
	add_child(body)
	var z := WorldLayout.MIN.y
	var step := 40.0
	while z < WorldLayout.MAX.y:
		var a := Vector2(WorldLayout.coast_x(z) - WALL_OUT, z)
		var b := Vector2(WorldLayout.coast_x(z + step) - WALL_OUT, z + step)
		# Round the end of the long quay, so the ship's side can be reached from it.
		var dq := (a + b) * 0.5 - WorldLayout.MITHLOND
		if absf(dq.y) < 30.0:
			a.x -= 45.0
			b.x -= 45.0
		var cs := CollisionShape3D.new()
		var bs := BoxShape3D.new()
		bs.size = Vector3(2.0, 60.0, a.distance_to(b) + 2.0)
		cs.shape = bs
		cs.position = Vector3((a.x + b.x) * 0.5, 20.0, (a.y + b.y) * 0.5)
		cs.rotation.y = atan2(b.x - a.x, b.y - a.y)
		body.add_child(cs)
		z += step

## The three Elf-towers on the crest of the Tower Hills: tall, white, slender, the middle one the
## tallest; a door at the foot and narrow windows up the shaft.
func _build_towers() -> void:
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.12, 0.12, 0.13)
	for i in WorldLayout.ELF_TOWERS.size():
		var p: Vector2 = WorldLayout.ELF_TOWERS[i]
		var tall := 38.0 if i == 1 else 27.0
		var y := _low(p, 5.0)
		var t := Node3D.new()
		t.name = "ElfTower%d" % i
		add_child(t)
		t.position = Vector3(p.x, y, p.y)
		var shaft := CylinderMesh.new()
		shaft.top_radius = 2.2
		shaft.bottom_radius = 3.4
		shaft.height = tall
		shaft.radial_segments = 20
		_mesh(t, shaft, "tower", Vector3(0, tall * 0.5 - 0.5, 0))
		var base := CylinderMesh.new()
		base.top_radius = 4.0
		base.bottom_radius = 4.4
		base.height = 1.6
		base.radial_segments = 20
		_mesh(t, base, "tower", Vector3(0, 0.3, 0))
		var crown := CylinderMesh.new()
		crown.top_radius = 2.9
		crown.bottom_radius = 2.3
		crown.height = 1.4
		crown.radial_segments = 20
		_mesh(t, crown, "tower", Vector3(0, tall - 0.2, 0))
		var cap := CylinderMesh.new()
		cap.top_radius = 0.05
		cap.bottom_radius = 2.6
		cap.height = 4.0 if i == 1 else 3.0
		cap.radial_segments = 20
		_mesh(t, cap, "tower", Vector3(0, tall + 0.5 + cap.height * 0.5, 0))
		# The door, facing south-east toward the Road, and windows up the shaft.
		var door := _box(Vector3(0, 1.6, 3.35), Vector3(1.4, 2.6, 0.3), "", 0.0, false, t)
		door.material_override = dark
		var k := 0
		var hy := 8.0
		while hy < tall - 3.0:
			var a := k * 2.1
			var r := lerpf(3.4, 2.2, hy / tall) + 0.02
			var w := _box(Vector3(sin(a) * r, hy, cos(a) * r), Vector3(0.45, 1.5, 0.2), "", a, false, t)
			w.material_override = dark
			hy += 6.0
			k += 1
		var body := StaticBody3D.new()
		var cs := CollisionShape3D.new()
		var cyl := CylinderShape3D.new()
		cyl.radius = 3.6
		cyl.height = tall
		cs.shape = cyl
		cs.position = Vector3(0, tall * 0.5, 0)
		body.add_child(cs)
		t.add_child(body)

func _mesh(parent: Node3D, m: Mesh, mat: String, at: Vector3, rot := Vector3.ZERO) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = m
	mi.material_override = _mats.get(mat)
	parent.add_child(mi)
	mi.position = at
	mi.rotation = rot
	return mi

## The lowest ground within r of p (so a building's foot never floats on a slope).
func _low(p: Vector2, r: float) -> float:
	var y := hm.height(p.x, p.y)
	for k in 8:
		var a := TAU * k / 8.0
		y = minf(y, hm.height(p.x + cos(a) * r, p.y + sin(a) * r))
	return y

## The Grey Havens: quays of grey stone out from the shore, a sea wall along it, grey halls with
## tall arched windows on the shelf above, and lamps along the long quay.
func _build_havens() -> void:
	var m := WorldLayout.MITHLOND
	for q: Array in QUAYS:
		var z := m.y + float(q[0])
		var shore := WorldLayout.coast_x(z)
		var length := float(q[1]) + 14.0
		var x := shore - float(q[1]) * 0.5 + 7.0
		_box(Vector3(x, QUAY_TOP - 3.0, z), Vector3(length, 6.0, float(q[2])), "quay")
		# A kerb of dressed stone along each side, and bollards.
		for side: float in [-1.0, 1.0]:
			_box(Vector3(x, QUAY_TOP + 0.15, z + side * (float(q[2]) * 0.5 - 0.3)), Vector3(length, 0.3, 0.6), "quay", 0.0, false)
			var b := 0.0
			while b < length - 6.0:
				var bp := Vector3(shore + 4.0 - b, QUAY_TOP + 0.45, z + side * (float(q[2]) * 0.5 - 0.9))
				var bol := CylinderMesh.new()
				bol.top_radius = 0.22
				bol.bottom_radius = 0.28
				bol.height = 0.9
				bol.radial_segments = 10
				_mesh(self, bol, "quay", bp)
				b += 12.0
	# The sea wall along the shore, from the north quay to the south quay and a little past.
	var z0 := m.y - 90.0
	while z0 < m.y + 90.0:
		var sx := WorldLayout.coast_x(z0 + 5.0) + 4.0
		_box(Vector3(sx, QUAY_TOP - 2.6, z0 + 5.0), Vector3(8.0, 6.0, 10.4), "quay", 0.0, true)
		z0 += 10.0
	# The halls.
	for h: Array in HALLS:
		var off: Vector2 = h[0]
		var size: Vector3 = h[1]
		var p := Vector2(WorldLayout.coast_x(m.y + off.y) + off.x, m.y + off.y)
		var y := _low(p, maxf(size.x, size.z) * 0.5)
		var hall := Node3D.new()
		add_child(hall)
		hall.position = Vector3(p.x, y, p.y)
		hall.rotation.y = float(h[2])
		_box(Vector3(0, size.y * 0.5 - 0.5, 0), Vector3(size.x, size.y + 1.0, size.z), "stone", 0.0, true, hall)
		_box(Vector3(0, 0.0, 0), Vector3(size.x + 0.6, 1.2, size.z + 0.6), "quay", 0.0, false, hall)
		_box(Vector3(0, size.y * 0.66, 0), Vector3(size.x + 0.2, 0.2, size.z + 0.2), "quay", 0.0, false, hall)
		var pm := PrismMesh.new()
		pm.size = Vector3(size.z + 1.2, size.y * 0.45, size.x + 1.2)
		_mesh(hall, pm, "roof", Vector3(0, size.y + size.y * 0.225, 0), Vector3(0, PI * 0.5, 0))
		for face: float in [-1.0, 1.0]:
			var n := int(size.x / 4.0)
			for k in n:
				var wx := -size.x * 0.5 + size.x * (k + 0.5) / n
				_window(hall, Vector3(wx, size.y * 0.42, face * (size.z * 0.5 + 0.06)), face)
	# Lamps on posts along the long quay.
	var lamp := StandardMaterial3D.new()
	lamp.albedo_color = Color(0.95, 0.95, 0.9)
	lamp.emission_enabled = true
	lamp.emission = Color(0.8, 0.9, 1.0)
	lamp.emission_energy_multiplier = 0.0
	_windows.append(lamp)
	var lq: Array = QUAYS[1]
	var shore1 := WorldLayout.coast_x(m.y)
	for k in 4:
		var lx := shore1 - 8.0 - k * 20.0
		for side: float in [-1.0, 1.0]:
			_box(Vector3(lx, QUAY_TOP + 1.6, m.y + side * (float(lq[2]) * 0.5 - 1.4)), Vector3(0.16, 3.2, 0.16), "quay", 0.0, false)
			_box(Vector3(lx, QUAY_TOP + 3.3, m.y + side * (float(lq[2]) * 0.5 - 1.4)), Vector3(0.4, 0.5, 0.4), "", 0.0, false).material_override = lamp

## A tall narrow arched window in a hall's wall: dark by day, lit at night, in a pale surround.
func _window(hall: Node3D, at: Vector3, face: float) -> void:
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.08, 0.08, 0.09)
	m.emission_enabled = true
	m.emission = Color(1.0, 0.8, 0.55)
	m.emission_energy_multiplier = 0.0
	_windows.append(m)
	_box(at, Vector3(1.0, 2.6, 0.12), "", 0.0, false, hall).material_override = m
	var arch := CylinderMesh.new()
	arch.top_radius = 0.5
	arch.bottom_radius = 0.5
	arch.height = 0.12
	arch.radial_segments = 20
	_mesh(hall, arch, "", at + Vector3(0, 1.3, 0), Vector3(PI * 0.5, 0, 0)).material_override = m
	_box(at + Vector3(0, -1.4, face * 0.08), Vector3(1.4, 0.14, 0.3), "quay", 0.0, false, hall)
	for s: float in [-1.0, 1.0]:
		_box(at + Vector3(s * 0.62, 0, -face * 0.02), Vector3(0.24, 2.6, 0.12), "quay", 0.0, false, hall)

## The white ship: a long, high-ended hull lofted in code, a mast and a furled grey sail, lying
## along the south side of the long quay with her prow to the sea.
func _build_ship() -> void:
	ship = Node3D.new()
	ship.name = "WhiteShip"
	add_child(ship)
	var m := WorldLayout.MITHLOND
	var lq: Array = QUAYS[1]
	var side_z := m.y + float(lq[2]) * 0.5 + 3.6
	var cx := WorldLayout.coast_x(m.y) - 44.0
	ship_berth = Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(cx, WorldLayout.SEA_LEVEL, side_z))
	ship.transform = ship_berth
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	const L := 30.0
	const SEC := 24
	const RING := 9
	var rings: Array = []
	for i in SEC + 1:
		var t := float(i) / SEC
		var z := (t - 0.5) * L                         # +z is the prow
		var w := 2.9 * pow(sin(PI * clampf(t, 0.02, 0.98)), 0.55)
		var sheer := 2.0 + 3.2 * pow(absf(t - 0.5) * 2.0, 3.0)   # the ends rise high
		var keel := -1.3 * pow(sin(PI * t), 0.4)
		var ring := PackedVector3Array()
		for k in RING:
			var a := PI * float(k) / (RING - 1)        # 0 = starboard gunwale, PI = port gunwale
			var x := cos(a) * w
			var y := keel + (sheer - keel) * (1.0 - sin(a))
			ring.append(Vector3(x, y, z))
		rings.append(ring)
	for i in SEC:
		var r0: PackedVector3Array = rings[i]
		var r1: PackedVector3Array = rings[i + 1]
		for k in RING - 1:
			st.add_vertex(r0[k])
			st.add_vertex(r1[k])
			st.add_vertex(r1[k + 1])
			st.add_vertex(r0[k])
			st.add_vertex(r1[k + 1])
			st.add_vertex(r0[k + 1])
	var hull := MeshKit.finish(st)
	hull.surface_set_material(0, _mats["white"])
	var hmi := MeshInstance3D.new()
	hmi.mesh = hull
	ship.add_child(hmi)
	# The deck, the mast and the furled sail on its yard.
	_box(Vector3(0, 1.9, 0), Vector3(4.4, 0.15, L * 0.8), "wood", 0.0, false, ship)
	var mast := CylinderMesh.new()
	mast.top_radius = 0.14
	mast.bottom_radius = 0.24
	mast.height = 19.0
	mast.radial_segments = 10
	_mesh(ship, mast, "wood", Vector3(0, 11.0, 1.5))
	var yard := CylinderMesh.new()
	yard.top_radius = 0.1
	yard.bottom_radius = 0.1
	yard.height = 11.0
	yard.radial_segments = 8
	_mesh(ship, yard, "wood", Vector3(0, 17.5, 1.5), Vector3(0, 0, PI * 0.5))
	var furl := CapsuleMesh.new()
	furl.radius = 0.35
	furl.height = 10.0
	_mesh(ship, furl, "sail", Vector3(0, 17.1, 1.5), Vector3(0, 0, PI * 0.5))
	# A gangway down to the quay.
	_box(Vector3(-3.6, 1.6, -2.0), Vector3(3.4, 0.12, 1.1), "wood", 0.0, false, ship).rotation.z = 0.08

func _process(_dt: float) -> void:
	var hour := sky.clock.hour if sky else 12.0
	var night := clampf(1.0 - smoothstep(6.0, 8.0, hour) + smoothstep(17.5, 19.5, hour), 0.0, 1.0)
	for m in _windows:
		m.emission_energy_multiplier = 2.2 * night
