## Shows the season (core/season.gd) on the land: the broad trees' leaves (shared materials from
## TreeFactory), the grass's straw, and the Shire's garden flowers. Checks the day now and then.
class_name SeasonRig
extends Node

var sky: SkyRig
var grass: GrassField
var ground: ShaderMaterial   # the terrain's: its grass goes to straw with the blades
var shire: Shire
var _day := -1
var _wet := 0.0

func _process(_dt: float) -> void:
	if sky and ground and absf(sky.wet - _wet) > 0.01:
		_wet = sky.wet
		ground.set_shader_parameter("wet", _wet)
	if sky == null or sky.clock.day_of_year == _day:
		return
	_day = sky.clock.day_of_year
	apply(_day)

func apply(day: int) -> void:
	for kind: int in [TreeFactory.Kind.OAK, TreeFactory.Kind.ASH]:
		var m := TreeFactory.leaf_material(kind)
		m.set_shader_parameter("autumn_amount", Season.leaves_turned(day))
		m.set_shader_parameter("leaf_left", Season.leaves_left(day))
	for h: ShaderMaterial in [TreeFactory.hedge_material(), TreeFactory.hedge_body_material()]:
		h.set_shader_parameter("autumn_amount", Season.leaves_turned(day) * 0.6)
		h.set_shader_parameter("leaf_left", Season.hedge_leaves(day))
	if grass:
		grass.set_dryness(Season.grass_dryness(day))
		grass.set_blooms(Season.blooms(day))
	if ground:
		ground.set_shader_parameter("dryness", Season.grass_dryness(day))
	if shire:
		shire.set_blooms(Season.blooms(day))
