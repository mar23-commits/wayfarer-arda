## A baked grid of heights covering the whole land (RES_X by RES_Z samples), loaded from world/data.
## Pure data, no nodes. Bilinear lookups for anything that needs the ground height at runtime.
class_name HeightMap
extends RefCounted

const SPACING := 2.0            # metres between samples
const RES_X := int(WorldLayout.EXTENT.x / SPACING) + 1
const RES_Z := int(WorldLayout.EXTENT.y / SPACING) + 1

var data := PackedFloat32Array()

static func path_heights() -> String:
	return "res://world/data/height.f32"

func load_baked() -> bool:
	var f := FileAccess.open(path_heights(), FileAccess.READ)
	if f == null:
		return false
	var bytes := f.get_buffer(f.get_length())
	data = bytes.to_float32_array()
	return data.size() == RES_X * RES_Z

func save_baked(path: String) -> void:
	var f := FileAccess.open(path, FileAccess.WRITE)
	f.store_buffer(data.to_byte_array())

static func world_to_grid(x: float, z: float) -> Vector2:
	return Vector2((x - WorldLayout.MIN.x) / SPACING, (z - WorldLayout.MIN.y) / SPACING)

static func grid_to_world(i: int, j: int) -> Vector2:
	return Vector2(i * SPACING + WorldLayout.MIN.x, j * SPACING + WorldLayout.MIN.y)

func at(i: int, j: int) -> float:
	i = clampi(i, 0, RES_X - 1)
	j = clampi(j, 0, RES_Z - 1)
	return data[j * RES_X + i]

func height(x: float, z: float) -> float:
	var g := world_to_grid(x, z)
	var i := int(floor(g.x))
	var j := int(floor(g.y))
	var fx := g.x - i
	var fz := g.y - j
	var a := lerpf(at(i, j), at(i + 1, j), fx)
	var b := lerpf(at(i, j + 1), at(i + 1, j + 1), fx)
	return lerpf(a, b, fz)

func normal(x: float, z: float) -> Vector3:
	var e := SPACING
	return Vector3(height(x - e, z) - height(x + e, z), 2.0 * e, height(x, z - e) - height(x, z + e)).normalized()
