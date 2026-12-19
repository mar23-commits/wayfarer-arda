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
	blade.mesh = st.commit()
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
