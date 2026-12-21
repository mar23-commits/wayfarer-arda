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

static func sword() -> Node3D:
	var root := Node3D.new()
	root.name = "Sword"
	var steel := _mat(Color(0.72, 0.73, 0.75), 1.0, 0.28)
	var iron := _mat(Color(0.32, 0.31, 0.3), 0.9, 0.45)
	var leather := _mat(Color(0.24, 0.15, 0.09), 0.0, 0.8)
	# Blade: a flat diamond section tapering to a point, built as one mesh.
	var st := SurfaceTool.new()
	st.begin(Mesh.PRIMITIVE_TRIANGLES)
	var base_y := GRIP * 0.5 + 0.012
	var steps := 12
	var rings: Array = []
	for i in range(steps + 1):
		var t := float(i) / steps
		var y := base_y + t * BLADE_LENGTH
		var w := BLADE_WIDTH * (1.0 - 0.35 * t) * (1.0 if t < 0.88 else (1.0 - t) / 0.12)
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
	gm.size = Vector3(0.19, 0.018, 0.024)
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
