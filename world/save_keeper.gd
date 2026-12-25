## Keeps the hero's journey saved (core/save_game.gd says what a save holds): by itself every few
## minutes, soon after a quest moves on and as the game is left, always at a quiet moment; and by
## hand from the menu. Taking up a save builds the world afresh from it.
class_name SaveKeeper
extends Node

## The save to build the world from ({} for a new tale), and whose journey it is.
static var start := {}
static var journey := ""
## The hero the player has made (core/hero_shape.gd); {} in tales begun before heroes were made.
static var look := {}

var main: Node
var _since := 0.0
var _news := 0.0
var _seen := 0

func setup(the_main: Node) -> void:
	main = the_main
	_seen = _tale_mark()

## Leaves this tale for the first page. The game itself starts anew: two worlds' worth of land would
## not fit in the memory of a small machine, and nothing of the old tale can be left lying about.
static func leave(tree: SceneTree) -> void:
	OS.set_restart_on_exit(true, OS.get_cmdline_args())
	tree.quit()

func _room() -> Inside:
	for r: Inside in [main.story.pony, main.story.barrow, main.homes.room]:
		if r and r.is_in:
			return r
	return null

## Why the game cannot be saved now, or "".
func not_now() -> String:
	var hero: Hero = main.walker
	if hero.fighter.act == Fighter.Act.DOWN or main.fights.any_fighting():
		return "Not with a fight on your heels."
	if main.talk_page.is_open():
		return "Not in the middle of a talk."
	return ""

func data() -> Dictionary:
	var hero: Hero = main.walker
	var room := _room()
	var at := hero.global_position if room == null else room.outside_point()
	if main.deep and main.deep.is_in:      # (a tale taken up again begins at the stair-head)
		at = main.deep.outside_point()
	return {
		"story": SaveGame.story_data(main.story.state),
		"clock": SaveGame.clock_data(main.sky.clock),
		"hero": {"at": [at.x, at.y, at.z], "yaw": hero.yaw if room == null else float(room.house.facing) + PI,
			"zoom": hero.zoom, "health": hero.fighter.health, "breath": hero.fighter.breath,
			"spirit": hero.arts.spirit, "quiver": hero.quiver, "fed": main.herds.fed_left},
		"look": look.duplicate(true),
		"horse": {} if hero.steed == null else {"at": [hero.steed.global_position.x, hero.steed.global_position.z], "facing": hero.steed.facing, "ridden": hero.riding},
		"found": _found(),
		"seen": Marshalls.raw_to_base64(main.hud.seen),
		"mark": [] if main.hud.own_mark == Vector2.INF else [main.hud.own_mark.x, main.hud.own_mark.y],
		"fallen": main.fights.fallen.duplicate(true),
		"taken": main.herds.taken.duplicate(true),
	}

func save(kind: String) -> bool:
	if not_now() != "":
		return false
	_since = 0.0
	_news = 0.0
	return SaveGame.write(data(), journey, kind)

## The hero as the save has them. The land under them may have changed since: never below it.
func put_hero(d: Dictionary) -> void:
	var h: Dictionary = d.hero
	var hero: Hero = main.walker
	var at: Array = h.at
	var ground: float = main.heights.height(float(at[0]), float(at[2]))
	hero.global_position = Vector3(float(at[0]), maxf(float(at[1]), ground) + 0.1, float(at[2]))
	hero.yaw = float(h.get("yaw", 0.0))
	hero.body_yaw = hero.yaw
	hero.zoom = float(h.get("zoom", Hero.DEFAULT_ZOOM))
	hero.fighter.health = clampf(float(h.get("health", 100.0)), 1.0, hero.fighter.health_max)
	hero.fighter.breath = clampf(float(h.get("breath", Fighter.BREATH_MAX)), 0.0, hero.fighter.breath_max)
	hero.arts.spirit = clampf(float(h.get("spirit", Arts.SPIRIT_MAX)), 0.0, hero.arts.spirit_max)
	hero.quiver = int(h.get("quiver", Archery.QUIVER))
	var horse: Dictionary = d.get("horse", {})
	if not horse.is_empty():
		main.give_horse(Vector2(float(horse.at[0]), float(horse.at[1])), float(horse.facing))
		if horse.get("ridden", false):
			hero.get_on(hero.steed)
	main.herds.fed_left = float(h.get("fed", 0.0))
	main.herds.taken = SaveGame.whole(d.get("taken", {}))
	var found: Dictionary = d.get("found", {})
	for id: String in found:
		main.hud.found_ids[id] = Vector2(float(found[id][0]), float(found[id][1]))
	var seen := Marshalls.base64_to_raw(String(d.get("seen", "")))
	if seen.size() == main.hud.seen.size():
		main.hud.seen = seen
	var mark: Array = d.get("mark", [])
	if mark.size() == 2:
		main.hud.own_mark = Vector2(float(mark[0]), float(mark[1]))

func _found() -> Dictionary:
	var out := {}
	for id: String in main.hud.found_ids:
		out[id] = [main.hud.found_ids[id].x, main.hud.found_ids[id].y]
	return out

## Something that moves when the tale does.
func _tale_mark() -> int:
	var s: QuestState = main.story.state
	return hash([s.quests, s.items, s.gold])

func _process(dt: float) -> void:
	_since += dt
	var m := _tale_mark()
	if m != _seen:
		_seen = m
		_news = SaveGame.AFTER_NEWS
	if _news > 0.0:
		_news -= dt
		if _news <= 0.0:
			_since = SaveGame.EVERY
	if _since >= SaveGame.EVERY:
		if not save("auto"):
			_since = SaveGame.EVERY - 5.0      # again in a moment

func _notification(what: int) -> void:
	if what == NOTIFICATION_WM_CLOSE_REQUEST and main:
		save("auto")
