## The hobbit-holes of the Shire and Buckland (core/shire_plan.gd): each a turfed bank with a round
## door and round windows in its face, a chimney pot poking up through the grass; Bag End at the top
## of the Hill, Brandy Hall's long front under Buck Hill. Also the mill-wheel on the Water, the Party
## Tree, and the Bucklebury Ferry's raft and landing stages. The cottages are built with Bree's
## houses (world/bree.gd). Windows glow at night.
class_name Shire
extends Node3D

var hm: HeightMap
var window_mat: StandardMaterial3D
var _mats := {}
var on_ferry: Callable          # (by: Node3D, to: Vector2) -> void: carries the hero over

func setup(heights: HeightMap) -> void:
	hm = heights
	_mats["turf"] = _tex_mat("leafy_grass", 0.25, Color(0.55, 0.72, 0.59))   # as the terrain shader tints its grass
	(_mats["turf"] as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED
	_mats["earth"] = _tex_mat("brown_mud_02", 0.3, Color(0.8, 0.72, 0.6))
	_mats["bed"] = _tex_mat("brown_mud_02", 0.5, Color(0.55, 0.45, 0.36))
	_mats["stone"] = _tex_mat("stacked_stone_wall", 0.45, Color(0.85, 0.8, 0.72))
	_mats["wood"] = _tex_mat("oak_wood_planks", 0.6, Color(0.6, 0.48, 0.36))
	_mats["brass"] = _plain(Color(0.78, 0.62, 0.28), 0.8, 0.3)
	_mats["pot"] = _plain(Color(0.55, 0.32, 0.22), 0.0, 0.8)
	window_mat = StandardMaterial3D.new()
	window_mat.albedo_color = Color(0.12, 0.12, 0.1)
	window_mat.emission_enabled = true
	window_mat.emission = Color(1.0, 0.6, 0.28)
	window_mat.emission_energy_multiplier = 0.0
	# Bagshot Row's holes go in their own group: torn out for the quarry while Sharkey's Men hold the
	# Shire (world/shire_tale.gd hides them then), dug out fresh in the spring of 3020.
	var row_smoke: Array = []
	for row: bool in [false, true]:
		_batch.clear()
		for h: Dictionary in ShirePlan.holes():
			if ShirePlan.in_bagshot_row(h) != row:
				continue
			var s0 := _smoke.size()
			_cell = Vector2i(((h.pos as Vector2) / QUARTER).floor())
			var n0 := get_child_count()
			_build_hole(h)
			if row:
				for i in range(n0, get_child_count()):
					get_child(i).add_to_group("bagshot_row")
				row_smoke.append_array(_smoke.slice(s0))
				_smoke.resize(s0)
		_draw_batch("bagshot_row" if row else "")
	_build_crickhollow()
	Bree.add_smoke(self, _smoke)
	var n1 := get_child_count()
	Bree.add_smoke(self, row_smoke)
	for i in range(n1, get_child_count()):
		get_child(i).add_to_group("bagshot_row")
	_build_mill_wheel()
	_build_party_tree()
	_build_ferry()

func set_night(amount: float) -> void:
	window_mat.emission_energy_multiplier = amount * 1.3   # warm, not a white blaze under the glow

const FLOWERS := [Color(0.85, 0.2, 0.25), Color(0.95, 0.8, 0.25), Color(0.95, 0.95, 0.9), Color(0.6, 0.35, 0.8), Color(0.95, 0.55, 0.2), Color(0.95, 0.6, 0.7)]
var _blooms: Array[Node3D] = []
var _smoke: Array = []

## Garden flowers only in their season (core/season.gd).
func set_blooms(on: bool) -> void:
	for b in _blooms:
		b.visible = on

func _flower_mat() -> StandardMaterial3D:
	if not _mats.has("flower"):
		var m := _plain(Color.WHITE, 0.0, 0.85)
		m.vertex_color_use_as_albedo = true
		m.cull_mode = BaseMaterial3D.CULL_DISABLED
		_mats["flower"] = m
	return _mats["flower"]

const BED_KINDS := 6           # so many different flower beds, shared by all the holes
var _shared := {}

## The leaves in a flower bed: low clumps, denser in the middle.
func _bed_leaves(kind: int) -> Mesh:
	var key := ["leaves", kind]
	if not _shared.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = 900 + kind
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in 34:
			var x := rng.randf_range(-0.68, 0.68)
			var z := rng.randf_range(-0.46, 0.46)
			TreeFactory._card(st, rng, Vector3(x, rng.randf_range(0.04, 0.2), z), rng.randf_range(0.2, 0.36), Vector3(rng.randf_range(-0.8, 0.8), 0.8, rng.randf_range(-0.8, 0.8)).normalized())
		_shared[key] = MeshKit.finish(st)
	return _shared[key]

## Its flowers: small five-petalled heads of two or three colours, standing a hand over the leaves.
func _bed_flowers(kind: int) -> Mesh:
	var key := ["flowers", kind]
	if not _shared.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = 950 + kind
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		var colours := [FLOWERS[kind % FLOWERS.size()], FLOWERS[(kind * 2 + 1) % FLOWERS.size()], FLOWERS[(kind + 3) % FLOWERS.size()]]
		for k in 30:
			var x := rng.randf_range(-0.66, 0.66)
			var c: Color = colours[clampi(int((x + 0.66) / 0.45 + rng.randf_range(-0.4, 0.4)), 0, 2)]
			var at := Vector3(x, rng.randf_range(0.2, 0.36), rng.randf_range(-0.46, 0.46))
			var up := Vector3(rng.randf_range(-0.5, 0.5), 1.0, rng.randf_range(-0.1, 0.8)).normalized()
			var a := up.cross(Vector3.RIGHT).normalized()
			var b := up.cross(a)
			var r := rng.randf_range(0.035, 0.06)
			st.set_normal(up)
			for q in 5:
				var t := TAU * q / 5.0
				var side := (a * cos(t) + b * sin(t)) * r
				var wide := (b * cos(t) - a * sin(t)) * r * 0.5
				st.set_color(c * rng.randf_range(0.85, 1.05))
				for v: Vector3 in [at, at + side + wide, at + side - wide]:
					st.add_vertex(v)
			st.set_color(Color(0.8, 0.6, 0.15))
			for q in 3:
				st.add_vertex(at + up * 0.01 + (a * cos(TAU * q / 3.0) + b * sin(TAU * q / 3.0)) * r * 0.35)
		_shared[key] = MeshKit.finish(st)
	return _shared[key]

## Weeds and long grass over a hole's hood, thickest along its brow.
func _hood_greens(rx: float, ry: float) -> Mesh:
	var key := ["hood", rx, ry]
	if not _shared.has(key):
		var rng := RandomNumberGenerator.new()
		rng.seed = 990
		var st := SurfaceTool.new()
		st.begin(Mesh.PRIMITIVE_TRIANGLES)
		for k in int(rx * 55.0):
			var t := PI * rng.randf_range(0.02, 0.98)
			var n := Vector3(cos(t) / rx, sin(t) / ry, 0.0).normalized()
			var z := rng.randf_range(-0.1, 0.06) if k % 3 != 0 else -rng.randf() * ShirePlan.HOOD
			TreeFactory._card(st, rng, Vector3(cos(t) * rx, sin(t) * ry, z) + n * 0.06, rng.randf_range(0.22, 0.42), (n + Vector3(rng.randf_range(-0.3, 0.3), 0.2, 0.5 if z > -0.15 else 0.0)).normalized())
		_shared[key] = MeshKit.finish(st)
	return _shared[key]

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

func _plain(c: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = c
	m.metallic = metal
	m.roughness = rough
	return m

func _mesh(mesh: Mesh, mat: Material, xf: Transform3D) -> MeshInstance3D:
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.material_override = mat
	mi.transform = xf
	add_child(mi)
	return mi

const QUARTER := 95.0          # metres of holes drawn as one mesh
const FINE := 140.0            # knobs, panes, frames and flowers are not drawn from further off
var _batch := {}               # [quarter, "", "fine", "greens" or "blooms"] -> {material: [[mesh, transform], ...]}
var _cell := Vector2i.ZERO

## A part of a hole, to be drawn together with its neighbours' by _draw_batch: what is small, and
## the plants, go in meshes of their own that are left out from afar.
func _part(mesh: Mesh, mat: Material, xf: Transform3D, kind := "") -> void:
	if kind == "" and mesh.get_aabb().get_longest_axis_size() < 1.2:
		kind = "fine"
	var key := [_cell, kind]
	if not _batch.has(key):
		_batch[key] = {}
	if not _batch[key].has(mat):
		_batch[key][mat] = []
	_batch[key][mat].append([mesh, xf])

func _draw_batch(group: String) -> void:
	for key: Array in _batch:
		var mesh := ArrayMesh.new()
		for mat: Material in _batch[key]:
			var st := SurfaceTool.new()
			for part: Array in _batch[key][mat]:
				st.append_from(part[0], 0, part[1])
			MeshKit.finish(st, mesh)
			mesh.surface_set_material(mesh.get_surface_count() - 1, mat)
		var mi := MeshInstance3D.new()
		mi.mesh = mesh
		mi.visibility_range_end = 900.0 if key[1] == "" else FINE + QUARTER * 0.5
		if key[1] in ["greens", "blooms"]:
			mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		if key[1] == "blooms":
			_blooms.append(mi)
		if group != "":
			mi.add_to_group(group)
		add_child(mi)

func _paint(c: Color) -> StandardMaterial3D:
	if not _mats.has(c):
		_mats[c] = _plain(c, 0.0, 0.55)
	return _mats[c]

func _solid(xf: Transform3D, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var cs := CollisionShape3D.new()
	var bs := BoxShape3D.new()
	bs.size = size
	cs.shape = bs
	body.add_child(cs)
	body.transform = xf
	add_child(body)

## A disc facing +z in the frame `xf`, at `at`, radius r, thickness t.
func _disc(xf: Transform3D, at: Vector3, r: float, t: float, mat: Material) -> void:
	_mesh(_disc_mesh(r, t), mat, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at))

## The same as a part of a hole.
func _round(xf: Transform3D, at: Vector3, r: float, t: float, mat: Material) -> void:
	_part(_disc_mesh(r, t), mat, xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), at))

func _disc_mesh(r: float, t: float) -> CylinderMesh:
	var key := ["disc", r, t]
	if not _shared.has(key):
		var cm := CylinderMesh.new()
		cm.top_radius = r
		cm.bottom_radius = r
		cm.height = t
		cm.radial_segments = 24
		cm.rings = 0
		_shared[key] = cm
	return _shared[key]

## A hole's face and its hood, as _build_hole places them. Their triangles run clockwise seen from
## outside: the other way round they are lit from within, and turf turns dark blue.
static func face_mesh(rx: float, ry: float) -> ArrayMesh:
	var nt := 20
	var face := SurfaceTool.new()
	face.begin(Mesh.PRIMITIVE_TRIANGLES)
	face.set_normal(Vector3(0, 0.2, 0.98))
	for i in nt:
		var a0 := PI * i / nt
		var a1 := PI * (i + 1) / nt
		for v in [Vector3(0, -0.6, 0.01), Vector3(cos(a1) * rx, maxf(sin(a1) * ry, -0.6), 0.01), Vector3(cos(a0) * rx, maxf(sin(a0) * ry, -0.6), 0.01)]:   # clockwise: the side that is lit
			face.set_uv(Vector2(v.x, v.y) * 0.25)
			face.add_vertex(v)
	for v in [Vector3(-rx, -0.6, 0.01), Vector3(rx, 0.0, 0.01), Vector3(rx, -0.6, 0.01), Vector3(-rx, -0.6, 0.01), Vector3(-rx, 0.0, 0.01), Vector3(rx, 0.0, 0.01)]:
		face.set_uv(Vector2(v.x, v.y) * 0.25)
		face.add_vertex(v)
	return MeshKit.finish(face)

static func hood_mesh(rx: float, ry: float) -> ArrayMesh:
	var nt := 20
	var hood := SurfaceTool.new()
	hood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var back := -ShirePlan.HOOD - 0.6
	for i in nt:
		var a0 := PI * i / nt
		var a1 := PI * (i + 1) / nt
		var p0 := Vector3(cos(a0) * rx, sin(a0) * ry, 0.0)
		var p1 := Vector3(cos(a1) * rx, sin(a1) * ry, 0.0)
		var n0 := Vector3(cos(a0) / rx, sin(a0) / ry, 0.0).normalized()
		var n1 := Vector3(cos(a1) / rx, sin(a1) / ry, 0.0).normalized()
		for q in [[p0, n0, 0.0], [p1, n1, 0.0], [p1, n1, back], [p0, n0, 0.0], [p1, n1, back], [p0, n0, back]]:
			hood.set_normal((q[1] as Vector3).lerp(Vector3.UP, 0.75).normalized())   # lit as the grass round it is
			hood.set_uv(Vector2((q[0] as Vector3).x, float(q[2])) * 0.25)
			hood.add_vertex((q[0] as Vector3) + Vector3(0, 0, float(q[2])))
	return MeshKit.finish(hood)

## One hole: the bank (the back half of a low dome, turfed), its face (earth and stone, a half
## ellipse), the round door with its frame and knob, round windows, and a chimney pot on top.
func _build_hole(h: Dictionary) -> void:
	var p: Vector2 = h.pos
	var w: float = h.width
	var big := ShirePlan.is_big(h)
	# The bank and the yard are dug into the land itself (core/terrain_height.gd); here, the face.
	var sh := ShirePlan.hole_shape(h)
	var rx: float = sh.rx
	var ry: float = sh.ry
	var rz: float = sh.rz
	var floor_y := hm.height(p.x, p.y)
	var xf := Transform3D(Basis(Vector3.UP, float(h.facing)), Vector3(p.x, floor_y, p.y))
	# The face: a half ellipse of earth from below the yard to the bank's brow, with a stone front
	# round the door.
	_part(face_mesh(rx, ry), _mats["turf" if big else "earth"], xf)
	# The hood: the face's half ellipse carried back into the bank, turfed on top, so the bank
	# runs on unbroken from the face's brow (the land rises to meet it ShirePlan.HOOD m back).
	_part(hood_mesh(rx, ry), _mats["turf"], xf)
	# Grass and weeds on it, hanging over the brow.
	_part(_hood_greens(rx, ry), Bree.weed_material(), xf, "greens")
	_solid(xf * Transform3D(Basis(), Vector3(0, ry * 0.5, -0.4)), Vector3(rx * 1.7, ry, 0.8))
	# Where the front, doors and windows go: ShirePlan.hole_layout (tested).
	var lay := ShirePlan.hole_layout(h)
	var front_w: float = lay.front_w
	var front_h: float = lay.front_h
	var doors := int(h.doors)
	var door_r: float = lay.door_r
	# The great warrens have a long stone front; a small hole only a ring of stone round its door,
	# its windows set straight into the earth of the face.
	if big:
		# Dressed work on the long front: a plinth along its foot, a cornice under the turf, and
		# pilasters at its ends (and every bay of the longest), so it reads as built, not as a slab. A
		# front that goes up the hill does so in steps (`tiers`).
		var under := 0.0
		for tier: Array in lay.tiers:
			var tw := float(tier[0])
			var th := float(tier[1])
			var front := BoxMesh.new()
			front.size = Vector3(tw, th - under, 0.5)
			_part(front, _mats["stone"], xf * Transform3D(Basis(), Vector3(0, (under + th) * 0.5, 0.2)))
			var bands: Array = [[th - 0.12, Vector3(tw + 0.5, 0.26, 0.8)]]
			if under == 0.0:
				bands.append([0.2, Vector3(tw + 0.3, 0.4, 0.7)])
			for band: Array in bands:
				var bm := BoxMesh.new()
				bm.size = band[1]
				_part(bm, _mats["stone"], xf * Transform3D(Basis(), Vector3(0, float(band[0]), 0.25)))
			for px: float in [-tw * 0.5 + 0.25, tw * 0.5 - 0.25]:
				var pm := BoxMesh.new()
				pm.size = Vector3(0.5, th - under - (0.4 if under == 0.0 else 0.0), 0.66)
				_part(pm, _mats["stone"], xf * Transform3D(Basis(), Vector3(px, (under + th) * 0.5, 0.25)))
			under = th
	else:
		_round(xf, Vector3(0, door_r + 0.05, 0.22), door_r + 0.6, 0.42, _mats["stone"])
	var win_z := 0.47 if big else 0.06
	# Doors: round, painted, in a dark wooden frame; a brass knob (Bag End's in the very middle).
	for dx: float in lay.doors:
		var dc := door_r + 0.05
		var dz := 0.12 if big else 0.0   # great doors sit out on their stone rings
		if big:   # a ring of dressed stone round each great door, standing proud of the front
			_round(xf, Vector3(dx, dc, 0.5), door_r + 0.5, 0.12, _mats["stone"])
		_round(xf, Vector3(dx, dc, 0.47 + dz), door_r + 0.14, 0.08, _mats["wood"])
		_round(xf, Vector3(dx, dc, 0.52 + dz), door_r, 0.06, _paint(h.door))
		for k in range(-2, 3):      # the door's boards
			var gx := door_r * 0.36 * k
			var seam := BoxMesh.new()
			seam.size = Vector3(0.025, 2.0 * sqrt(door_r * door_r - gx * gx) - 0.1, 0.02)
			_part(seam, _mats["wood"], xf * Transform3D(Basis(), Vector3(dx + gx, dc, 0.555 + dz)))
		var knob := SphereMesh.new()
		knob.radius = 0.08
		knob.height = 0.16
		var kx := dx if h.kind == "bag_end" else dx + door_r * 0.6
		_part(knob, _mats["brass"], xf * Transform3D(Basis(), Vector3(kx, dc, 0.6 + dz)))
		# A step and a little path out from the door.
		var step := BoxMesh.new()
		step.size = Vector3(1.6, 0.18, 0.8)
		_part(step, _mats["stone"], xf * Transform3D(Basis(), Vector3(dx, 0.1, 0.85)))
	# Round windows either side of the doors, in one row (two rows at the greatest warrens).
	for wpos: Vector2 in lay.windows:
		if big:   # a ring of dressed stone round each window of a stone front
			_round(xf, Vector3(wpos.x, wpos.y, win_z - 0.01), 0.66, 0.06, _mats["stone"])
		_round(xf, Vector3(wpos.x, wpos.y, win_z), 0.5, 0.08, _mats["wood"])
		_round(xf, Vector3(wpos.x, wpos.y, win_z + 0.03), 0.42, 0.06, window_mat)
		# Glazing bars: a cross over the glass, so a lit window reads as a window and not a lamp.
		for bar_size: Vector3 in [Vector3(0.06, 0.84, 0.05), Vector3(0.84, 0.06, 0.05)]:
			var bar := BoxMesh.new()
			bar.size = bar_size
			_part(bar, _mats["wood"], xf * Transform3D(Basis(), Vector3(wpos.x, wpos.y, win_z + 0.07)))
	# A garden: flower beds either side of the door and stepping stones down the yard.
	if not big:
		var bed_x := front_w * 0.5 + 0.9
		for side in [-1.0, 1.0]:
			var bed := BoxMesh.new()
			bed.size = Vector3(1.5, 0.22, 1.1)
			_part(bed, _mats["bed"], xf * Transform3D(Basis(), Vector3(side * bed_x, 0.06, 1.2)))
			var kind := posmod(int(p.x * 13.0 + p.y * 7.0 + side * 3.0), BED_KINDS)
			var at := xf * Transform3D(Basis(), Vector3(side * bed_x, 0.17, 1.2))
			_part(_bed_leaves(kind), Bree.weed_material(), at, "greens")
			_part(_bed_flowers(kind), _flower_mat(), at, "blooms")
		var sh2 := ShirePlan.hole_shape(h)
		for k in int(float(sh2.yard) / 1.1):
			var stone := CylinderMesh.new()
			stone.top_radius = 0.32
			stone.bottom_radius = 0.34
			stone.height = 0.08
			stone.radial_segments = 8
			_part(stone, _mats["stone"], xf * Transform3D(Basis(), Vector3(sin(k * 1.7) * 0.15, 0.03, 1.6 + k * 1.1)))
	# Chimney pots poking up through the turf.
	for k in (3 if big else 1):
		var cx := lerpf(-rx * 0.4, rx * 0.4, 0.5 if k == 0 and not big else float(k) / 2.0)
		var top := float(sh.bank) * sqrt(maxf(0.0, 1.0 - pow(cx / rx, 2.0) - 0.16))
		var pot := CylinderMesh.new()
		pot.top_radius = 0.22
		pot.bottom_radius = 0.28
		pot.height = 1.4
		_part(pot, _mats["pot"], xf * Transform3D(Basis(), Vector3(cx, top + 0.5, -rz * 0.4)))
		if k == 0:   # lived in: smoke from the first pot (Bree's smoke)
			_smoke.append(xf * Vector3(cx, top + 1.3, -rz * 0.4))

## The mill-wheel on the Water beside Hobbiton's mill: an undershot wheel of two rims, spokes and
## paddles, its axle out of the mill's wall, standing in the stream with its lowest paddles in the
## water, turning slowly with the current. The wheel's face is along the stream, as a real wheel's is.
func _build_mill_wheel() -> void:
	for c: Dictionary in ShirePlan.cottages(hm, "hobbiton"):
		if c.kind != "mill":
			continue
		var p: Vector2 = c.pos
		var w := ShirePlan._water_bank(p, 0.0)
		var dir := (w - p).normalized()
		var wall := float(c.size.y) * 0.5          # the mill's wall on the water side
		var off := p.distance_to(w)
		var wheel_out := off - 1.6   # the wheel stands out in the stream, where the bed is deep enough
		var at := p + dir * wheel_out
		var water_y := hm.height(w.x, w.y) + 0.95   # the stream's surface over its bed
		var r := 2.3
		var hub_y := water_y + r - 0.55              # the lowest paddles dip in the water
		var down := WorldLayout.water_closest(at + Vector2(dir.y, -dir.x) * 5.0).y > WorldLayout.water_closest(at).y
		MillWheel.build(self, at, dir, hub_y, wheel_out - wall, hub_y - water_y, down, _mats["wood"])

## The Party Tree: a great old tree alone in the Party Field.
func _build_party_tree() -> void:
	var p := ShirePlan.party_tree()
	var mi := MeshInstance3D.new()
	mi.mesh = TreeFactory.build(TreeFactory.Kind.OAK, 3018, 2)
	mi.scale = Vector3.ONE * 1.7
	mi.position = Vector3(p.x, hm.height(p.x, p.y) - 0.2, p.y)
	mi.add_to_group("party_tree")   # felled by the Chief's Men (world/shire_tale.gd hides it then)
	add_child(mi)
	var body := StaticBody3D.new()
	body.add_to_group("party_tree")
	var cs := CollisionShape3D.new()
	var cyl := CylinderShape3D.new()
	cyl.radius = 0.9
	cyl.height = 6.0
	cs.shape = cyl
	body.add_child(cs)
	body.position = mi.position + Vector3(0, 3.0, 0)
	add_child(body)

## The Bucklebury Ferry: landing stages on both banks and a flat raft at the east stage; using it
## carries the hero over to the other side.
func _build_ferry() -> void:
	var e := ShirePlan.ferry_east()
	var w := ShirePlan.ferry_west()
	var lvl := WorldLayout.BRANDYWINE_LEVEL
	for s: Vector2 in [e, w]:
		var out := (Vector2(WorldLayout.brandywine_x(s.y), s.y) - s).normalized()
		var stage := BoxMesh.new()
		stage.size = Vector3(6.0, 0.3, 3.2)
		var at := s + out * 1.5
		var y := maxf(hm.height(s.x, s.y), lvl + 0.6)
		var xf := Transform3D(Basis(Vector3.UP, atan2(out.x, out.y) + PI * 0.5), Vector3(at.x, y, at.y))
		_mesh(stage, _mats["wood"], xf)
		_solid(xf, stage.size)
		for k in [-1.0, 1.0]:
			var post := BoxMesh.new()
			post.size = Vector3(0.25, 2.2, 0.25)
			_mesh(post, _mats["wood"], xf * Transform3D(Basis(), Vector3(2.6 * k, -0.6, 1.4)))
	var raft := BoxMesh.new()
	raft.size = Vector3(4.0, 0.35, 6.5)
	var re := e + (Vector2(WorldLayout.brandywine_x(e.y), e.y) - e).normalized() * 6.0
	_mesh(raft, _mats["wood"], Transform3D(Basis(), Vector3(re.x, lvl - 0.05, re.y)))
	# A usable at each landing stage: the ferry carries the hero over to the other one.
	for s: Vector2 in [e, w]:
		var u := Usable.new()
		u.verb = "Cross"
		u.label = "on the Bucklebury Ferry"
		u.reach = 4.0
		add_child(u)
		u.global_position = Vector3(s.x, maxf(hm.height(s.x, s.y), lvl + 0.6) + 1.2, s.y)
		var to: Vector2 = w if s == e else e
		u.on_use = func(by: Node3D) -> void:
			if on_ferry.is_valid():
				on_ferry.call(by, to)


## The house at Crickhollow: old-fashioned, wide and low, with a roof of turf, round windows and a
## big round door, in a quiet lane (ShirePlan.cottages "crickhollow"). Stone walls under a low
## gabled roof turfed over, the door in the middle of the long front, two round windows each side.
func _build_crickhollow() -> void:
	var list := ShirePlan.cottages(hm, "crickhollow")
	if list.is_empty():
		return
	var h: Dictionary = list[0]
	var w: float = (h.size as Vector2).x
	var d: float = (h.size as Vector2).y
	var floor_y := TownPlan.floor_height(hm, h)
	var low := INF
	for c in TownPlan.corners(h):
		low = minf(low, hm.height(c.x, c.y))
	var xf := Transform3D(Basis(Vector3.UP, float(h.facing)), Vector3(h.pos.x, floor_y, h.pos.y))
	var wall_h := 2.3
	var rise := 1.6
	# Plinth down to the lowest ground, the walls, and the gable ends and roof space as one prism.
	var plinth := BoxMesh.new()
	plinth.size = Vector3(w + 0.2, floor_y - low + 0.3, d + 0.2)
	_mesh(plinth, _mats["stone"], xf * Transform3D(Basis(), Vector3(0, -(floor_y - low + 0.3) * 0.5 + 0.15, 0)))
	var walls := BoxMesh.new()
	walls.size = Vector3(w, wall_h, d)
	_mesh(walls, _mats["stone"], xf * Transform3D(Basis(), Vector3(0, wall_h * 0.5, 0)))
	var gable := PrismMesh.new()
	gable.size = Vector3(d, rise, w)
	_mesh(gable, _mats["stone"], xf * Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(0, wall_h + rise * 0.5, 0)))
	# The turf roof: two thick slabs over the prism, reaching out past the walls.
	var pitch := atan2(rise, d * 0.5)
	var slope_len := sqrt(rise * rise + d * d * 0.25) + 0.7
	for sd: float in [-1.0, 1.0]:
		var slab := BoxMesh.new()
		slab.size = Vector3(w + 1.0, 0.35, slope_len)
		var b := Basis(Vector3.RIGHT, sd * pitch)
		var at := Vector3(0, wall_h + rise * 0.5 + 0.12, sd * (d * 0.25 + 0.12))
		_mesh(slab, _mats["turf"], xf * Transform3D(b, at))
	# A ridge of turf along the top, rounded.
	var ridge := CylinderMesh.new()
	ridge.top_radius = 0.28
	ridge.bottom_radius = 0.28
	ridge.height = w + 1.0
	ridge.radial_segments = 10
	_mesh(ridge, _mats["turf"], xf * Transform3D(Basis(Vector3.FORWARD, PI * 0.5), Vector3(0, wall_h + rise + 0.18, 0)))
	# The big round door in the middle of the front, with its stone frame and a brass knob.
	var front := d * 0.5
	var door_r := 1.05
	var door_y := door_r + 0.05
	_disc(xf, Vector3(0, door_y, front + 0.02), door_r + 0.16, 0.06, _mats["stone"])
	var paint := _plain(Color(0.18, 0.34, 0.2), 0.0, 0.7)
	_disc(xf, Vector3(0, door_y, front + 0.06), door_r, 0.06, paint)
	var knob := SphereMesh.new()
	knob.radius = 0.07
	knob.height = 0.14
	_mesh(knob, _mats["brass"], xf * Transform3D(Basis(), Vector3(0, door_y, front + 0.12)))
	# Round windows, two each side of the door, lit at night.
	for x: float in [-4.6, -2.5, 2.5, 4.6]:
		_disc(xf, Vector3(x, 1.25, front + 0.02), 0.52, 0.05, _mats["wood"])
		_disc(xf, Vector3(x, 1.25, front + 0.05), 0.42, 0.04, window_mat)
	# A chimney at one end, through the turf.
	var chim := BoxMesh.new()
	chim.size = Vector3(0.7, 1.4, 0.7)
	_mesh(chim, _mats["stone"], xf * Transform3D(Basis(), Vector3(-w * 0.32, wall_h + rise + 0.2, -0.6)))
	var pot := CylinderMesh.new()
	pot.top_radius = 0.14
	pot.bottom_radius = 0.17
	pot.height = 0.35
	_mesh(pot, _mats["pot"], xf * Transform3D(Basis(), Vector3(-w * 0.32, wall_h + rise + 1.05, -0.6)))
	_smoke.append(xf * Vector3(-w * 0.32, wall_h + rise + 1.3, -0.6))
	_solid(xf * Transform3D(Basis(), Vector3(0, (wall_h + rise) * 0.5, 0)), Vector3(w, wall_h + rise, d))
