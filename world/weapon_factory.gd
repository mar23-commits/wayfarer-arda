## Weapons made in code: a plain arming sword of the Bree-land sort (steel blade with a fuller,
## a straight iron cross, a leather-wrapped grip and a round pommel). The sword's grip lies along
## its local Y axis with the blade pointing +Y; the hand holds it at the origin.
class_name WeaponFactory
extends RefCounted

const BLADE_LENGTH := 0.78
const BLADE_WIDTH := 0.048
const GRIP := 0.17

static func _mat(color: Color, metal: float, rough: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	m.albedo_color = color
	m.metallic = metal
	m.roughness = rough
	return m

## Everything one can strike with, by its shape (core/gear.gd). Each lies like the sword, and knows where its
## tip is and what it was made as.
static func blade(shape: String) -> Node3D:
	var out: Node3D
	match shape:
		"broad":
			out = sword(0.84, 0.062, 0.45)
		"north":
			out = sword(0.82, 0.05, 0.5, false, 0.2, Color(0.72, 0.72, 0.7))
		"leaf":
			out = sword(0.74, 0.05, 0.0, true)
		"knife":
			out = sword(0.4, 0.042, 0.55, false, 0.09)
		"knife_fine":
			out = sword(0.42, 0.04, 0.5, false, 0.1, Color(0.62, 0.5, 0.25))
		"axe":
			out = axe(false)
		"axe_dwarf":
			out = axe(true)
		"club":
			out = club()
		"tree":
			out = tree()
		"orc_short":
			out = orc_blade(0.46, 0.055)
		"orc_blade":
			out = orc_blade(0.66, 0.07)
		"orc_great":
			out = orc_blade(0.84, 0.085)
		_:
			out = sword()
	out.set_meta("shape", shape)
	if not out.has_meta("tip"):
		out.set_meta("tip", GRIP * 0.5 + BLADE_LENGTH * 0.85)
	return out

static func _part(root: Node3D, mesh: Mesh, m: Material, at := Vector3.ZERO, turn := Vector3.ZERO) -> MeshInstance3D:
	var p := MeshInstance3D.new()
	p.mesh = mesh
	p.material_override = m
	p.position = at
	p.rotation = turn
	root.add_child(p)
	return p

static func _haft(root: Node3D, long: float, wood: Color, thick := 0.0145) -> void:
	var pts: Array = []
	var radii: Array = []
	for i in 9:
		var t := i / 8.0
		pts.append(Vector3(0, lerpf(-0.12, long, t), 0.012 * sin(t * PI)))
		radii.append(thick * lerpf(1.12, 0.92, t))
	_part(root, _tube(pts, radii, 10, 1.25), _mat(wood, 0.0, 0.6))

## An axe-head from its outline (x along the blade's reach, y up the haft), thick at the eye and thin at the edge.
static func _axe_head(line: Array, steel: Material) -> MeshInstance3D:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var n := line.size() / 2      # pairs: [upper, lower] from the back to the edge, with their thickness
	for i in n - 1:
		var a: Array = [line[i * 2], line[i * 2 + 1]]
		var b: Array = [line[i * 2 + 2], line[i * 2 + 3]]
		for side: float in [1.0, -1.0]:
			var q := [a[0], b[0], b[1], a[1]].map(func(p: Vector3) -> Vector3: return Vector3(p.x, p.y, p.z * side))
			for k: int in ([0, 1, 2, 0, 2, 3] if side > 0.0 else [0, 2, 1, 0, 3, 2]):
				st.add_vertex(q[k])
		for e in 2:      # the upper and the lower side
			var q := [a[e], b[e], b[e] * Vector3(1, 1, -1), a[e] * Vector3(1, 1, -1)]
			for k: int in ([0, 2, 1, 0, 3, 2] if e == 0 else [0, 1, 2, 0, 2, 3]):
				st.add_vertex(q[k])
	st.generate_normals()
	var out := MeshInstance3D.new()
	out.mesh = MeshKit.finish(st)
	out.material_override = steel
	return out

static func axe(dwarf_made: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "Axe"
	var long := 0.62 if not dwarf_made else 0.68
	_haft(root, long, Color(0.42, 0.29, 0.17) if not dwarf_made else Color(0.2, 0.13, 0.09), 0.0145 if not dwarf_made else 0.017)
	var steel := _mat(Color(0.5, 0.5, 0.51) if not dwarf_made else Color(0.62, 0.63, 0.66), 1.0, 0.42 if not dwarf_made else 0.3)
	steel.cull_mode = BaseMaterial3D.CULL_DISABLED
	var y := long - 0.05
	var k := 1.0 if not dwarf_made else 1.35
	# From the poll behind the haft to the edge: upper and lower points, z half the thickness.
	var line := [Vector3(-0.03, y + 0.022 * k, 0.017), Vector3(-0.03, y - 0.022 * k, 0.017), Vector3(0.02, y + 0.024 * k, 0.018), Vector3(0.02, y - 0.024 * k, 0.018),
		Vector3(0.07 * k, y + 0.032 * k, 0.009), Vector3(0.07 * k, y - 0.045 * k, 0.009), Vector3(0.105 * k, y + 0.055 * k, 0.004), Vector3(0.105 * k, y - 0.085 * k, 0.004),
		Vector3(0.122 * k, y + 0.05 * k, 0.0004), Vector3(0.122 * k, y - 0.082 * k, 0.0004)]
	root.add_child(_axe_head(line, steel))
	if dwarf_made:
		var brass := _mat(Color(0.65, 0.48, 0.2), 1.0, 0.35)
		for at: float in [long - 0.13, long + 0.005, 0.2]:
			var ring := CylinderMesh.new()
			ring.top_radius = 0.0225
			ring.bottom_radius = 0.0225
			ring.height = 0.016
			_part(root, ring, brass, Vector3(0, at, 0.006))
	root.set_meta("tip", long)
	return root

## A young tree with the roots hacked off, for a troll.
static func tree() -> Node3D:
	var root := Node3D.new()
	root.name = "Tree"
	var pts: Array = []
	var radii: Array = []
	for i in 17:
		var t := i / 16.0
		pts.append(Vector3(0.02 * sin(t * 7.0), lerpf(-0.18, 1.0, t), 0.018 * cos(t * 5.0)))
		radii.append(lerpf(0.02, 0.062, pow(t, 1.4)) * (0.55 if i == 16 else 1.0 + 0.08 * sin(t * 31.0)))
	var bark := _mat(Color(0.27, 0.21, 0.15), 0.0, 0.95)
	_part(root, _tube(pts, radii, 9), bark)
	for one: Array in [[0.62, 0.4, 0.1], [0.74, 2.6, 0.13], [0.85, 4.4, 0.11], [0.93, 1.4, 0.09]]:      # the stumps of the boughs
		var d := Vector3(cos(one[1]), 0.5, sin(one[1])).normalized()
		var from := Vector3(0, one[0], 0) + d * 0.03
		_part(root, _tube([from, from + d * one[2] * 0.6, from + d * one[2]], [0.018, 0.014, 0.008], 6), bark)
	root.set_meta("tip", 0.98)
	return root

## Orc-work: one edge, a crooked back, notches where it has met better steel, and no more polish than need be.
static func orc_blade(long: float, wide: float) -> Node3D:
	var root := Node3D.new()
	root.name = "OrcBlade"
	var line: Array = []
	const N := 14
	for i in N + 1:
		var t := i / float(N)
		var bend := 0.09 * long * t * t
		var w := wide * (0.62 + 0.5 * t) * (1.0 if t < 0.8 else lerpf(1.0, 0.06, (t - 0.8) / 0.2))
		var bite := 0.12 * wide if i in [5, 9] else 0.0
		var y := GRIP * 0.5 + 0.02 + long * t
		line.append([Vector3(bend - w * 0.42, y, 0.0), Vector3(bend, y, 0.0045 * (1.0 - 0.5 * t)), Vector3(bend + w * 0.58 - bite, y, 0.0004)])
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	for i in N:
		for side: float in [1.0, -1.0]:
			for c in 2:
				var q := [line[i][c], line[i][c + 1], line[i + 1][c + 1], line[i + 1][c]].map(func(p: Vector3) -> Vector3: return Vector3(p.x, p.y, (p.z + 0.0015 if c == 0 else p.z) * side))
				for k: int in ([0, 1, 2, 0, 2, 3] if side > 0.0 else [0, 2, 1, 0, 3, 2]):
					st.add_vertex(q[k])
	st.generate_normals()
	var iron := _mat(Color(0.27, 0.25, 0.23), 0.9, 0.55)
	iron.cull_mode = BaseMaterial3D.CULL_DISABLED
	_part(root, MeshKit.finish(st), iron)
	_part(root, _tube([Vector3(0, -GRIP * 0.55, 0), Vector3(0.004, 0, 0), Vector3(0, GRIP * 0.6, 0)], [0.017, 0.014, 0.016], 8), _mat(Color(0.2, 0.14, 0.1), 0.0, 0.9))
	var bar := BoxMesh.new()
	bar.size = Vector3(wide * 1.5, 0.014, 0.02)
	_part(root, bar, iron, Vector3(0.01, GRIP * 0.5 + 0.012, 0), Vector3(0, 0, 0.12))
	root.set_meta("tip", GRIP * 0.5 + long * 0.9)
	return root

static func club() -> Node3D:
	var root := Node3D.new()
	root.name = "Club"
	var pts: Array = []
	var radii: Array = []
	for i in 13:
		var t := i / 12.0
		pts.append(Vector3(0.006 * sin(t * 9.0), lerpf(-0.12, 0.64, t), 0.005 * cos(t * 7.0)))
		radii.append(lerpf(0.014, 0.027, t * t) * (0.6 if i == 12 else 1.0))
	_part(root, _tube(pts, radii, 10), _mat(Color(0.46, 0.35, 0.22), 0.0, 0.7))
	var iron := _mat(Color(0.28, 0.27, 0.26), 0.9, 0.5)
	for at: float in [0.5, 0.6]:
		var ring := CylinderMesh.new()
		ring.top_radius = 0.028
		ring.bottom_radius = 0.027
		ring.height = 0.02
		_part(root, ring, iron, Vector3(0, at, 0))
	root.set_meta("tip", 0.62)
	return root

## Where a shield sits: on the outside of the left forearm, and on the back.
const SHIELD_ARM := Transform3D(Basis(Vector3(0, 0, 1), Vector3(0, 1, 0), Vector3(-1, 0, 0)), Vector3(0.07, 0.14, 0.0))
const SHIELD_BACK := Transform3D(Basis(Vector3(-1, 0, 0), Vector3(0, 1, 0), Vector3(0, 0, -1)), Vector3(0.0, 0.08, -0.2))

## A round shield, its face to +Z: boards under hide with an iron rim and boss, or iron all through.
static func shield(iron_made: bool) -> Node3D:
	var root := Node3D.new()
	root.name = "Shield"
	var wide := 0.34 if not iron_made else 0.31
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings := [[0.0, 0.05], [0.25, 0.047], [0.5, 0.038], [0.75, 0.022], [1.0, 0.0]]
	for side: float in [1.0, -1.0]:
		for r in rings.size() - 1:
			for i in 40:
				var a := TAU * i / 40.0
				var b := TAU * (i + 1) / 40.0
				var p := func(ring: Array, t: float) -> Vector3: return Vector3(cos(t) * wide * float(ring[0]), sin(t) * wide * float(ring[0]), float(ring[1]) + 0.005 * side)
				var q := [p.call(rings[r], a), p.call(rings[r + 1], a), p.call(rings[r + 1], b), p.call(rings[r], b)]
				for k: int in ([0, 2, 1, 0, 3, 2] if side > 0.0 else [0, 1, 2, 0, 2, 3]):
					var v: Vector3 = q[k]
					st.set_uv(Vector2(v.x, v.y) * 2.2)
					st.set_smooth_group(0 if side > 0.0 else 1)
					st.add_vertex(v)
	st.generate_normals()
	st.index()
	var face := _mat(Color(0.42, 0.16, 0.12), 0.0, 0.8) if not iron_made else _mat(Color(0.34, 0.35, 0.37), 0.95, 0.42)
	if not iron_made:
		face.albedo_texture = PersonLook.fabric("brown_leather", "diff")
		face.albedo_color = Color(1.0, 0.62, 0.5)
		face.normal_enabled = true
		face.normal_texture = PersonLook.fabric("brown_leather", "nor")
	_part(root, MeshKit.finish(st), face)
	var iron := _mat(Color(0.3, 0.29, 0.28) if not iron_made else Color(0.62, 0.46, 0.2), 0.95, 0.42)
	var rim := TorusMesh.new()
	rim.inner_radius = wide - 0.008
	rim.outer_radius = wide + 0.008
	rim.rings = 48
	rim.ring_segments = 8
	_part(root, rim, iron, Vector3.ZERO, Vector3(PI * 0.5, 0, 0))
	var boss := SphereMesh.new()
	boss.radius = 0.075
	boss.height = 0.09
	boss.is_hemisphere = false
	_part(root, boss, iron, Vector3(0, 0, 0.045), Vector3(PI * 0.5, 0, 0))
	for i in 8:
		var stud := SphereMesh.new()
		stud.radius = 0.009
		stud.height = 0.012
		stud.radial_segments = 8
		stud.rings = 4
		var a := TAU * (i + 0.5) / 8.0
		_part(root, stud, iron, Vector3(cos(a) * wide * 0.86, sin(a) * wide * 0.86, 0.02), Vector3(PI * 0.5, 0, 0))
	return root

## Another wood for a bow.
static func stain(a_bow: Node3D, wood: Color) -> void:
	((a_bow.get_child(0) as MeshInstance3D).material_override as StandardMaterial3D).albedo_color = wood

## A sword or a knife: how long and wide the blade is, how much of its width the point has lost, whether it
## swells like a leaf, and how wide the cross is.
static func sword(long := BLADE_LENGTH, wide := BLADE_WIDTH, taper := 0.35, leaf := false, cross := 0.19, fittings := Color(0.32, 0.31, 0.3)) -> Node3D:
	var root := Node3D.new()
	root.name = "Sword"
	root.set_meta("tip", GRIP * 0.5 + long * 0.85)
	var steel := _mat(Color(0.72, 0.73, 0.75), 1.0, 0.28)
	var iron := _mat(fittings, 0.9, 0.45)
	var leather := _mat(Color(0.24, 0.15, 0.09), 0.0, 0.8)
	# Blade: a flat diamond section tapering to a point, built as one mesh.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base_y := GRIP * 0.5 + 0.012
	var steps := 12 if not leaf else 20
	var rings: Array = []
	for i in range(steps + 1):
		var t := float(i) / steps
		var y := base_y + t * long
		var w := wide * (1.0 - taper * t) * (1.0 if t < 0.88 else (1.0 - t) / 0.12)
		if leaf:
			w = wide * (0.72 + 0.4 * sin(clampf(t * 1.15 - 0.15, 0.0, 1.0) * PI)) * (1.0 if t < 0.72 else sqrt(1.0 - pow((t - 0.72) / 0.28, 2.0)))
		var th := 0.0065 * (1.0 - 0.5 * t)
		rings.append([Vector3(-w * 0.5, y, 0), Vector3(0, y, th), Vector3(w * 0.5, y, 0), Vector3(0, y, -th)])
	for i in range(steps):
		var a: Array = rings[i]
		var b: Array = rings[i + 1]
		for k in range(4):
			var k2 := (k + 1) % 4
			st.add_vertex(a[k]); st.add_vertex(b[k]); st.add_vertex(b[k2])
			st.add_vertex(a[k]); st.add_vertex(b[k2]); st.add_vertex(a[k2])
	st.generate_normals()
	var blade := MeshInstance3D.new()
	blade.mesh = MeshKit.finish(st)
	blade.material_override = steel
	root.add_child(blade)
	# Cross-guard, grip and pommel.
	var guard := MeshInstance3D.new()
	var gm := BoxMesh.new()
	gm.size = Vector3(cross, 0.018, 0.024)
	guard.mesh = gm
	guard.position.y = GRIP * 0.5 + 0.004
	guard.material_override = iron
	root.add_child(guard)
	var grip := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.014
	cm.bottom_radius = 0.016
	cm.height = GRIP
	grip.mesh = cm
	grip.material_override = leather
	root.add_child(grip)
	var pommel := MeshInstance3D.new()
	var pm := SphereMesh.new()
	pm.radius = 0.026
	pm.height = 0.044
	pommel.mesh = pm
	pommel.position.y = -GRIP * 0.5 - 0.018
	pommel.material_override = iron
	root.add_child(pommel)
	return root

## Puts a weapon in a person's right hand (bone RightHand). `grip` is the hand-to-grip transform.
static func GRIP_XFORM() -> Transform3D:
	# The hand bone points from wrist to fingers along +Y; the grip lies across the palm.
	return Transform3D(Basis.from_euler(Vector3(0, 0, deg_to_rad(-90))), Vector3(0.0, 0.07, 0.02))

static func put_in_hand(skel: Skeleton3D, weapon: Node3D, xf: Transform3D = GRIP_XFORM()) -> BoneAttachment3D:
	var att := BoneAttachment3D.new()
	att.bone_name = "RightHand"
	skel.add_child(att)
	weapon.transform = xf
	att.add_child(weapon)
	return att

# ---- the bow: a yew longbow of the north (self bow, D-section limbs, leather grip), and arrows.
const BOW_LENGTH := 1.7
const BOW_BRACE := 0.17          # the string stands this far from the grip when braced
const ARROW_LENGTH := 0.76

## A tapered tube along a list of points (radius per point), for bow limbs and shafts.
static func _tube(pts: Array, radii: Array, sides := 8, flat := 1.0) -> ArrayMesh:
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rings: Array = []
	for i in pts.size():
		var p: Vector3 = pts[i]
		var t: Vector3 = ((pts[mini(i + 1, pts.size() - 1)] as Vector3) - (pts[maxi(i - 1, 0)] as Vector3)).normalized()
		var side := Vector3(1, 0, 0)
		var up := t.cross(side).normalized()
		side = up.cross(t).normalized()
		var ring: Array = []
		for k in sides:
			var a := TAU * k / sides
			ring.append(p + side * cos(a) * float(radii[i]) + up * sin(a) * float(radii[i]) * flat)
		rings.append(ring)
	for i in pts.size() - 1:
		for k in sides:
			var k2 := (k + 1) % sides
			var a: Array = rings[i]
			var b: Array = rings[i + 1]
			st.add_vertex(a[k]); st.add_vertex(b[k]); st.add_vertex(b[k2])
			st.add_vertex(a[k]); st.add_vertex(b[k2]); st.add_vertex(a[k2])
	st.generate_normals()
	return MeshKit.finish(st)

## Where the bow's tips are (bow space: grip at the origin, limbs along Y, the belly toward +Z,
## that is toward the archer; the back bends away, -Z).
static func bow_tip(upper: bool) -> Vector3:
	return Vector3(0, BOW_LENGTH * 0.5 * (1.0 if upper else -1.0), -0.11)

static func bow() -> Node3D:
	var root := Node3D.new()
	root.name = "Bow"
	var yew := _mat(Color(0.55, 0.36, 0.2), 0.0, 0.55)
	var leather := _mat(Color(0.2, 0.13, 0.08), 0.0, 0.85)
	var pts: Array = []
	var radii: Array = []
	var n := 24
	for i in n + 1:
		var s := -1.0 + 2.0 * i / n                 # -1 lower tip .. +1 upper tip
		var y := s * BOW_LENGTH * 0.5
		var z := -0.11 * s * s                      # braced curve: the tips sweep away from the archer
		pts.append(Vector3(0, y, z))
		radii.append(lerpf(0.017, 0.0065, absf(s)))
	var limbs := MeshInstance3D.new()
	limbs.mesh = _tube(pts, radii, 8, 0.8)
	limbs.material_override = yew
	root.add_child(limbs)
	var grip := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.02
	cm.bottom_radius = 0.02
	cm.height = 0.11
	grip.mesh = cm
	grip.material_override = leather
	root.add_child(grip)
	return root

## An arrow along its local -Z (the head forward), nock at the origin.
static func arrow() -> Node3D:
	var root := Node3D.new()
	root.name = "Arrow"
	var wood := _mat(Color(0.62, 0.48, 0.3), 0.0, 0.7)
	var steel := _mat(Color(0.5, 0.5, 0.52), 0.9, 0.35)
	var feather := _mat(Color(0.82, 0.8, 0.74), 0.0, 0.9)
	var shaft := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.004
	cm.bottom_radius = 0.004
	cm.height = ARROW_LENGTH
	cm.radial_segments = 6
	shaft.mesh = cm
	shaft.rotation.x = PI * 0.5
	shaft.position.z = -ARROW_LENGTH * 0.5
	shaft.material_override = wood
	root.add_child(shaft)
	var head := MeshInstance3D.new()
	var hm := CylinderMesh.new()
	hm.top_radius = 0.0
	hm.bottom_radius = 0.009
	hm.height = 0.05
	hm.radial_segments = 4
	head.mesh = hm
	head.rotation.x = -PI * 0.5
	head.position.z = -ARROW_LENGTH - 0.02
	head.material_override = steel
	root.add_child(head)
	for k in 3:
		var f := MeshInstance3D.new()
		var q := QuadMesh.new()
		q.size = Vector2(0.012, 0.1)
		f.mesh = q
		f.material_override = feather
		feather.cull_mode = BaseMaterial3D.CULL_DISABLED
		f.rotation = Vector3(PI * 0.5, 0, TAU * k / 3.0)
		f.position = Vector3(0, 0, -0.08)
		f.translate_object_local(Vector3(0.008, 0, 0))
		root.add_child(f)
	return root

## The bow in the left hand: the grip across the palm, limbs up and down, the belly toward the archer.
static func BOW_XFORM() -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(0, deg_to_rad(90), deg_to_rad(90))), Vector3(0.0, 0.08, 0.02))

static func put_in_left_hand(skel: Skeleton3D, weapon: Node3D, xf: Transform3D = BOW_XFORM()) -> BoneAttachment3D:
	var att := BoneAttachment3D.new()
	att.bone_name = "LeftHand"
	skel.add_child(att)
	weapon.transform = xf
	att.add_child(weapon)
	return att
