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
	if n.begins_with("metal_"):
		return "metal"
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
	return material_name.to_lower().trim_prefix("garment_").get_slice("~", 0)

## Pictures are shared, not carried by each model (tools/people/make_person.py names them after
## "~"): a garment's fabric from assets/textures/<fabric>/, anything else from assets/people/shared/.
static var _tex_cache := {}

static func _tex(path: String) -> Texture2D:
	if not _tex_cache.has(path):
		_tex_cache[path] = load(path) if ResourceLoader.exists(path) else null
	return _tex_cache[path]

static func fabric(name: String, map: String) -> Texture2D:
	return _tex("res://assets/textures/%s/%s_%s.jpg" % [name, name, map])

static func shared(stem: String) -> Texture2D:
	return _tex("res://assets/people/shared/%s.png" % stem)

static func _lay_pictures(out: BaseMaterial3D, material_name: String, kind: String) -> void:
	var bits := material_name.split("~")
	if bits.size() < 2:
		return
	if kind == "cloth":
		if not (bits.size() > 2 and bits[2] == "plain"):
			out.albedo_texture = fabric(bits[1], "diff")
		out.normal_enabled = true
		out.normal_texture = fabric(bits[1], "nor")
		out.roughness_texture = fabric(bits[1], "rough")
	elif kind != "skin":
		out.albedo_texture = shared(bits[1])

## Returns a fixed copy of `m`. `tints` maps garment name -> Color that multiplies its fabric.
## `tints.armour` (gear_look.gd's STUFFS) makes the tunic of other stuff.
static func fix(m: BaseMaterial3D, tints: Dictionary) -> BaseMaterial3D:
	var out := m.duplicate() as BaseMaterial3D
	out.metallic = 0.0
	out.metallic_specular = 0.5
	_lay_pictures(out, m.resource_name, kind_of(m.resource_name))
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
			if tints.has("skin"):      # (orcs and trolls: no Man's colour)
				out.albedo_color = tints.skin
			out.subsurf_scatter_enabled = true
			out.subsurf_scatter_skin_mode = true
			out.subsurf_scatter_strength = 0.22   # more washes the face's own shape away
		"hair":
			out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_DEPTH_PRE_PASS
			if m.resource_name.to_lower().begins_with("hair_cards"):
				# Hundreds of crossing cards: cut out sharply (no sorting), edges smoothed by MSAA.
				out.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA_SCISSOR
				out.alpha_scissor_threshold = 0.35
				out.alpha_antialiasing_mode = BaseMaterial3D.ALPHA_ANTIALIASING_ALPHA_TO_COVERAGE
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
			# The lids and lashes shade the eye; without that the whites shine and everyone stares.
			out.albedo_color = Color(0.74, 0.71, 0.69)
		"teeth":
			out.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			out.roughness = 0.3
		"metal":
			# Iron fittings: dark, worn, with a soft shine.
			out.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			out.metallic = 0.9
			out.roughness = 0.45
			out.albedo_color = tints.get("metal", Color(0.42, 0.4, 0.37))
		"cloth":
			out.transparency = BaseMaterial3D.TRANSPARENCY_DISABLED
			out.cull_mode = BaseMaterial3D.CULL_DISABLED
			out.roughness = 1.0
			var g := garment_of(m.resource_name)
			if g == "cloak":      # let out a little: a sleeve or robe moving under it showed through in patches
				out.grow = true
				out.grow_amount = 0.018
			if tints.has(g):
				out.albedo_color = tints[g]
			elif g == "trim" and tints.has("tunic"):
				out.albedo_color = (tints["tunic"] as Color).darkened(0.25)   # hems and edges without a colour of their own
			if g == "tunic" and tints.has("armour"):
				var a: Dictionary = tints.armour
				out.albedo_texture = fabric(a.stuff, "diff")
				out.normal_texture = fabric(a.stuff, "nor")
				out.roughness_texture = fabric(a.stuff, "rough")
				out.metallic = a.metal
				out.albedo_color = a.colour
				out.uv1_scale = m.uv1_scale * float(a.size)
				out.normal_scale = a.get("bumps", 1.0)
			if g == "beard":
				out.albedo_color = under_beard(out.albedo_color)
	return out

## A person's own colours from the people lists (story, townsfolk, brigands), or {} if not listed.
static func tints_of(who: String) -> Dictionary:
	for list in ["story", "townsfolk", "brigands"]:
		var data = JSON.parse_string(FileAccess.get_file_as_string("res://assets/people/%s.json" % list))
		var entries: Array = data.values() if data is Dictionary else data
		for e: Dictionary in entries:
			if e.get("name", "") == who:
				var out := {}
				for k in e.tints:
					var c: Array = e.tints[k]
					out[k] = Color(c[0], c[1], c[2])
				return out
	return {}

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

## The solid shape under a beard's strands: the shade between the hairs, so darker than they are.
## Strands are the hair picture's brown (STRAND) times the tint, or greyed when the tint is grey.
const STRAND := Color(0.42, 0.31, 0.22)
static func under_beard(c: Color) -> Color:
	if absf(c.r - c.g) < 0.05 and absf(c.g - c.b) < 0.05 and c.r > 0.7:   # grey and white beards
		return Color(0.4, 0.4, 0.4)
	return Color(c.r * STRAND.r, c.g * STRAND.g, c.b * STRAND.b) * 0.5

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
