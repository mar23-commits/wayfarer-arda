## What hangs or gives on a body and is not cloth: long hair, that swings out when its wearer runs or turns
## and falls back on the shoulders, never through them; and the small soft movement of a grown woman's
## breast under her clothes. Both on bones of their own (tools/people/make_person.py "Hair<chain><n>",
## tools/people/bust_bones.py "BustL"/"BustR"). Runs after the pose is set and before the cloth.
class_name Sway
extends SkeletonModifier3D

const NEAR := 16.0
const GRAVITY := 9.8
const DRAG := 1.5              # what the air holds back
const LOSS := 0.885             # what a lock keeps of its swinging each step
const HOLD := [0.14, 0.06, 0.03]      # how strongly each length of a lock goes back to how it was combed
const TIP := 0.08
const HOOD := 0.155            # the roll of a hood lying down, from its middle
const LIE := 0.022             # hair lies this far off the clothes
const CLOAKED := 0.035          # and off them where a hood lies between
# The breast: a soft spring, [how quick (per second), how much it is held back], never far.
const QUICK := 17.0
const DAMP := 0.22
const MOST := 0.016            # metres, for a body as tall as most

var wearer: Person
var locks: Array = []          # [[bones], [lengths], points, where they were]
var bust: Array = []           # [bone, offset, speed]
var _form: Dictionary
var _k := 1.0
var _last_at := Vector3.INF
var _last_ahead := Vector3.BACK
var _going := Vector3.ZERO
var _chest_was := Vector3.INF
var _chest_v := Vector3.ZERO
var _hips := -1
var _chest := -1
var _off := LIE
var _new := true
var _hood := 0.0
var _roll := Vector3.ZERO

static func moves(sk: Skeleton3D) -> bool:
	return sk.find_bone("HairA1") >= 0 or sk.find_bone("BustL") >= 0

## Whether long hair hangs open down the back, not in a braid or a tail: it would have to come out through
## a hood lying there.
static func loose(sk: Skeleton3D) -> bool:
	return Person.hair_chains(sk).size() >= 3

func set_up(sk: Skeleton3D, form: Dictionary, who: Person) -> void:
	wearer = who
	_form = form
	_hips = sk.find_bone("Hips")
	_chest = sk.find_bone("Spine1")
	_k = sk.get_bone_global_rest(_hips).origin.y / 0.976
	_off = CLOAKED if form.has("cloak") else LIE
	if form.has("cloak") and not sk.has_node("Hood") and not loose(sk):
		_hood = HOOD * _k
		_roll = sk.get_bone_global_rest(sk.find_bone("Neck")).origin + Vector3(0.0, -0.02, -0.055) * _k
	for c: Array in Person.hair_chains(sk):
		var long: Array = []
		for i in c.size():
			var at := sk.get_bone_global_rest(c[i]).origin
			long.append(at.distance_to(sk.get_bone_global_rest(c[i + 1]).origin) if i + 1 < c.size() else TIP * _k)
		locks.append([c, long, PackedVector3Array(), PackedVector3Array()])
	for n: String in ["BustL", "BustR"]:
		var b := sk.find_bone(n)
		if b >= 0:
			bust.append([b, Vector3.ZERO, Vector3.ZERO])

func _process_modification() -> void:
	var sk := get_skeleton()
	if sk == null or not is_inside_tree():
		return
	var cam := get_viewport().get_camera_3d()
	if cam and cam.global_position.distance_squared_to(sk.global_position) > NEAR * NEAR:
		_new = true
		return
	step(sk, sk.global_transform, get_process_delta_time())

func step(sk: Skeleton3D, base: Transform3D, dt: float) -> void:
	if dt < 0.0005:
		return
	var h := clampf(dt, 0.002, 0.034)
	var here := base.origin
	base.origin = Vector3.ZERO
	var ahead := (base.basis.z * Vector3(1, 0, 1)).normalized()
	var shift := here - _last_at if _last_at != Vector3.INF else Vector3.ZERO
	if shift.length() > Outfit.JUMP or _last_ahead.dot(ahead) < cos(Outfit.SPIN):
		_new = true
	_last_at = here
	_last_ahead = ahead
	if _new:
		_going = Vector3.ZERO
		_chest_was = Vector3.INF
	else:
		_going = _going.move_toward(shift / dt, Outfit.PULL * 1.6 * dt)
	_locks(sk, base, h)
	_bust(sk, base, h)
	_new = false

func _locks(sk: Skeleton3D, base: Transform3D, h: float) -> void:
	if locks.is_empty():
		return
	var under := ClothUnder.new()
	under.hips = base * sk.get_bone_global_pose(_hips) * sk.get_bone_global_rest(_hips).affine_inverse()
	under.chest = base * sk.get_bone_global_pose(_chest) * sk.get_bone_global_rest(_chest).affine_inverse()
	under.slices = _form.get("trunk", [])
	under.waist = Vector2(1.0, 1.3) * _k
	under.start()
	var size := base.basis.get_scale().y
	var turn := h * 60.0
	var pull := (Vector3.DOWN * GRAVITY - _going.limit_length(12.0) * DRAG) * h * h
	var back := base.affine_inverse()
	var lies_on: PackedVector3Array = base * wearer.outfit.cloak_drawn if wearer and wearer.outfit and loose(sk) else PackedVector3Array()
	var behind := (base.basis * Vector3(0, 0, -1)).normalized()
	for l: Array in locks:
		var bones: Array = l[0]
		var combed: Array = [base * sk.get_bone_global_pose(bones[0]).origin]      # as it hangs from the head now
		for i in bones.size():
			var g := base * sk.get_bone_global_pose(bones[i])
			combed.append(base * sk.get_bone_global_pose(bones[i + 1]).origin if i + 1 < bones.size() else g.origin + g.basis.y.normalized() * float(l[1][i]) * size)
		var at: PackedVector3Array = l[2]
		var was: PackedVector3Array = l[3]
		if _new or at.size() != combed.size():
			at = PackedVector3Array(combed)
			was = at.duplicate()
		var from: Vector3 = combed[0]
		at[0] = from
		for i in range(1, at.size()):
			var p := at[i]
			var v := (p - was[i] - _going * h) * pow(LOSS, turn) + pull
			was[i] = p - _going * h
			p += v
			p = p.lerp(combed[i], 1.0 - pow(1.0 - HOLD[mini(i - 1, 2)], turn))
			var long: float = float(l[1][i - 1]) * size
			for again in 2:
				var d := p - at[i - 1]
				p = at[i - 1] + d.normalized() * long
				p = _off_body(under, p)
				p += behind * _into_cloak(lies_on, p, behind)
			at[i] = p
		l[2] = at
		l[3] = was
		for i in bones.size():
			var g := sk.get_bone_global_pose(bones[i])
			var to := (back.basis * (at[i + 1] - at[i])).normalized()
			var y := g.basis.y.normalized()
			if y.dot(to) < 0.99999:
				g.basis = Basis(Quaternion(y, to)) * g.basis
				sk.set_bone_global_pose(bones[i], g)

## Off the back and the shoulders, by its own thickness.
func _off_body(under: ClothUnder, p: Vector3) -> Vector3:
	if under.slices.is_empty():
		return p
	var out := (p - under.chest * Vector3(0.0, 1.4 * _k, 0.0)) * Vector3(1, 0, 1)
	var lie := out.normalized() * _off * _k if out.length() > 0.01 else Vector3.ZERO
	p = under.off_trunk(p - lie, Vector3.ZERO) + lie
	return _over_hood(under, p, BACK)

## How far this point must go back to lie on the cloak, that may be blown up from the back.
func _into_cloak(cloak: PackedVector3Array, p: Vector3, behind: Vector3) -> float:
	var most := 0.0
	var near := 0.09 * _k
	for q in cloak:
		var d := q - p
		if absf(d.y) > near:
			continue
		var deep := d.dot(behind)
		if (d - behind * deep).length_squared() < near * near:
			most = maxf(most, deep + 0.03 * _k)
	return minf(most, 0.5 * _k)

const BACK := Vector3(0.0, 0.45, -1.0)
## Over a hood lying down on the back, never through it.
func _over_hood(under: ClothUnder, p: Vector3, way: Vector3) -> Vector3:
	if _hood <= 0.0:
		return p
	var roll := under.chest * _roll
	var out := (under.chest.basis * way).normalized()
	return p + out * ClothUnder.off_limb(p, roll - Vector3(0, 0.001, 0), roll + Vector3(0, 0.001, 0), _hood, _hood, out, 1.0)

func _bust(sk: Skeleton3D, base: Transform3D, h: float) -> void:
	if bust.is_empty():
		return
	var chest := base * sk.get_bone_global_pose(_chest)
	var at := chest.origin + _last_at
	var v := (at - _chest_was) / h if _chest_was != Vector3.INF else _chest_v
	var push := ((_chest_v - v) / h).limit_length(30.0)      # what a body feels when it is stopped or started
	_chest_v = v
	_chest_was = at
	var most := MOST * _k
	for b: Array in bust:
		var g := sk.get_bone_global_pose(b[0])
		if not _new:
			var o: Vector3 = b[1]
			var s: Vector3 = b[2]
			s += (push * 0.5 - o * QUICK * QUICK - s * 2.0 * DAMP * QUICK) * h
			o += s * h
			if o.length() > most:
				o = o.limit_length(most)
				s *= 0.5
			b[1] = o
			b[2] = s
		g.origin += base.affine_inverse().basis * (b[1] as Vector3) * Vector3(0.6, 1.0, 0.6)
		sk.set_bone_global_pose(b[0], g)
