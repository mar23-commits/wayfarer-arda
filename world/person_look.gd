## Turns the materials of a MakeHuman person (as exported by tools/people/make_person.py) into
## good game materials. One rule per kind of material, chosen by the material's name, so every
## person gets the same fixes: skin scatters light, hair and lashes have soft cut-out edges and
## cast shadows, and clothes take the person's own colours.
class_name PersonLook
extends RefCounted

const PORES := preload("res://assets/people/skin_pores_nor.png")

## Kinds of material a person is made of, by name. Any material not matched here is an error
## (tests check every person model against this list).
static func kind_of(material_name: String) -> String:
	var n := material_name.to_lower()
	if n.begins_with("garment_"):
		return "cloth"
	if n.ends_with(".body"):
		return "skin"
	if n.contains("eyebrow") or n.contains("eyelash"):
		return "lashes"
	if n.contains("low-poly") or n.contains("high-poly") or n.contains("eye"):
		return "eyes"
	if n.contains("teeth") or n.contains("tongue"):
		return "teeth"
	if n.contains("hair") or n.contains("short") or n.contains("long") or n.contains("bob") or n.contains("ponytail") or n.contains("braid") or n.contains("afro"):
		return "hair"
	return ""

## Which garment a cloth material is ("garment_tunic" -> "tunic").
static func garment_of(material_name: String) -> String:
	return material_name.to_lower().trim_prefix("garment_")

## Returns a fixed copy of `m`. `tints` maps garment name -> Color that multiplies its fabric.
static func fix(m: BaseMaterial3D, tints: Dictionary) -> BaseMaterial3D:
	var out := m.duplicate() as BaseMaterial3D
	out.metallic = 0.0
	out.metallic_specular = 0.5
	match kind_of(m.resource_name):
		"skin":
			out.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			out.cull_mode = BaseMaterial3D.CULL_BACK
			# The roughness picture (tools/people/skin_detail.py) holds the real values: oily
			# forehead and nose, wet lips; the value only scales it.
			out.roughness = 1.0 if out.roughness_texture else 0.58
			# Pores and the fine net of furrows, tiled through the second UV set (make_pores.py).
			out.detail_enabled = true
			out.detail_uv_layer = BaseMaterial3D.DETAIL_UV_2
			out.detail_normal = PORES
			out.detail_blend_mode = BaseMaterial3D.BLEND_MODE_MUL   # no detail colour: white, so the skin keeps its own
			out.subsurf_scatter_enabled = true
			out.subsurf_scatter_skin_mode = true
			out.subsurf_scatter_strength = 0.35
		"hair":
			out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			out.cull_mode = BaseMaterial3D.CULL_DISABLED
			out.roughness = 0.62
			out.specular_mode = BaseMaterial3D.SPECULAR_SCHLICK_GGX
			# Strands: a highlight stretched along the hair, light shining through thin edges,
			# and a soft sheen at grazing angles.
			out.anisotropy_enabled = true
			out.anisotropy = 0.55
			out.backlight_enabled = true
			out.backlight = Color(0.22, 0.17, 0.12)
			out.rim_enabled = true
			out.rim = 0.2
			out.rim_tint = 0.7
			out.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS_ANISOTROPIC
			if tints.has("hair"):
				_tint_hair(out, tints["hair"])
		"lashes":
			out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			out.cull_mode = BaseMaterial3D.CULL_DISABLED
			out.roughness = 0.7
			if tints.has("hair") and m.resource_name.to_lower().contains("eyebrow"):
				_tint_hair(out, tints["hair"])
		"eyes":
			# The high-poly eyes have a clear cornea over the iris, see-through in the picture.
			out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
			out.alpha_scissor_threshold = 0.5
			# A wet eye: a sharp clear-coat highlight over the iris.
			out.roughness = 0.25
			out.clearcoat_enabled = true
			out.clearcoat = 1.0
			out.clearcoat_roughness = 0.02
		"teeth":
			out.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			out.roughness = 0.3
		"cloth":
			out.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			out.cull_mode = BaseMaterial3D.CULL_DISABLED
			out.roughness = 1.0
			var g := garment_of(m.resource_name)
			if tints.has(g):
				out.albedo_color = tints[g]
	return out

## Applies `fix` to every surface of every mesh under `root`. Returns names it did not know.
static func apply(root: Node, tints: Dictionary) -> PackedStringArray:
	var unknown := PackedStringArray()
	for mi: MeshInstance3D in root.find_children("*", "MeshInstance3D", true, false):
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON
		for s in mi.mesh.get_surface_count():
			var m := mi.get_active_material(s) as BaseMaterial3D
			if m == null:
				continue
			if kind_of(m.resource_name) == "":
				unknown.append(m.resource_name)
				continue
			mi.set_surface_override_material(s, fix(m, tints))
	return unknown

## Hair colour. A plain tint multiplies the hair picture, which is brown, so a "grey" tint (equal
## channels above 1) cannot lighten it: grey hair gets a greyed, lightened copy of the picture.
static func _tint_hair(m: BaseMaterial3D, c: Color) -> void:
	if is_grey(c) and m.albedo_texture:
		m.albedo_texture = greyed(m.albedo_texture)
		m.albedo_color = Color(1, 1, 1, c.a)
	else:
		m.albedo_color = c

static func is_grey(c: Color) -> bool:
	return c.r > 1.05 and absf(c.r - c.g) < 0.05 and absf(c.g - c.b) < 0.05

static var _greyed_cache := {}

## A grey copy of a hair picture: no colour, lighter, a little less contrast (white-grey strands).
static func greyed(tex: Texture2D) -> Texture2D:
	var key := tex.get_rid()
	if _greyed_cache.has(key):
		return _greyed_cache[key]
	var img := tex.get_image()
	if img == null:
		return tex
	img = img.duplicate()
	if img.is_compressed():
		img.decompress()
	img.clear_mipmaps()
	img.adjust_bcs(1.9, 0.8, 0.0)
	img.generate_mipmaps()
	var out := ImageTexture.create_from_image(img)
	_greyed_cache[key] = out
	return out
