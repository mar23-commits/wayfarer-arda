## What stands and grows in the plots behind the houses, and the small trodden paths that lead to every
## door, shed, barn and garden (Marcus, 25 Dec 2026: the plots stood mostly empty, and no path led
## anywhere). Each plot keeps a way free down its middle, from the back of the house to the gap in the
## end wall; to either side of it lie a nearer and a farther piece of ground, each put to one use: rows
## of vegetables, fruit trees, hens, a sty, a drying-green, wood for the winter, bees, a goat. The long
## crofts behind Bree's plots are tilled in strips, planted with fruit trees or grazed. Then each door
## gets its path to the lane and round to what belongs to the house: the way a body would walk it
## (TownGround), so paths run together and never through a wall.
##
## Slow, so it is made once by tools/bake_plots.gd into world/data/plots.bin, before the days
## (DayPlan stands the things and the beasts, and walks its people along the paths):
## {town: {things: [{kind, pos, facing, scale}], beds: [{pos, size, facing, crop}], trees: [{pos, size, kind}],
##   beasts: [{kind, pos, reach, facing}], paths: [{pts, half}]}}. Node-free.
class_name PlotPlan
extends RefCounted

const FILE := "res://world/data/plots.bin"
const EMPTY := {"things": [], "beds": [], "trees": [], "beasts": [], "paths": []}
## How much ground each thing takes, across and deep, at scale 1.
const SIZES := {"coop": Vector2(1.5, 1.9), "privy": Vector2(1.3, 1.4), "sty": Vector2(3.6, 4.2), "compost": Vector2(2.0, 1.6), "woodstack": Vector2(1.9, 0.8), "block": Vector2(0.9, 0.9),
	"logs": Vector2(1.4, 1.2), "tub": Vector2(1.0, 1.0), "washing": Vector2(3.4, 0.7), "skeps": Vector2(1.4, 0.7), "barrow": Vector2(0.9, 2.0), "barrel": Vector2(0.9, 0.9), "hay": Vector2(2.2, 2.0),
	"pumpkins": Vector2(1.6, 1.2), "flowerpots": Vector2(1.0, 0.8), "grindstone": Vector2(0.9, 1.1), "hurdle": Vector2(2.0, 0.2), "trough": Vector2(1.7, 0.7), "sacks": Vector2(1.2, 1.2), "sawhorse": Vector2(1.4, 0.9)}
const CROPS := ["cabbage", "leek", "carrot", "cabbage", "bean", "kale", "onion", "bare"]
const CORRIDOR := 0.75        # half the width of the way down the middle
const PATH_HALF := 0.42

static var _all := {}
static func of(town: String) -> Dictionary:
	if _all.is_empty():
		var f := FileAccess.open_compressed(FILE, FileAccess.READ, FileAccess.COMPRESSION_ZSTD) if FileAccess.file_exists(FILE) else null
		_all = f.get_var() if f else {"none": EMPTY}
	return _all.get(town, EMPTY)

static func save(all: Dictionary) -> void:
	var f := FileAccess.open_compressed(FILE, FileAccess.WRITE, FileAccess.COMPRESSION_ZSTD)
	f.store_var(all)
	_all = all

## A place's plots: [{pos, size, facing, croft}].
static func plots_of(id: String, hm: HeightMap) -> Array:
	var out: Array = []
	var list: Array = TownPlan.plots() if id == "bree" else FarmPlan.place(id).plots if FarmPlan.has(id) else VillagePlan.plots(id) if VillagePlan.VILLAGES.has(id) else []
	for p: Dictionary in list:
		out.append({"pos": p.pos, "size": p.size, "facing": p.facing, "croft": false})
	if id == "bree":
		for c: Dictionary in TownPlan.crofts(hm):
			out.append({"pos": c.pos, "size": c.size, "facing": c.facing, "croft": true})
	return out

## One place laid out: what fills its plots, and its paths. `t` is DayPlan's town without any of it.
static func make(t: Dictionary, hm: HeightMap) -> Dictionary:
	var out := EMPTY.duplicate(true)
	if t.id == "rivendell":
		return out
	var g := DayPlan.ground(t, hm)
	var rng := RandomNumberGenerator.new()
	rng.seed = int(t.seed) + 77
	# Every doorway, and the walk up to it, stays free.
	for h: Dictionary in t.homes + ([t.inn] if not t.inn.is_empty() else []):
		for i in 4:
			g.add_disc(DayPlan._off(h.door, h.facing, 0.0, 0.6 + i), 0.9, TownGround.KEPT)
	for b: Dictionary in t.blocks:
		if b.kind != "house":
			for i in 3:
				g.add_disc(DayPlan._off(b.pos, b.facing, 0.0, float(b.size.y) * 0.5 + 0.6 + i), 1.0, TownGround.KEPT)
	var plots := plots_of(t.id, hm)
	var ways: Array = []       # the way down each plot, to be walked to from the house: [from, to]
	var last := ""
	for i in plots.size():
		last = _fill(plots[i], i, t, g, rng, out, ways, last)
	for p: Dictionary in plots:
		_top_up(p, t, g, rng, out)
	_paths(t, g, out, ways)
	return out

# ---- filling a plot -----------------------------------------------------------------------------

static func _box(p: Dictionary, x: float, z: float, size: Vector2, turn := 0.0) -> Dictionary:
	return {"pos": DayPlan._off(p.pos, p.facing, x, z), "size": size, "facing": float(p.facing) + turn}

static func _free(g: TownGround, b: Dictionary, not_on := TownGround.SOLID | TownGround.THING | TownGround.WAY | TownGround.BED | TownGround.KEPT) -> bool:
	var half := (b.size as Vector2) * 0.5
	var nx := maxi(1, int(ceilf(half.x * 2.0 / 0.7)))
	var nz := maxi(1, int(ceilf(half.y * 2.0 / 0.7)))
	for i in nx + 1:
		for j in nz + 1:
			if g.at(DayPlan._off(b.pos, b.facing, lerpf(-half.x, half.x, float(i) / nx), lerpf(-half.y, half.y, float(j) / nz))) & not_on:
				return false
	return true

## Sets a thing down in plot p at (x, z), or as near as it finds room; false where there is none.
static func _stand(kind: String, p: Dictionary, x: float, z: float, turn: float, t: Dictionary, g: TownGround, out: Dictionary, reach := 2.0) -> Dictionary:
	var k: float = t.scale
	var size: Vector2 = SIZES[kind] * k
	if kind in ["privy", "sty", "compost", "coop"] and out.things.any(func(o): return o.kind == kind and o.pos.distance_to(DayPlan._off(p.pos, p.facing, x, z)) < 9.0):
		return {}      # (the neighbour's stands close by: two side by side look odd)
	for q: Vector2 in [Vector2.ZERO, Vector2(1, 0), Vector2(-1, 0), Vector2(0, 1), Vector2(0, -1), Vector2(1, 1), Vector2(-1, -1), Vector2(1, -1), Vector2(-1, 1)]:
		var b := _box(p, x + q.x * reach * 0.5, z + q.y * reach * 0.5, size, turn)
		if _free(g, b) and g.is_level(b.pos, maxf(size.length() * 0.5, 0.8), 0.24):
			g.add_box(b, TownGround.THING, 0.1)
			out.things.append({"kind": kind, "pos": b.pos, "facing": b.facing, "scale": k})
			return b
	return {}

static func _beast(kind: String, at: Vector2, reach: float, rng: RandomNumberGenerator, out: Dictionary) -> void:
	out.beasts.append({"kind": kind, "pos": at, "reach": reach, "facing": rng.randf() * TAU})

const NEAR_USES := ["yard_wood", "wash", "hens", "herbs", "yard_wood", "hens", "wash", "sty"]
const FAR_USES := ["beds", "beds", "orchard", "beds", "goat", "bees", "beds", "sty", "orchard", "pumpkins"]
const CROFT_USES := ["strips", "strips", "orchard", "grazing", "strips", "hay", "geese"]

static func _fill(p: Dictionary, i: int, t: Dictionary, g: TownGround, rng: RandomNumberGenerator, out: Dictionary, ways: Array, last: String) -> String:
	var w: float = p.size.x
	var d: float = p.size.y
	# The way down the middle, where the longest stretch of it is free (the house stands at the front).
	var from := INF       # (nearest the house)
	var to := INF
	var start := INF
	var z := d * 0.5
	while z >= -d * 0.5 - 0.25:
		var q := DayPlan._off(p.pos, p.facing, 0.0, z)
		var shut: bool = g.at(q) & (TownGround.SOLID | TownGround.WAY) != 0
		if shut or z - 0.5 < -d * 0.5 - 0.25:
			if start != INF and (from == INF or start - z > from - to):
				from = start
				to = z + 0.5
			start = INF
		elif start == INF:
			start = z
		z -= 0.5
	if from == INF or from - to < 3.0:      # (something stands in the middle: no way down, but the ground is used)
		if p.croft:
			return last
		for side: float in [-1.0, 1.0]:
			_piece("beds" if side > 0.0 else "yard_wood", p, side, d * 0.15, -d * 0.5 + 0.8, w * 0.5 - CORRIDOR - 0.7, t, g, rng, out)
		return last
	for s in int((from - to) / 0.5) + 1:
		g.add_disc(DayPlan._off(p.pos, p.facing, 0.0, from - s * 0.5), CORRIDOR, TownGround.KEPT)
	ways.append([DayPlan._off(p.pos, p.facing, 0.0, from), DayPlan._off(p.pos, p.facing, 0.0, to + (0.0 if p.croft else 0.6)), p.croft])
	var room := w * 0.5 - CORRIDOR - 0.7       # each side of it, inside the wall
	var use := last
	if p.croft:
		use = CROFT_USES[(i * 5 + rng.randi() % 3) % CROFT_USES.size()]
		if use == last:
			use = CROFT_USES[(CROFT_USES.find(use) + 2) % CROFT_USES.size()]
		var near := from - 0.8
		if use in ["grazing", "geese", "hay"] and from - to > 16.0:      # the near end is dug, the rest grazed, hurdles between
			near = from - 8.6
			for side: float in [-1.0, 1.0]:
				_piece("strips", p, side, from - 0.8, near + 0.4, room, t, g, rng, out)
				for k in int(room / 2.05):
					_stand("hurdle", p, side * (CORRIDOR + 1.1 + k * 2.05), near - 0.3, 0.0, t, g, out, 0.0)
			near -= 0.8
		for side: float in [-1.0, 1.0]:
			_piece(use, p, side, near, to + 1.2, room, t, g, rng, out)
		return use
	var mid := lerpf(from, to, 0.42)
	var deep := from - to > 9.0
	var beds := 1.0 if rng.randf() < 0.5 else -1.0       # one side at least is a kitchen garden
	for side: float in [-1.0, 1.0]:
		if deep:
			var u: String = NEAR_USES[(i * 3 + int(side) + rng.randi() % 3 + 1) % NEAR_USES.size()]
			_piece(u, p, side, from - 0.4, mid + 0.4, room, t, g, rng, out)
			_piece("beds" if side == beds else FAR_USES[(i * 7 + rng.randi() % 4) % FAR_USES.size()], p, side, mid - 0.4, to + 0.4, room, t, g, rng, out)
		else:
			_piece("beds" if side == beds else (NEAR_USES + FAR_USES)[(i * 5 + rng.randi() % 5) % (NEAR_USES.size() + FAR_USES.size())], p, side, from - 0.4, to + 0.4, room, t, g, rng, out)
	# The privy in a back corner, and what the garden is fed with; a butt by the wall, a barrow by the beds.
	var back := -d * 0.5
	if rng.randf() < 0.8:
		_stand("privy", p, -beds * (w * 0.5 - 1.6), back + 1.7, 0.0, t, g, out, 3.0)
	if rng.randf() < 0.65:
		_stand("compost", p, beds * (w * 0.5 - 1.9), back + 1.7, 0.0, t, g, out, 3.0)
	_stand(["barrel", "barrow", "sacks", "barrel", "grindstone"][rng.randi() % 5], p, beds * rng.randf_range(1.8, room), mid, rng.randf_range(-0.5, 0.5), t, g, out, 3.0)
	return last

## Puts one piece of ground to use: to one side of the way, from z `a` (nearer the house) back to `b`.
## A plot whose shape or slope left it nearly empty: a tree, small beds and a woodpile wherever there is room.
const FEWEST := 5
static func _top_up(p: Dictionary, t: Dictionary, g: TownGround, rng: RandomNumberGenerator, out: Dictionary) -> void:
	var n := 0
	for list: Array in [out.things, out.beds, out.trees, out.beasts]:
		n += list.filter(func(k): return TownPlan._near_box(p, k.pos) <= 0.0).size()
	var w: float = p.size.x * 0.5 - 1.2
	var d: float = p.size.y * 0.5 - 1.2
	for i in 60:
		if n >= FEWEST:
			return
		var x := rng.randf_range(-w, w)
		var z := rng.randf_range(-d, d)
		var spot := DayPlan._off(p.pos, p.facing, x, z)
		if i % 3 == 0 and g.clear(spot, 1.5, TownGround.SOLID | TownGround.THING | TownGround.WAY | TownGround.BED | TownGround.KEPT):
			g.add_disc(spot, 0.9, TownGround.SOLID)
			out.trees.append({"pos": spot, "size": rng.randf_range(2.6, 4.4), "kind": "fruit"})
			n += 1
		elif i % 3 == 1:
			var bed := _box(p, x, z, Vector2(1.05, 2.4))
			if _free(g, bed):
				bed["crop"] = CROPS[rng.randi() % (CROPS.size() - 1)]
				out.beds.append(bed)
				g.add_box(bed, TownGround.BED, 0.0)
				n += 1
		elif i % 3 == 2 and not _stand(["woodstack", "logs", "block", "tub"][i / 3 % 4], p, x, z, 0.0, t, g, out).is_empty():
			n += 1

static func _piece(use: String, p: Dictionary, side: float, a: float, b: float, room: float, t: Dictionary, g: TownGround, rng: RandomNumberGenerator, out: Dictionary) -> void:
	if a - b < 1.5 or room < 1.4:
		return
	var x := side * (CORRIDOR + 0.2 + room * 0.5)
	var z := (a + b) * 0.5
	var turn := -side * PI * 0.5       # facing the way
	match use:
		"beds", "strips":
			var crop: String = CROPS[rng.randi() % CROPS.size()]
			var n := int((room + 0.4) / 1.65)
			var long := a - b
			var pieces := maxi(1, int(roundf(long / 7.5)))
			for k in n:
				if use == "beds" or k % 3 == 0:
					crop = CROPS[rng.randi() % CROPS.size()]
				for j in pieces:
					var size := Vector2(1.05, long / pieces - 0.7)
					var bed := _box(p, side * (CORRIDOR + 0.95 + k * 1.65), a - (j + 0.5) * long / pieces, size)
					while bed.size.y > 2.2 and not _free(g, bed):       # shorter, where something stands at its end
						bed = _box(p, side * (CORRIDOR + 0.95 + k * 1.65), a - (j + 0.5) * long / pieces + (rng.randi() % 2 - 0.5) * (size.y - bed.size.y), bed.size - Vector2(0.0, 1.0))
					if bed.size.y > 2.0 and _free(g, bed):
						bed["crop"] = crop
						out.beds.append(bed)
			for bed: Dictionary in out.beds.slice(-n * pieces):
				g.add_box(bed, TownGround.BED, 0.0)
		"orchard":
			var apart := 4.6
			for j in maxi(1, int((a - b) / apart)):
				for k in maxi(1, int(room / apart)):
					var q := DayPlan._off(p.pos, p.facing, side * (CORRIDOR + 1.6 + (k + 0.3) * minf(apart, room)) + rng.randf_range(-0.5, 0.5), a - (j + 0.5) * apart + rng.randf_range(-0.5, 0.5))
					if g.clear(q, 1.7, TownGround.SOLID | TownGround.THING | TownGround.WAY | TownGround.BED | TownGround.KEPT):
						g.add_disc(q, 0.9, TownGround.SOLID)
						out.trees.append({"pos": q, "size": rng.randf_range(3.0, 5.6), "kind": "fruit"})
			if rng.randf() < 0.4:
				_stand("skeps", p, x, b + 1.0, 0.0, t, g, out)
		"hens":
			var c := _stand("coop", p, side * (CORRIDOR + room - 0.4), z, turn, t, g, out, 3.0)
			if not c.is_empty():
				var at: Vector2 = DayPlan._off(c.pos, c.facing, 0.0, 2.1)
				if g.clear(at, 0.8):
					for k in rng.randi_range(3, 5):
						_beast("hen", at + Vector2.from_angle(TAU * k / 5.0) * 0.8, 1.2, rng, out)
					g.add_disc(at, 1.5, TownGround.KEPT)
		"sty":
			var c := _stand("sty", p, side * (CORRIDOR + room - 1.5), z, turn, t, g, out, 3.0)
			if c.is_empty():
				_piece("beds", p, side, a, b, room, t, g, rng, out)
			else:
				for k in rng.randi_range(1, 2):
					_beast("pig", DayPlan._off(c.pos, c.facing, (k - 0.5) * 1.1, 0.95 * float(t.scale)), 0.35, rng, out)
				_stand("trough", p, side * (CORRIDOR + 0.8), z, turn, t, g, out)
		"wash":
			_stand("washing", p, x, z, 0.0, t, g, out, 3.0)
			if a - b > 4.0 and rng.randf() < 0.6:
				_stand("washing", p, x, z - 1.8, 0.0, t, g, out, 2.0)
			_stand("tub", p, side * (CORRIDOR + 0.8), a - 0.9, 0.0, t, g, out, 3.0)
		"yard_wood":
			for k in rng.randi_range(1, 3):
				_stand("woodstack", p, side * (CORRIDOR + room - 0.4), a - 1.0 - k * 2.0, turn, t, g, out)
			_stand("sawhorse" if rng.randf() < 0.5 else "block", p, side * (CORRIDOR + 1.2), z, rng.randf_range(-0.4, 0.4), t, g, out)
			_stand("logs", p, x, z - 0.8, rng.randf_range(-0.6, 0.6), t, g, out)
		"herbs":
			for k in 3:
				var bed := _box(p, x, a - 0.7 - k * 1.5, Vector2(1.0, minf(room, 3.6)), PI * 0.5)
				if _free(g, bed):
					bed["crop"] = ["herb", "onion", "flower"][k]
					out.beds.append(bed)
					g.add_box(bed, TownGround.BED, 0.0)
			_stand("flowerpots", p, side * (CORRIDOR + 0.6), a - 0.6, turn, t, g, out)
		"bees":
			_stand("skeps", p, side * (CORRIDOR + room - 0.4), z, turn, t, g, out)
			_stand("skeps", p, side * (CORRIDOR + room - 0.4), z - 2.0, turn, t, g, out)
			for k in 2:
				var bed := _box(p, side * (CORRIDOR + 1.0 + k * 1.5), z, Vector2(1.0, minf(a - b - 1.0, 4.5)))
				if _free(g, bed):
					bed["crop"] = "flower"
					out.beds.append(bed)
					g.add_box(bed, TownGround.BED, 0.0)
		"pumpkins":
			for k in 4:
				_stand("pumpkins", p, x + (k % 2 - 0.5) * 1.9, z + (k / 2 - 0.5) * 2.0, rng.randf() * TAU, t, g, out)
		"goat":
			var at := DayPlan._off(p.pos, p.facing, x, z)
			if g.clear(at, 1.6):
				_beast("goat", at, 0.7, rng, out)
				g.add_disc(at, 1.4, TownGround.THING)
			_stand("hay", p, side * (CORRIDOR + room - 0.8), b + 1.2, turn, t, g, out, 3.0)
		"grazing", "geese", "hay":
			var kind: String = {"grazing": "sheep" if side > 0.0 else "goat", "geese": "duck", "hay": "cow"}[use]
			var want := {"sheep": 4, "goat": 3, "duck": 6, "cow": 2}
			for k in 3:      # a fruit tree or two along the wall, for shade
				var q := DayPlan._off(p.pos, p.facing, side * (CORRIDOR + room - 0.9), lerpf(a - 2.0, b + 2.0, (k + rng.randf() * 0.6) / 2.6))
				if rng.randf() < 0.7 and g.clear(q, 1.3):
					g.add_disc(q, 0.9, TownGround.SOLID)
					out.trees.append({"pos": q, "size": rng.randf_range(3.4, 6.4), "kind": "fruit"})
			for k in int(want[kind]):
				var at := DayPlan._off(p.pos, p.facing, x + rng.randf_range(-0.3, 0.3) * room, lerpf(a - 1.5, b + 1.5, (k + 0.5) / float(want[kind])))
				var r := 1.5 if kind == "cow" else 0.8
				if g.clear(at, r) and g.is_level(at, r, 0.5):
					var more := 0.0
					while more < 2.5 and g.clear(at, r + more + 0.5):
						more += 0.5
					_beast(kind, at, more, rng, out)
					g.add_disc(at, r, TownGround.THING)
			if side > 0.0:
				_stand("trough", p, side * (CORRIDOR + 0.9), a - 1.2, turn, t, g, out, 3.0)
			_stand("hay", p, side * (CORRIDOR + room - 0.8), z + rng.randf_range(-3.0, 3.0), turn, t, g, out, 3.0)

# ---- the paths ----------------------------------------------------------------------------------

static func _paths(t: Dictionary, g: TownGround, out: Dictionary, down: Array) -> void:
	g.make_net()
	var tread := func(a: Vector2, b: Vector2, half: float, longest: float) -> bool:
		if a.distance_to(b) > longest:
			return false
		var line := g.way(a, b)
		if line.size() < 2 or TownsfolkPlan.path_length(line) > longest:
			return false
		out.paths.append({"pts": _soften(line, g), "half": half})
		for i in line.size() - 1:
			g.add_line(line[i], line[i + 1], 0.0, TownGround.PATH)
		return true
	var to_way := func(p: Vector2, longest: float) -> Vector2:
		var best := Vector2.INF
		for w: Dictionary in t.ways:
			var c := WorldLayout.line_closest(w.pts, p)
			if float(c[0]) < longest and (best == Vector2.INF or float(c[0]) < best.distance_to(p)):
				best = c[1]
		return best
	# From every door to the lane; from every barn, byre and shed too, the wider where carts go.
	var doors: Array = []
	for h: Dictionary in t.homes + ([t.inn] if not t.inn.is_empty() else []):
		var at: Vector2 = DayPlan._off(h.door, h.facing, 0.0, 0.7)
		doors.append(at)
		var lane: Vector2 = to_way.call(at, 90.0)
		if lane != Vector2.INF:
			tread.call(at, lane, PATH_HALF, 140.0)
	for w: Array in down:
		if w[2]:
			continue
		var home := _nearest(doors, w[0], 26.0)
		if home != Vector2.INF:
			tread.call(home, w[0], PATH_HALF, 60.0)
			tread.call(w[0], w[1], PATH_HALF * 0.9, 60.0)
	for w: Array in down:
		if w[2]:      # a croft is reached through its plot
			tread.call(w[0], w[1], PATH_HALF * 0.8, 70.0)
			var near := _nearest(down.filter(func(q): return not q[2]).map(func(q): return q[1]), w[0], 8.0)
			if near != Vector2.INF:
				tread.call(near, w[0], PATH_HALF * 0.9, 20.0)
	for b: Dictionary in t.blocks:
		if b.kind == "house" or b.kind in ["inn", "inn_small", "hall"]:
			continue
		var at: Vector2 = DayPlan._off(b.pos, b.facing, 0.0, float(b.size.y) * 0.5 + 0.8)
		var cart: bool = b.kind in ["barn", "stable", "smithy", "mill", "woodyard"]
		var to: Vector2 = to_way.call(at, 120.0) if cart else Vector2.INF
		if to == Vector2.INF:
			to = _nearest(doors, at, 45.0)
		if to == Vector2.INF:
			to = to_way.call(at, 90.0)
		if to != Vector2.INF:
			tread.call(at, to, 0.95 if cart else PATH_HALF, 150.0)
	if t.well != Vector2.INF:
		var lane: Vector2 = to_way.call(t.well, 60.0)
		if lane != Vector2.INF:
			tread.call(t.well + (lane - t.well).normalized() * 1.9, lane, 0.6, 80.0)
		for i in doors.size():
			if doors.size() < 6:
				tread.call(doors[i], t.well + (doors[i] - t.well).normalized() * 1.9, PATH_HALF, 80.0)
	for k: Dictionary in out.things:       # a few steps aside to the privy, the hens and the sty
		if k.kind in ["privy", "coop", "sty", "compost"]:
			var at: Vector2 = DayPlan._off(k.pos, k.facing, 0.0, float(SIZES[k.kind].y) * float(t.scale) * 0.5 + 0.7)
			var best := Vector2.INF
			for w: Array in down:
				var c := Geometry2D.get_closest_point_to_segment(at, w[0], w[1])
				if c.distance_to(at) < 12.0 and (best == Vector2.INF or c.distance_to(at) < best.distance_to(at)):
					best = c
			if best != Vector2.INF:
				tread.call(at, best, PATH_HALF * 0.75, 18.0)
	# To the nearest corner of each field, orchard and pasture.
	for f: PackedVector2Array in t.get("grounds", []) + t.get("pastures", []):
		var ring := f.duplicate()
		ring.append(f[0])
		var from := Vector2.INF
		for i in ring.size() - 1:
			for s in 5:
				var q := ring[i].lerp(ring[i + 1], (s + 0.5) / 5.0)
				var to: Vector2 = to_way.call(q, 120.0)
				if to != Vector2.INF and (from == Vector2.INF or to.distance_to(q) < (to_way.call(from, 120.0) as Vector2).distance_to(from)):
					from = q
		if from != Vector2.INF:
			tread.call(from, to_way.call(from, 120.0), PATH_HALF, 150.0)

static func _nearest(list: Array, p: Vector2, reach: float) -> Vector2:
	var best := Vector2.INF
	for q: Vector2 in list:
		if q.distance_to(p) < reach and (best == Vector2.INF or q.distance_to(p) < best.distance_to(p)):
			best = q
	return best

## Feet cut corners: the line's corners rounded, and it wanders a little, where there is room.
static func _soften(line: PackedVector2Array, g: TownGround) -> PackedVector2Array:
	var out := PackedVector2Array([line[0]])
	for i in line.size() - 1:
		var a := line[i]
		var b := line[i + 1]
		var long := a.distance_to(b)
		var n := maxi(1, int(long / 2.0))
		for k in range(1, n + 1):
			var q := a.lerp(b, float(k) / n)
			if k < n:
				var aside := (b - a).normalized().orthogonal() * 0.35 * sin(q.x * 0.31 + q.y * 0.43) * minf(1.0, minf(k, n - k) * 0.5)
				if not g.at(q + aside) & (TownGround.SOLID | TownGround.THING):
					q += aside
			out.append(q)
	for turn in 2:
		var soft := PackedVector2Array([out[0]])
		for i in out.size() - 1:
			if i > 0:
				soft.append(out[i].lerp(out[i + 1], 0.25))
			if i < out.size() - 2:
				soft.append(out[i].lerp(out[i + 1], 0.75))
		soft.append(out[-1])
		out = soft
	return out
