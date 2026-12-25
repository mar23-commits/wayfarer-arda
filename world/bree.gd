## Bree as seen from outside: stone houses with thatch or slate, the inn on the Road,
## the hedge and dike round the town, the West-gate and South-gate, chimney smoke and
## windows that light at dusk.
class_name Bree
extends Node3D

var hm: HeightMap
var window_mat: StandardMaterial3D
var _mats := {}
var _filled := {}          # surfaces that got anything (an empty surface cannot be committed)
const THATCH_T := 0.38     # thatch is thick, with a rounded, heavy edge
const SLATE_T := 0.12
## Door and shutter paints, worn on old planks: oak left bare, green, red, blue, yellow.
const PAINTS := [Color(0.8, 0.76, 0.7), Color(0.45, 0.58, 0.42), Color(0.7, 0.36, 0.3), Color(0.42, 0.53, 0.68), Color(0.85, 0.72, 0.5)]
## No two neighbours are built of quite the same stone, or roofed in the same year (multiplied over
## the picture through the vertex colours, so all houses still share one material).
const STONES := [Color(1.0, 1.0, 1.0), Color(1.12, 1.06, 0.94), Color(0.84, 0.87, 0.9), Color(1.18, 1.08, 0.88), Color(0.92, 0.86, 0.78), Color(1.05, 1.06, 1.04)]
const LIMES := [Color(1.0, 1.0, 1.0), Color(1.0, 0.93, 0.8), Color(0.92, 0.9, 0.86), Color(1.0, 0.88, 0.78)]
const THATCHES := [Color(1.0, 1.0, 1.0), Color(1.25, 1.18, 1.0), Color(0.8, 0.8, 0.82), Color(0.9, 0.95, 0.84)]
const SLATES := [Color(1.0, 1.0, 1.0), Color(0.82, 0.86, 0.92), Color(1.08, 1.04, 0.98), Color(0.86, 0.95, 0.84)]
const GREENS_END := 110.0      # ivy, weeds and yard things are drawn this near
var _tint := Color.WHITE       # the vertex colour of what is being built
var _planks := {}              # surfaces of planks: the grain runs along the longer side
var _greens: Array[GeometryInstance3D] = []
var _yard_bodies: Array[StaticBody3D] = []
var _plain: Array = []         # what the far, plain mesh is made of: [surface, transform, foot, size, roof...]
var _shadows: Array = []       # [full mesh, plain shadow caster] of each part
var _lit_glass: SurfaceTool    # the surface of the windows that light at dusk
var _panes: Array = []         # its windows: [lit, transform, middle, size]

func setup(heights: HeightMap) -> void:
	hm = heights
	_make_materials()
	# Bree, a quarter at a time, so what is far off or behind the camera costs little.
	for q: Dictionary in _quarters(TownPlan.houses(hm), TownPlan.works(hm), TownPlan.fences(hm), TownPlan.ricks(hm), TownPlan.beds(hm) + PlotPlan.of("bree").beds):
		_build(q.houses, q.salt, q)
	_hedge_and_gates()
	var trees: Array = TownPlan.trees(hm) + PlotPlan.of("bree").trees
	# The villages of Bree-land, built the same way: Archet by the Chetwood, Staddle on the hill's
	# slope, Combe in its dale (core/village_plan.gd).
	for id: String in VillagePlan.VILLAGES:
		for q: Dictionary in _quarters(VillagePlan.houses(hm, id), VillagePlan.works(id), VillagePlan.fences(id), VillagePlan.ricks(id), VillagePlan.beds(id) + PlotPlan.of(id).beds):
			_build(q.houses, q.salt, q)
		if VillagePlan.well(id) != Vector2.INF:
			_well(VillagePlan.well(id))
		trees += VillagePlan.trees(id) + PlotPlan.of(id).trees
	# Rivendell's gardens and orchard (core/rivendell_plan.gd; the house itself is world/rivendell.gd's).
	for q: Dictionary in _quarters([], [], [], [], RivendellPlan.beds()):
		_build(q.houses, q.salt, q)
	trees += RivendellPlan.trees()
	# The farms, huts and hamlets between the towns (core/farm_plan.gd).
	for p: Dictionary in FarmPlan.places():
		var n0 := get_child_count()
		for q: Dictionary in _quarters(p.houses, p.works, p.fences, p.ricks, p.beds + PlotPlan.of(p.id).beds):
			_build(q.houses, q.salt, q)
		if p.well != Vector2.INF:
			_well(p.well)
		if p.id == "bridge_inn":      # the Chief's Men pull it down (set_bridge_inn)
			for i in range(n0, get_child_count()):
				_bridge_inn.append(get_child(i))
		trees += p.trees + PlotPlan.of(p.id).trees
	_town_trees(trees)
	var water := VillageWater.new()
	add_child(water)
	water.setup(hm, _mats["stone"], _mats["dressed"], _mats["wood"])
	# The Shire's and Buckland's cottages, inns and the mill (core/shire_plan.gd).
	for id: String in ShirePlan.VILLAGES:
		if not VillagePlan.VILLAGES.has(id) and not FarmPlan.has(id):
			_build(ShirePlan.cottages(hm, id))

var _bridge_inn: Array[Node] = []
var _bridge_inn_up := true
## Shows the Bridge Inn, or takes it away: the hobbits find it gone when they come home (FarmPlan.bridge_inn_up).
func set_bridge_inn(up: bool) -> void:
	if up == _bridge_inn_up:
		return
	_bridge_inn_up = up
	for n: Node in _bridge_inn:
		n.visible = up
		n.process_mode = Node.PROCESS_MODE_INHERIT if up else Node.PROCESS_MODE_DISABLED

## The town's planted trees: young oaks for the small broad trees of the orchards and gardens, grown
## ones by the garths, an old one on the green. Drawn a quarter at a time like the houses, the full
## tree only near by, so an orchard costs little. `solids` is filled for world/solids.gd as Flora's is.
const TREE_NEAR := 70.0
const TREE_FAR := 900.0
const OAK_TALL := [1.8, 5.2, 10.5, 13.5]   # metres at scale 1, by age (TreeFactory.HABIT)
var tree_solids := {}          # Scatter cell -> [[pos, radius]]

func _town_trees(trees: Array) -> void:
	var groups := {}
	for t: Dictionary in trees:
		var age := 1 if t.size < 8.0 else 2 if t.size < 12.0 else 3
		var scl: float = t.size / OAK_TALL[age]
		var turn := fposmod(t.pos.x * 12.9898 + t.pos.y * 78.233, TAU)
		var at := Vector3(t.pos.x, hm.height(t.pos.x, t.pos.y) - 0.15, t.pos.y)
		var key := [floori(t.pos.x / 64.0), floori(t.pos.y / 64.0), age]
		if not groups.has(key):
			groups[key] = []
		groups[key].append(Transform3D(Basis(Vector3.UP, turn).scaled(Vector3.ONE * scl), at))
		var c := Scatter.cell_of(t.pos)
		if not tree_solids.has(c):
			tree_solids[c] = []
		tree_solids[c].append([at, Scatter.solid_radius(Scatter.Item.OAK, scl, age)])
	var meshes := {}
	for key: Array in groups:
		for detail: int in [1, 0]:
			if not meshes.has([key[2], detail]):
				meshes[[key[2], detail]] = TreeFactory.build(TreeFactory.Kind.OAK, key[2], detail, key[2])
			var mm := MultiMesh.new()
			mm.transform_format = MultiMesh.TRANSFORM_3D
			mm.mesh = meshes[[key[2], detail]]
			mm.instance_count = groups[key].size()
			var mid := Vector3.ZERO
			for x: Transform3D in groups[key]:
				mid += x.origin / groups[key].size()
			for i in groups[key].size():
				mm.set_instance_transform(i, (groups[key][i] as Transform3D).translated(-mid))
			var mmi := MultiMeshInstance3D.new()
			mmi.multimesh = mm
			mmi.position = mid
			mmi.visibility_range_begin = 0.0 if detail == 1 else TREE_NEAR
			mmi.visibility_range_end = TREE_NEAR if detail == 1 else TREE_FAR
			mmi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if detail == 1 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			add_child(mmi)

const QUARTER := 95.0          # metres of town in one mesh
const NEAR_END := 120.0        # past this (and the mesh's own size) houses are drawn plain

## A town or village cut into squares: [{houses, works, fences, ricks, beds, salt}].
func _quarters(houses: Array, works: Array, fences: Array, ricks: Array, beds: Array) -> Array:
	var cells := {}
	var cell := func(p: Vector2) -> Dictionary:
		var k := Vector2i(floori(p.x / QUARTER), floori(p.y / QUARTER))
		if not cells.has(k):
			cells[k] = {"houses": [], "works": [], "fences": [], "beds": [], "ricks": [], "salt": 1 + absi(k.x * 31 + k.y * 17)}
		return cells[k]
	for h: Dictionary in houses:
		cell.call(h.pos).houses.append(h)
	for w: Dictionary in works:
		cell.call(w.pos).works.append(w)
	for f: Array in fences:
		cell.call(f[0]).fences.append(f)
	for r: Dictionary in ricks:
		cell.call(r.pos).ricks.append(r)
	for b: Dictionary in beds:
		cell.call(b.pos).beds.append(b)
	return cells.values()

## Builds houses (a settlement, or a quarter of Bree with its sheds, walls and beds in `also`) as
## one mesh, so each is culled on its own, with a plain one for far off, and solid to walk into.
func _build(house_list: Array, salt := 0, also := {}) -> void:
	_plain.clear()
	_panes.clear()
	var walls := SurfaceTool.new(); walls.begin(Mesh.PRIMITIVE_TRIANGLES)
	var hedge := SurfaceTool.new(); hedge.begin(Mesh.PRIMITIVE_TRIANGLES)
	var plaster := SurfaceTool.new(); plaster.begin(Mesh.PRIMITIVE_TRIANGLES)
	var thatch := SurfaceTool.new(); thatch.begin(Mesh.PRIMITIVE_TRIANGLES)
	var straw := SurfaceTool.new(); straw.begin(Mesh.PRIMITIVE_TRIANGLES)   # the Shire's newer, golden thatch
	var slate := SurfaceTool.new(); slate.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := SurfaceTool.new(); wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var glass := SurfaceTool.new(); glass.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Doors and shutters are painted planks: each house picks one paint (PAINTS).
	var paints: Array = []
	for k in PAINTS.size():
		var pst := SurfaceTool.new()
		pst.begin(Mesh.PRIMITIVE_TRIANGLES)
		paints.append(pst)
	var door: SurfaceTool = paints[0]
	var pot := SurfaceTool.new(); pot.begin(Mesh.PRIMITIVE_TRIANGLES)      # chimney pots: fired clay
	var dressed := SurfaceTool.new(); dressed.begin(Mesh.PRIMITIVE_TRIANGLES)   # sills and lintels
	_cut = dressed
	var iron := SurfaceTool.new(); iron.begin(Mesh.PRIMITIVE_TRIANGLES)
	var dark_glass := SurfaceTool.new(); dark_glass.begin(Mesh.PRIMITIVE_TRIANGLES)   # rooms nobody is in tonight
	_lit_glass = glass
	var smoke_points: Array = []
	var greens := SurfaceTool.new(); greens.begin(Mesh.PRIMITIVE_TRIANGLES)
	var yard := SurfaceTool.new(); yard.begin(Mesh.PRIMITIVE_TRIANGLES)   # barrels, crates, firewood
	var yard_solids: Array = []    # [transform, size] of each
	_planks.clear()
	for st: SurfaceTool in paints + [wood, yard]:
		_planks[st] = true
	_filled.clear()
	var rng := RandomNumberGenerator.new()
	rng.seed = 29 + salt * 101
	# Looks (stone, weather, plants) are drawn apart, so they never move a window or a door.
	var look := RandomNumberGenerator.new()
	look.seed = 41 + salt * 103
	for h in house_list:
		if h.kind == "crickhollow":
			continue   # its own shape, built by world/shire.gd
		var base := INF
		var top := -INF
		for c in TownPlan.corners(h):
			var y := hm.height(c.x, c.y)
			base = minf(base, y)
			top = maxf(top, y)
		var floor_y := TownPlan.floor_height(hm, h)
		# Hobbits build lower than Men (TownPlan.hobbit_built): low storeys, small doors, low windows.
		var hob := TownPlan.hobbit_built(h)
		_round_panes = hob
		var storey_h := TownPlan.storey_height(h)
		var wall_h: float = storey_h * h.storeys
		var xf := Transform3D(Basis(Vector3.UP, h.facing), Vector3(h.pos.x, floor_y, h.pos.y))
		var w: float = h.size.x
		var d: float = h.size.y
		var plastered: bool = h.kind == "house" and rng.randf() < 0.25
		if h.has("walls"):      # a village built of its own stuff: timber frames, limed cob or stone
			plastered = h.walls != "stone"
		var framed: bool = plastered and h.get("walls", "timber") == "timber"
		door = paints[rng.randi() % PAINTS.size()]
		var wall_st := plaster if plastered else walls
		var stone_tint: Color = STONES[look.randi() % STONES.size()]
		var wall_tint: Color = LIMES[look.randi() % LIMES.size()] if plastered else stone_tint
		# Plinth down to the lowest ground, then the walls.
		_tint = stone_tint * 0.72
		if h.kind == "inn":   # (none across the arch)
			for part: Vector2 in _beside_arch(w + 0.3):
				_box(walls, xf, Vector3(part.x, -(floor_y - base + 0.6) * 0.5, 0), Vector3(part.y, floor_y - base + 0.6, d + 0.3), 0.5)
		else:
			_box(walls, xf, Vector3(0, -(floor_y - base + 0.6) * 0.5, 0), Vector3(w + 0.3, floor_y - base + 0.6, d + 0.3), 0.5)
		# The Pony's top floor is timber and plaster, built out a little over the stone below.
		var jetty := 0.22 if h.kind == "inn" else 0.0
		var stone_h := wall_h - storey_h if jetty > 0.0 else wall_h
		var wall_key := "plaster" if plastered else "stone"
		if h.kind == "inn":
			# The ground floor stands either side of the arch; the floors above run over it.
			for part: Vector2 in _beside_arch(w):
				_walls(walls, xf, Vector3(part.x, 0, 0), Vector3(part.y, storey_h, d), wall_tint, look)
				_plain.append([wall_key, xf, Vector3(part.x, base - floor_y - 0.4, 0), Vector3(part.y, storey_h - base + floor_y + 0.4, d), wall_tint])
			_walls(walls, xf, Vector3(0, storey_h, 0), Vector3(w, stone_h - storey_h, d), wall_tint, look)
			_plain.append([wall_key, xf, Vector3(0, storey_h, 0), Vector3(w, stone_h - storey_h, d), wall_tint])
			_plain.append(["plaster", xf, Vector3(0, stone_h, 0), Vector3(w + 0.44, storey_h, d + 0.44), LIMES[1]])
			_arch(walls, dressed, wood, xf, d, storey_h, stone_tint)
		else:
			_walls(wall_st, xf, Vector3.ZERO, Vector3(w, stone_h, d), wall_tint, look)
			_plain.append([wall_key, xf, Vector3(0, base - floor_y - 0.4, 0), Vector3(w, stone_h - base + floor_y + 0.4, d), wall_tint])
		_tint = stone_tint * 1.12
		if framed:
			_timber_frame(wood, xf, w, d, wall_h, storey_h, int(h.storeys))
		elif not plastered:
			_quoins(dressed, xf, w, d, stone_h)
		if h.kind == "inn":
			var up := xf * Transform3D(Basis(), Vector3(0, stone_h, 0))
			_walls(plaster, up, Vector3.ZERO, Vector3(w + jetty * 2.0, storey_h, d + jetty * 2.0), LIMES[1], look)
			_tint = Color(0.6, 0.6, 0.6)
			_box(plaster, up, Vector3(0, 0.01, 0), Vector3(w + jetty * 2.0, 0.02, d + jetty * 2.0), 0.33)   # its underside
			_timber_frame(wood, up, w + jetty * 2.0, d + jetty * 2.0, storey_h, storey_h, 1)
			var joists := int(w / 0.75)
			for k in joists:   # the ends of the floor's joists, under the jetty
				_box(wood, xf, Vector3((k + 0.5) / joists * w - w * 0.5, stone_h - 0.1, d * 0.5 + jetty * 0.5), Vector3(0.14, 0.18, jetty), 1.0)
			_tint = stone_tint * 1.12
			_box(dressed, xf, Vector3(0, storey_h, d * 0.5 + 0.03), Vector3(w, 0.16, 0.1), 0.5)   # a course of dressed stone
			# A hood on two posts over the door.
			var hood := Vector3(w * TownPlan.DOOR_X, 0, d * 0.5 + 0.75)
			for k: float in [-1.0, 1.0]:
				_box(wood, xf, hood + Vector3(k * 1.05, 1.2, 0.55), Vector3(0.16, 2.6, 0.16), 1.0)
				_box(wood, xf, hood + Vector3(k * 1.05, 2.5, 0), Vector3(0.14, 0.16, 1.5), 1.0)
			_gable_roof(slate, wood, plaster, xf, hood + Vector3(0, 2.55, 0), Vector3(2.2, 0, 1.4), 0.8, true, SLATE_T, SLATES[1], LIMES[1], look)
			_tint = stone_tint * 1.12
			var wing := TownPlan.WING
			for side: float in [-1.0, 1.0]:   # windows along the wings' outer sides
				var wxf := xf * Transform3D(Basis(Vector3.UP, side * PI * 0.5), Vector3(0, 0, -d * 0.5 - wing.y * 0.5))
				for s in int(h.storeys):
					for k in 6:
						var at := Vector3((k - 2.5) * 4.2, 1.6 + s * storey_h, w * 0.5)
						var spot := wxf * (at + Vector3(0, -0.6, 0.3))
						if hm.height(spot.x, spot.z) < spot.y:   # none under the hill
							_window(glass if look.randf() < 0.5 else dark_glass, wood, dressed, door, wxf, at, Vector2(0.85, 1.1), 1.0, look.randf() < 0.3)
			# Two wings running back into the hill, with an arch between them to the yard.
			for side: float in [-1.0, 1.0]:
				var foot := Vector3(side * (w - wing.x) * 0.5, 0, -(d + wing.y) * 0.5)
				_walls(walls, xf, foot - Vector3(0, 0.5, 0), Vector3(wing.x, wall_h + 0.5, wing.y), wall_tint, look)
				_gable_roof(slate, wood, walls, xf, foot + Vector3(0, wall_h, 0), Vector3(wing.x, 0, wing.y), 3.6, true, SLATE_T, SLATES[0], wall_tint, look)
				_plain.append(["stone", xf, foot - Vector3(0, 0.5, 0), Vector3(wing.x, wall_h + 0.5, wing.y), wall_tint, "slate", 3.6, SLATE_T, SLATES[0], true])
				# Windows on the yard.
				var yxf := xf * Transform3D(Basis(Vector3.UP, -side * PI * 0.5), Vector3(foot.x, 0, foot.z))
				for s in int(h.storeys):
					for k in 5:
						_window(glass if look.randf() < 0.5 else dark_glass, wood, dressed, door, yxf, Vector3((k - 2.0) * 4.6, 1.6 + s * storey_h, wing.x * 0.5), Vector2(0.85, 1.1), 1.0, look.randf() < 0.3)
			# The lamp over the door and the sign on its bracket.
			_box(wood, xf, Vector3(-3.4, 3.6, d * 0.5 + 0.9), Vector3(0.12, 0.12, 1.8), 1.0)
			_box(wood, xf, Vector3(-3.4, 3.05, d * 0.5 + 0.12), Vector3(0.1, 1.2, 0.1), 1.0)
			_hang(InnSign.make("The Prancing Pony", 1.05, _mats["wood"]), xf, Vector3(-3.4, 2.62, d * 0.5 + 1.45), h)
			_hang(InnSign.board("pony_door", Vector2(2.1, 0.33), _mats["wood"]), xf, Vector3(w * TownPlan.DOOR_X, TownPlan.door_height(h) + 0.46, d * 0.5 + 0.1), h, false)
		if h.kind == "inn_small":
			# A thatched hood on two posts over the door.
			var hood := Vector3(w * TownPlan.DOOR_X, 0, d * 0.5 + 0.8)
			for k: float in [-1.0, 1.0]:
				_box(wood, xf, hood + Vector3(k * 0.95, 1.0, 0.5), Vector3(0.15, 2.3, 0.15), 1.0)
				_box(wood, xf, hood + Vector3(k * 0.95, 2.1, 0), Vector3(0.13, 0.15, 1.5), 1.0)
			_gable_roof(straw if hob else thatch, wood, plaster, xf, hood + Vector3(0, 2.15, 0), Vector3(2.0, 0, 1.4), 0.75, true, 0.2, THATCHES[0], LIMES[1], look)
			# A Shire inn's sign, hanging from a bracket by the door.
			_box(wood, xf, Vector3(2.4, 2.9, d * 0.5 + 0.8), Vector3(0.1, 0.1, 1.6), 1.0)
			_box(wood, xf, Vector3(2.4, 2.4, d * 0.5 + 0.12), Vector3(0.08, 1.1, 0.08), 1.0)   # the bracket's stay
			_hang(InnSign.make(String(h.name), 0.76, _mats["wood"]), xf, Vector3(2.4, 2.17, d * 0.5 + 1.0), h)
		var thatched: bool = h.roof == "thatch"
		var roof_st := (straw if hob else thatch) if thatched else slate
		var pitch := (3.4 if hob else 4.2) if thatched else 3.4
		var roof_tint: Color = THATCHES[look.randi() % THATCHES.size()] if thatched else SLATES[look.randi() % SLATES.size()]
		_gable_roof(roof_st, wood, wall_st, xf, Vector3(0, wall_h, 0), Vector3(w + jetty * 2.0, 0, d + jetty * 2.0), pitch, false, THATCH_T if thatched else SLATE_T, roof_tint, wall_tint, look)
		_plain.append(["", xf, Vector3(0, wall_h, 0), Vector3(w + jetty * 2.0, 0, d + jetty * 2.0), wall_tint, ("straw" if hob else "thatch") if thatched else "slate", pitch, THATCH_T if thatched else SLATE_T, roof_tint, false, wall_key])
		_tint = stone_tint
		# A small window up in some gables, where someone sleeps under the roof.
		for end: float in [-1.0, 1.0]:
			if look.randf() < 0.55:
				var gxf := xf * Transform3D(Basis(Vector3.UP, end * PI * 0.5), Vector3.ZERO)
				_window(glass if look.randf() < 0.4 else dark_glass, wood, dressed, door, gxf, Vector3(0, wall_h + pitch * 0.32, w * 0.5 + jetty), Vector2(0.55, 0.65), 1.0, false)
			if framed:   # the framing goes on up into the gable
				for side: float in [-1.0, 1.0]:
					_box(wood, xf, Vector3(end * (w * 0.5 + 0.03), wall_h + pitch * 0.28, side * d * 0.24), Vector3(0.08, pitch * 0.56, 0.16), 1.0)
				_box(wood, xf, Vector3(end * (w * 0.5 + 0.03), wall_h + pitch * 0.62, 0), Vector3(0.08, 0.18, d * 0.42), 1.0)
		# Chimney on one gable end, with a capping stone and a pot or two.
		var cx := w * 0.5 - 1.0
		var ch_h := pitch * 1.3 + 1.2
		var ch_y := wall_h + pitch * 0.6
		_box(walls, xf, Vector3(cx, ch_y, -d * 0.15), Vector3(1.0, ch_h, 1.0), 0.5)
		var ch_top := ch_y + ch_h * 0.5
		_box(walls, xf, Vector3(cx, ch_top + 0.06, -d * 0.15), Vector3(1.18, 0.12, 1.18), 0.5)
		_plain.append(["stone", xf, Vector3(cx, ch_y - ch_h * 0.5, -d * 0.15), Vector3(1.0, ch_h, 1.0), stone_tint])
		var pots := 1 if hob or rng.randf() < 0.5 else 2
		for k in pots:
			var px := cx + (0.0 if pots == 1 else (k - 0.5) * 0.45)
			_box(pot, xf, Vector3(px, ch_top + 0.32, -d * 0.15), Vector3(0.24, 0.4, 0.24), 1.0)
		if rng.randf() < 0.6 or h.kind != "house":
			smoke_points.append(xf * Vector3(cx, ch_top + 0.8, -d * 0.15))
		# The door on the front (+Z): planks in a frame under a lintel, a stone step.
		var door_h := TownPlan.door_height(h)
		var door_w := 1.0 if hob else 1.1
		var dx := w * TownPlan.DOOR_X
		# Its boards stand a little apart, held by two iron straps, with a ring to pull it to.
		_box(iron, xf, Vector3(dx, door_h * 0.5, d * 0.5 + 0.02), Vector3(door_w, door_h, 0.06), 1.0)
		var plank := door_w / 5.0
		for k in 5:
			_box(door, xf, Vector3(dx + (k - 2) * plank, door_h * 0.5, d * 0.5 + 0.045), Vector3(plank - 0.014, door_h, 0.05 + 0.008 * (k % 2)), 1.0)
		for y: float in [0.17, 0.83]:
			_box(iron, xf, Vector3(dx - door_w * 0.09, door_h * y, d * 0.5 + 0.082), Vector3(door_w * 0.8, 0.055, 0.014), 1.0)
		_box(iron, xf, Vector3(dx + door_w * 0.38, door_h * 0.5, d * 0.5 + 0.085), Vector3(0.07, 0.19, 0.014), 1.0)
		for side: float in [-1.0, 1.0]:
			_box(iron, xf, Vector3(dx + door_w * 0.38 + side * 0.045, door_h * 0.5 - 0.02, d * 0.5 + 0.105), Vector3(0.014, 0.11, 0.014), 1.0)
			_box(iron, xf, Vector3(dx + door_w * 0.38, door_h * 0.5 - 0.02 + side * 0.055, d * 0.5 + 0.105), Vector3(0.1, 0.014, 0.014), 1.0)
		for side: float in [-1.0, 1.0]:
			_box(wood, xf, Vector3(dx + side * (door_w * 0.5 + 0.06), door_h * 0.5, d * 0.5 + 0.06), Vector3(0.12, door_h, 0.14), 1.0)
		_box(dressed, xf, Vector3(dx, door_h + 0.12, d * 0.5 + 0.07), Vector3(door_w + 0.6, 0.24, 0.16), 0.5)
		_box(dressed, xf, Vector3(dx, -0.06, d * 0.5 + 0.25), Vector3(door_w + 0.4, 0.12, 0.5), 0.5)
		# Steps down from the door where the ground falls away in front of it.
		for st: Array in TownPlan.door_steps(hm, h):
			_box(walls, xf, st[0], st[1], 0.5)
			_plain.append(["stone", xf, st[0] - Vector3(0, st[1].y * 0.5, 0), st[1], stone_tint])
		# Windows: glass behind a frame with a cross of glazing bars, a stone sill and lintel;
		# shutters on some. On the front, and on the back where the ground is below them.
		var win := Vector2(0.75, 0.9) if hob else Vector2(0.85, 1.1)
		for s in range(h.storeys):
			var y := (1.3 if hob else 1.6) + s * storey_h
			var xs := TownPlan.window_xs(h, s)
			for k in xs.size():
				var x: float = xs[k]
				if h.kind == "inn" and s == 0 and absf(x - ARCH_X) < ARCH_W * 0.5 + 0.8:
					continue
				_window(glass if rng.randf() < 0.65 else dark_glass, wood, dressed, door, xf, Vector3(x, y, d * 0.5 + (jetty if y > stone_h else 0.0)), win, 1.0, rng.randf() < 0.3)
				var back := xf * Vector3(x, y - 0.5, -d * 0.5 - 0.3)
				if k % 2 == 0 and hm.height(back.x, back.z) < back.y:   # no windows under the hill
					_window(glass if rng.randf() < 0.65 else dark_glass, wood, dressed, door, xf, Vector3(x, y, -d * 0.5 - (jetty if y > stone_h else 0.0)), win, -1.0, false)
		_dress(greens, yard, yard_solids, h, xf, floor_y, Vector3(w, wall_h, d), pitch, look)
	if not also.is_empty():
		_works(also, walls, wood, thatch, slate, smoke_points, look)
		_fences(also.fences, walls, wood)
		_hedges(also.fences, hedge)
		_ricks(also.ricks, thatch, look)
		Crops.lay(self, hm, also.beds, _mats["earth"], NEAR_END + 60.0, look)
	var mesh := ArrayMesh.new()
	var pairs: Array = []
	for k in PAINTS.size():
		pairs.append([paints[k], "paint_%d" % k])
	for pair in pairs + [[walls, "stone"], [plaster, "plaster"], [thatch, "thatch"], [straw, "straw"], [slate, "slate"], [wood, "wood"], [pot, "pot"], [dressed, "dressed"], [hedge, "hedge"], [glass, "glass"], [dark_glass, "dark_glass"], [iron, "iron"]]:
		var st: SurfaceTool = pair[0]
		# An empty surface cannot be committed (nor its tangents made): skip it, whatever it is.
		if not _filled.has(st):
			continue
		st.generate_tangents()
		MeshKit.finish(st, mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mats[pair[1]])
	if mesh.get_surface_count() == 0:   # a place with no houses of this kind
		return
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	# Far off, the same walls, roofs, chimneys and lit windows without the small work.
	var far := MeshInstance3D.new()
	far.mesh = _plain_mesh(also.get("fences", []), also.get("ricks", []))
	var reach := NEAR_END + Vector2(mi.get_aabb().size.x, mi.get_aabb().size.z).length() * 0.5
	mi.visibility_range_end = reach
	far.visibility_range_begin = reach
	# The two must change over at one distance, so both are measured from the same middle.
	far.custom_aabb = mi.get_aabb()
	add_child(far)
	# Its shadow is the plain mesh's, except on the higher settings (set_quality): glazing bars and
	# pegs cost as much again in each of the sun's shadow maps, and hardly show there.
	var caster := MeshInstance3D.new()
	caster.mesh = far.mesh
	caster.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	caster.visibility_range_end = reach
	caster.custom_aabb = mi.get_aabb()
	add_child(caster)
	_shadows.append([mi, caster])
	# Walls, roofs, steps and fences are solid.
	var faces := far.mesh.get_faces()
	for f: Array in also.get("fences", []):
		if f[2] == "rails":
			var a := Vector3(f[0].x, hm.height(f[0].x, f[0].y), f[0].y)
			var b := Vector3(f[1].x, hm.height(f[1].x, f[1].y), f[1].y)
			for v: Vector3 in [a, b, b + Vector3(0, 1.1, 0), a, b + Vector3(0, 1.1, 0), a + Vector3(0, 1.1, 0)]:
				faces.append(v)
	_solid(faces)
	Bree.add_smoke(self, smoke_points)
	if _filled.has(greens):
		var gm := MeshKit.finish(greens)
		gm.surface_set_material(0, _ivy_material())
		var gi := MeshInstance3D.new()
		gi.mesh = gm
		gi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		_add_green(gi)
	if _filled.has(yard):
		yard.generate_tangents()
		var ym := MeshKit.finish(yard)
		ym.surface_set_material(0, _mats["yard"])
		var yi := MeshInstance3D.new()
		yi.mesh = ym
		_add_green(yi)
		var body := StaticBody3D.new()
		for y: Array in yard_solids:
			var cs := CollisionShape3D.new()
			var shape := BoxShape3D.new()
			shape.size = y[1]
			cs.shape = shape
			cs.transform = y[0]
			body.add_child(cs)
		_yard_bodies.append(body)
		add_child(body)

func _make_materials() -> void:
	_mats["stone"] = _tex_mat("stacked_stone_wall", 0.5)
	_mats["hedge"] = TreeFactory.hedge_body_material()
	(_mats["stone"] as StandardMaterial3D).albedo_color = Color(0.86, 0.85, 0.83)
	_mats["plaster"] = _tex_mat("plastered_wall_02", 0.33)
	_mats["thatch"] = Roofing.thatch(Roofing.OLD, 0.3, false)    # (world/roofing.gd: the one thatch rule)
	_mats["straw"] = Roofing.thatch(Roofing.NEW, 0.3, false)
	_mats["slate"] = _tex_mat("roof_slates_02", 0.4)
	_mats["wood"] = _tex_mat("oak_wood_planks", 0.6)
	# Old oak, dark with age (frames, beams, bargeboards); lime plaster, warm, not white.
	(_mats["wood"] as StandardMaterial3D).albedo_color = Color(0.62, 0.56, 0.49)
	(_mats["plaster"] as StandardMaterial3D).albedo_color = Color(0.93, 0.87, 0.76)
	_mats["dressed"] = _tex_mat("dressed_stone", 0.5)     # sills, lintels, corner stones: each cut from one piece
	(_mats["dressed"] as StandardMaterial3D).albedo_color = Color(0.92, 0.89, 0.82)
	(_mats["slate"] as StandardMaterial3D).albedo_color = Color(0.5, 0.55, 0.6)   # the picture is of pale slates
	for k: String in ["stone", "plaster", "thatch", "straw", "slate"]:
		(_mats[k] as StandardMaterial3D).vertex_color_use_as_albedo = true
	(_mats["slate"] as StandardMaterial3D).cull_mode = BaseMaterial3D.CULL_DISABLED   # seen from above and below
	for k in PAINTS.size():
		_mats["paint_%d" % k] = _tex_mat("oak_wood_planks", 0.6)
		(_mats["paint_%d" % k] as StandardMaterial3D).albedo_color = PAINTS[k]
	_mats["earth"] = _tex_mat("brown_mud_02", 0.6)
	_mats["yard"] = _tex_mat("oak_wood_planks", 0.6)
	(_mats["yard"] as StandardMaterial3D).vertex_color_use_as_albedo = true
	var clay := StandardMaterial3D.new()
	clay.albedo_color = Color(0.55, 0.3, 0.2)
	clay.roughness = 0.9
	_mats["pot"] = clay
	window_mat = StandardMaterial3D.new()
	window_mat.albedo_color = Color(0.05, 0.05, 0.06)
	window_mat.roughness = 0.15
	window_mat.metallic_specular = 0.8
	window_mat.emission_enabled = true
	window_mat.emission = Color(1.0, 0.62, 0.28)
	window_mat.emission_energy_multiplier = 0.0
	_mats["glass"] = window_mat
	var dark := StandardMaterial3D.new()
	dark.albedo_color = Color(0.05, 0.05, 0.06)
	dark.roughness = 0.15
	dark.metallic_specular = 0.8
	_mats["dark_glass"] = dark
	var smithed := StandardMaterial3D.new()      # hinges, straps and rings, black from the forge
	smithed.albedo_color = Color(0.075, 0.07, 0.068)
	smithed.metallic = 0.4
	smithed.roughness = 0.62
	_mats["iron"] = smithed

func _tex_mat(n: String, _scale: float) -> StandardMaterial3D:
	var m := StandardMaterial3D.new()
	var p := "res://assets/textures/%s/%s" % [n, n]
	m.albedo_texture = load(p + "_diff.jpg")
	m.normal_enabled = true
	m.normal_texture = load(p + "_nor.jpg")
	m.roughness_texture = load(p + "_rough.jpg")
	m.metallic_specular = 0.2   # earth, stone, wood and thatch do not glare against the sun
	return m

## Lit windows from dusk to dawn.
func set_night(amount: float) -> void:
	window_mat.emission_energy_multiplier = amount * 3.0

## Hangs an inn's sign from its bracket, its faces up and down the street, or `along` the wall.
var signs := {}      # the inn's name -> [its signs]
func _hang(sign_: InnSign, xf: Transform3D, at: Vector3, h: Dictionary, across := true) -> void:
	add_child(sign_)
	sign_.transform = xf * Transform3D(Basis(Vector3.UP, PI * 0.5 if across else 0.0), at)
	var whose := String(h.get("name", "The Prancing Pony"))
	if not signs.has(whose):
		signs[whose] = []
	signs[whose].append(sign_)

## A box in a house's local frame, UVs in metres times `uv_scale` so textures keep their size.
var _cut: SurfaceTool      # the surface of cut stone
func _box(st: SurfaceTool, xf: Transform3D, centre: Vector3, size: Vector3, uv_scale: float) -> void:
	_filled[st] = true
	var h := size * 0.5
	var faces := [
		[Vector3(0, 0, 1), Vector3(1, 0, 0), Vector3(0, 1, 0), h.z, size.x, size.y],
		[Vector3(0, 0, -1), Vector3(-1, 0, 0), Vector3(0, 1, 0), h.z, size.x, size.y],
		[Vector3(1, 0, 0), Vector3(0, 0, -1), Vector3(0, 1, 0), h.x, size.z, size.y],
		[Vector3(-1, 0, 0), Vector3(0, 0, 1), Vector3(0, 1, 0), h.x, size.z, size.y],
		[Vector3(0, 1, 0), Vector3(1, 0, 0), Vector3(0, 0, -1), h.y, size.x, size.z],
		[Vector3(0, -1, 0), Vector3(1, 0, 0), Vector3(0, 0, 1), h.y, size.x, size.z],
	]
	for f in faces:
		var n: Vector3 = f[0]
		var u: Vector3 = f[1]
		var v: Vector3 = f[2]
		var c: Vector3 = centre + n * f[3]
		var hu: float = f[4] * 0.5
		var hv: float = f[5] * 0.5
		var q := [c - u * hu - v * hv, c + u * hu - v * hv, c + u * hu + v * hv, c - u * hu + v * hv]
		var uv := [Vector2(0, f[5]), Vector2(f[4], f[5]), Vector2(f[4], 0), Vector2(0, 0)]
		if _planks.has(st) and f[5] > f[4]:   # upright timber: the grain runs up it
			for i in 4:
				uv[i] = Vector2(uv[i].y, uv[i].x)
		if _cut == st:      # (no two cut stones show the same piece of the picture)
			var off := Vector2(fposmod(centre.x * 0.37 + centre.y * 0.73, 1.0), fposmod(centre.z * 0.53 + centre.y * 0.41 + centre.x * 0.19, 1.0)) / uv_scale
			for i in 4:
				uv[i] += off
		for i in [0, 2, 1, 0, 3, 2]:
			st.set_color(_tint)
			st.set_normal(xf.basis * n)
			st.set_uv(uv[i] * uv_scale)
			st.add_vertex(xf * q[i])

## The four walls of a house standing at local `foot` (the middle of its floor), in one picture that
## runs unbroken round the corners. Old walls are not one colour: damp and dirty at the foot, dark
## under the eaves, a little lighter and darker from place to place. Same planes, so windows fit.
func _walls(st: SurfaceTool, xf: Transform3D, foot: Vector3, size: Vector3, tint: Color, rng: RandomNumberGenerator) -> void:
	_filled[st] = true
	var h := size.y
	var ys := [0.0, 0.45, 1.1, h - 0.7, h]
	var shade := [Color(0.5, 0.52, 0.44), Color(0.8, 0.8, 0.75), Color(1, 1, 1), Color(1, 1, 1), Color(0.7, 0.69, 0.68)]
	var along0 := 0.0
	for face: Array in [[Vector3(0, 0, 1), Vector3(1, 0, 0), size.x, size.z], [Vector3(1, 0, 0), Vector3(0, 0, -1), size.z, size.x], [Vector3(0, 0, -1), Vector3(-1, 0, 0), size.x, size.z], [Vector3(-1, 0, 0), Vector3(0, 0, 1), size.z, size.x]]:
		var n: Vector3 = face[0]
		var u: Vector3 = face[1]
		var cols := maxi(3, int(face[2] / 1.8))
		var at := func(i: int, j: int) -> Vector3:
			return foot + n * face[3] * 0.5 + u * (float(i) / cols - 0.5) * face[2] + Vector3(0, ys[j], 0)
		var col: Array = []
		for j in ys.size():
			for i in cols + 1:
				var c: Color = tint * shade[j] * rng.randf_range(0.88, 1.1)
				col.append(Color(c.r, c.g, c.b))
		for j in ys.size() - 1:
			for i in cols:
				for k: Array in [[i, j], [i + 1, j + 1], [i + 1, j], [i, j], [i, j + 1], [i + 1, j + 1]]:
					st.set_color(col[k[1] * (cols + 1) + k[0]])
					st.set_normal(xf.basis * n)
					st.set_uv(Vector2(along0 + float(k[0]) / cols * face[2], -ys[k[1]]) * 0.33)
					st.add_vertex(xf * (at.call(k[0], k[1]) as Vector3))
		along0 += face[2]

## A pitched roof over a rectangle (ridge along local X, or along Z when `along_z`), with eaves.
## Old roofs are not flat: the ridge sags between the gables and the slopes wander a little. Thatch
## is `t` thick with round edges and a cut ridge of newer straw; slate has ridge tiles and
## barge-boards in `trim`. The gables below are closed in `wall`, the wall's own stuff.
func _gable_roof(st: SurfaceTool, trim: SurfaceTool, wall: SurfaceTool, xf: Transform3D, base: Vector3, size: Vector3, pitch: float, along_z: bool, t: float, tint: Color, wall_tint: Color, rng: RandomNumberGenerator) -> void:
	_filled[st] = true
	var thick := t > 0.2
	var w := size.z if along_z else size.x
	var d := size.x if along_z else size.z
	var over := 0.5 + t * 0.5
	var hw := w * 0.5 + over * 0.6
	var hd := d * 0.5 + over
	var rot := Basis(Vector3.UP, PI * 0.5) if along_z else Basis()
	var lx := Transform3D(xf.basis * rot, xf * base)
	var drop := over * pitch / (d * 0.5)
	var sag := rng.randf_range(0.08, 0.2) if thick else rng.randf_range(0.03, 0.09)
	var cols := clampi(int(w / 1.5), 4, 14)
	# How far across (0 at one verge, 1 at the other) and up (0 eave, 1 ridge) each row of points is.
	var us: Array = []
	for i in cols + 1:
		us.append(float(i) / cols)
	var vs: Array = [0.0, 0.35, 0.7, 1.0]
	if thick:   # points close to the edges, to round them
		us.insert(1, 0.03)
		us.insert(us.size() - 1, 0.97)
		vs.insert(1, 0.07)
	var dip := func(u: float) -> float:
		return sag * 4.0 * u * (1.0 - u)
	for side: float in [-1.0, 1.0]:
		var n := Vector3(0, hd, (pitch + drop) * side).normalized()
		var slope_len := Vector2(hd, pitch + drop).length()
		var under := func(u: float, v: float) -> Vector3:
			return Vector3((u * 2.0 - 1.0) * hw, lerpf(-drop, pitch, v) - dip.call(u) * v, hd * side * (1.0 - v))
		var pts: Array = []
		var cs: Array = []
		for j in vs.size():
			for i in us.size():
				var u: float = us[i]
				var v: float = vs[j]
				var lift := t
				if thick:
					if j == 0:
						lift *= 0.55
					if i == 0 or i == us.size() - 1:
						lift *= 0.6
				var wander := rng.randf_range(-0.035, 0.035) if v > 0.1 and v < 1.0 and u > 0.05 and u < 0.95 else 0.0
				pts.append((under.call(u, v) as Vector3) + n * (lift + wander * (1.0 if thick else 0.4)))
				# Darker and greener toward the eaves, where the wet runs, and from place to place.
				var c := tint * lerpf(0.78, 1.04, v) * rng.randf_range(0.86, 1.1)
				var moss := rng.randf_range(0.0, 0.2) * (1.0 - v)
				cs.append(Color(c.r * (1.0 - moss), c.g, c.b * (1.0 - moss)))
		var row := us.size()
		for j in vs.size() - 1:
			for i in row - 1:
				for k: int in ([0, 2, 1, 0, 3, 2] if side > 0 else [0, 1, 2, 0, 2, 3]):
					var ii := i + (1 if k == 1 or k == 2 else 0)
					var jj := j + (1 if k >= 2 else 0)
					var id := jj * row + ii
					st.set_color(cs[id])
					st.set_normal(lx.basis * _roof_normal(pts, row, vs.size(), ii, jj, side))
					st.set_uv(Vector2(us[ii] * hw * 2.0, (1.0 - vs[jj]) * slope_len) * 0.4)
					st.add_vertex(lx * (pts[id] as Vector3))
		# The underside, the eave's edge and the two verges, following the same line.
		_tint = tint * 0.7
		var out := Vector3(0, 0, side).slide(n).normalized()
		for i in row - 1:
			var a: float = us[i]
			var b: float = us[i + 1]
			var e0: Vector3 = under.call(a, 0.0)
			var e1: Vector3 = under.call(b, 0.0)
			var r1: Vector3 = under.call(b, 1.0)
			var r0: Vector3 = under.call(a, 1.0)
			var x0 := a * hw * 2.0
			var x1 := b * hw * 2.0
			_quad(st, lx, [e0, e1, r1, r0], [Vector2(x0, slope_len), Vector2(x1, slope_len), Vector2(x1, 0), Vector2(x0, 0)], [0, 1, 2, 0, 2, 3] if side > 0 else [0, 2, 1, 0, 3, 2], -n, 0.4)
			_quad(st, lx, [e0, e1, pts[i + 1], pts[i]], [Vector2(x0, t), Vector2(x1, t), Vector2(x1, 0), Vector2(x0, 0)], [0, 2, 1, 0, 3, 2] if side > 0 else [0, 1, 2, 0, 2, 3], out, 0.4)
		for e: int in [0, 1]:
			var i := 0 if e == 0 else row - 1
			var flip := (e == 0) == (side > 0)
			for j in vs.size() - 1:
				var lo: Vector3 = under.call(us[i], vs[j])
				var hi: Vector3 = under.call(us[i], vs[j + 1])
				var y0: float = (1.0 - vs[j]) * slope_len
				var y1: float = (1.0 - vs[j + 1]) * slope_len
				_quad(st, lx, [lo, hi, pts[(j + 1) * row + i], pts[j * row + i]], [Vector2(0, y0), Vector2(0, y1), Vector2(t, y1), Vector2(t, y0)], [0, 1, 2, 0, 2, 3] if flip else [0, 2, 1, 0, 3, 2], Vector3(-1.0 if e == 0 else 1.0, 0, 0), 0.4)
		# Barge-boards along the verges of a slate roof.
		if not thick:
			_tint = Color.WHITE
			for end: float in [-1.0, 1.0]:
				var a := Vector3(end * (hw + 0.03), -drop - 0.12, hd * side)
				var b := Vector3(end * (hw + 0.03), pitch + t * 0.5, 0)
				var bxf := lx * Transform3D(Basis(Vector3.RIGHT, atan2(b.y - a.y, -(b.z - a.z))), (a + b) * 0.5)
				_box(trim, bxf, Vector3.ZERO, Vector3(0.05, 0.22, a.distance_to(b)), 1.0)
	if thick:
		_cut_ridge(st, lx, hw, hd, pitch, drop, t, dip, tint)
	else:   # ridge tiles, one after another along the sagging ridge
		_tint = tint * 0.85
		var tiles := int(hw * 2.0 / 0.9)
		for i in tiles:
			var u := (i + 0.5) / tiles
			var at := Vector3((u * 2.0 - 1.0) * hw, pitch + t * 0.9 - dip.call(u), 0)
			_box(st, lx * Transform3D(Basis(Vector3.RIGHT, PI * 0.25), at), Vector3.ZERO, Vector3(hw * 2.0 / tiles - 0.015, 0.21 + 0.02 * (i % 2), 0.21 + 0.02 * (i % 2)), 0.4)
	# The gables, in the wall's own stone or plaster.
	_filled[wall] = true
	for end: float in [-1.0, 1.0]:
		var a := Vector3(w * 0.5 * end, 0, -d * 0.5)
		var b := Vector3(w * 0.5 * end, 0, d * 0.5)
		var c := Vector3(w * 0.5 * end, pitch - dip.call(0.03), 0)
		for v: Vector3 in ([a, b, c] if end > 0 else [a, c, b]):
			wall.set_color(wall_tint * (0.95 if v.y > 0.1 else 0.78))
			wall.set_normal(lx.basis * Vector3(end, 0, 0))
			wall.set_uv(Vector2(-v.z * end, -v.y) * 0.33)
			wall.add_vertex(lx * v)
	_tint = Color.WHITE

## The slope's normal at a point of the roof's net, from its neighbours (so the light rolls over it).
func _roof_normal(pts: Array, row: int, rows: int, i: int, j: int, side: float) -> Vector3:
	var a: Vector3 = pts[j * row + mini(i + 1, row - 1)] - pts[j * row + maxi(i - 1, 0)]
	var b: Vector3 = pts[mini(j + 1, rows - 1) * row + i] - pts[maxi(j - 1, 0) * row + i]
	return (a.cross(b) * side).normalized()

## A thatched roof's ridge: a saddle of newer straw over the top, its lower edge cut in points.
func _cut_ridge(st: SurfaceTool, lx: Transform3D, hw: float, hd: float, pitch: float, drop: float, t: float, dip: Callable, tint: Color) -> void:
	var points := int(hw * 2.0 / 0.45) * 2
	var slope := Vector2(hd, pitch + drop)
	var straw := tint * 1.22
	for side: float in [-1.0, 1.0]:
		var n := Vector3(0, hd, (pitch + drop) * side).normalized()
		var down := Vector3(0, -slope.y, hd * side).normalized()
		for i in points:
			var q: Array = []
			var uv: Array = []
			for k: int in [i, i + 1]:
				var u := float(k) / points
				var top := Vector3((u * 2.0 - 1.0) * (hw + 0.03), pitch - dip.call(u), 0)
				var reach := 0.62 if k % 2 == 0 else 0.86
				q.append(top + Vector3(0, (t + 0.09) / n.y, 0))
				q.append(top + n * (t + 0.09) + down * reach)
				q.append(top + n * (t - 0.05) + down * (reach + 0.03))
				for r: float in [0.0, reach, reach + 0.12]:
					uv.append(Vector2(u * hw * 2.0, r))
			for k: Array in [[0, 1, straw, n], [1, 2, straw * 0.6, down]]:
				_tint = k[2]
				_quad(st, lx, [q[k[1]], q[3 + k[1]], q[3 + k[0]], q[k[0]]], [uv[k[1]], uv[3 + k[1]], uv[3 + k[0]], uv[k[0]]], [0, 2, 1, 0, 3, 2] if side > 0 else [0, 1, 2, 0, 2, 3], k[3], 0.4)

## What time and people add: weeds along the foot of the walls, ivy up some of them, a barrel or a
## crate and a stack of firewood by the gable (never by the front door, where people stand).
func _dress(greens: SurfaceTool, yard: SurfaceTool, solids: Array, h: Dictionary, xf: Transform3D, floor_y: float, size: Vector3, pitch: float, rng: RandomNumberGenerator) -> void:
	_filled[greens] = true
	var hx := size.x * 0.5
	var hz := size.z * 0.5
	var ground := func(x: float, z: float) -> float:
		var p := xf * Vector3(x, 0, z)
		return hm.height(p.x, p.z) - floor_y
	var door_x: float = size.x * TownPlan.DOOR_X
	for face: Array in [[Vector3(0, 0, 1), hx, hz], [Vector3(0, 0, -1), hx, hz], [Vector3(1, 0, 0), hz, hx], [Vector3(-1, 0, 0), hz, hx]]:
		var n: Vector3 = face[0]
		var along := Vector3(n.z, 0, -n.x)
		var reach: float = face[1]
		if h.kind == "inn" and n.z < 0.0:
			continue
		var x := -reach
		while x < reach:
			x += rng.randf_range(0.35, 1.3)
			var foot: Vector3 = n * (face[2] + 0.28) + along * minf(x, reach)
			if n.z > 0.0 and absf(foot.x - door_x) < 1.1:
				continue
			var size_ := rng.randf_range(0.3, 0.65)
			var g: float = ground.call(foot.x, foot.z)
			for k in 2:
				TreeFactory._card(greens, rng, xf * (foot + Vector3(rng.randf_range(-0.15, 0.15), g + size_ * 0.32, 0)), size_, xf.basis * (n + Vector3(rng.randf_range(-0.6, 0.6), 0.5, rng.randf_range(-0.6, 0.6))).normalized())
	# Ivy: a climbing patch on the back or a gable, thinning as it goes up.
	if h.kind == "house" and rng.randf() < 0.4:
		var end := -1.0 if rng.randf() < 0.5 else 1.0
		var root := rng.randf_range(-hz * 0.5, hz * 0.5)
		var top := size.y * rng.randf_range(0.55, 1.0)
		for k in 110:
			var up := rng.randf() * rng.randf_range(0.5, 1.0)
			var z := root + rng.randfn(0.0, 0.45 + up * 0.7)
			var y := lerpf(minf(0.0, ground.call(end * hx, z)), top, up)
			if absf(z) < hz - 0.1:
				TreeFactory._card(greens, rng, xf * Vector3(end * (hx + rng.randf_range(0.05, 0.16)), y, z), rng.randf_range(0.35, 0.6), xf.basis * Vector3(end, 0.25, rng.randf_range(-0.3, 0.3)).normalized())
	if h.kind == "house" or h.kind == "lodge":
		var end := -1.0 if rng.randf() < 0.5 else 1.0
		var z := hz - 0.6
		for k in rng.randi_range(0, 3):
			var pick := rng.randf()
			var long := 1.5 if pick > 0.65 else 0.75
			var x := end * (hx + 0.55)
			z -= long * 0.5
			if z < -hz + 0.8:
				break
			var at := xf * Transform3D(Basis(Vector3.UP, 0.0 if pick > 0.65 else rng.randf_range(-0.3, 0.3)), Vector3(x, ground.call(x, z), z))
			var tall := 0.9
			if pick < 0.4:
				_barrel(yard, at)
			elif pick <= 0.65:
				tall = 0.55
				_crate(yard, at)
			else:
				_firewood(yard, at, end, rng)
			solids.append([at * Transform3D(Basis(), Vector3(0, tall * 0.5, 0)), Vector3(0.65, tall, long * 0.9)])
			z -= long * 0.5 + 0.12
	_tint = Color.WHITE

## A small oak barrel, bellied, with dark iron hoops.
func _barrel(st: SurfaceTool, xf: Transform3D) -> void:
	_filled[st] = true
	var sides := 10
	var rows := [[0.0, 0.27], [0.16, 0.315], [0.17, 0.325], [0.23, 0.335], [0.24, 0.325], [0.45, 0.345], [0.62, 0.325], [0.63, 0.335], [0.69, 0.325], [0.7, 0.315], [0.88, 0.27]]
	for r in rows.size() - 1:
		_tint = Color(0.3, 0.3, 0.32) if r == 2 or r == 7 else Color(0.8, 0.72, 0.62)
		for i in sides:
			var a := TAU * i / sides
			var b := TAU * (i + 1) / sides
			var ends: Array = []
			for k: Array in [[a, r], [b, r], [b, r + 1], [a, r + 1]]:
				ends.append(Vector3(sin(k[0]) * rows[k[1]][1], rows[k[1]][0], cos(k[0]) * rows[k[1]][1]))
			var uv := [Vector2(rows[r][0], i * 0.2), Vector2(rows[r][0], i * 0.2 + 0.2), Vector2(rows[r + 1][0], i * 0.2 + 0.2), Vector2(rows[r + 1][0], i * 0.2)]
			_quad(st, xf, ends, uv, [0, 2, 1, 0, 3, 2], Vector3(sin((a + b) * 0.5), 0, cos((a + b) * 0.5)), 1.0)
	_tint = Color(0.7, 0.64, 0.56)
	for i in sides:   # the lid, a little below the rim
		var a := TAU * i / sides
		var b := TAU * (i + 1) / sides
		var q := [Vector3(0, 0.86, 0), Vector3(sin(a) * 0.27, 0.86, cos(a) * 0.27), Vector3(sin(b) * 0.27, 0.86, cos(b) * 0.27)]
		_quad(st, xf, q, [Vector2(q[0].x, q[0].z), Vector2(q[1].x, q[1].z), Vector2(q[2].x, q[2].z)], [0, 2, 1], Vector3.UP, 1.0)

## A plank crate with corner posts and rails.
func _crate(st: SurfaceTool, xf: Transform3D) -> void:
	_tint = Color(0.95, 0.9, 0.82)
	_box(st, xf, Vector3(0, 0.27, 0), Vector3(0.5, 0.5, 0.6), 1.0)
	_tint = Color(0.68, 0.62, 0.55)
	for x: float in [-1.0, 1.0]:
		for z: float in [-1.0, 1.0]:
			_box(st, xf, Vector3(x * 0.25, 0.27, z * 0.3), Vector3(0.07, 0.54, 0.07), 1.0)
		for y: float in [0.06, 0.5]:
			_box(st, xf, Vector3(x * 0.26, y, 0), Vector3(0.04, 0.08, 0.6), 1.0)

## Split logs stacked against the gable, their pale sawn ends outward (`side`: which way is out).
func _firewood(st: SurfaceTool, xf: Transform3D, side: float, rng: RandomNumberGenerator) -> void:
	_filled[st] = true
	for row in 6:
		for i in 9 - row % 2:
			var r := rng.randf_range(0.065, 0.085)
			var c := Vector3(-side * 0.22, 0.08 + row * 0.135, -0.64 + i * 0.16 + (row % 2) * 0.08)
			var out := side * rng.randf_range(0.4, 0.5)
			var turn := rng.randf() * TAU
			var rim: Array = []
			for k in 5:
				rim.append(Vector3(0, sin(turn + TAU * k / 5), cos(turn + TAU * k / 5)) * r)
			for k in 5:
				var a: Vector3 = c + rim[k]
				var b: Vector3 = c + rim[(k + 1) % 5]
				var n: Vector3 = (rim[k] + rim[(k + 1) % 5]).normalized()
				var o := Vector3(out, 0, 0)
				_tint = Color(0.4, 0.34, 0.29) * rng.randf_range(0.8, 1.15)
				_quad(st, xf, [a, b, b + o, a + o], [Vector2(0, 0), Vector2(0, 0.1), Vector2(0.5, 0.1), Vector2(0.5, 0)], [0, 1, 2, 0, 2, 3] if side > 0 else [0, 2, 1, 0, 3, 2], n, 1.0)
				_tint = Color(1.5, 1.35, 1.1)
				_quad(st, xf, [c + o, a + o, b + o], [Vector2(0, 0), Vector2(rim[k].y, rim[k].z), Vector2(rim[(k + 1) % 5].y, rim[(k + 1) % 5].z)], [0, 1, 2] if side > 0 else [0, 2, 1], Vector3(side, 0, 0), 1.0)

## Ivy and weeds: the hedges' leaves, green all year and hardly stirring.
func _ivy_material() -> ShaderMaterial:
	return weed_material()

static var _weeds: ShaderMaterial
static func weed_material() -> ShaderMaterial:
	if _weeds == null:
		var m: ShaderMaterial = TreeFactory.hedge_material().duplicate()
		m.set_shader_parameter("autumn_amount", 0.03)
		m.set_shader_parameter("leaf_left", 1.0)
		m.set_shader_parameter("wind_strength", 0.0)
		_weeds = m
	return _weeds

## A settlement's greenery or yard things: shown while the camera is near the settlement, not at Low.
func _add_green(node: GeometryInstance3D) -> void:
	var box := AABB(node.get_aabb())
	node.visibility_range_end = GREENS_END + Vector2(box.size.x, box.size.z).length() * 0.5
	_greens.append(node)
	add_child(node)

## Quality: Low leaves out the ivy, weeds and yard things.
func set_quality(level: int) -> void:
	for s: Array in _shadows:
		s[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if level > 2 else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		s[1].visible = level <= 2
	for g in _greens:
		g.visible = level > 0
	for b in _yard_bodies:   # nothing unseen to walk into
		b.process_mode = Node.PROCESS_MODE_INHERIT if level > 0 else Node.PROCESS_MODE_DISABLED

func _quad(st: SurfaceTool, lx: Transform3D, q: Array, uv: Array, order: Array, n: Vector3, uv_scale: float) -> void:
	for i: int in order:
		st.set_color(_tint)
		st.set_normal(lx.basis * n)
		st.set_uv((uv[i] as Vector2) * uv_scale)
		st.add_vertex(lx * (q[i] as Vector3))

## A window in a wall face at local `at` (x along the wall, y the middle, z the wall's face;
## `facing` +1 for the front, -1 for the back): dark glass set back in a wooden frame with a cross
## of glazing bars, a stone sill under it and a lintel over it, and open shutters on some.
func _window(glass: SurfaceTool, wood: SurfaceTool, stone: SurfaceTool, paint: SurfaceTool, xf: Transform3D, at: Vector3, size: Vector2, facing: float, shutters: bool) -> void:
	if _round_panes:
		_round_window(glass, wood, xf, at, maxf(size.x, size.y) * 0.5, facing)
		return
	var z := at.z + facing * 0.02
	var fz := at.z + facing * 0.06
	_box(glass, xf, Vector3(at.x, at.y, z), Vector3(size.x, size.y, 0.04), 1.0)
	_panes.append([glass == _lit_glass, xf, at, size, facing])
	var f := 0.09
	_box(wood, xf, Vector3(at.x, at.y + size.y * 0.5 + f * 0.5, fz), Vector3(size.x + f * 2.0, f, 0.1), 1.0)
	_box(wood, xf, Vector3(at.x, at.y - size.y * 0.5 - f * 0.5, fz), Vector3(size.x + f * 2.0, f, 0.1), 1.0)
	for side: float in [-1.0, 1.0]:
		_box(wood, xf, Vector3(at.x + side * (size.x * 0.5 + f * 0.5), at.y, fz), Vector3(f, size.y, 0.1), 1.0)
	_box(wood, xf, Vector3(at.x, at.y, fz), Vector3(0.04, size.y, 0.05), 1.0)
	_box(wood, xf, Vector3(at.x, at.y + size.y * 0.1, fz), Vector3(size.x, 0.04, 0.05), 1.0)
	_box(stone, xf, Vector3(at.x, at.y - size.y * 0.5 - f - 0.05, at.z + facing * 0.1), Vector3(size.x + 0.4, 0.1, 0.22), 0.5)
	_box(stone, xf, Vector3(at.x, at.y + size.y * 0.5 + f + 0.09, at.z + facing * 0.05), Vector3(size.x + 0.5, 0.18, 0.12), 0.5)
	if shutters:
		for side: float in [-1.0, 1.0]:
			_box(paint, xf, Vector3(at.x + side * (size.x + f * 1.5) , at.y, at.z + facing * 0.05), Vector3(size.x * 0.5, size.y + f * 2.0, 0.05), 1.0)

var _round_panes := false      # the house being built is a hobbits' one

## A hobbits' window: round, in a ring of dark wood, with a cross of glazing bars.
const PANE_SIDES := 16
func _round_window(glass: SurfaceTool, wood: SurfaceTool, xf: Transform3D, at: Vector3, r: float, facing: float) -> void:
	_filled[glass] = true
	_filled[wood] = true
	_panes.append([glass == _lit_glass, xf, at, Vector2(r, r) * 1.75, facing])
	var rim := func(k: int, out: float, z: float) -> Vector3:
		var a := TAU * k / PANE_SIDES
		return at + Vector3(sin(a) * out, cos(a) * out, facing * z)
	_tint = Color.WHITE
	var n := Vector3(0, 0, facing)
	var way := [0, 1, 2, 0, 2, 3] if facing < 0.0 else [0, 2, 1, 0, 3, 2]
	for k in PANE_SIDES:
		var mid := at + Vector3(0, 0, facing * 0.03)
		_quad(glass, xf, [mid, rim.call(k, r, 0.03), rim.call(k + 1, r, 0.03)], [Vector2(0.5, 0.5), Vector2(0, 0), Vector2(0.1, 0)], [0, 2, 1] if facing < 0.0 else [0, 1, 2], n, 1.0)
		var a := TAU * (k + 0.5) / PANE_SIDES
		var outward := Vector3(sin(a), cos(a), 0)
		var u0 := k * 0.18
		var u1 := u0 + 0.18
		_quad(wood, xf, [rim.call(k, r + 0.1, 0.1), rim.call(k, r - 0.02, 0.1), rim.call(k + 1, r - 0.02, 0.1), rim.call(k + 1, r + 0.1, 0.1)], [Vector2(u0, 0), Vector2(u0, 0.12), Vector2(u1, 0.12), Vector2(u1, 0)], way, n, 1.0)
		_quad(wood, xf, [rim.call(k, r + 0.1, 0.0), rim.call(k, r + 0.1, 0.1), rim.call(k + 1, r + 0.1, 0.1), rim.call(k + 1, r + 0.1, 0.0)], [Vector2(u0, 0), Vector2(u0, 0.1), Vector2(u1, 0.1), Vector2(u1, 0)], way, outward, 1.0)
	_box(wood, xf, at + Vector3(0, 0, facing * 0.05), Vector3(0.05, r * 2.0, 0.05), 1.0)
	_box(wood, xf, at + Vector3(0, 0, facing * 0.05), Vector3(r * 2.0, 0.05, 0.05), 1.0)

## Timber framing on a plastered house: posts at the corners and beside the ends, a beam at the
## foot of the wall, at each floor and under the eaves, on all four sides.
func _timber_frame(wood: SurfaceTool, xf: Transform3D, w: float, d: float, wall_h: float, storey_h: float, storeys: int) -> void:
	var b := 0.2
	for face: Array in [[Vector3(0, 0, 1), w], [Vector3(0, 0, -1), w], [Vector3(1, 0, 0), d], [Vector3(-1, 0, 0), d]]:
		var n: Vector3 = face[0]
		var len: float = face[1]
		var along := Vector3(-n.z, 0, n.x)
		var off := (d if absf(n.z) > 0.5 else w) * 0.5 + 0.03
		var size_along := Vector3(absf(along.x), 0, absf(along.z))
		var thin := Vector3(absf(n.x), 0, absf(n.z)) * 0.08
		for k in storeys + 1:
			var y := clampf(k * storey_h, b * 0.5, wall_h - b * 0.5)
			_box(wood, xf, n * off + Vector3(0, y, 0), size_along * (len + 0.06) + Vector3(0, b, 0) + thin, 1.0)
		var posts := maxi(2, int(len / 2.2) + 1)
		for k in posts:
			var t := -len * 0.5 + b * 0.5 + k * (len - b) / (posts - 1)
			_box(wood, xf, n * off + along * t + Vector3(0, wall_h * 0.5, 0), size_along * b + Vector3(0, wall_h, 0) + thin, 1.0)

## Quoins: big dressed stones up the corners of a stone house, alternately long and short.
func _quoins(stone: SurfaceTool, xf: Transform3D, w: float, d: float, wall_h: float) -> void:
	var rows := int(wall_h / 0.36)
	for cx: float in [-1.0, 1.0]:
		for cz: float in [-1.0, 1.0]:
			for r in rows:
				var long_x := r % 2 == 0
				var sx := 0.62 if long_x else 0.34
				var sz := 0.34 if long_x else 0.62
				var c := Vector3(cx * (w * 0.5 - sx * 0.5 + 0.03), r * 0.36 + 0.18, cz * (d * 0.5 - sz * 0.5 + 0.03))
				_box(stone, xf, c, Vector3(sx, 0.3, sz), 0.5)

## The thick hedge on the inner side of the dike, broken only at the two gates,
## with heavy wooden gates between stone posts.
func _hedge_and_gates() -> void:
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	_tint = STONES[0]
	var ring: Array = []
	var faces := PackedVector3Array()
	for p: Vector2 in WorldLayout.hedge_line():
		if not WorldLayout.is_gate_gap(p, 6.5):
			ring.append(p)
	for line: Array in Hedge.lines(ring):
		Hedge.grow(self, hm, line, 2.9, 2.5, 7, "BreeHedge")
		for i in range(0, line.size() - 3, 3):   # nobody pushes through it, or jumps over
			var a := Vector3(line[i].x, hm.height(line[i].x, line[i].y) - 0.5, line[i].y)
			var b := Vector3(line[i + 3].x, hm.height(line[i + 3].x, line[i + 3].y) - 0.5, line[i + 3].y)
			var up := Vector3(0, 5.0, 0)
			faces.append_array([a, b, b + up, a, b + up, a + up])
	_solid(faces)
	for g: Vector2 in [WorldLayout.west_gate(), WorldLayout.south_gate()]:
		var idx: int = WorldLayout.ROAD.find(g)
		var dir: Vector2 = ((WorldLayout.ROAD[idx + 1] as Vector2) - (WorldLayout.ROAD[idx - 1] as Vector2)).normalized()
		var facing := atan2(dir.x, dir.y)
		var y := hm.height(g.x, g.y)
		var xf := Transform3D(Basis(Vector3.UP, facing), Vector3(g.x, y, g.y))
		for side: float in [-1.0, 1.0]:
			_box(stone, xf, Vector3(side * 5.0, 1.8, 0), Vector3(1.2, 3.6, 1.2), 0.5)
			# Gate leaves standing open by day.
			var leaf_xf := Transform3D(xf.basis * Basis(Vector3.UP, side * 1.4), xf * Vector3(side * 4.4, 0, 0))
			_box(wood, leaf_xf, Vector3(-side * 2.1, 1.4, 0), Vector3(4.2, 2.8, 0.18), 1.0)
		_box(wood, xf, Vector3(0, 3.8, 0), Vector3(11.0, 0.4, 0.5), 1.0)
	var mesh := ArrayMesh.new()
	for pair: Array in [[stone, "stone"], [wood, "wood"]]:
		pair[0].generate_tangents()
		MeshKit.finish(pair[0], mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mats[pair[1]])
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	add_child(mi)
	_solid(mesh.get_faces())
	_well(TownPlan.well())

func _solid(faces: PackedVector3Array) -> void:
	if faces.is_empty():
		return
	var shape := ConcavePolygonShape3D.new()
	shape.backface_collision = true
	shape.set_faces(faces)
	var cs := CollisionShape3D.new()
	cs.shape = shape
	var body := StaticBody3D.new()
	body.add_child(cs)
	add_child(body)

## The well on the green, across the Road from the Pony: a ring of stone under a small slate roof,
## and a bench beside it.
func _well(c: Vector2) -> void:
	var stone := SurfaceTool.new()
	stone.begin(Mesh.PRIMITIVE_TRIANGLES)
	var wood := SurfaceTool.new()
	wood.begin(Mesh.PRIMITIVE_TRIANGLES)
	var slate := SurfaceTool.new()
	slate.begin(Mesh.PRIMITIVE_TRIANGLES)
	var rng := RandomNumberGenerator.new()
	rng.seed = 5
	var xf := Transform3D(Basis(Vector3.UP, 0.3), Vector3(c.x, hm.height(c.x, c.y), c.y))
	_tint = STONES[2]
	for k in 12:
		var a := TAU * k / 12
		_box(stone, xf * Transform3D(Basis(Vector3.UP, a), Vector3(sin(a), 0, cos(a)) * 1.0), Vector3(0, 0.25, 0), Vector3(0.56, 1.3, 0.34), 0.5)
	_tint = Color(0.1, 0.1, 0.1)
	_box(stone, xf, Vector3(0, 0.1, 0), Vector3(1.5, 0.1, 1.5), 0.5)   # dark water a long way down
	_tint = Color.WHITE
	for side: float in [-1.0, 1.0]:
		_box(wood, xf, Vector3(side * 1.15, 1.2, 0), Vector3(0.16, 2.5, 0.16), 1.0)
	_box(wood, xf, Vector3(0, 1.75, 0), Vector3(2.3, 0.2, 0.2), 1.0)          # the winding beam
	_box(wood, xf, Vector3(0.2, 1.2, 0), Vector3(0.03, 1.0, 0.03), 1.0)
	_box(wood, xf, Vector3(0.2, 0.75, 0), Vector3(0.34, 0.36, 0.34), 1.0)
	_gable_roof(slate, wood, wood, xf, Vector3(0, 2.4, 0), Vector3(2.4, 0, 1.6), 0.8, false, SLATE_T, SLATES[3], Color.WHITE, rng)
	var bench := xf * Transform3D(Basis(Vector3.UP, 0.5), Vector3(-3.4, 0, 1.4))
	bench.origin.y = hm.height(bench.origin.x, bench.origin.z)
	_box(wood, bench, Vector3(0, 0.45, 0), Vector3(1.9, 0.08, 0.42), 1.0)
	for side: float in [-1.0, 1.0]:
		_box(wood, bench, Vector3(side * 0.75, 0.2, 0), Vector3(0.1, 0.5, 0.36), 1.0)
	var mesh := ArrayMesh.new()
	for pair: Array in [[stone, "stone"], [wood, "wood"], [slate, "slate"]]:
		pair[0].generate_tangents()
		MeshKit.finish(pair[0], mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mats[pair[1]])
	var mi := MeshInstance3D.new()
	mi.mesh = mesh
	mi.visibility_range_end = 220.0
	add_child(mi)
	_solid(mesh.get_faces())

const ARCH_X := 4.0            # the Pony's arch to its yard: where along the front, and how wide
const ARCH_W := 4.4
## The two stretches of the inn's front either side of its arch: [middle, length].
func _beside_arch(w: float) -> Array:
	var a := ARCH_X - ARCH_W * 0.5
	var b := ARCH_X + ARCH_W * 0.5
	return [Vector2((a - w * 0.5) * 0.5, a + w * 0.5), Vector2((b + w * 0.5) * 0.5, w * 0.5 - b)]

## The arch itself: a round head of dressed stones at each end, beams over the way through.
func _arch(walls: SurfaceTool, dressed: SurfaceTool, wood: SurfaceTool, xf: Transform3D, d: float, height: float, tint: Color) -> void:
	_tint = tint * 0.6
	_box(walls, xf, Vector3(ARCH_X, height - 0.02, 0), Vector3(ARCH_W, 0.04, d), 0.5)
	for z: float in [-1.0, 1.0]:
		_tint = tint
		var steps := 13
		for k in steps:   # the stones over the round head, cut to a curve
			var x := (float(k) + 0.5) / steps * 2.0 - 1.0
			var under := 1.75 + 1.1 * sqrt(maxf(0.0, 1.0 - x * x))
			_box(walls, xf, Vector3(ARCH_X + x * ARCH_W * 0.5, (under + height) * 0.5, z * (d * 0.5 - 0.25)), Vector3(ARCH_W / steps, height - under, 0.5), 0.5)
		for k in 11:
			var a := PI * (k + 0.5) / 11.0
			var at := Vector3(ARCH_X + cos(a) * (ARCH_W * 0.5 + 0.12), 1.75 + sin(a) * 1.22, z * (d * 0.5 + 0.02))
			_box(dressed, xf * Transform3D(Basis(Vector3.BACK, a - PI * 0.5), at), Vector3.ZERO, Vector3(0.6, 0.34, 0.14), 0.5)
	for k in int(d / 1.6):
		_box(wood, xf, Vector3(ARCH_X, height - 0.16, -d * 0.5 + 1.0 + k * 1.6), Vector3(ARCH_W, 0.22, 0.2), 1.0)

## How tall each working building is to the eaves, and its roof's rise.
const WORK_H := {"shed": Vector2(2.0, 1.2), "byre": Vector2(2.3, 1.9), "barn": Vector2(3.6, 3.8), "stable": Vector2(3.0, 2.8), "smithy": Vector2(2.8, 2.8), "woodyard": Vector2(3.2, 3.0)}

## Sheds, byres, barns, the smithy and the Pony's stables: plain walls of planks or rough stone, a
## wide plank door to the yard, no glass; only the smithy has a chimney.
func _works(also: Dictionary, walls: SurfaceTool, wood: SurfaceTool, thatch: SurfaceTool, slate: SurfaceTool, smoke: Array, rng: RandomNumberGenerator) -> void:
	for h: Dictionary in also.works:
		var tall: Vector2 = WORK_H[h.kind]
		var w: float = h.size.x
		var d: float = h.size.y
		var lo := INF
		var hi := -INF
		for c in TownPlan.corners(h):
			lo = minf(lo, hm.height(c.x, c.y))
			hi = maxf(hi, hm.height(c.x, c.y))
		if h.kind == "woodyard":
			_woodyard(h, wood, thatch, rng)
			continue
		var fwd := Vector2(sin(h.facing), cos(h.facing))
		var before: Vector2 = h.pos + fwd * (d * 0.5 + 0.3)
		var floor_y := clampf(hm.height(before.x, before.y) + 0.05, hi - tall.x * 0.6, hi + 0.1)
		var xf := Transform3D(Basis(Vector3.UP, h.facing), Vector3(h.pos.x, floor_y, h.pos.y))
		var stone: bool = h.kind in ["stable", "smithy", "barn"] or rng.randf() < 0.45
		var tint: Color = STONES[rng.randi() % STONES.size()]
		_tint = tint * 0.75
		var deep := floor_y - lo + 0.5
		_box(walls, xf, Vector3(0, -deep * 0.5 + 0.12, 0), Vector3(w + 0.12, deep + 0.24, d + 0.12), 0.5)
		if stone:
			_walls(walls, xf, Vector3.ZERO, Vector3(w, tall.x, d), tint, rng)
		else:
			_board_walls(wood, xf, w, tall.x, d)
		var key := "thatch" if h.roof == "thatch" else "slate"
		var t := THATCH_T if key == "thatch" else SLATE_T
		var roof_tint: Color = (THATCHES if key == "thatch" else SLATES)[rng.randi() % 4]
		_gable_roof(thatch if key == "thatch" else slate, wood, walls if stone else wood, xf, Vector3(0, tall.x, 0), Vector3(w, 0, d), tall.y, false, t, roof_tint, tint, rng)
		_plain.append(["stone" if stone else "wood", xf, Vector3(0, -deep, 0), Vector3(w, tall.x + deep, d), tint, key, tall.y, t, roof_tint, false])
		var big: bool = h.kind in ["barn", "stable", "smithy"]
		var door := Vector2(2.8, minf(2.7, tall.x - 0.3)) if big else Vector2(1.1, minf(1.8, tall.x - 0.12))
		for k in (3 if h.kind == "stable" else 1):
			var x := (k - 1) * w * 0.31 if h.kind == "stable" else 0.0
			_box(wood, xf, Vector3(x, door.y * 0.5, d * 0.5 + 0.05), Vector3(door.x, door.y, 0.08), 1.0)
			for side: float in [-1.0, 1.0]:
				_box(wood, xf, Vector3(x + side * (door.x * 0.5 + 0.08), door.y * 0.5, d * 0.5 + 0.08), Vector3(0.16, door.y, 0.16), 1.0)
			_box(wood, xf, Vector3(x, door.y + 0.1, d * 0.5 + 0.08), Vector3(door.x + 0.5, 0.2, 0.18), 1.0)
		if h.kind == "smithy":
			_tint = tint
			_box(walls, xf, Vector3(w * 0.5 - 1.1, 3.6, -d * 0.2), Vector3(1.5, 7.2, 1.5), 0.5)
			_plain.append(["stone", xf, Vector3(w * 0.5 - 1.1, 0, -d * 0.2), Vector3(1.5, 7.2, 1.5), tint])
			smoke.append(xf * Vector3(w * 0.5 - 1.1, 7.5, -d * 0.2))
	_tint = Color.WHITE

## Archet's woodyard: a long open shed on posts over stacks of sawn planks, and piles of oak and
## beech trunks before it, waiting for the saw.
func _woodyard(h: Dictionary, wood: SurfaceTool, thatch: SurfaceTool, rng: RandomNumberGenerator) -> void:
	var tall: Vector2 = WORK_H.woodyard
	var w: float = h.size.x
	var d: float = h.size.y
	var y := hm.height(h.pos.x, h.pos.y)
	var xf := Transform3D(Basis(Vector3.UP, h.facing), Vector3(h.pos.x, y, h.pos.y))
	_tint = Color.WHITE
	for i in 5:
		for side: float in [-1.0, 1.0]:
			_box(wood, xf, Vector3((i / 4.0 - 0.5) * (w - 0.4), tall.x * 0.5 - 0.3, side * (d * 0.5 - 0.2)), Vector3(0.26, tall.x + 0.6, 0.26), 1.0)
	for side: float in [-1.0, 1.0]:
		_box(wood, xf, Vector3(0, tall.x - 0.12, side * (d * 0.5 - 0.2)), Vector3(w, 0.26, 0.22), 1.0)
	_gable_roof(thatch, wood, wood, xf, Vector3(0, tall.x, 0), Vector3(w, 0, d), tall.y, false, THATCH_T, THATCHES[2], Color.WHITE, rng)
	_plain.append(["", xf, Vector3(0, tall.x, 0), Vector3(w, 0, d), Color.WHITE, "thatch", tall.y, THATCH_T, THATCHES[2], false, "wood"])
	for k in 4:   # sawn planks, stacked to dry
		var at := Vector3((k - 1.5) * w * 0.23, 0, -d * 0.12)
		for row in 5:
			_box(wood, xf, at + Vector3(0, 0.2 + row * 0.24, 0), Vector3(3.8, 0.16, 1.5), 1.0)
		_plain.append(["wood", xf, at, Vector3(3.8, 1.3, 1.5), Color.WHITE])
	for pile: float in [-0.28, 0.24]:
		for row in 3:
			for i in 4 - row:
				var r := rng.randf_range(0.3, 0.36)
				var at := Vector3(pile * w, 0.32 + row * 0.56, d * 0.5 + 3.4 + (i + row * 0.5) * 0.66)
				var g := xf * at
				_log(wood, xf * Transform3D(Basis(), at + Vector3(0, hm.height(g.x, g.z) - y, 0)), r, rng.randf_range(5.6, 7.0))
		var foot := Vector3(pile * w, 0, d * 0.5 + 4.4)
		_plain.append(["wood", xf, foot, Vector3(6.0, 1.6, 2.6), Color(0.7, 0.62, 0.55)])

## A felled trunk lying along x, its sawn ends pale.
func _log(st: SurfaceTool, xf: Transform3D, r: float, long: float) -> void:
	_filled[st] = true
	var n := 8
	for k in n:
		var a := TAU * k / n
		var b := TAU * (k + 1) / n
		var pa := Vector3(0, sin(a), cos(a)) * r
		var pb := Vector3(0, sin(b), cos(b)) * r
		var h := Vector3(long * 0.5, 0, 0)
		_tint = Color(0.62, 0.54, 0.46)
		_quad(st, xf, [pa - h, pb - h, pb + h, pa + h], [Vector2(0, k * 0.3), Vector2(0, k * 0.3 + 0.3), Vector2(long, k * 0.3 + 0.3), Vector2(long, k * 0.3)], [0, 2, 1, 0, 3, 2], (pa + pb).normalized(), 1.0)
		_tint = Color(1.5, 1.35, 1.1)
		for e: float in [-1.0, 1.0]:
			_quad(st, xf, [h * e, pa + h * e, pb + h * e], [Vector2.ZERO, Vector2(pa.y, pa.z), Vector2(pb.y, pb.z)], [0, 2, 1] if e > 0.0 else [0, 1, 2], Vector3(e, 0, 0), 1.0)
	_tint = Color.WHITE

## Four walls of upright boards.
func _board_walls(wood: SurfaceTool, xf: Transform3D, w: float, h: float, d: float) -> void:
	_box(wood, xf, Vector3(0, h * 0.5, 0), Vector3(w, h, d), 1.0)
	for face: Array in [[Vector3(0, 0, 1), w, d], [Vector3(0, 0, -1), w, d], [Vector3(1, 0, 0), d, w], [Vector3(-1, 0, 0), d, w]]:
		var n: Vector3 = face[0]
		var along := Vector3(n.z, 0, -n.x)
		var count := int(face[1] / 0.9)
		for k in count + 1:   # a batten over every third joint
			var at: Vector3 = n * (face[2] * 0.5 + 0.02) + along * ((float(k) / count - 0.5) * (face[1] - 0.08)) + Vector3(0, h * 0.5, 0)
			_box(wood, xf, at, along.abs() * 0.08 + Vector3(0, h, 0) + n.abs() * 0.05, 1.0)

## Dry stone walls and post-and-rail fences, following the ground.
const STONE_WALL := Vector2(0.42, 1.15)    # thick, high
func _fences(list: Array, walls: SurfaceTool, wood: SurfaceTool) -> void:
	for f: Array in list:
		var a: Vector2 = f[0]
		var b: Vector2 = f[1]
		if f[2] == "stone":
			_stone_length(walls, a, b)
			continue
		if f[2] == "hedge":
			continue      # (_hedges)
		var pa := Vector3(a.x, hm.height(a.x, a.y), a.y)
		var pb := Vector3(b.x, hm.height(b.x, b.y), b.y)
		_box(wood, Transform3D(Basis(Vector3.UP, a.angle_to_point(b)), pa), Vector3(0, 0.45, 0), Vector3(0.13, 1.4, 0.13), 1.0)
		for y: float in [0.45, 0.92]:
			var at := (pa + pb) * 0.5 + Vector3(0, y, 0)
			_box(wood, Transform3D(Basis.looking_at(pb - pa), at), Vector3.ZERO, Vector3(0.05, 0.12, pa.distance_to(pb) + 0.1), 1.0)

## The garden and field hedges of the Shire: clipped low and thick, shaped like every hedge
## (world/hedge.gd) but laid in one mesh with the houses round about.
const HEDGE_TALL := 1.25
const HEDGE_WIDE := 1.0
func _hedges(list: Array, st: SurfaceTool) -> void:
	for f: Array in list:
		if f[2] != "hedge":
			continue
		_filled[st] = true
		var a: Vector2 = f[0]
		var b: Vector2 = f[1]
		var dir := (b - a).normalized()
		var side := Vector2(-dir.y, dir.x)
		var from := a.dot(dir)
		var rings: Array = []
		for k in 3:
			var p := a.lerp(b, k * 0.5) - dir * (0.12 if k == 0 else -0.12 if k == 2 else 0.0)
			var y := hm.height(p.x, p.y)
			var tall := HEDGE_TALL + sin(p.x * 0.9 + p.y * 1.3) * 0.14
			var ring: Array = []
			for c: Vector2 in Hedge.CUT:
				var wide := HEDGE_WIDE * 0.5 * (1.0 + 0.16 * sin(p.x * 2.1 + c.x * 3.0 + p.y * 1.7))
				var q := p + side * c.x * wide
				ring.append(Vector3(q.x, y + (c.y * tall if c.y > 0.0 else -0.3), q.y))
			rings.append(ring)
		for k in 2:
			var round_ := 0.0
			for j in Hedge.CUT.size() - 1:
				var q := [rings[k][j], rings[k + 1][j], rings[k + 1][j + 1], rings[k][j + 1]]
				var long: float = (q[3] - q[0]).length()
				for i: int in [0, 1, 3, 3, 1, 2]:
					var c: Vector2 = Hedge.CUT[j if i < 2 else j + 1]
					var out := side * c.x
					st.set_normal(Vector3(out.x, (c.y - 0.45) * 1.4, out.y).normalized())
					st.set_uv(Vector2(from + a.distance_to(b) * 0.5 * (k + (1 if i in [1, 2] else 0)), round_ + (0.0 if i < 2 else long)))
					st.set_color(Color(0.0, clampf(c.y, 0.0, 1.0), 0.0))
					st.add_vertex(q[i])
				round_ += long
		for e: int in [0, 2]:      # its ends, where nothing joins on
			for j in range(1, Hedge.CUT.size() - 1):
				for i: int in ([0, j, j + 1] if e == 0 else [0, j + 1, j]):
					var c: Vector2 = Hedge.CUT[i]
					st.set_normal(Vector3(dir.x, 0, dir.y) * (-1.0 if e == 0 else 1.0))
					st.set_uv(Vector2(c.x * 0.5, c.y * HEDGE_TALL))
					st.set_color(Color(0.0, clampf(c.y, 0.0, 1.0), 0.0))
					st.add_vertex(rings[e][i])

func _stone_length(st: SurfaceTool, a: Vector2, b: Vector2) -> void:
	_filled[st] = true
	var dir := (b - a).normalized()
	var side := Vector3(-dir.y, 0, dir.x)
	var ends: Array = []
	for p: Vector2 in [a, b]:
		var y := hm.height(p.x, p.y)
		# The top wanders with the place, so lengths meet.
		var top := y + STONE_WALL.y + sin(p.x * 1.7 + p.y * 2.3) * 0.09
		ends.append([Vector3(p.x, y - 0.5, p.y), Vector3(p.x, top, p.y)])
	var thick := STONE_WALL.x * 0.5
	var long := a.distance_to(b)
	var from := a.x * dir.x + a.y * dir.y
	var here := Transform3D()
	_tint = STONES[absi(int(a.x * 0.09) + int(a.y * 0.07)) % STONES.size()] * 0.92
	for s: float in [-1.0, 1.0]:
		var foot := side * s * (thick + 0.08)
		var head := side * s * (thick - 0.05)
		var q := [ends[0][0] + foot, ends[1][0] + foot, ends[1][1] + head, ends[0][1] + head]
		_quad(st, here, q, [Vector2(from, 1.65), Vector2(from + long, 1.65), Vector2(from + long, 0), Vector2(from, 0)], [0, 1, 2, 0, 2, 3] if s < 0.0 else [0, 2, 1, 0, 3, 2], side * s, 0.5)
	_quad(st, here, [ends[0][1] - side * (thick - 0.05), ends[1][1] - side * (thick - 0.05), ends[1][1] + side * (thick - 0.05), ends[0][1] + side * (thick - 0.05)], [Vector2(from, 0), Vector2(from + long, 0), Vector2(from + long, 0.4), Vector2(from, 0.4)], [0, 1, 2, 0, 2, 3], Vector3.UP, 0.5)
	for e: int in [0, 1]:
		var n := Vector3(dir.x, 0, dir.y) * (1.0 if e == 1 else -1.0)
		_quad(st, here, [ends[e][0] - side * thick, ends[e][0] + side * thick, ends[e][1] + side * thick, ends[e][1] - side * thick], [Vector2(0, 1.65), Vector2(0.4, 1.65), Vector2(0.4, 0), Vector2(0, 0)], [0, 1, 2, 0, 2, 3] if e == 0 else [0, 2, 1, 0, 3, 2], n, 0.5)

## Round hayricks: straw sides bulging a little to the eaves, and a steep thatched cap.
func _ricks(list: Array, st: SurfaceTool, rng: RandomNumberGenerator) -> void:
	if list.is_empty():
		return
	var sides := 14 if rng else 8
	_filled[st] = true
	for r: Dictionary in list:
		var c := Vector3(r.pos.x, hm.height(r.pos.x, r.pos.y) - 0.2, r.pos.y)
		var wide: float = r.size.x * 0.5
		var tall: float = r.size.y
		_tint = Color(1.0, 0.9, 0.62) * (0.8 + 0.2 * fposmod(r.pos.x, 1.0))
		# [how far out, how high] of each ring, from the ground up
		var rings := [Vector2(wide * 0.86, 0.0), Vector2(wide, tall * 0.5), Vector2(wide * 1.1, tall * 0.52), Vector2(wide * 0.62, tall * 0.8), Vector2(0.05, tall)]
		for k in rings.size() - 1:
			for i in sides:
				var a0 := TAU * i / sides
				var a1 := TAU * (i + 1) / sides
				var d0 := Vector3(sin(a0), 0, cos(a0))
				var d1 := Vector3(sin(a1), 0, cos(a1))
				var lo: Vector2 = rings[k]
				var hi: Vector2 = rings[k + 1]
				var n := ((d0 + d1).normalized() * (hi.y - lo.y) + Vector3(0, lo.x - hi.x, 0)).normalized()
				var u := TAU * wide / sides
				_quad(st, Transform3D(Basis(), c), [d0 * lo.x + Vector3(0, lo.y, 0), d1 * lo.x + Vector3(0, lo.y, 0), d1 * hi.x + Vector3(0, hi.y, 0), d0 * hi.x + Vector3(0, hi.y, 0)],
					[Vector2(u * i, tall - lo.y), Vector2(u * (i + 1), tall - lo.y), Vector2(u * (i + 1), tall - hi.y), Vector2(u * i, tall - hi.y)], [0, 2, 1, 0, 3, 2], n, 0.3)

## The plain mesh for far off (and for walking into): boxes for walls and chimneys, two slopes and
## two gables for each roof, a pane for each window.
func _plain_mesh(fences: Array, ricks: Array) -> ArrayMesh:
	var sts := {}
	var get_st := func(key: String) -> SurfaceTool:
		if not sts.has(key):
			sts[key] = SurfaceTool.new()
			sts[key].begin(Mesh.PRIMITIVE_TRIANGLES)
		return sts[key]
	for e: Array in _plain:
		var xf: Transform3D = e[1]
		var foot: Vector3 = e[2]
		var size: Vector3 = e[3]
		if e[0] != "":
			_tint = e[4]
			_box(get_st.call(e[0]), xf, foot + Vector3(0, size.y * 0.5, 0), size, 0.33)
		if e.size() > 5:
			var base := foot + Vector3(0, size.y, 0)
			var along_z: bool = e[9]
			var lx := Transform3D(xf.basis * (Basis(Vector3.UP, PI * 0.5) if along_z else Basis()), xf * base)
			var w := size.z if along_z else size.x
			var d := size.x if along_z else size.z
			var pitch: float = e[6]
			var t: float = e[7]
			var over := 0.5 + t * 0.5
			var hw := w * 0.5 + over * 0.6
			var hd := d * 0.5 + over
			var drop := over * pitch / (d * 0.5)
			_tint = e[8]
			var st: SurfaceTool = get_st.call(e[5])
			for side: float in [-1.0, 1.0]:
				var n := Vector3(0, hd, (pitch + drop) * side).normalized()
				var up := Vector3(0, t, 0)
				var q := [Vector3(-hw, -drop, hd * side) + up, Vector3(hw, -drop, hd * side) + up, Vector3(hw, pitch, 0) + up, Vector3(-hw, pitch, 0) + up]
				var run := Vector2(hd, pitch + drop).length()
				_quad(st, lx, q, [Vector2(0, run), Vector2(hw * 2.0, run), Vector2(hw * 2.0, 0), Vector2.ZERO], [0, 2, 1, 0, 3, 2] if side > 0 else [0, 1, 2, 0, 2, 3], n, 0.4)
			_tint = e[4]
			var wall: SurfaceTool = get_st.call(e[10] if e.size() > 10 else e[0])
			for end: float in [-1.0, 1.0]:
				var tri := [Vector3(w * 0.5 * end, 0, -d * 0.5), Vector3(w * 0.5 * end, 0, d * 0.5), Vector3(w * 0.5 * end, pitch + t, 0)]
				_quad(wall, lx, tri, [Vector2(d * 0.5 * end, 0), Vector2(-d * 0.5 * end, 0), Vector2(0, -pitch)], [0, 1, 2] if end > 0 else [0, 2, 1], Vector3(end, 0, 0), 0.33)
	_tint = Color.WHITE
	for p: Array in _panes:
		var at: Vector3 = p[2]
		var hs: Vector2 = p[3] * 0.5
		var f: float = p[4]
		var z := at.z + f * 0.05
		_quad(get_st.call("glass" if p[0] else "dark_glass"), p[1], [Vector3(at.x - hs.x, at.y - hs.y, z), Vector3(at.x + hs.x, at.y - hs.y, z), Vector3(at.x + hs.x, at.y + hs.y, z), Vector3(at.x - hs.x, at.y + hs.y, z)], [Vector2(0, 1), Vector2(1, 1), Vector2(1, 0), Vector2(0, 0)], [0, 2, 1, 0, 3, 2] if f > 0 else [0, 1, 2, 0, 2, 3], Vector3(0, 0, f), 1.0)
	for f: Array in fences:
		if f[2] == "stone":
			_stone_length(get_st.call("stone"), f[0], f[1])
	if fences.any(func(f): return f[2] == "hedge"):
		_hedges(fences, get_st.call("hedge"))
	if not ricks.is_empty():
		_ricks(ricks, get_st.call("straw"), null)
	var mesh := ArrayMesh.new()
	for key: String in sts:
		MeshKit.finish(sts[key], mesh)
		mesh.surface_set_material(mesh.get_surface_count() - 1, _mats[key])
	return mesh

## Chimney smoke rising from each point, added under `parent` (Bree's houses, the Shire's holes).
## `tint` and `size` make a mill's dark, heavy smoke.
static func add_smoke(parent: Node, points: Array, tint := Color(0.75, 0.75, 0.78, 0.35), size := 1.0) -> void:
	var mat := StandardMaterial3D.new()
	mat.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	# Lit by the sun and moon like everything else, so smoke is grey by day and dark at night
	# (unshaded, it glowed white in the dark).
	mat.shading_mode = BaseMaterial3D.SHADING_MODE_PER_VERTEX
	mat.billboard_mode = BaseMaterial3D.BILLBOARD_PARTICLES
	mat.vertex_color_use_as_albedo = true
	var tex := NoiseTexture2D.new()
	tex.width = 128
	tex.height = 128
	var fn := FastNoiseLite.new()
	fn.frequency = 0.05
	tex.noise = fn
	var grad := GradientTexture2D.new()
	grad.fill = GradientTexture2D.FILL_RADIAL
	grad.fill_from = Vector2(0.5, 0.5)
	grad.fill_to = Vector2(1.0, 0.5)
	var g := Gradient.new()
	g.set_color(0, Color(1, 1, 1, 1))
	g.set_color(1, Color(1, 1, 1, 0))
	grad.gradient = g
	mat.albedo_texture = grad
	mat.albedo_color = tint
	var quad := QuadMesh.new()
	quad.size = Vector2(1.4, 1.4) * size
	quad.material = mat
	for p in points:
		var gp := GPUParticles3D.new()
		gp.amount = 14
		gp.lifetime = 7.0
		gp.preprocess = 7.0
		gp.draw_pass_1 = quad
		var pm := ParticleProcessMaterial.new()
		pm.direction = Vector3(0.3, 1, 0.1)
		pm.spread = 8.0
		pm.initial_velocity_min = 0.5
		pm.initial_velocity_max = 0.9
		pm.gravity = Vector3(0.25, 0.08, 0.05)
		pm.scale_min = 0.8
		pm.scale_max = 1.4
		var sc := Curve.new()
		sc.add_point(Vector2(0, 0.5))
		sc.add_point(Vector2(1, 3.0))
		var sct := CurveTexture.new()
		sct.curve = sc
		pm.scale_curve = sct
		var cr := Gradient.new()
		cr.set_color(0, Color(1, 1, 1, 0.0))
		cr.add_point(0.15, Color(1, 1, 1, 0.8))
		cr.set_color(cr.get_point_count() - 1, Color(1, 1, 1, 0.0))
		var crt := GradientTexture1D.new()
		crt.gradient = cr
		pm.color_ramp = crt
		gp.process_material = pm
		gp.position = p
		gp.visibility_aabb = AABB(Vector3(-10, -2, -10), Vector3(20, 40, 20))
		gp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		parent.add_child(gp)
