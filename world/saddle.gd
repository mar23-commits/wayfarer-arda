## A saddle-cloth, a padded leather saddle and its girth for the horse (world/pony.gd), cut from the
## horse's own back: the same triangles, set out a little and skinned with the same bones, so they bend
## with it at every gait. shaders/saddle.gdshader draws only the part each piece covers.
class_name Saddle
extends RefCounted

## [z back, z front, how far down from the back's top (m), thickness, colour, edge colour, how high the
## saddle's bow and cantle stand, roughness]: metres on the full-grown horse, its head toward +z.
const CLOTH := [-0.36, 0.24, 0.40, 0.012, Color(0.29, 0.1, 0.075), Color(0.62, 0.52, 0.33), 0.0, 1.0]
const SEAT := [-0.25, 0.16, 0.25, 0.026, Color(0.24, 0.135, 0.07), Color(0.13, 0.07, 0.035), 0.075, 0.62]
const GIRTH := [-0.01, 0.07, 1.2, 0.018, Color(0.2, 0.12, 0.065), Color(0.12, 0.07, 0.04), 0.0, 0.75]

## The horse's head on the model at rest: from the poll toward the muzzle, and a corner of its mouth.
const POLL := Vector3(0.0, 1.87, 0.9)
const MUZZLE := Vector3(0.0, 1.5, 1.17)
const MOUTH := Vector3(0.05, 1.56, 1.09)

static var _cut: ArrayMesh
static var _head: ArrayMesh

## From the model's own metres to the skeleton's.
static func to_skeleton(skel: Skeleton3D) -> Transform3D:
	var t := Transform3D()
	var n: Node = skel
	while n and not n is Pony and n.name != "pony":
		if n.get_parent() is Pony:
			break
		t = (n as Node3D).transform * t
		n = n.get_parent()
	return t.affine_inverse()

## Puts saddle, cloth and headstall on this horse, the cloth in this colour.
static func put_on(horse: Pony, cloth: Color = CLOTH[4], bound: Color = CLOTH[5]) -> void:
	if horse._model == null:      # (not in the world yet)
		horse.ready.connect(func() -> void: put_on(horse, cloth, bound))
		return
	var body: MeshInstance3D = horse._model.find_children("*", "MeshInstance3D", true, false)[0]
	if _cut == null:
		_cut = _cut_from(body.mesh, func(p: Vector3) -> bool: return p.z > -0.46 and p.z < 0.34 and p.y > 0.7 and p.y < 1.56,
				func(p: Vector3) -> Vector2: return Vector2(p.z, 1.43 - p.y))
		var way := (MUZZLE - POLL).normalized()
		var across := Vector3(0.0, -way.z, way.y) * -1.0
		_head = _cut_from(body.mesh, func(p: Vector3) -> bool: return (p - POLL).dot(way) > -0.12 and p.z > 0.72 and p.y > 1.3,
				func(p: Vector3) -> Vector2: return Vector2((p - POLL).dot(way), (p - POLL).dot(across)))
	var stall := MeshInstance3D.new()
	stall.name = "Headstall"
	stall.mesh = _head
	stall.skin = body.skin
	var lm := ShaderMaterial.new()
	lm.shader = load("res://shaders/bridle.gdshader")
	stall.material_override = lm
	body.get_parent().add_child(stall)
	stall.transform = body.transform
	stall.skeleton = body.skeleton
	for one: Array in [CLOTH, GIRTH, SEAT]:
		var mi := MeshInstance3D.new()
		mi.name = "Saddle"
		mi.mesh = _cut
		mi.skin = body.skin
		var m := ShaderMaterial.new()
		m.shader = load("res://shaders/saddle.gdshader")
		m.set_shader_parameter("back", one[0])
		m.set_shader_parameter("front", one[1])
		m.set_shader_parameter("down", one[2])
		m.set_shader_parameter("thick", one[3])
		m.set_shader_parameter("colour", cloth if one == CLOTH else one[4])
		m.set_shader_parameter("hem", bound if one == CLOTH else one[5])
		m.set_shader_parameter("rise", one[6])
		m.set_shader_parameter("rough", one[7])
		m.set_shader_parameter("weave", load("res://assets/textures/poly_wool_herringbone/poly_wool_herringbone_nor.jpg" if one == CLOTH else "res://assets/textures/brown_leather/brown_leather_nor.jpg"))
		mi.material_override = m
		body.get_parent().add_child(mi)
		mi.transform = body.transform
		mi.skeleton = body.skeleton

## The horse's own triangles where `inside` holds at every corner, with `place` of each point in UV2.
static func _cut_from(mesh: Mesh, inside: Callable, place: Callable) -> ArrayMesh:
	var a := mesh.surface_get_arrays(0)
	var v: PackedVector3Array = a[Mesh.ARRAY_VERTEX]
	var index: PackedInt32Array = a[Mesh.ARRAY_INDEX]
	var here := PackedByteArray()
	here.resize(v.size())
	var uv := PackedVector2Array()
	uv.resize(v.size())
	for i in v.size():
		if inside.call(v[i]):
			here[i] = 1
			uv[i] = place.call(v[i])
	var keep := PackedInt32Array()
	for t in range(0, index.size(), 3):
		if here[index[t]] and here[index[t + 1]] and here[index[t + 2]]:
			keep.append_array(index.slice(t, t + 3))
	a[Mesh.ARRAY_INDEX] = keep
	a[Mesh.ARRAY_TEX_UV2] = uv
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, a, [], {}, mesh.surface_get_format(0) & Mesh.ARRAY_FLAG_USE_8_BONE_WEIGHTS)
	return out
