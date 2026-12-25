## A person's loose clothes as moving cloth: the skirt of a tunic or gown with its hem and apron, and the
## cloak with its hood lying on the shoulders. In place of the model's own stiff parts of those names. The
## cloth itself is worked out in core/cloth_sim.gd, beside the game (WorkerThreadPool), from where the
## bones are now; near people every step, those far off now and then. Runs last of what moves the bones.
class_name Outfit
extends SkeletonModifier3D

const PARTS := ["TunicSkirt", "TunicSkirtTrim", "Apron", "Cloak"]
const CLOSE := 5.0
const NEAR := 14.0
const FAR := 45.0
const JUMP := 3.0               # metres in one frame: set down somewhere else
const SPIN := 0.9               # radians in one frame: set to face another way
const SETTLE := 40              # steps at first, before it is seen
const PULL := 9.0             # metres a second, each second: the quickest start or stop that cloth feels
const BODY := 0.035            # how much a skirt holds itself out
const GAP := 0.012              # between the skin of a sleeve and the cloth over it

static var threads := true      # (tests work it out at once)
static var _sheets := {}

var wearer: Person
var form: Dictionary
var skirt: ClothSim
var cloak: ClothSim
var _k := 1.0                   # how large the wearer is drawn
var _bones: Array = []          # names, in the order their turns are handed over
var _ids: PackedInt32Array
var _back_rests: Array = []
var _skirt_tie: Array = []
var _cloak_tie: Array = []
var _hood_tie: Array = []
var _skins := {"skirt": [], "cloak": [], "hood": []}      # materials
var sheets: Array = []          # what is drawn
var _task := -1
var _given := {}
var _made := {}
var cloak_drawn: PackedVector3Array      # the cloak as it is seen now, by the wearer's own axes (hair lies on it: world/sway.gd)
var _last_at := Vector3.INF
var _last_ahead := Vector3.BACK
var _late := 0.0
var _sat := false
var _going := Vector3.ZERO
var _new := true
var _base := Transform3D.IDENTITY   # (where the wearer is, when not in the world: tests)

static func wears(sk: Skeleton3D) -> bool:
	return PARTS.any(func(n): return sk.has_node(n))

func set_up(sk: Skeleton3D, cut: Dictionary, who: Person) -> void:
	wearer = who
	form = cut
	for l: Array in form.limbs:
		for b: String in [l[0], l[1]]:
			_bone(sk, b)
	for b: String in ["Hips", "Spine1"]:
		_bone(sk, b)
	if form.has("skirt"):
		_skirt_tie = form.skirt.tie.map(func(t): return _tied(sk, t))
		var look := _look_of(sk, "TunicSkirt")
		_sheet(sk, "skirt", form.skirt, look, {}, 96, 26)
		if form.skirt.has("trim"):
			_sheet(sk, "skirt", form.skirt, _look_of(sk, "TunicSkirtTrim"), {"part": Vector4(0, 1, 1.0 - float(form.skirt.trim), 1.0), "lift": 0.004}, 96, 5)
		if form.skirt.has("apron"):
			_sheet(sk, "skirt", form.skirt, _look_of(sk, "Apron"), {"part": Vector4(-float(form.skirt.apron[0]), form.skirt.apron[0], 0.0, form.skirt.apron[1]), "lift": 0.02}, 48, 26)
	if form.has("cloak"):
		_cloak_tie = form.cloak.tie.map(func(t): return _tied(sk, t))
		var look := _look_of(sk, "Cloak")
		_sheet(sk, "cloak", form.cloak, look, {"thick": 0.007 * float(form.k)}, 72, 40)
		if not sk.has_node("Hood") and not Sway.loose(sk):      # (long loose hair falls over a cloak cut without a hood)
			_hood_tie = form.cloak.hood_tie.map(func(t): return _tied(sk, t))
			_sheet(sk, "hood", {"cols": form.cloak.cols, "rows": OutfitForm.HOOD_ROWS, "at": form.cloak.hood}, look, {"thick": 0.007 * float(form.k), "folds": 0.0}, 56, 18)
	for n: String in PARTS:
		if sk.has_node(n):
			(sk.get_node(n) as Node3D).visible = false

func _bone(sk: Skeleton3D, b: String) -> int:
	if not _bones.has(b):
		_bones.append(b)
		_ids.append(sk.find_bone(b))
		_back_rests.append(sk.get_bone_global_rest(sk.find_bone(b)).affine_inverse())
	return _bones.find(b)

func _tied(sk: Skeleton3D, t: Dictionary) -> Array:
	var out: Array = []
	for n: String in t:
		out.append([_bone(sk, n), float(t[n])])
	return out

func _look_of(sk: Skeleton3D, part: String) -> BaseMaterial3D:
	return (sk.get_node(part) as MeshInstance3D).get_active_material(0) as BaseMaterial3D if sk.has_node(part) else null

## One flat sheet of squares, with a lining and turned edges, shared by all cloth of that fineness.
static func sheet(wide: int, high: int, all_round: bool) -> ArrayMesh:
	var key := Vector3i(wide, high, int(all_round))
	if _sheets.has(key):
		return _sheets[key]
	var at := PackedVector3Array()
	var uv := PackedVector2Array()
	var uv2 := PackedVector2Array()
	var tris := PackedInt32Array()
	for side in 2:
		var base := at.size()
		for r in high + 1:
			for c in wide + 1:
				var q := Vector2(c / float(wide), r / float(high))
				uv.append(q)
				uv2.append(Vector2(side, 0))
				at.append(Vector3(q.x, -q.y, 0.0))
		for r in high:
			for c in wide:
				var i := base + r * (wide + 1) + c
				var a := [i, i + 1, i + wide + 1, i + 1, i + wide + 2, i + wide + 1]
				if side == 1:
					a.reverse()
				tris.append_array(PackedInt32Array(a))
	var half := (wide + 1) * (high + 1)
	var rim: Array = []
	for c in wide:
		rim.append([high * (wide + 1) + c, high * (wide + 1) + c + 1])
	if not all_round:
		for r in high:
			rim.append([(r + 1) * (wide + 1) + wide, r * (wide + 1) + wide])
			rim.append([r * (wide + 1), (r + 1) * (wide + 1)])
	for e: Array in rim:
		tris.append_array(PackedInt32Array([e[0], e[1], e[0] + half, e[1], e[1] + half, e[0] + half]))
	var arr := []
	arr.resize(Mesh.ARRAY_MAX)
	arr[Mesh.ARRAY_VERTEX] = at
	arr[Mesh.ARRAY_NORMAL] = PackedVector3Array(Array(at).map(func(_v): return Vector3.BACK))
	var tan := PackedFloat32Array()
	for i in at.size():
		tan.append_array(PackedFloat32Array([1, 0, 0, 1]))
	arr[Mesh.ARRAY_TANGENT] = tan
	arr[Mesh.ARRAY_TEX_UV] = uv
	arr[Mesh.ARRAY_TEX_UV2] = uv2
	arr[Mesh.ARRAY_INDEX] = tris
	var m := ArrayMesh.new()
	m.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arr)
	_sheets[key] = m
	return m

const SHADER := preload("res://shaders/cloth.gdshader")

func _sheet(sk: Skeleton3D, kind: String, cut: Dictionary, look: BaseMaterial3D, more: Dictionary, wide: int, high: int) -> void:
	var whole: bool = kind == "skirt" and not more.has("part")
	var mi := MeshInstance3D.new()
	mi.name = kind.capitalize() + "Cloth%d" % _skins[kind].size()
	mi.mesh = sheet(wide, high, kind == "skirt" and (whole or more.part.x == 0.0))
	mi.custom_aabb = AABB(Vector3(-1.6, -0.6, -1.6), Vector3(3.2, 3.2, 3.2))
	mi.visibility_range_end = Person.SEEN_WITHIN
	var m := ShaderMaterial.new()
	m.shader = SHADER
	var cols: int = cut.cols
	var rows: int = cut.rows
	m.set_shader_parameter("cols", cols)
	m.set_shader_parameter("rows", rows)
	m.set_shader_parameter("closed", kind == "skirt")
	var at: PackedVector3Array = cut.at
	var top := 0.0
	var hem := 0.0
	var long := 0.0
	for c in cols - 1:
		top += at[c + (2 * cols if kind == "cloak" else 0)].distance_to(at[c + 1 + (2 * cols if kind == "cloak" else 0)])
		hem += at[(rows - 1) * cols + c].distance_to(at[(rows - 1) * cols + c + 1])
	for r in rows - 1:
		long += at[r * cols].distance_to(at[(r + 1) * cols])
	m.set_shader_parameter("cut", Vector2(top, hem) / (cols - 1))
	m.set_shader_parameter("metres", Vector2((top + hem) * 0.5, long))
	m.set_shader_parameter("folds", 1.0 if kind == "cloak" else 0.6)
	m.set_shader_parameter("gathers", 0.06 if kind == "cloak" else 0.16)
	m.set_shader_parameter("thick", 0.004)
	for k: String in more:
		m.set_shader_parameter(k, more[k])
	if look:
		var c := look.albedo_color
		m.set_shader_parameter("dye", c)
		m.set_shader_parameter("lining", c.darkened(0.3))
		if look.albedo_texture:
			m.set_shader_parameter("weave", look.albedo_texture)
		m.set_shader_parameter("weave_nor", look.normal_texture)
		m.set_shader_parameter("weave_rough", look.roughness_texture)
		m.set_shader_parameter("metal", look.metallic)
	mi.material_override = m
	_skins[kind].append(m)
	sheets.append(mi)
	mi.set_meta("of", PersonLook.garment_of(look.resource_name) if look else "")
	sk.add_child(mi)
	if more.get("lift", 0.0) > 0.0:
		mi.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		mi.visibility_range_end = Person.PART_SEEN.trim * 2.0
	else:
		wearer.casts(mi)

func _exit_tree() -> void:
	_finish(true)

## The sheets go with the cloth they show.
func _notification(what: int) -> void:
	if what == NOTIFICATION_PREDELETE:
		_finish(true)
		for s: Node in sheets:
			if is_instance_valid(s):
				s.free()

## Other colours on the same cloth.
func dye(tints: Dictionary) -> void:
	for s: MeshInstance3D in sheets:
		if tints.has(s.get_meta("of")):
			var m: ShaderMaterial = s.material_override
			m.set_shader_parameter("dye", tints[s.get_meta("of")])
			m.set_shader_parameter("lining", (tints[s.get_meta("of")] as Color).darkened(0.3))

## Other stuff for one garment: what armour the tunic is made of (world/gear_look.gd).
func made_of(garment: String, look: BaseMaterial3D) -> void:
	for s: MeshInstance3D in sheets:
		if s.get_meta("of") == garment:
			var m: ShaderMaterial = s.material_override
			m.set_shader_parameter("dye", look.albedo_color)
			m.set_shader_parameter("lining", look.albedo_color.darkened(0.3))
			m.set_shader_parameter("weave", look.albedo_texture)
			m.set_shader_parameter("weave_nor", look.normal_texture)
			m.set_shader_parameter("weave_rough", look.roughness_texture)
			m.set_shader_parameter("metal", look.metallic)
			m.set_shader_parameter("finer", look.uv1_scale.x * 1.2 if look.metallic > 0.5 else 1.0)

## Takes what was worked out beside the game, if it is done.
func _finish(wait := false) -> bool:
	if _task < 0:
		return true
	if not wait and not WorkerThreadPool.is_task_completed(_task):
		return false
	WorkerThreadPool.wait_for_task_completion(_task)
	_task = -1
	return true

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or form.is_empty() or not is_inside_tree():
		return
	step(sk, get_process_delta_time())

func step(sk: Skeleton3D, dt: float) -> void:
	_late += dt
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	var far := cam.global_position.distance_to(sk.global_position) if cam else 0.0
	var every := 0.0 if far < CLOSE else 0.03 if far < NEAR else 0.1 if far < FAR else 0.4
	if cam and far > 4.0 and every > 0.0 and cam.is_position_behind(sk.global_position):
		every = 1.0
	var done := _finish()
	if done and not _made.is_empty():
		_show()
	if _late < every and not _new:
		return
	var base := sk.global_transform if is_inside_tree() else _base
	var given := _gather(sk, base)
	if far < NEAR:
		_limbs_to(given)
	if not done or (_late < 0.008 and not _new):
		return
	given.dt = _late
	_late = 0.0
	_new = false
	_given = given
	if threads:
		_task = WorkerThreadPool.add_task(_work, far < NEAR, "cloth")
	else:
		_work()
		_show()

## Where everything is now, measured from the wearer but with the world's axes.
func _gather(sk: Skeleton3D, base: Transform3D) -> Dictionary:
	var here := base.origin
	base.origin = Vector3.ZERO
	var turns: Array = []
	var ends := PackedVector3Array()
	for i in _ids.size():
		var g := base * sk.get_bone_global_pose(_ids[i])
		turns.append(g * _back_rests[i])
		ends.append(g.origin)
	var ahead := (base.basis.z * Vector3(1, 0, 1)).normalized()      # (the model faces its own +z)
	var g := {"base": base, "at": here, "turns": turns, "ends": ends, "ahead": ahead, "k": base.basis.get_scale().y}
	g.balls = []
	if wearer:
		g.floor = (wearer.global_position.y - here.y if is_inside_tree() else 0.0) + 0.02
		if is_instance_valid(wearer.astride):
			g.balls = _horse(sk, here)
		if wearer.work != "" and WorkMoves.is_seated(wearer.work):
			g.seat = true
		if wearer.work != "" and WorkMoves.lays_skirt(wearer.work):
			g.rests = true
		if wearer.sword and not wearer.is_drawn() and wearer.sword.is_inside_tree():
			var t := wearer.sword.global_transform
			g.sheath = [t * Vector3(0, WeaponFactory.GRIP * -0.5, 0) - here, t * Vector3(0, WeaponFactory.GRIP * 0.5 + WeaponFactory.BLADE_LENGTH, 0) - here]
	return g

const HORSE := [["spine2", Vector3(0.0, 1.21, -0.3), 0.27], ["hips", Vector3(0.0, 1.2, -0.62), 0.3]]
func _horse(sk: Skeleton3D, here: Vector3) -> Array:
	var hs: Skeleton3D = wearer.astride._model.find_children("*", "Skeleton3D", true, false)[0]
	var ends: Array = []
	for h: Array in HORSE:
		var b := hs.find_bone(h[0])
		if b >= 0:
			ends.append(hs.global_transform * (hs.get_bone_global_pose(b) * (hs.get_bone_global_rest(b).affine_inverse() * (h[1] as Vector3))) - here)
	return [[ends[0], 0.29 * hs.global_basis.get_scale().x, ends[1]]] if ends.size() == 2 else []

func _pins(tie: Array, at: PackedVector3Array, turns: Array) -> PackedVector3Array:
	var out := PackedVector3Array()
	for i in tie.size():
		var p := Vector3.ZERO
		for t: Array in tie[i]:
			p += (turns[t[0]] as Transform3D) * at[i] * float(t[1])
		out.append(p)
	return out

## (Beside the game: touches nothing but its own.)
func _work() -> void:
	var g := _given
	var base: Transform3D = g.base
	var ahead: Vector3 = g.ahead
	var hips: Transform3D = g.turns[_bones.find("Hips")]
	var chest: Transform3D = g.turns[_bones.find("Spine1")]
	var k: float = float(form.k) * float(g.k)
	var shift: Vector3 = g.at - _last_at if _last_at != Vector3.INF else Vector3.ZERO
	var fresh := skirt == null and form.has("skirt") or cloak == null and form.has("cloak") or absf(float(g.k) - _k) > 0.001
	_k = g.k
	# (one step, longer when the game goes slower or it is worked out less often; two for a long wait)
	var steps := 1 if float(g.dt) < 0.036 else 2
	var h := clampf(float(g.dt) / steps, 0.008, 0.034)
	if fresh:
		if form.has("skirt"):
			skirt = ClothSim.new(hips * (form.skirt.at as PackedVector3Array), form.skirt.cols, 1, true)
			skirt.drag = 0.45      # (sheltered by the body and held by the legs: it sways, it does not fly)
			skirt.loss = 0.88
			skirt.weight = 1.5
			skirt.gather = 0.85
			skirt.thrown = 0.05
		if form.has("cloak"):
			cloak = ClothSim.new(chest * (form.cloak.at as PackedVector3Array), form.cloak.cols, OutfitForm.CLOAK_HELD, false)
			cloak.thrown = 0.1
			cloak.loss = 0.87
			cloak.weight = 1.3      # (good thick wool)
		steps = SETTLE
		h = ClothSim.STEP
		shift = Vector3.ZERO
	elif shift.length() > JUMP or _last_ahead.dot(ahead) < cos(SPIN) and float(g.dt) < 0.2:
		var by := Transform3D(Basis(Vector3.UP, _last_ahead.signed_angle_to(ahead, Vector3.UP)), Vector3.ZERO)
		for cloth: ClothSim in [skirt, cloak]:
			if cloth:
				cloth.carry(by)
		shift = Vector3.ZERO
	_last_at = g.at
	_last_ahead = ahead
	# A body is off at a run, and stopped, in no time at all, where a real one leans into it: cloth is told of
	# no more than a quick start, or it was flung over its wearer's head.
	var going := shift / maxf(float(g.dt), 0.001) if not fresh else Vector3.ZERO
	_going = _going.move_toward(going, PULL * float(g.dt))
	var each := _going * h
	var level := hips.basis.orthonormalized()
	var sway := Vector3(level.z.x, 0.0, level.z.z)      # which way the hips face
	sway = sway.normalized() if sway.length() > 0.3 else ahead
	var turned := Basis(sway.cross(Vector3.UP) * -1.0, Vector3.UP, sway)
	var ways := PackedVector3Array()
	if skirt:
		for c in skirt.cols:
			var a := TAU * c / skirt.cols
			ways.append((turned * Vector3(sin(a), 0.0, cos(a))).normalized())
		var under := _under(g, k, hips, chest, ["Leg", "Foot"], "trunk")
		under.part = 0.97
		var pins := _pins(_skirt_tie, form.skirt.at, g.turns)
		skirt.cut = Transform3D(turned * _k, hips * (form.skirt.mid as Vector3) - turned * (form.skirt.mid as Vector3) * _k) * (form.skirt.at as PackedVector3Array)
		var hip: Vector3 = g.ends[_bones.find("LeftUpLeg")]
		var thigh: Vector3 = g.ends[_bones.find("LeftLeg")] - hip
		var other: Vector3 = g.ends[_bones.find("RightLeg")] - g.ends[_bones.find("RightUpLeg")]
		var stands := clampf(minf(-thigh.normalized().y, -other.normalized().y) * 1.6 - 0.6, 0.0, 1.0)      # (0 with a thigh level)
		skirt.body = BODY * stands
		skirt.ease = lerpf(1.7, 1.05, stands)
		var sat: bool = g.has("seat") and stands < 0.15
		if stands < 0.15 and g.has("rests") and (fresh or skirt.rows > 5):      # (a short tunic only rides up)
			var up := -thigh.normalized().y > -other.normalized().y      # (the right one is raised)
			var from: Vector3 = g.ends[_bones.find("RightUpLeg" if up else "LeftUpLeg")]
			var to: Vector3 = g.ends[_bones.find("RightLeg" if up else "LeftLeg")]
			if fresh or not skirt.covers(from, to, ahead):
				skirt.lap(pins, ways, ahead, from.distance_to(to) + 0.12 * k)
		_sat = sat
		if not sat:
			under.seat = Vector3.ZERO
		for s in steps:
			skirt.step(pins, each, _going.limit_length(13.0), under, ways, h)
		_made.skirt = base.affine_inverse() * skirt.at
		_made.skirt_ways = Transform3D(base.affine_inverse().basis.orthonormalized(), Vector3.ZERO) * ways
	if cloak:
		var back := PackedVector3Array()
		var behind := PackedVector3Array()
		var c_way := Vector3(chest.basis.z.x, 0.0, chest.basis.z.z).normalized() if absf(chest.basis.z.normalized().y) < 0.8 else ahead
		var side := Vector3.UP.cross(c_way)
		for c in cloak.cols:
			var u := c / float(cloak.cols - 1) * 2.0 - 1.0
			back.append((side * u * 0.45 - c_way).normalized())
			behind.append((side * u * -0.55 - c_way).normalized())
		var under := _under(g, k, hips, chest, ["Leg", "Foot", "Arm", "Hand"], "trunk_gear")
		under.all_round = false
		if not _sat:
			under.seat = Vector3.ZERO
		under.seat.y = minf(under.seat.y, 0.1 * k)      # (behind the stool)
		under.part = 1.04
		under.behind = behind
		if g.has("sheath"):
			under.limb(g.sheath[0], g.sheath[1], 0.035, 0.025, 0.3)
		if skirt:
			under.over = skirt
			under.over_mid = hips * (form.skirt.mid as Vector3)
			under.over_ways = ways
		var pins := _pins(_cloak_tie, form.cloak.at, g.turns)
		for s in steps:
			cloak.step(pins, each, _going.limit_length(13.0), under, back, h)
		_made.cloak = base.affine_inverse() * cloak.at
		if not _hood_tie.is_empty():
			_made.hood = base.affine_inverse() * _pins(_hood_tie, form.cloak.hood, g.turns)
			_made.hood_ways = back
		_made.cloak_behind = Transform3D(base.affine_inverse().basis.orthonormalized(), Vector3.ZERO) * behind
		_made.cloak_ways = Transform3D(base.affine_inverse().basis.orthonormalized(), Vector3.ZERO) * back

func _under(g: Dictionary, k: float, hips: Transform3D, chest: Transform3D, kinds: Array, trunk: String) -> ClothUnder:
	var u := ClothUnder.new()
	u.hips = hips
	u.chest = chest
	u.slices = form[trunk]
	u.waist = Vector2(1.0, 1.3) * float(form.k)
	u.start()
	for l: Array in form.limbs:
		if kinds.any(func(w): return l[0].ends_with(w)):
			var arm: bool = not l[0].contains("Leg") and not l[0].contains("Foot")
			var s := float(g.k)
			var from: Vector3 = g.ends[_bones.find(l[0])]
			if l[0].ends_with("Arm") and not l[0].ends_with("ForeArm"):      # (over the shoulder itself it lies as it was cut)
				from = from.lerp(g.ends[_bones.find(l[1])], 0.22)
			u.limb(from, g.ends[_bones.find(l[1])], (float(l[2]) + GAP) * s, (float(l[3]) + GAP) * s, (0.3 if arm else 0.16) * k)
			if arm:
				u.arms = mini(u.arms, u.la.size() - 1)
	u.balls = g.balls
	u.floor_y = g.get("floor", -INF)
	if g.has("seat"):
		var at: Vector3 = g.ends[_bones.find("Hips")]
		u.seat = Vector3(at.y - 0.11 * k, 0.19 * k, 0.4 * k)
		u.seat_at = at
		u.ahead = g.ahead
	return u

func _show() -> void:
	for kind: String in _skins:
		if _made.has(kind):
			for m: ShaderMaterial in _skins[kind]:
				m.set_shader_parameter("net", _made[kind])
				m.set_shader_parameter("way_out", _made[kind + "_ways"])
				if kind == "cloak":
					m.set_shader_parameter("way_behind", _made.cloak_behind)
	if not _given.is_empty():
		_limbs_to(_given)
	cloak_drawn = _made.get("cloak", cloak_drawn)
	_made = {}

## The limbs as they are in this very frame, for the last word on what may show (shaders/cloth.gdshader).
func _limbs_to(g: Dictionary) -> void:
	var back: Transform3D = (g.base as Transform3D).affine_inverse()
	for kind: String in _skins:
		if _skins[kind].is_empty() or kind == "hood":
			continue
		var a := PackedVector4Array()
		var b := PackedVector4Array()
		for l: Array in form.limbs:
			if kind == "skirt" and (l[0].contains("Arm") or l[0].contains("Hand")):
				continue
			var p: Vector3 = back * g.ends[_bones.find(l[0])]
			var q: Vector3 = back * g.ends[_bones.find(l[1])]
			a.append(Vector4(p.x, p.y, p.z, float(l[2]) + (0.012 if l[0].contains("Leg") else 0.006)))
			b.append(Vector4(q.x, q.y, q.z, float(l[3]) + (0.012 if l[0].contains("Leg") else 0.006)))
		for m: ShaderMaterial in _skins[kind]:
			m.set_shader_parameter("limb_a", a)
			m.set_shader_parameter("limb_b", b)
			m.set_shader_parameter("limbs", a.size())
			m.set_shader_parameter("scale", form.k)
