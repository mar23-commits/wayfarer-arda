## Puts the night's orcs, wargs and trolls (core/night_bands.gd) into the world when the hero comes near their
## haunts in the dark, and takes them out again when he is far off or the day has come. A troll caught by the sun
## stays where he stands, stone, for as long as the hero is about.
class_name NightTale
extends Node3D

const MODELS := "res://assets/people/orcs.json"
const WOLF_MODEL := "res://assets/creatures/wolf.glb"

var hm: HeightMap
var hero: Hero
var director: FightDirector
var state: QuestState
var sky: SkyRig
var live := {}                  # haunt id -> {foes, night, fire}
var _bodies := {}               # kind -> its line in orcs.json
var _t := 0.0

func setup(heights: HeightMap, the_hero: Hero, fights: FightDirector, quests: QuestState, the_sky: SkyRig) -> void:
	hm = heights
	hero = the_hero
	director = fights
	state = quests
	sky = the_sky
	_bodies = bodies()

static func bodies() -> Dictionary:
	var out := {}
	for one: Dictionary in Townsfolk.read_list(MODELS):
		out[one.foe] = one
	return out

func _process(dt: float) -> void:
	_t -= dt
	if hero == null or _t > 0.0:
		return
	_t = 0.7
	if hero.global_position.y < -200.0:      # (in a house, or under the ground)
		return
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	var dark := NightBands.is_dark(sky.clock.hour)
	var night := NightBands.night_of(state.time)
	for h: Dictionary in NightBands.HAUNTS:
		var d: float = (h.pos as Vector2).distance_to(hp)
		if live.has(h.id):
			_tend(h, d, dark, hp)
		elif dark and d < NightBands.COMES_WITHIN and d > NightBands.NOT_IN_SIGHT and NightBands.abroad(h, night, int(state.flags.get(NightBands.flag(h.id), -99))):
			come(h, night)

## They come to their haunt. (Those who fell there earlier this night lie where they fell.)
func come(h: Dictionary, night: int) -> Array:
	var name_now := NightBands.group(h.id, night)
	var made: Array = director.add_kinds(get_parent(), h.kinds, h.pos, hm, name_now, _bodies, WOLF_MODEL)
	var fire: Node3D = null
	if h.get("fire", false):
		fire = Fire.new()
		fire.burn = INF
		fire.logs = true
		fire.radius = 0.7
		add_child(fire)
		fire.global_position = Vector3(h.pos.x, hm.height(h.pos.x, h.pos.y), h.pos.y)
	live[h.id] = {"foes": made, "night": night, "fire": fire}
	return made

func _tend(h: Dictionary, d: float, dark: bool, hp: Vector2) -> void:
	var l: Dictionary = live[h.id]
	var there: Array = l.foes.filter(func(f: Variant) -> bool: return is_instance_valid(f) and not f.is_queued_for_deletion())
	var up: Array = there.filter(func(f: Node3D) -> bool: return not (f.is_beaten() if f is Wolf else f.is_down()))
	if up.is_empty() and not l.has("cleared"):
		l["cleared"] = true
		state.flags[NightBands.flag(h.id)] = l.night
	# Day comes: those who have not seen the hero slip away under the hills once he is not close by.
	if not dark:
		for f: Node3D in up:
			if not f.alerted and f.ground_pos().distance_to(hp) > 45.0 and not (f is Foe and f.kind == "troll"):
				director.take_off(f)
	if d > NightBands.GOES_BEYOND:
		for f: Node3D in there:
			if f.ground_pos().distance_to(hp) < NightBands.GOES_BEYOND * 0.5:
				return      # (they are after him, or he after them)
		for f: Node3D in there:
			director.take_off(f)
		if l.fire:
			l.fire.queue_free()
		live.erase(h.id)
