## Builds the small places in the wilds from core/wild_places.gd: ruined towers, a keep and
## steadings of the old North-kingdom, a woodcutter's and a shepherd's hut (with smoke), and the
## lesser things between (cairns, broken field walls, roofless huts, lean-tos, milestones). Each
## site is merged into one mesh per material, seen from a few hundred metres off. Ruins can be
## searched once for what was left in them.
class_name Wilds
extends Node3D

var hm: HeightMap
var story: Story
var _mats := {}
var _rng := RandomNumberGenerator.new()
var _smoke: Array = []
var built := 0          # sites built (the test reads it)
var _folk := {}         # person id -> Person, while out
var skipped := 0        # sites left out: ground too steep for them

const STEEP := 4.0      # metres of rise across a site's ground: too steep to build on
const SEE_SMALL := 450.0
const SEE_BIG := 1600.0

## Per site while building: SurfaceTools by material, and the collision shapes.
var _st := {}
var _shapes: Array = []

func setup(heights: HeightMap, the_story: Story) -> void:
	hm = heights
	story = the_story
	_mats["stone"] = _tex_mat("stacked_stone_wall", 0.35, Color(0.72, 0.73, 0.72))   # weathered grey
	_mats["dressed"] = _tex_mat("dressed_stone", 0.5, Color(0.72, 0.73, 0.7))
	_mats["wood"] = _tex_mat("oak_wood_planks", 0.5, Color(0.52, 0.43, 0.34))
	_mats["bark"] = _tex_mat("pine_bark", 0.6, Color(0.7, 0.62, 0.52))
	_mats["thatch"] = Roofing.thatch()
	var ash := StandardMaterial3D.new()
	ash.albedo_color = Color(0.12, 0.11, 0.1)
	ash.roughness = 1.0
	_mats["ash"] = ash
	# Windows of the lived-in huts: dark by day, lit warm at night (set_night from main).
	var win := StandardMaterial3D.new()
	win.albedo_color = Color(0.1, 0.09, 0.08)
	win.emission_enabled = true
	win.emission = Color(1.0, 0.6, 0.28)
	win.emission_energy_multiplier = 0.0
	_mats["window"] = win
	for s: Dictionary in WildPlaces.sites():
		_build_site(s)
	if not _smoke.is_empty():
		Bree.add_smoke(self, _smoke)

## The woodcutter and the shepherd: out by day where they work, indoors by night. They come and
## go only when the hero is away or looking elsewhere.
func _process(_dt: float) -> void:
	if story == null or story.hero == null:
		return
	var hp := Vector2(story.hero.global_position.x, story.hero.global_position.z)
	var hour := story.sky.clock.hour if story.sky else 12.0
	for f: Array in WildPlaces.FOLK:
		var id: String = f[0]
		var site := WildPlaces.named(String(f[1]))
		if site.is_empty():
			continue
		var at := WildPlaces.to_world(site, f[2])
		var d := hp.distance_to(at)
		var want := hour >= float(f[3]) and hour < float(f[4]) and d < 300.0
		var p: Person = _folk.get(id)
		if want and p == null and (d > 60.0 or not _seen(at)):
			var face := float(site.facing)
			_folk[id] = story.place_shire_person(id, Vector3(at.x, hm.height(at.x, at.y), at.y), face)
		elif not want and p != null and (d > 60.0 or not _seen(at)):
			p.queue_free()
			_folk.erase(id)

func _seen(p: Vector2) -> bool:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return false
	return cam.is_position_in_frustum(Vector3(p.x, hm.height(p.x, p.y) + 1.0, p.y))

## Lit windows in the huts from dusk to dawn (like Bree's and the Shire's).
func set_night(amount: float) -> void:
	(_mats["window"] as StandardMaterial3D).emission_energy_multiplier = amount * 1.3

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

## The rise across a site's ground: highest less lowest, round its edge and at its middle.
static func rise(heights: HeightMap, p: Vector2, r: float) -> float:
	var hi := heights.height(p.x, p.y)
	var lo := hi
	for k in 8:
		var a := TAU * k / 8.0
		var q := p + Vector2(cos(a), sin(a)) * r
		var h := heights.height(q.x, q.y)
		hi = maxf(hi, h)
		lo = minf(lo, h)
	return hi - lo

func _build_site(s: Dictionary) -> void:
	var p: Vector2 = s.pos
	var kind := String(s.kind)
	var room := float(s.room)
	if kind != "milestone" and not kind in WildPlaces.IN_WATER and rise(hm, p, room * 0.6) > STEEP * (2.0 if kind in ["tower", "keep", "cairn"] else 1.0):
		skipped += 1
		return
	_rng.seed = hash(String(s.id))
	_st.clear()
	_shapes.clear()
	var root := Node3D.new()
	root.name = String(s.id)
	add_child(root)
	# Sit on the lowest ground under the site, so nothing floats on a slope.
	var y := hm.height(p.x, p.y)
	for k in 6:
		var a := TAU * k / 6.0
		var q := p + Vector2(cos(a), sin(a)) * room * 0.4
		y = minf(y, hm.height(q.x, q.y))
	if kind == "old_bridge":
		y = WorldLayout.RIVER_LEVEL + 0.8   # the old deck meets the top of the banks
	root.position = Vector3(p.x, y, p.y)
	root.rotation.y = float(s.facing)
	match kind:
		"tower": _tower()
		"keep": _keep()
		"steading": _steading()
		"shack": _shack(root)
		"fold": _fold(root)
		"farm": _farm(root)
		"cairn": _cairn()
		"wall": _field_wall()
		"hut_ruin": _hut_ruin()
		"lean_to": _lean_to()
		"milestone": _milestone()
		"old_bridge": _old_bridge()
	if String(s.id) == WildPlaces.RANGER_CACHE_SITE:
		var cw := WildPlaces.ranger_cache()
		_cache_cairn(WildPlaces.RANGER_CACHE, hm.height(cw.x, cw.y) - y)
	var far := SEE_BIG if kind in ["tower", "keep", "steading", "shack", "fold", "farm"] else SEE_SMALL
	for m: String in _st:
		var st: SurfaceTool = _st[m]   # boxes and cylinders bring their own normals and tangents
		var mi := MeshInstance3D.new()
		mi.mesh = MeshKit.finish(st)
		mi.material_override = _mats[m]
		mi.visibility_range_end = far
		root.add_child(mi)
	if not _shapes.is_empty():
		var body := StaticBody3D.new()
		for sh: Array in _shapes:
			var cs := CollisionShape3D.new()
			var bs := BoxShape3D.new()
			bs.size = sh[1]
			cs.shape = bs
			cs.transform = sh[0]
			body.add_child(cs)
		root.add_child(body)
	if kind in ["tower", "keep", "steading", "hut_ruin", "old_bridge"]:
		_search(root, s)
	built += 1

## A box into the site's merged mesh, in the site's own frame; solid if asked.
func _box(mat: String, at: Vector3, size: Vector3, rot := Vector3.ZERO, solid := false) -> void:
	if not _st.has(mat):
		var nst := SurfaceTool.new()
		nst.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[mat] = nst
	var bm := BoxMesh.new()
	bm.size = size
	var xf := Transform3D(Basis.from_euler(rot), at)
	(_st[mat] as SurfaceTool).append_from(bm, 0, xf)
	if solid:
		_shapes.append([xf, size])

func _cyl(mat: String, at: Vector3, r: float, h: float, rot := Vector3.ZERO, sides := 8) -> void:
	if not _st.has(mat):
		var nst := SurfaceTool.new()
		nst.begin(Mesh.PRIMITIVE_TRIANGLES)
		_st[mat] = nst
	var cm := CylinderMesh.new()
	cm.top_radius = r
	cm.bottom_radius = r
	cm.height = h
	cm.radial_segments = sides
	cm.rings = 1
	(_st[mat] as SurfaceTool).append_from(cm, 0, Transform3D(Basis.from_euler(rot), at))

## A wall from a to b (site frame, on the ground), t thick, broken to heights between lo and hi
## in steps, with its foot a metre down; gaps where `gaps` (0..1 along it) say.
func _wall(a: Vector2, b: Vector2, t: float, lo: float, hi: float, mat := "stone", gaps: Array = []) -> void:
	var len := a.distance_to(b)
	var n := maxi(1, int(len / 1.6))
	var dir := (b - a) / len
	for i in n:
		var u0 := float(i) / n
		var u1 := float(i + 1) / n
		if gaps.any(func(g): return absf((u0 + u1) * 0.5 - float(g)) < 1.2 / len + 0.5 / n):
			continue
		var h := _rng.randf_range(lo, hi)
		var m := a.lerp(b, (u0 + u1) * 0.5)
		_box(mat, Vector3(m.x, h * 0.5 - 0.5, m.y), Vector3(len / n + 0.05, h + 1.0, t), Vector3(0, -atan2(dir.y, dir.x), 0), true)
	# A few stones fallen from its top.
	for k in int(len / 4.0):
		var q := a.lerp(b, _rng.randf()) + Vector2(-dir.y, dir.x) * _rng.randf_range(-1.6, 1.6)
		var sz := Vector3(_rng.randf_range(0.3, 0.6), _rng.randf_range(0.18, 0.35), _rng.randf_range(0.25, 0.45))
		_box(mat, Vector3(q.x, sz.y * 0.3, q.y), sz, Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, 0))

func _rubble(c: Vector2, r: float, n: int, mat := "stone") -> void:
	for k in n:
		var a := _rng.randf() * TAU
		var d := sqrt(_rng.randf()) * r
		var sz := Vector3(_rng.randf_range(0.35, 0.9), _rng.randf_range(0.2, 0.5), _rng.randf_range(0.3, 0.7))
		_box(mat, Vector3(c.x + cos(a) * d, sz.y * 0.35 + (1.0 - d / r) * 0.4, c.y + sin(a) * d), sz, Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf() * TAU, _rng.randf_range(-0.3, 0.3)))

## A round watch-tower of the old kingdom, broken: high on one side, down to its footings on the
## other, a doorway, a ring of outer wall, and its stones fallen about.
func _tower() -> void:
	var r := 4.6
	var n := 32
	var tall := _rng.randf() * TAU
	for k in n:
		var a := TAU * k / n
		if absf(wrapf(a - PI * 0.5, -PI, PI)) < 0.16:
			continue   # the doorway
		var c := Vector2(cos(a), sin(a)) * r
		# Standing high on one side, broken down to its footings on the other, the top torn ragged.
		var high := 0.5 + 0.5 * cos(a - tall)
		var h := 1.0 + smoothstep(0.25, 0.9, high) * 7.5 + _rng.randf_range(-1.2, 1.2) * high
		_box("stone", Vector3(c.x, h * 0.5 - 0.5, c.y), Vector3(1.0, h + 1.0, 1.3), Vector3(0, -a - PI * 0.5, 0), true)
		if high > 0.6 and _rng.randf() < 0.3:   # a slit window in the standing side
			_box("ash", Vector3(c.x * 1.13, h * 0.55, c.y * 1.13), Vector3(0.18, 0.9, 0.1), Vector3(0, -a - PI * 0.5, 0))
	# Dressed stone round the doorway, its lintel long gone.
	for sd: float in [-1.0, 1.0]:
		var a := PI * 0.5 + sd * 0.2
		_box("dressed", Vector3(cos(a) * r, 1.0, sin(a) * r), Vector3(0.5, 2.6, 1.4), Vector3(0, -a, 0))
	# The outer ring wall, low and broken.
	for k in 28:
		if _rng.randf() < 0.3:
			continue
		var a := TAU * k / 28.0
		var c := Vector2(cos(a), sin(a)) * 12.0
		var h := _rng.randf_range(0.4, 1.4)
		_box("stone", Vector3(c.x, h * 0.5 - 0.4, c.y), Vector3(2.8, h + 0.8, 0.8), Vector3(0, -a + PI * 0.5, 0), true)
	_rubble(Vector2.ZERO, r - 0.8, 10)
	_rubble(Vector2(cos(tall + PI), sin(tall + PI)) * (r + 3.0), 3.5, 16)

## A square keep on its hill in the Trollshaws, gutted: thick walls standing in ragged steps, the
## stumps of corner towers, a courtyard wall with its gateway, and heaps of fallen stone.
func _keep() -> void:
	var h := 6.0
	for c: Array in [[Vector2(-6, -6), Vector2(6, -6)], [Vector2(6, -6), Vector2(6, 6)], [Vector2(-6, 6), Vector2(-6, -6)]]:
		_wall(c[0], c[1], 1.4, 2.0, 8.5)
	_wall(Vector2(6, 6), Vector2(-6, 6), 1.4, 1.5, 6.0, "stone", [0.5])
	for x: float in [-6.5, 6.5]:
		for z: float in [-6.5, 6.5]:
			_cyl("stone", Vector3(x, 0.5, z), 2.0, 3.0 + _rng.randf() * h, Vector3.ZERO, 10)
	_wall(Vector2(-18, -16), Vector2(18, -16), 1.0, 0.6, 2.4)
	_wall(Vector2(18, -16), Vector2(18, 18), 1.0, 0.4, 2.0)
	_wall(Vector2(-18, 18), Vector2(-18, -16), 1.0, 0.4, 2.2)
	_wall(Vector2(18, 18), Vector2(-18, 18), 1.0, 0.5, 2.0, "stone", [0.5])
	for sd: float in [-1.0, 1.0]:
		_box("dressed", Vector3(sd * 2.2, 1.6, 18.0), Vector3(1.4, 4.2, 1.4), Vector3.ZERO, true)
	_rubble(Vector2.ZERO, 4.5, 18)
	_rubble(Vector2(10, 4), 4.0, 14)
	_rubble(Vector2(-9, -11), 3.0, 10)

## A farmstead nobody has worked for an age: the house's walls broken low, one gable still
## standing with its chimney, a barn's footings, a dry-stone yard wall, a trough, a fallen beam.
func _steading() -> void:
	var w := 10.0
	var d := 6.0
	_wall(Vector2(-w / 2, -d / 2), Vector2(w / 2, -d / 2), 0.7, 0.6, 2.4)
	_wall(Vector2(w / 2, -d / 2), Vector2(w / 2, d / 2), 0.7, 0.4, 1.4)
	_wall(Vector2(w / 2, d / 2), Vector2(-w / 2, d / 2), 0.7, 0.6, 2.2, "stone", [0.35])
	# The west gable, standing to its peak, with the chimney up its face.
	for k in 5:
		var z := -d / 2 + d * (k + 0.5) / 5.0
		var h := 2.6 + (1.0 - absf(z) / (d / 2)) * 2.6
		_box("stone", Vector3(-w / 2, h * 0.5 - 0.5, z), Vector3(0.7, h + 1.0, d / 5.0 + 0.05), Vector3.ZERO, true)
	_box("stone", Vector3(-w / 2 - 0.5, 2.8, 0), Vector3(1.0, 6.6, 1.3), Vector3.ZERO, true)
	_box("wood", Vector3(0.5, 0.35, 0.4), Vector3(6.5, 0.3, 0.3), Vector3(0.1, 0.4, 0.25))
	# The barn's footings across the yard.
	_wall(Vector2(-4, 8), Vector2(4, 8), 0.6, 0.3, 0.9)
	_wall(Vector2(4, 8), Vector2(4, 13), 0.6, 0.3, 0.8)
	_wall(Vector2(-4, 13), Vector2(-4, 8), 0.6, 0.3, 1.0)
	# The yard wall, dry stone, with its gateway.
	_wall(Vector2(-9, -6), Vector2(9, -6), 0.6, 0.5, 1.0)
	_wall(Vector2(9, -6), Vector2(9, 15), 0.6, 0.4, 1.0, "stone", [0.45])
	_wall(Vector2(9, 15), Vector2(-9, 15), 0.6, 0.4, 0.9)
	_wall(Vector2(-9, 15), Vector2(-9, -6), 0.6, 0.5, 1.0)
	_box("dressed", Vector3(6.5, 0.3, 4.5), Vector3(1.6, 0.6, 0.7), Vector3(0, 0.3, 0), true)   # the trough
	_rubble(Vector2(0, 0), 3.5, 12)

## The woodcutter's hut at the Chetwood's edge: plank walls, a thatched roof, a stone chimney
## with smoke, a woodpile, a chopping block with the axe in it and a sawhorse.
func _shack(root: Node3D) -> void:
	var w := 4.6
	var d := 3.6
	var h := 2.3
	_box("wood", Vector3(0, h * 0.5 - 0.4, 0), Vector3(w, h + 0.8, d), Vector3.ZERO, true)
	for x in 6:   # corner and wall posts
		for sd: float in [-1.0, 1.0]:
			_box("bark", Vector3(-w / 2 + w * x / 5.0, h * 0.5, sd * (d / 2 + 0.05)), Vector3(0.18, h, 0.18))
	_roof(w + 0.8, d + 0.9, h, 1.5)
	_box("wood", Vector3(0.6, 1.0, d / 2 + 0.05), Vector3(0.9, 1.9, 0.08))   # the door
	_box("window", Vector3(-1.2, 1.35, d / 2 + 0.06), Vector3(0.7, 0.55, 0.05))   # a small window by it
	_box("wood", Vector3(-1.2, 1.35, d / 2 + 0.08), Vector3(0.06, 0.55, 0.03))
	_box("stone", Vector3(-w / 2 - 0.35, 1.9, -0.4), Vector3(0.8, 4.6, 0.9), Vector3.ZERO, true)
	_smoke.append(root.global_transform * Vector3(-w / 2 - 0.35, 4.4, -0.4))
	# The woodpile along the east wall, under the eaves.
	for row in 4:
		for k in 7 - row:
			_cyl("bark", Vector3(w / 2 + 0.6, 0.15 + row * 0.27, -1.3 + k * 0.32 + row * 0.16), 0.14, 0.8, Vector3(0, 0, PI * 0.5), 7)
	_cyl("bark", Vector3(2.4, 0.3, 2.8), 0.35, 0.6, Vector3.ZERO, 10)   # chopping block
	_box("wood", Vector3(2.4, 0.85, 2.8), Vector3(0.05, 0.6, 0.05), Vector3(0.35, 0, 0))   # the axe's helve
	_box("stone", Vector3(2.4, 0.62, 2.72), Vector3(0.04, 0.14, 0.2), Vector3(0.35, 0, 0))
	for sd: float in [-1.0, 1.0]:   # sawhorse
		_box("wood", Vector3(-1.4 + sd * 0.5, 0.45, 3.2), Vector3(0.08, 1.0, 0.08), Vector3(0, 0, 0.4))
		_box("wood", Vector3(-1.4 + sd * 0.5, 0.45, 3.2), Vector3(0.08, 1.0, 0.08), Vector3(0, 0, -0.4))
	_box("wood", Vector3(-1.4, 0.8, 3.2), Vector3(1.6, 0.1, 0.1))
	_rubble(Vector2(3.5, -2.5), 1.2, 6, "bark")   # chips and offcuts

## A shepherd's hut of stone with a turf-and-thatch roof and smoke, beside a round sheepfold of
## dry stone with a hurdle across its gap.
func _fold(root: Node3D) -> void:
	var w := 4.0
	var d := 3.4
	_box("stone", Vector3(0, 0.6, 0), Vector3(w, 2.2, d), Vector3.ZERO, true)
	_roof(w + 0.7, d + 0.8, 1.7, 1.3)
	_box("wood", Vector3(0.0, 0.9, d / 2 + 0.03), Vector3(0.8, 1.6, 0.06))
	_box("window", Vector3(1.25, 1.2, d / 2 + 0.04), Vector3(0.5, 0.45, 0.05))   # a small window, lit at night
	_box("stone", Vector3(w / 2 - 0.4, 2.7, -0.6), Vector3(0.6, 1.4, 0.6), Vector3.ZERO, true)
	_smoke.append(root.global_transform * Vector3(w / 2 - 0.4, 3.6, -0.6))
	var c := Vector2(0, 11)
	var n := 30
	for k in n:
		var a := TAU * k / n
		if absf(wrapf(a + PI * 0.5, -PI, PI)) < 0.25:
			continue   # the gap toward the hut
		var q := c + Vector2(cos(a), sin(a)) * 7.0
		var h := _rng.randf_range(0.9, 1.25)
		_box("stone", Vector3(q.x, h * 0.5 - 0.3, q.y), Vector3(1.6, h + 0.6, 0.7), Vector3(0, -a + PI * 0.5, 0), true)
	# A hurdle of woven hazel leaning across the gap.
	_box("bark", Vector3(0, 0.55, c.y - 7.0), Vector3(1.9, 1.0, 0.08), Vector3(0.15, 0, 0))
	for k in 4:
		_box("bark", Vector3(0, 0.25 + k * 0.22, c.y - 6.98), Vector3(1.9, 0.05, 0.1), Vector3(0.15, 0, 0))

## The Furrows' farm in the far west: a long low cottage of stone under thatch with two lit windows
## and a smoking chimney; a walled garden before it with a gap for the gate; the old byre the wolves
## broke into, its end fallen, and beside it the new byre's footings, half laid with dressed stones
## (the old beacon's, core/far_west_plan.gd); a well with its sweep; a woodpile.
func _farm(root: Node3D) -> void:
	var w := 8.0
	var d := 4.6
	var h := 2.2
	_box("stone", Vector3(0, h * 0.5 - 0.5, 0), Vector3(w, h + 1.0, d), Vector3.ZERO, true)
	_roof(w + 0.8, d + 0.9, h, 1.8)
	_box("wood", Vector3(0.4, 0.95, d / 2 + 0.04), Vector3(0.9, 1.8, 0.08))   # the door
	for x: float in [-2.4, 2.6]:
		_box("window", Vector3(x, 1.3, d / 2 + 0.05), Vector3(0.8, 0.6, 0.05))
		_box("wood", Vector3(x, 0.95, d / 2 + 0.12), Vector3(1.0, 0.08, 0.2))   # sill
	_box("stone", Vector3(-w / 2 + 0.6, 3.4, -0.5), Vector3(0.8, 2.0, 0.8), Vector3.ZERO, true)
	_smoke.append(root.global_transform * Vector3(-w / 2 + 0.6, 4.6, -0.5))
	# The garden wall: dry stone, round a strip of kale and beans, the gap for the gate at the front.
	_wall(Vector2(-6.5, 3.2), Vector2(-6.5, 10.5), 0.5, 0.7, 0.9)
	_wall(Vector2(-6.5, 10.5), Vector2(6.5, 10.5), 0.5, 0.7, 0.9, "stone", [0.62])
	_wall(Vector2(6.5, 10.5), Vector2(6.5, 3.2), 0.5, 0.7, 0.9)
	for row in 4:
		for k in 7:
			_box("bark", Vector3(-5.2 + k * 0.6, 0.2, 5.0 + row * 1.2), Vector3(0.35, 0.4, 0.35))
	# The old byre east of the house, its far end broken down where the wolves came in.
	_wall(Vector2(8.0, -3.0), Vector2(14.0, -3.0), 0.6, 1.4, 1.9)
	_wall(Vector2(8.0, -3.0), Vector2(8.0, 2.0), 0.6, 1.6, 1.9)
	_wall(Vector2(8.0, 2.0), Vector2(14.0, 2.0), 0.6, 0.5, 1.7)
	_rubble(Vector2(14.5, -0.5), 2.2, 10)
	_box("wood", Vector3(11.0, 2.0, -0.5), Vector3(6.6, 0.2, 0.2), Vector3(0, 0, 0.12))   # a fallen roof-beam
	# The new byre's footings behind the house, a course or two of pale dressed stone.
	_wall(Vector2(-3.0, -6.0), Vector2(5.0, -6.0), 0.7, 0.4, 0.7, "dressed")
	_wall(Vector2(5.0, -6.0), Vector2(5.0, -11.0), 0.7, 0.3, 0.5, "dressed")
	for k in 4:
		_box("dressed", Vector3(-4.0 - k * 0.9, 0.2, -8.0 + (k % 2) * 0.6), Vector3(0.8, 0.4, 0.5), Vector3(0, k * 0.4, 0), true)
	# The well and its sweep.
	_cyl("stone", Vector3(10.0, 0.4, 6.0), 0.9, 0.9, Vector3.ZERO, 12)
	_box("wood", Vector3(11.2, 1.1, 6.0), Vector3(0.18, 2.2, 0.18), Vector3.ZERO, true)
	_box("wood", Vector3(10.6, 2.3, 6.0), Vector3(3.6, 0.1, 0.1), Vector3(0, 0, 0.35))
	# A woodpile against the west wall.
	for row in 3:
		for k in 6 - row:
			_cyl("bark", Vector3(-w / 2 - 0.6, 0.15 + row * 0.27, -1.2 + k * 0.32 + row * 0.16), 0.14, 0.8, Vector3(0, 0, PI * 0.5), 7)

## A thatched roof over walls of height h: two slabs meeting at a ridge, `pitch` metres high.
func _roof(w: float, d: float, h: float, pitch: float) -> void:
	var slope := sqrt(pow(d * 0.5, 2.0) + pitch * pitch)
	var a := atan2(pitch, d * 0.5)
	for sd: float in [-1.0, 1.0]:
		_box("thatch", Vector3(0, h + pitch * 0.5, sd * d * 0.25), Vector3(w, 0.3, slope), Vector3(sd * a, 0, 0))
	_box("thatch", Vector3(0, h + pitch, 0), Vector3(w, 0.25, 0.4))
	for sd: float in [-1.0, 1.0]:   # gable ends of plank, stepped to the roof's slope (never above it)
		var n := 6
		for k in n:
			var y0 := pitch * k / n
			var wide := (d - 0.9) * (1.0 - (k + 1.0) / n)
			if wide > 0.05:
				_box("wood", Vector3(sd * (w * 0.5 - 0.4), h + y0 + pitch / n * 0.5, 0), Vector3(0.06, pitch / n, wide))

## A cairn: a heap of stones, rounded, with a long stone set up on top.
func _cairn() -> void:
	for k in 26:
		var t := float(k) / 26.0
		var r := (1.0 - t) * 1.4
		var a := _rng.randf() * TAU
		var sz := Vector3.ONE * _rng.randf_range(0.35, 0.6)
		_box("stone", Vector3(cos(a) * r, t * 1.5, sin(a) * r), sz, Vector3(_rng.randf(), _rng.randf() * TAU, _rng.randf()))
	_box("stone", Vector3(0, 2.0, 0), Vector3(0.3, 1.0, 0.25), Vector3(0.1, 0.5, 0.05))
	_shapes.append([Transform3D(Basis(), Vector3(0, 0.6, 0)), Vector3(2.2, 1.6, 2.2)])

## The Ranger's cache: a knee-high heap of paler, unweathered stones, stacked by a careful hand.
func _cache_cairn(at: Vector2, dy: float) -> void:
	for k in 11:
		var t := float(k) / 11.0
		var r := (1.0 - t) * 0.55
		var a := _rng.randf() * TAU
		var sz := Vector3.ONE * _rng.randf_range(0.22, 0.34)
		_box("dressed", Vector3(at.x + cos(a) * r, dy + t * 0.6 + 0.05, at.y + sin(a) * r), sz, Vector3(_rng.randf() * 0.4, _rng.randf() * TAU, 0.0))

## An old field wall of dry stone across the open land, broken in places: somebody once farmed here.
func _field_wall() -> void:
	var len := _rng.randf_range(16.0, 26.0)
	var bend := _rng.randf_range(-3.0, 3.0)
	_wall(Vector2(-len / 2, 0), Vector2(0, bend), 0.6, 0.2, 1.1, "stone", [_rng.randf_range(0.2, 0.8)])
	_wall(Vector2(0, bend), Vector2(len / 2, 0), 0.6, 0.2, 1.0, "stone", [_rng.randf_range(0.2, 0.8)])

## A roofless stone hut: four low broken walls and a doorway, nettles and fallen stones.
func _hut_ruin() -> void:
	var w := 4.2
	var d := 3.6
	_wall(Vector2(-w / 2, -d / 2), Vector2(w / 2, -d / 2), 0.55, 0.5, 1.8)
	_wall(Vector2(w / 2, -d / 2), Vector2(w / 2, d / 2), 0.55, 0.4, 1.5)
	_wall(Vector2(w / 2, d / 2), Vector2(-w / 2, d / 2), 0.55, 0.4, 1.6, "stone", [0.5])
	_wall(Vector2(-w / 2, d / 2), Vector2(-w / 2, -d / 2), 0.55, 0.6, 1.9)
	_box("wood", Vector3(0.3, 0.25, -0.2), Vector3(3.6, 0.22, 0.22), Vector3(0.12, 0.7, 0.3))   # a rotten roof-beam
	_rubble(Vector2.ZERO, 1.4, 6)

## An old hunters' lean-to: two forked posts, a ridge pole, branches laid slanting, a ring of
## blackened stones and old ashes.
func _lean_to() -> void:
	for sd: float in [-1.0, 1.0]:
		_cyl("bark", Vector3(sd * 1.3, 0.8, 0.8), 0.07, 1.6)
	_cyl("bark", Vector3(0, 1.55, 0.8), 0.06, 3.0, Vector3(0, 0, PI * 0.5))
	for k in 9:
		var x := -1.25 + k * 0.31
		_cyl("bark", Vector3(x, 0.8, -0.1), 0.045, 2.1, Vector3(-1.05 + _rng.randf_range(-0.05, 0.05), 0, 0), 5)
	for k in 9:
		var a := TAU * k / 9.0
		_box("stone", Vector3(cos(a) * 0.55, 0.1, 2.6 + sin(a) * 0.55), Vector3(0.25, 0.2, 0.2), Vector3(0, a, 0))
	_cyl("ash", Vector3(0, 0.02, 2.6), 0.45, 0.04, Vector3.ZERO, 10)

## The ruin of an older bridge over the Hoarwell, from before the Last Bridge was built: its
## western abutment standing with half an arch still springing from it, one pier with the stump
## of the next arch, a pier broken off just above the water, another only a heap in the stream,
## and the eastern abutment fallen low. Built from the water's surface (y 0), x across the stream.
func _old_bridge() -> void:
	var w := 5.0           # the old road's width, along the stream
	var bed := -3.2
	# The western abutment, standing high, and the eastern, fallen low.
	_box("stone", Vector3(-23.0, (bed + 4.6) * 0.5, 0), Vector3(10.0, 4.6 - bed, w + 0.6), Vector3.ZERO, true)
	for sd: float in [-1.0, 1.0]:   # wing walls holding back the bank
		_box("stone", Vector3(-24.5, (bed + 4.2) * 0.5, sd * (w * 0.5 + 1.4)), Vector3(7.0, 4.2 - bed, 0.9), Vector3(0, sd * 0.35, 0), true)
	for k in 4:
		var h := _rng.randf_range(0.4, 1.3)
		_box("stone", Vector3(-24.0 + k * 1.6, 4.6 + h * 0.5, _rng.randf_range(-1.0, 1.0)), Vector3(1.5, h, w - 1.2), Vector3.ZERO, true)
	_box("stone", Vector3(23.0, (bed + 3.6) * 0.5, 0), Vector3(9.0, 3.6 - bed, w + 0.4), Vector3.ZERO, true)
	_box("stone", Vector3(19.4, (bed + 2.2) * 0.5, 0.4), Vector3(2.2, 2.2 - bed, w - 0.6), Vector3(0, 0, -0.12), true)
	_rubble(Vector2(23.5, 0.0), 2.6, 6)
	# The first pier, standing to the deck, and the second, broken off over the water.
	_box("stone", Vector3(-8.0, (bed + 4.4) * 0.5, 0), Vector3(2.2, 4.4 - bed, w), Vector3.ZERO, true)
	_box("stone", Vector3(3.0, (bed + 0.9) * 0.5, 0), Vector3(2.2, 0.9 - bed, w), Vector3.ZERO, true)
	for sd: float in [-1.0, 1.0]:   # cutwaters on the standing pier
		_box("stone", Vector3(-8.0, (bed + 2.0) * 0.5, sd * w * 0.5), Vector3(1.55, 2.0 - bed, 1.55), Vector3(0, PI * 0.25, 0))
	# The arch between the abutment and the first pier: a ring of dressed stones, most of it fallen;
	# the half from the abutment still stands, and a stump on the pier's side.
	var c := Vector2(-13.55, 0.6)
	var r := 4.45
	var n := 14
	for k in n:
		var a := PI - PI * (k + 0.5) / n
		if k > 6 and k < 12:
			continue   # the fallen crown
		var q := c + Vector2(cos(a), sin(a)) * (r + 0.35)
		_box("dressed", Vector3(q.x, q.y, 0), Vector3(0.7, 1.0, w), Vector3(0, 0, a - PI * 0.5), true)
	# Spandrel walling over the standing half, up to the old deck.
	_box("stone", Vector3(-16.8, 3.6, 0), Vector3(2.4, 2.0, w), Vector3.ZERO, true)
	_box("stone", Vector3(-14.9, 4.5, 0), Vector3(1.4, 0.6, w), Vector3.ZERO, true)
	# The third pier, only a heap in the stream; and fallen arch stones on the bed.
	_rubble(Vector2(12.0, 0.0), 2.4, 10)
	for k in 8:
		var q := Vector2(_rng.randf_range(-12.0, 8.0), _rng.randf_range(-3.5, 3.5))
		_box("dressed", Vector3(q.x, bed + 0.3, q.y), Vector3(0.7, 0.6, 1.1), Vector3(_rng.randf(), _rng.randf() * TAU, _rng.randf()))

## A milestone of the old kings' road: a worn stone a little taller than a hobbit, leaning.
func _milestone() -> void:
	_box("dressed", Vector3(0, 0.45, 0), Vector3(0.5, 1.6, 0.32), Vector3(0.06, 0, _rng.randf_range(-0.08, 0.08)), true)
	_box("stone", Vector3(0, 0.0, 0), Vector3(0.9, 0.3, 0.7))

## Searching a ruin, once: a few old coins, or nothing much.
func _search(root: Node3D, s: Dictionary) -> void:
	var u := Usable.new()
	u.verb = "Search"
	u.label = String(s.name) if String(s.name) != "" else "the ruin"
	u.reach = 3.5
	root.add_child(u)
	u.position = Vector3(0, 1.0, 0)
	var flag := "searched_" + String(s.id)
	u.on_use = func(_by: Node3D) -> void:
		if story == null or story.state == null:
			return
		var st: QuestState = story.state
		if st.flags.has(flag):
			if story.hud:
				story.hud.say("You have been through it already. Nothing else here but stones.")
			return
		var f: Array = WildPlaces.find(String(s.id), String(s.kind))
		var fx: Array = [{"setFlag": flag}, {"msg": f[1]}]
		if int(f[0]) > 0:
			fx.append({"gold": int(f[0])})
		st.apply(fx)
