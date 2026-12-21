## The one place thatch is made (a rule over the game): warm, weathered brown or new gold, never
## blue-grey (old thatch on Combe and Bree read blue-grey until this); it never shines, whatever
## the sky; and slabs are seen from above and below.
class_name Roofing
extends RefCounted

const OLD := Color(1.05, 0.92, 0.7)      # old thatch, weathered brown
const NEW := Color(1.0, 0.86, 0.55)      # the Shire's newer, golden straw
const REED := Color(0.9, 0.79, 0.6)      # reed thatch out in the marsh, darker with wet

## `triplanar` false for builders that lay their own UVs in metres (the house builder).
static func thatch(tint := OLD, scale := 0.3, triplanar := true) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var p := "res://assets/textures/thatch_roof_angled/thatch_roof_angled"
	m.albedo_texture = load(p + "_diff.jpg")
	m.albedo_color = tint
	m.normal_enabled = true
	m.normal_texture = load(p + "_nor.jpg")
	if triplanar:
		m.uv1_triplanar = true
		m.uv1_world_triplanar = true
		m.uv1_scale = Vector3.ONE * scale
	m.roughness = 1.0
	m.metallic_specular = 0.2
	m.cull_mode = BaseMaterial3D.CULL_DISABLED
	return m

## True when a material follows the thatch rule (the test reads it).
static func is_good_thatch(m: StandardMaterial3D) -> bool:
	var c := m.albedo_color
	return m.roughness >= 1.0 and m.roughness_texture == null and m.metallic_specular <= 0.25 and c.r > c.b + 0.15 and c.g > c.b
