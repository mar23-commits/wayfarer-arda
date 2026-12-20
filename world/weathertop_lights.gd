## Weathertop on the night of 3 October and the morning after (core/weathertop.gd): white flashes
## over the crown seen from far off to the west, never close (the hero takes no part in that fight);
## tells the tale when the hill is in view and when the hero comes onto the crown.
class_name WeathertopLights
extends Node3D

var hm: HeightMap
var hero: Node3D
var state: QuestState
var sky: SkyRig
var on_crown_entered: Callable
static var held := false   # pictures only: a flash held at full
var _light: OmniLight3D
var _flare: MeshInstance3D
var _flare_mat: StandardMaterial3D
var _t := 0.0
var _was_on_crown := false

func setup(heights: HeightMap, the_hero: Node3D, quests: QuestState, the_sky: SkyRig) -> void:
	hm = heights
	hero = the_hero
	state = quests
	sky = the_sky
	var c := Weathertop.crown()
	var top := hm.height(c.x, c.y)
	position = Vector3(c.x, top + 12.0, c.y)
	_light = OmniLight3D.new()
	_light.omni_range = 220.0
	_light.light_color = Color(0.86, 0.9, 1.0)
	_light.light_energy = 0.0
	_light.shadow_enabled = false
	add_child(_light)
	# The flare: a soft white glow, big enough to see from two kilometres.
	var q := QuadMesh.new()
	q.size = Vector2(120, 120)
	_flare_mat = StandardMaterial3D.new()
	_flare_mat.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	_flare_mat.billboard_mode = BaseMaterial3D.BILLBOARD_ENABLED
	_flare_mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	_flare_mat.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	_flare_mat.no_depth_test = false
	_flare_mat.albedo_texture = _glow_texture()
	_flare_mat.albedo_color = Color(0.9, 0.93, 1.0, 0.0)
	q.material = _flare_mat
	_flare = MeshInstance3D.new()
	_flare.mesh = q
	_flare.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_flare.visible = false
	add_child(_flare)

static func _glow_texture() -> GradientTexture2D:
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	g.add_point(0.12, Color(1, 1, 1, 0.9))
	g.add_point(0.35, Color(1, 1, 1, 0.25))
	var t := GradientTexture2D.new()
	t.gradient = g
	t.fill = GradientTexture2D.FILL_RADIAL
	t.fill_from = Vector2(0.5, 0.5)
	t.fill_to = Vector2(1.0, 0.5)
	t.width = 128
	t.height = 128
	return t

func _process(dt: float) -> void:
	if hero == null:
		return
	_t += dt
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	var view := Weathertop.in_view(hp)
	if view:
		state.flags["weathertop_in_view"] = true
	else:
		state.flags.erase("weathertop_in_view")
	var hour := sky.clock.hour if sky else 12.0
	var lit := Tale.beat(state) == Tale.LIGHTS and Weathertop.is_night(hour) and view
	var f := (1.0 if held else Weathertop.flash(_t)) if lit else 0.0
	_light.light_energy = f * 40.0
	_flare.visible = f > 0.01
	_flare_mat.albedo_color.a = f
	_flare.scale = Vector3.ONE * (0.7 + f * 0.6)
	var on := Weathertop.on_crown(hp)
	if on and not _was_on_crown and on_crown_entered.is_valid():
		on_crown_entered.call()
	_was_on_crown = on
