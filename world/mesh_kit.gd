## The one way a built mesh is finished (a rule over every SurfaceTool in world/): it always has
## normals, UVs and tangents. Our stone, wood, thatch and earth are normal-mapped, and a normal map
## drawn on a mesh without tangents comes out as stripes (old stone looked like planks in the wilds
## until this). Normals are generated only where the builder set none; UVs, where none were set,
## are projected from the position along the face's main axis (as the world-space triplanar
## materials see it), so tangents can always be made.
class_name MeshKit
extends RefCounted

static func finish(st: SurfaceTool, into: ArrayMesh = null) -> ArrayMesh:
	var arr := st.commit_to_arrays()
	var verts = arr[Mesh.ARRAY_VERTEX]
	if verts == null or (verts as PackedVector3Array).is_empty():
		return into if into else ArrayMesh.new()
	if arr[Mesh.ARRAY_NORMAL] == null:
		var sn := SurfaceTool.new()
		sn.create_from_arrays(arr)
		sn.generate_normals()
		arr = sn.commit_to_arrays()
	if arr[Mesh.ARRAY_TEX_UV] == null:
		var v: PackedVector3Array = arr[Mesh.ARRAY_VERTEX]
		var n: PackedVector3Array = arr[Mesh.ARRAY_NORMAL]
		var uv := PackedVector2Array()
		uv.resize(v.size())
		for i in v.size():
			uv[i] = box_uv(v[i], n[i])
		arr[Mesh.ARRAY_TEX_UV] = uv
	var st2 := SurfaceTool.new()
	st2.create_from_arrays(arr)
	st2.generate_tangents()
	return st2.commit(into)

## A UV for a point on a face: the point seen along the face's main axis, a metre to a unit.
static func box_uv(p: Vector3, n: Vector3) -> Vector2:
	var a := n.abs()
	if a.y >= a.x and a.y >= a.z:
		return Vector2(p.x, p.z)
	if a.x >= a.z:
		return Vector2(p.z, p.y)
	return Vector2(p.x, p.y)

## True when every surface of the mesh has normals and tangents (the test reads it).
static func is_finished(mesh: Mesh) -> bool:
	for s in mesh.get_surface_count():
		var arr := mesh.surface_get_arrays(s)
		if arr[Mesh.ARRAY_NORMAL] == null or arr[Mesh.ARRAY_TANGENT] == null:
			return false
	return true
