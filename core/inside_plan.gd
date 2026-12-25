## The insides of buildings (decision: entered by a door into a separate inside, Skyrim's way).
## Pure data, no nodes: the room, its furniture and where people stand, in the room's own space
## (floor centre at the origin, +Z toward the door, as a house's front is +Z). The world builds it
## from this (world/inside.gd), deep under the house it belongs to.
class_name InsidePlan
extends RefCounted

## How far below the land insides are built. The land never goes this low.
const DEPTH := -600.0
## Room for a person to pass between things (a body's half width plus a little).
const PASS := 0.4

## The common room of the Prancing Pony: long and low, beams overhead, a great hearth on the
## back wall, the bar along the right, tables and benches, and a dim corner by the fire.
static func pony() -> Dictionary:
	var w := 16.0
	var d := 11.0
	var things: Array = [
		# kind, centre (x, z), size (x, y, z)
		{"kind": "hearth", "at": Vector2(-3.0, -5.05), "size": Vector3(3.0, 2.2, 0.9)},
		{"kind": "bar", "at": Vector2(4.6, -0.6), "size": Vector3(0.7, 1.1, 5.6)},
		{"kind": "barrel", "at": Vector2(7.4, -4.6), "size": Vector3(0.8, 1.0, 0.8)},
		{"kind": "barrel", "at": Vector2(7.4, -3.6), "size": Vector3(0.8, 1.0, 0.8)},
		{"kind": "barrel", "at": Vector2(7.4, 2.8), "size": Vector3(0.8, 1.0, 0.8)},
		{"kind": "bookcase", "at": Vector2(7.72, -1.4), "size": Vector3(0.45, 2.0, 1.4), "turn": -PI * 0.5, "laid": 3},
		{"kind": "bookcase", "at": Vector2(7.72, 0.2), "size": Vector3(0.45, 2.0, 1.4), "turn": -PI * 0.5, "laid": 8},
		{"kind": "table", "at": Vector2(-4.6, 2.4), "size": Vector3(2.0, 0.78, 0.9), "laid": 11},
		{"kind": "bench", "at": Vector2(-4.6, 3.35), "size": Vector3(2.0, 0.45, 0.35)},
		{"kind": "bench", "at": Vector2(-4.6, 1.45), "size": Vector3(2.0, 0.45, 0.35)},
		{"kind": "table", "at": Vector2(-0.4, 1.6), "size": Vector3(2.0, 0.78, 0.9), "laid": 12},
		{"kind": "bench", "at": Vector2(-0.4, 2.55), "size": Vector3(2.0, 0.45, 0.35)},
		{"kind": "bench", "at": Vector2(-0.4, 0.65), "size": Vector3(2.0, 0.45, 0.35)},
		{"kind": "table", "at": Vector2(1.4, -2.6), "size": Vector3(1.6, 0.78, 0.9), "laid": 13},
		{"kind": "bench", "at": Vector2(1.4, -1.65), "size": Vector3(1.6, 0.45, 0.35)},
		{"kind": "bench", "at": Vector2(1.4, -3.55), "size": Vector3(1.6, 0.45, 0.35)},
		# The corner by the hearth, out of the light, where a stranger sits with his back to the wall.
		{"kind": "table", "at": Vector2(-6.6, -3.0), "size": Vector3(0.9, 0.78, 0.9), "laid": 14},
		{"kind": "bench", "at": Vector2(-7.6, -3.0), "size": Vector3(0.35, 0.45, 1.4), "turn": PI * 0.5},
	]
	return {
		"name": "The Prancing Pony", "style": "inn", "seed": 1050,
		"windows": [Vector2(-6.2, 1.5), Vector2(-4.2, 1.5), Vector2(-2.2, 1.5), Vector2(2.4, 1.5), Vector2(4.4, 1.5), Vector2(6.4, 1.5)], "window_size": Vector2(1.0, 1.0),
		"rug": [Vector2(-3.0, -2.9), Vector2(2.6, 1.7), 0],
		"size": Vector3(w, 3.3, d),
		"door": Vector2(0.0, d * 0.5),        # in the front wall
		"door_size": Vector2(1.4, 2.2),
		"arrive": Vector2(0.0, d * 0.5 - 1.2),  # where you stand on coming in, facing in (-Z)
		"things": things,
		"fire": Vector2(-3.0, -4.75),
		"lamps": [Vector2(-4.6, 2.4), Vector2(1.4, -2.6), Vector2(4.6, -0.6), Vector2(-0.4, 1.6)],
		# Where the evening's guests sit, or stand at the bar (world/inn_guests.gd), filled from the first.
		"seats": [
			{"at": Vector2(-0.8, 2.55), "facing": PI, "seat": 0.45}, {"at": Vector2(-0.8, 0.65), "facing": 0.0, "seat": 0.45},
			{"at": Vector2(-5.0, 3.35), "facing": PI, "seat": 0.45}, {"at": Vector2(0.0, 2.55), "facing": PI, "seat": 0.45},
			{"at": Vector2(-4.1, 3.35), "facing": PI, "seat": 0.45}, {"at": Vector2(3.7, 0.5), "facing": PI * 0.5},
			{"at": Vector2(0.0, 0.65), "facing": 0.0, "seat": 0.45}, {"at": Vector2(3.7, -1.3), "facing": PI * 0.6},
			{"at": Vector2(-5.4, 1.45), "facing": 0.0, "seat": 0.45},
		],
		# Where the story's people stand, and the way they face (toward +Z is 0, as house facing).
		"people": {
			"barliman": {"at": Vector2(5.8, -0.6), "facing": -PI * 0.5},   # behind the bar, facing the room
			"nob": {"at": Vector2(3.3, 1.7), "facing": -PI * 0.5},                 # by the bar's end
			"wat": {"at": Vector2(-4.6, 0.75), "facing": 0.0},                # at a table, head bandaged
			"strider": {"at": Vector2(-7.0, -1.6), "facing": PI * 0.5},     # in the dim corner, facing the room
			# Four hobbits out of the Shire round the table by the bar (from the 29th at dusk).
			"frodo": {"at": Vector2(0.0, -2.6), "facing": PI * 0.5},
			"sam": {"at": Vector2(2.8, -2.6), "facing": -PI * 0.5},
			"merry": {"at": Vector2(1.4, -1.0), "facing": PI},
			"pippin": {"at": Vector2(1.4, -4.3), "facing": 0.0},
			# The grey rider, by the fire, on the night of the 30th (chapter 2).
			"gandalf": {"at": Vector2(-1.9, -3.7), "facing": PI * 0.25},
		},
	}

## Inside the barrow with the fallen door-stone (core/fallen_barrow.gd): a low passage of great
## stones opening into a chamber, a stone bier at the far end with what lies on it, and grave-goods
## along the walls. No fire and no lamps: only the grey daylight from the door and a cold pale
## glimmer over the bier. Style "barrow": stone walls, floor and roof, no beams, the door an
## opening onto daylight.
static func barrow() -> Dictionary:
	var w := 5.2
	var d := 9.0
	return {
		"name": "the barrow",
		"style": "barrow",
		"size": Vector3(w, 2.3, d),
		"door": Vector2(0.0, d * 0.5),
		"door_size": Vector2(FallenBarrow.GAP, FallenBarrow.GAP_HIGH),
		"arrive": Vector2(0.0, d * 0.5 - 1.0),
		"things": [
			# The passage: two walls of great stones narrowing the front third of the room.
			{"kind": "stones", "at": Vector2(-1.75, 2.6), "size": Vector3(1.7, 2.3, 3.8)},
			{"kind": "stones", "at": Vector2(1.75, 2.6), "size": Vector3(1.7, 2.3, 3.8)},
			# The bier, and what lies on it under rotted cloth.
			{"kind": "bier", "at": Vector2(0.0, -3.0), "size": Vector3(1.3, 0.7, 2.4)},
			# Grave-goods: two chests of stone and a heap of fallen stones in a corner.
			{"kind": "stone_chest", "at": Vector2(-2.0, -3.6), "size": Vector3(0.9, 0.6, 0.6)},
			{"kind": "stone_chest", "at": Vector2(2.0, -1.4), "size": Vector3(0.7, 0.55, 0.9)},
			{"kind": "stones", "at": Vector2(-2.1, -0.6), "size": Vector3(0.8, 0.5, 1.0)},
		],
		"lamps": [],
		"cold": Vector2(0.0, -3.0),          # the pale glimmer over the bier
		"gold": Vector2(0.0, -2.6),          # the gold, on the bier at its foot end
		"people": {},
	}

## True when a body at local point p (x, z) would stand in a piece of furniture or a wall.
static func blocked(plan: Dictionary, p: Vector2, r := PASS) -> bool:
	var half := Vector2(plan.size.x, plan.size.z) * 0.5
	if absf(p.x) > half.x - r or absf(p.y) > half.y - r:
		return true
	for t: Dictionary in plan.things:
		var hs := Vector2(t.size.x, t.size.z) * 0.5 + Vector2(r, r)
		var o: Vector2 = p - t.at
		if absf(o.x) < hs.x and absf(o.y) < hs.y:
			return true
	return false

## Whether a body can walk from a to b inside (a grid search at 0.2 m), so every person is reachable.
static func reachable(plan: Dictionary, a: Vector2, b: Vector2, r := PASS * 0.8) -> bool:
	var step := 0.2
	var half := Vector2(plan.size.x, plan.size.z) * 0.5
	var nx := int(plan.size.x / step)
	var nz := int(plan.size.z / step)
	var to_cell := func(p: Vector2) -> Vector2i:
		return Vector2i(clampi(int((p.x + half.x) / step), 0, nx - 1), clampi(int((p.y + half.y) / step), 0, nz - 1))
	var start: Vector2i = to_cell.call(a)
	var goal: Vector2i = to_cell.call(b)
	var seen := {start: true}
	var todo: Array[Vector2i] = [start]
	while not todo.is_empty():
		var c: Vector2i = todo.pop_back()
		if c.distance_to(goal) <= 1.5:
			return true
		for dv in [Vector2i(1, 0), Vector2i(-1, 0), Vector2i(0, 1), Vector2i(0, -1)]:
			var n: Vector2i = c + dv
			if n.x < 0 or n.y < 0 or n.x >= nx or n.y >= nz or seen.has(n):
				continue
			var p := Vector2((n.x + 0.5) * step - half.x, (n.y + 0.5) * step - half.y)
			if blocked(plan, p, r):
				continue
			seen[n] = true
			todo.append(n)
	return false

## The room's local frame placed in the world, deep under the house `h` (TownPlan house dict).
static func frame_under(h: Dictionary) -> Transform3D:
	var basis := Basis(Vector3.UP, float(h.facing))
	return Transform3D(basis, Vector3(h.pos.x, DEPTH, h.pos.y))
