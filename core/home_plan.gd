## The insides of the houses and hobbit-holes of the towns, villages and farms: any door with folk
## behind it opens (the decision for all buildings: a door into a separate inside, core/inside_plan.gd).
## Each home's room, furniture and places to sit and stand are worked out from the home itself: as
## wide as the house, lower for hobbits, vaulted for a hole, and furnished by its own seed, so a
## home is always the same when one comes back. Pure data, no nodes; built by world/inside.gd.
class_name HomePlan
extends RefCounted

const BARRED_FROM := 22.0      # by night the door is barred and the house asleep
const BARRED_TO := 6.0
const INN_BARRED_FROM := 24.0  # an inn keeps later hours
const WIDE := Vector2(5.8, 8.6)     # a Man's room, least and most (m)
const DEEP := Vector2(5.0, 6.4)

static func barred(hour: float) -> bool:
	return hour >= BARRED_FROM or hour < BARRED_TO

static func inn_barred(hour: float) -> bool:
	return hour >= INN_BARRED_FROM or hour < BARRED_TO

## Whether the Chief's Men have shut the Shire's inns (they stood empty when the four came home).
static func inns_shut(beat: int) -> bool:
	return beat >= Tale.HOMECOMING and beat < Tale.NEW_ROW

## The taproom is empty in the year of the Chief's Rules.
static func inns_empty(beat: int) -> bool:
	return beat >= Tale.RULES and beat < Tale.NEW_ROW

## The room of home `h` (as DayPlan bakes them: door, facing, floor, size, hobbit, hole).
static func plan(h: Dictionary) -> Dictionary:
	if h.has("inn"):
		return common_room(h)
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i((h.door as Vector2) * 10.0))
	var hole: bool = h.get("hole", false)
	var small: bool = h.get("hobbit", false)
	var size: Vector2 = h.size
	var w := clampf(size.x - 0.9, WIDE.x, WIDE.y)
	var d := clampf(size.y - 0.8, DEEP.x, DEEP.y)
	var high := 2.75
	if small:
		w = clampf(size.x - 0.9, 5.4, 7.2)
		d = clampf(size.y - 0.8, 4.8, 5.8)
		high = 2.3
	if hole:
		w = clampf(size.x, 5.6, 6.6)
		d = 6.4
		high = 2.6
	var hw := w * 0.5
	var hd := d * 0.5
	var k := 0.86 if small else 1.0         # hobbits' furniture is lower and smaller
	var door := 0.0 if hole else -0.2 * w
	var things: Array = []
	var seats: Array = []
	var put := func(kind: String, at: Vector2, wide: float, deep: float, tall: float, turn := 0.0, more := {}) -> Dictionary:
		var across := absf(sin(turn)) > 0.7      # (turned a quarter round, it takes up the room the other way)
		var t := {"kind": kind, "at": at, "size": Vector3(deep if across else wide, tall, wide if across else deep), "turn": turn}
		t.merge(more, true)
		things.append(t)
		return t
	# The hearth in the gable wall, a pot over the fire, and someone's own seat beside it.
	var hz := -0.35
	put.call("hearth", Vector2(hw - 0.4, hz), 1.9 * k, 0.8, 2.0, -PI * 0.5, {"pot": true})
	var fire := Vector2(hw - 0.5, hz)
	var chair := Vector2(hw - 0.58, hz + 0.95 * k + 0.45)
	var chair_kind: String = ["rocking_chair", "stool", "chair"][rng.randi() % 3]
	if chair_kind == "stool":
		put.call("stool", chair, 0.4 * k, 0.4 * k, 0.45 * k, 0.6, {"round": true})
	else:
		put.call(chair_kind, chair, 0.62 * k, 0.62 * k, 1.0 * k, -2.7, {"round": true})
	seats.append({"at": chair, "facing": -2.7, "seat": 0.42 * k, "do": "sit_pipe" if rng.randf() < 0.5 else "sit"})
	seats.append({"at": Vector2(hw - 1.25, hz - 0.1), "facing": PI * 0.5, "do": "stir"})
	# The table, laid, with a bench or stools at either side.
	var long := (1.7 if w > 6.2 else 1.45) * k
	var tz := hd - 1.1 - 1.55 * k if hole else 0.15
	var table := Vector2(minf(hw - 0.8 - 1.1 - long * 0.5, 0.75 if hole else 9.0), tz)
	if hole:
		table = Vector2(-hw + 0.55 + long * 0.5 + 0.2, 0.55)
	put.call("table", table, long, 0.85 * k, 0.76 * k, 0.0, {"laid": rng.randi()})
	for side: float in [-1.0, 1.0]:
		var bz := table.y + side * (0.425 * k + 0.28)
		if rng.randf() < 0.6:
			put.call("bench", Vector2(table.x, bz), long * 0.92, 0.32, 0.45 * k)
			for e: float in [-0.25, 0.25]:
				seats.append({"at": Vector2(table.x + long * e, bz), "facing": PI if side > 0.0 else 0.0, "seat": 0.45 * k, "do": ["sit_talk", "sit_drink"][rng.randi() % 2]})
		else:
			for e: float in [-0.26, 0.26]:
				put.call("stool", Vector2(table.x + long * e, bz), 0.38 * k, 0.38 * k, 0.45 * k, rng.randf() * TAU, {"round": true})
				seats.append({"at": Vector2(table.x + long * e, bz), "facing": PI if side > 0.0 else 0.0, "seat": 0.45 * k, "do": ["sit_drink", "sit_talk"][rng.randi() % 2]})
	# Beds along the back, the heads to the wall, and a chest at the foot or beside.
	var bed_w := 1.05 * k
	var bx := -hw + 0.18 + bed_w * 0.5
	var well_off := (size.x * size.y > 74.0 or hole) and rng.randf() < 0.4
	put.call("great_bed" if well_off else "bed", Vector2(bx + (0.18 if well_off else 0.0), -hd + 0.08 + 1.0 * k), 1.4 * k if well_off else bed_w, 2.0 * k, 1.0, 0.0, {"dye": rng.randi() % 6})
	var x := bx + (0.92 if well_off else 0.6) * k + 0.05
	if w > 6.6 and rng.randf() < 0.6:
		put.call("bed", Vector2(x + 0.55 + bed_w * 0.5, -hd + 0.08 + 0.95 * k), bed_w * 0.94, 1.9 * k, 0.9, 0.0, {"dye": rng.randi() % 6})
		x += 0.55 + bed_w
	else:
		put.call("chest", Vector2(x + 0.42, -hd + 0.32), 0.76, 0.42, 0.42)
		x += 0.85
	# What stands along the rest of the back wall: a dresser, a press, shelves; a wheel, a bench of tools, books.
	var right := hw - 0.15
	var wants: Array = [["dresser", 0.95 * k, 0.6, minf(2.05 * k, high - 0.35)], ["cupboard", 1.05 * k, 0.52, 1.05 * k], ["spinning_wheel", 0.55, 1.0, 1.0], ["bookcase", 1.0, 0.4, 1.6 * k], ["commode", 0.95 * k, 0.48, 0.98 * k], ["workbench", 1.3, 0.6, 0.8 * k], ["cradle", 0.55, 0.85, 0.6]]
	var first: Array = wants.pop_at(rng.randi() % 2)
	for i in range(wants.size() - 1, 0, -1):      # (shuffled by its own seed)
		var j := rng.randi() % (i + 1)
		var was: Array = wants[i]
		wants[i] = wants[j]
		wants[j] = was
	wants.push_front(first)
	x += 0.12
	for t: Array in wants:
		if x + float(t[1]) > right:
			continue
		var z := -hd + 0.04 + float(t[2]) * 0.5
		if hole and absf(x + float(t[1]) * 0.5) > hw - 1.0 and float(t[3]) > 1.3:
			continue
		put.call(t[0], Vector2(x + float(t[1]) * 0.5, z), t[1], t[2], t[3], 0.0, {"laid": rng.randi()})
		if t[0] == "spinning_wheel" and z + 1.2 < hz - 0.9:
			pass
		x += float(t[1]) + 0.14
	# By the door: a barrel, a bucket, a sack of meal, and the broom leaning in its corner.
	var near := hd - 0.42
	put.call("barrel", Vector2(hw - 0.42, near), 0.62 * k, 0.62 * k, 0.84 * k, 0.0, {"round": true})
	put.call("bucket", Vector2(hw - 1.02, near + 0.08), 0.32, 0.32, 0.34, rng.randf() * TAU, {"round": true})
	if door - 0.75 + hw > 0.95:
		put.call("sacks" if rng.randf() < 0.6 else "wood_pile", Vector2(-hw + 0.45, near), 0.75, 0.6, 0.62)
	put.call("broom", Vector2(door + 0.95, hd - 0.1), 0.2, 0.12, 1.4 * k)
	# Along the wall by the bed: a settle, or a second table with baskets where there is room.
	var from := -hd + 2.0 * k + 0.5
	if not hole and near - 0.45 - from > 1.3 and door - 0.55 + hw > 1.0:
		put.call("settle", Vector2(-hw + 0.3, (from + near - 0.45) * 0.5), 1.2 * k, 0.48, 0.86 * k, PI * 0.5)
	# Standing about, for those who do not sit.
	seats.append({"at": Vector2(door + 0.2, hd - 2.1) if not hole else Vector2(0.9, -0.9), "facing": 0.4, "do": "folded"})
	var windows: Array = []
	var win_w := 0.8 if small else 0.9
	if hole:
		windows = [Vector2(-2.15 if hw > 2.75 else -2.05, 1.4), Vector2(2.15 if hw > 2.75 else 2.05, 1.4)]
	else:
		for wx: float in [door - 1.35, door + 1.55, door + 3.3, door + 5.0]:
			if absf(wx) + win_w * 0.5 < hw - 0.3:
				windows.append(Vector2(wx, 1.45 if not small else 1.3))
	return {
		"name": "the hole" if hole else "the house", "style": "hole" if hole else "home", "small": small, "seed": rng.randi(),
		"size": Vector3(w, high, d), "door": Vector2(door, hd), "door_size": Vector2(1.0, 1.8) if small else Vector2(1.1, 2.05),
		"arrive": Vector2(door, hd - 1.0), "things": things, "fire": fire, "fire_facing": -PI * 0.5,
		"lamps": [table], "windows": windows, "window_size": Vector2(win_w, 0.8 if small else 0.95),
		"rug": [Vector2(minf(hw - 1.9, table.x + 0.2), hz if not hole else -0.9), Vector2(1.5, 2.1) * k, rng.randi() % 6],
		"seats": seats, "people": {},
	}

## The common room of an inn or alehouse: the hearth in the back wall with a settle by it, the bar
## along the right with its keeper behind and the barrels and mugs at hand, and tables with benches.
static func common_room(h: Dictionary) -> Dictionary:
	var rng := RandomNumberGenerator.new()
	rng.seed = hash(Vector2i((h.door as Vector2) * 10.0))
	var small: bool = h.get("hobbit", false)
	var k := 0.86 if small else 1.0
	var w := clampf(h.size.x - 1.0, 10.6, 14.0)
	var d := clampf(h.size.y - 0.7, 7.0, 8.6)
	var high := 2.5 if small else 2.9
	var hw := w * 0.5
	var hd := d * 0.5
	var things: Array = []
	var seats: Array = []
	var bar_x := hw - 2.0
	var bar_long := d * 0.52
	var bar_z := -0.35
	var door := bar_x - 2.1
	var hearth := Vector2(-hw * 0.36, -hd + 0.45)
	things.append({"kind": "hearth", "at": hearth, "size": Vector3(2.7 if not small else 2.4, 2.1, 0.9), "pot": true})
	things.append({"kind": "bar", "at": Vector2(bar_x, bar_z), "size": Vector3(0.65, 0.8 if small else 1.08, bar_long)})
	for z: float in [bar_z - 1.0, bar_z + 0.55]:
		things.append({"kind": "bookcase", "at": Vector2(hw - 0.26, z), "size": Vector3(0.42, 1.95 * k, 1.4), "turn": -PI * 0.5, "laid": rng.randi()})
	for at: Vector2 in [Vector2(hw - 0.48, -hd + 0.5), Vector2(hw - 1.35, -hd + 0.5), Vector2(hw - 0.48, hd - 0.5)]:
		things.append({"kind": "barrel", "at": at, "size": Vector3(0.78, 1.0, 0.78) * k})
	var lamps: Array = [Vector2(bar_x, bar_z)]
	var long := 1.8 * k
	var table := func(at: Vector2) -> void:
		things.append({"kind": "table", "at": at, "size": Vector3(long, 0.78 * k, 0.88 * k), "laid": rng.randi() % 1000 + 10})
		for side: float in [1.0, -1.0]:
			var bz := at.y + side * (0.44 * k + 0.34)
			things.append({"kind": "bench", "at": Vector2(at.x, bz), "size": Vector3(long * 0.96, 0.45 * k, 0.33)})
			for e: float in [-0.25, 0.24]:
				seats.append({"at": Vector2(at.x + long * e, bz), "facing": PI if side > 0.0 else 0.0, "seat": 0.45 * k, "do": ["sit_drink", "sit_talk", "sit_drink", "sit_pipe"][rng.randi() % 4]})
		lamps.append(at)
	# The front row, from the left wall to the way in from the door; and one table by the fire.
	var from := -hw + 0.45
	var room := door - 0.95 - from
	var n := maxi(1, int((room + 0.6) / (long + 0.6)))
	for i in n:
		table.call(Vector2(from + long * 0.5 + i * (room - long) / maxf(1.0, n - 1.0) if n > 1 else from + room * 0.5, hd - 0.44 * k - 0.95))
	table.call(Vector2(minf(door - 0.2, bar_x - 1.35 - long * 0.5), -hd + 0.44 * k + 1.0))
	# A settle by the fire, and an old one's own chair across from it.
	things.append({"kind": "settle", "at": Vector2(-hw + 0.32, -hd + 1.75), "size": Vector3(0.48, 0.9 * k, 1.3 * k), "turn": PI * 0.5})
	var chair := Vector2(hearth.x - 1.35 * k - 0.45, -hd + 1.0)
	if chair.x > -hw + 1.0:
		things.append({"kind": "rocking_chair", "at": chair, "size": Vector3(0.62, 1.0, 0.62) * k, "turn": 0.75, "round": true})
		seats.append({"at": chair, "facing": 0.75, "seat": 0.42 * k, "do": "sit_pipe"})
	for z: float in [bar_z + bar_long * 0.3, bar_z - bar_long * 0.08]:
		seats.append({"at": Vector2(bar_x - 0.85, z), "facing": PI * 0.5, "do": "folded"})
	# They come in by twos and sit about the room, not all along one bench.
	var spread: Array = []
	for step in 3:
		for i in seats.size():
			if i % 3 == step:
				spread.append(seats[i])
	var windows: Array = []
	var x := -hw + 1.3
	while x < hw - 0.9:
		if absf(x - door) > 1.3:
			windows.append(Vector2(x, 1.3 if small else 1.5))
		x += 1.75
	return {
		"name": h.inn, "style": "inn", "small": small, "seed": rng.randi(),
		"size": Vector3(w, high, d), "door": Vector2(door, hd), "door_size": Vector2(1.15, 1.85) if small else Vector2(1.25, 2.1),
		"arrive": Vector2(door, hd - 1.0), "things": things, "fire": hearth + Vector2(0.0, 0.3),
		"lamps": lamps, "windows": windows, "window_size": Vector2(0.95, 0.85 if small else 1.0),
		"rug": [Vector2(hearth.x + 0.1, -hd + 2.0), Vector2(2.3, 1.4), rng.randi() % 6],
		"seats": spread, "keeper": {"at": Vector2(bar_x + 0.78, bar_z + 0.1), "facing": -PI * 0.5}, "people": {},
	}
