## A realistic person: a MakeHuman model (tools/people/make_person.py) playing motion-capture
## clips. Same animate() call as the old stand-in body, so the hero and townsfolk share it.
class_name Person
extends Node3D

const BLEND := 0.22   # seconds to cross-fade between clips
## Clips that play once and stop on their last frame (all others loop).
const ONE_SHOT := ["jump", "attack_quick", "attack_power", "hit", "dodge", "stagger", "fall", "bow_draw", "kick"]

@export var model_path := "res://assets/people/hero.glb"
## Garment colours, multiplied over the fabric textures.
@export var tints := {
	"tunic": Color(0.5, 0.5, 0.33),       # linen dyed a dull green
	"breeches": Color(0.55, 0.47, 0.38),  # brown wool
	"boots": Color(0.9, 0.85, 0.8),
	"belt": Color(0.75, 0.68, 0.6),
	"cloak": Color(0.36, 0.34, 0.27),     # a traveller's cloak, weathered grey-brown
	"trim": Color(0.42, 0.33, 0.24),
	"shirt": Color(0.86, 0.82, 0.72),
	"pouch": Color(0.8, 0.72, 0.62),
}

var speeds := {}           # clip -> natural speed in m/s, from the .anim.json beside the model
var choice := "idle"
var _player: AnimationPlayer
var _air := 0.0
var _skel: Skeleton3D
var _hider: HeadHider
var _fp_arms: FirstPersonArms
var _head := -1
## In first person the head is hidden and the camera goes to eye_point().
var first_person := false:
	set(v):
		first_person = v
		if _hider:
			_hider.active = v

## In first person with a weapon drawn, the arms are raised into view and follow the look.
func set_view(first_person_with_weapon: bool, look_pitch: float, base_raise := FirstPersonArms.BASE_RAISE) -> void:
	if _fp_arms:
		_fp_arms.active = first_person_with_weapon
		_fp_arms.pitch = look_pitch
		_fp_arms.base_raise = base_raise

## Eyes in front of and above the head joint (MakeHuman proportions, metres).
const EYE_UP := 0.085
const EYE_FORWARD := 0.11
const NECK_BEND := 0.2

## A person is some 50,000 triangles: further off than this (a few pixels tall) none is drawn, and a
## shadow is drawn only near by, since each is drawn again for every one of the sun's shadow maps.
const SEEN_WITHIN := 220.0
const SHADOW_WITHIN := 30.0
## The small parts of a person (some twenty in all) stop sooner: at these distances each is a pixel or two.
## The hair cards lie over a plain head of hair, which is what is seen further off.
const PART_SEEN := {"teeth": 10.0, "lashes": 22.0, "small": 30.0, "eyes": 40.0, "trim": 45.0, "cards": 45.0}
## The parts too small to throw a shadow of their own, and how far hair cards do.
const CARDS_SHADOW := 10.0
var _casters: Array = []        # [part, how near its shadow is drawn, whether it is drawn now]

## Which of PART_SEEN a part of a person is ("" for the body, the clothes and the hair itself).
static func part_kind(material_name: String, longest: float) -> String:
	if material_name.to_lower().begins_with("hair_cards"):
		return "cards"
	var kind := PersonLook.kind_of(material_name)
	if kind in ["teeth", "lashes", "eyes"]:
		return kind
	if PersonLook.garment_of(material_name) == "trim":
		return "trim"
	return "small" if kind == "metal" or longest < 0.22 and kind == "cloth" else ""

func _share_out(model: Node) -> void:
	bare_feet = true
	for g: GeometryInstance3D in model.find_children("*", "GeometryInstance3D", true, false):
		g.visibility_range_end = SEEN_WITHIN
		var kind := ""
		if g is MeshInstance3D and g.mesh and g.mesh.get_surface_count() > 0 and g.mesh.surface_get_material(0):
			var size: Vector3 = g.mesh.get_aabb().size
			kind = part_kind(g.mesh.surface_get_material(0).resource_name, maxf(size.x, maxf(size.y, size.z)))
			if PersonLook.garment_of(g.mesh.surface_get_material(0).resource_name) in ["boots", "shoes"]:
				bare_feet = false
		if kind != "":
			g.visibility_range_end = PART_SEEN[kind]
		if g.cast_shadow == GeometryInstance3D.SHADOW_CASTING_SETTING_OFF:
			continue
		if kind == "" or kind == "cards":
			_casters.append([g, SHADOW_WITHIN if kind == "" else CARDS_SHADOW, true])
		else:
			g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _cast_near() -> void:
	var cam := get_viewport().get_camera_3d() if is_inside_tree() else null
	if cam == null:
		return
	var d := cam.global_position.distance_to(global_position)
	for c: Array in _casters:
		var near: bool = d < float(c[1]) + (2.0 if c[2] else 0.0)
		if near != c[2]:
			c[2] = near
			c[0].cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON if near else GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

func _ready() -> void:
	add_to_group("people")
	var scene := load(model_path) as PackedScene
	var model := scene.instantiate() as Node3D
	# MakeHuman faces +Z after export; the game's forward is -Z.
	model.rotation.y = PI
	add_child(model)
	var unknown := PersonLook.apply(model, tints)
	if not unknown.is_empty():
		push_warning("Person %s: no material rule for %s" % [model_path, unknown])
	speeds = read_speeds(model_path)
	_share_out(model)
	var sks := model.find_children("*", "Skeleton3D", true, false)
	if not sks.is_empty():
		_skel = sks[0]
		_head = _skel.find_bone("Head")
		_lying = Lying.new(model, _skel)
		_add_springs(_skel)
		_hider = HeadHider.new()
		_hider.active = first_person
		_skel.add_child(_hider)
		_fp_arms = FirstPersonArms.new()
		_fp_arms.active = false
		_skel.add_child(_fp_arms)
	var found := model.find_children("*", "AnimationPlayer", true, false)
	if found.is_empty():
		return
	_player = found[0]
	Steady.put(_player, model_path)
	for clip: String in speeds:
		var key := _anim_key(clip)
		if key != "":
			var a := _player.get_animation(key)
			a.loop_mode = Animation.LOOP_NONE if clip in ONE_SHOT else Animation.LOOP_LINEAR
	_play("idle", 0.0, 1.0)

## Long hair and skirts hang on springs: they bounce, sway and trail behind (bones made by
## tools/people/make_person.py, named Hair<chain><n> and Skirt<chain><n>).
const SPRING := {
	"Hair": {"stiffness": 0.9, "drag": 0.35, "gravity": 0.6, "radius": 0.03},
	"Skirt": {"stiffness": 4.0, "drag": 0.7, "gravity": 0.8, "radius": 0.05},
	"Cloak": {"stiffness": 2.5, "drag": 0.6, "gravity": 0.9, "radius": 0.07},
}

## What a cloak lies over: [bone, radius, length].
const OVER_CLOAK := [["LeftUpLeg", 0.1, 0.5], ["RightUpLeg", 0.1, 0.5], ["LeftLeg", 0.08, 0.46], ["RightLeg", 0.08, 0.46],
	["LeftArm", 0.055, 0.28], ["RightArm", 0.055, 0.28], ["LeftForeArm", 0.05, 0.3], ["RightForeArm", 0.05, 0.3], ["Spine1", 0.13, 0.32]]

static func spring_chains(sk: Skeleton3D) -> Array:
	var out: Array = []   # [prefix, root bone, end bone]
	for i in sk.get_bone_count():
		var n := sk.get_bone_name(i)
		for prefix: String in SPRING:
			if n.begins_with(prefix) and n.length() == prefix.length() + 2 and n.ends_with("1"):
				var last := n
				var k := 2
				while sk.find_bone(n.left(n.length() - 1) + str(k)) >= 0:
					last = n.left(n.length() - 1) + str(k)
					k += 1
				out.append([prefix, n, last])
	return out

## Set down somewhere else (a long journey, a new day's place), cloth and hair hang at once as they
## should: else the cloak flew after its wearer and showed the tunic through its back.
const JUMP := 3.0   # metres in one frame: no one walks, rides or falls so fast
var _springs: SpringBoneSimulator3D
var _was := Vector3.INF
const SPIN := 0.5   # radians in one frame: set to face another way, not turning
var _was_behind := Vector3.BACK

## The air of going forward: cloth and hair trail in it a little. They are otherwise carried along with
## the body; left hanging in the world's space they streamed out level behind a walker, wrapped round one
## who turned, and showed the legs through every skirt (Marcus, 25 Dec 2026). Going backwards nothing
## trails, or it would be pushed into the back.
const TRAIL := 0.26          # pull per metre a second
const TRAIL_MOST := 6.0      # metres a second
var _forward := 0.0          # speed forward, evened out (bodies move on physics ticks, not on every frame)
var _gust := 0.0

func _settle_cloth(now: Vector3, behind: Vector3, dt: float) -> void:
	var spun := _was_behind.dot(behind) < cos(SPIN)
	_was_behind = behind
	if _was != Vector3.INF and (spun or now.distance_squared_to(_was) > JUMP * JUMP):
		_springs.reset()
		_forward = 0.0
	elif _was != Vector3.INF and dt > 0.0:
		_forward = lerpf(_forward, clampf((_was - now).dot(behind) / dt, 0.0, TRAIL_MOST), 1.0 - exp(-6.0 * dt))
		_gust += dt * (2.0 + _forward)
		_springs.external_force = Vector3.BACK * _forward * TRAIL * (1.0 + 0.2 * sin(_gust) + 0.12 * sin(_gust * 2.3 + 1.0))
	_was = now

var _room: SkirtRoom
var astride: Pony:       # the horse this one is riding (world/reins.gd)
	set(horse):
		astride = horse
		if horse and _skel and not _skel.has_node("SeatedLegs"):
			var legs := SeatedLegs.new()
			legs.name = "SeatedLegs"
			legs.rider = self
			_skel.add_child(legs)
			_skel.move_child(legs, 0)      # (before the cloth, which hangs from it)
func _add_springs(sk: Skeleton3D) -> void:
	var chains := spring_chains(sk)
	if chains.is_empty():
		return
	var sim := SpringBoneSimulator3D.new()
	sim.name = "Springs"
	sk.add_child(sim)
	_springs = sim
	sim.setting_count = chains.size()
	for i in chains.size():
		var c: Array = chains[i]
		var cfg: Dictionary = SPRING[c[0]]
		sim.set_root_bone_name(i, c[1])
		sim.set_end_bone_name(i, c[2])
		sim.set_extend_end_bone(i, true)
		# (A cloak hangs on a good way below its last joint: swung by a stub there, its hem kicked out.)
		sim.set_end_bone_length(i, 0.3 if c[0] == "Cloak" else 0.08)
		sim.set_stiffness(i, cfg.stiffness)
		sim.set_drag(i, cfg.drag)
		sim.set_gravity(i, cfg.gravity)
		sim.set_radius(i, cfg.radius)
		sim.set_center_from(i, SpringBoneSimulator3D.CENTER_FROM_NODE)
		sim.set_center_node(i, sim.get_path_to(self))
	# What each kind of cloth is kept off. A cloak is worn over the arms and legs. A skirt is kept off the
	# legs by SkirtRoom, which gives it no more than it needs, and hair was cut to lie on the back: pushed
	# by the body's capsules, skirts stood out like pumpkins and long hair like a board (seen 25 Dec 2026).
	if chains.any(func(c): return c[0] == "Cloak"):
		for c: Array in OVER_CLOAK:
			if sk.find_bone(c[0]) < 0:
				continue
			var cap := SpringBoneCollisionCapsule3D.new()
			cap.name = "Under_" + String(c[0])
			cap.bone_name = c[0]
			cap.radius = c[1]
			cap.height = c[2]
			# Capsules lie along the bone (bones point along +Y).
			cap.position_offset = Vector3(0, c[2] * 0.5, 0)
			sim.add_child(cap)
	var cloaked := chains.any(func(c): return c[0] == "Cloak")
	for i in chains.size():
		sim.set_enable_all_child_collisions(i, chains[i][0] == "Cloak")
		if cloaked and chains[i][0] == "Hair":      # long hair is worn under the cloak, not half through it
			sim.set_gravity_direction(i, Vector3(0.0, -1.0, -0.4).normalized())
	if chains.any(func(c): return c[0] == "Skirt"):
		var room := SkirtRoom.new()
		room.name = "SkirtRoom"
		room.set_up(sk, Steady.cloth_of(model_path))
		_room = room
		sk.add_child(room)
	if cloaked:
		var over := CloakRoom.new()
		over.name = "CloakRoom"
		over.set_up(sk, _room)
		over.wearer = self
		sk.add_child(over)

## Where the eyes are, relative to this person's parent (the hero body), after this frame's
## animation. `pitch` is the look angle (radians, negative is down).
## Falls back to a standing eye height before the model has loaded.
func eye_point_local(pitch := 0.0) -> Vector3:
	if _skel == null or _head < 0:
		return Vector3(0, 1.66, 0)
	# Skeleton to this node, through the model's own nodes (works before it is in the tree too).
	var chain := Transform3D()
	var n: Node = _skel
	while n != null and n != self:
		if n is Node3D:
			chain = (n as Node3D).transform * chain
		n = n.get_parent()
	var local := transform * chain * _skel.get_bone_global_pose(_head).origin
	var fwd := transform.basis * Vector3(0, 0, -1)
	fwd = Vector3(fwd.x, 0.0, fwd.z).normalized()      # (level, though the body lies on the water)
	# Looking down bends the neck: the eyes move forward and a little down, past the chest,
	# so you can see your own belly, legs and feet.
	var down := maxf(0.0, -sin(pitch))
	return local + Vector3(0, EYE_UP - 0.06 * down, 0) + fwd * (EYE_FORWARD + NECK_BEND * down)

## Clip speeds from "<model>.anim.json".
static func read_speeds(path: String) -> Dictionary:
	var f := FileAccess.open(path.get_basename() + ".anim.json", FileAccess.READ)
	if f == null:
		return {}
	var d: Variant = JSON.parse_string(f.get_as_text())
	return d if d is Dictionary else {}

func _anim_key(clip: String) -> String:
	if _player == null:
		return ""
	if _player.has_animation(clip):
		return clip
	for lib in _player.get_animation_library_list():
		var k := "%s/%s" % [lib, clip] if lib != "" else clip
		if _player.has_animation(k):
			return k
	return ""

func _play(c: String, blend: float, rate: float) -> void:
	var key := _anim_key(Gait.clip_of(c, speeds))
	if key == "":
		return
	if _player.current_animation != key or c == "jump" and choice != "jump":
		_player.play(key, blend)
		if c == "jump":
			_player.seek(0.0, true)
	_player.speed_scale = rate
	choice = c

## Fighting: a one-off move (a blow, a flinch, a fall) plays over the walking clips until it ends.
## `stance` "guard" replaces standing idle; "block" holds the guard up even while moving.
var stance := ""
var action := ""
var _action_left := 0.0
var _hold_last := false

func play_action(n: String, rate := 1.0, blend := 0.1, hold_last := false) -> float:
	var key := _anim_key(n)
	if key == "":
		return 0.0
	_player.play(key, blend)
	_player.seek(0.0, true)
	_player.speed_scale = rate
	action = n
	_hold_last = hold_last
	_action_left = _player.get_animation(key).length / maxf(rate, 0.01)
	choice = ""
	return _action_left

func is_acting() -> bool:
	return action != ""

## Each foot as it comes down is heard (world/sounds.gd), wherever the move sets it down.
var bare_feet := false
var _feet := []                # [bone, its height at rest, lifted]
const LIFT := 0.055
func _steps(speed: float, sneaking: bool, grounded: bool) -> void:
	if Sounds.now == null or _skel == null or not visible:
		return
	if Sounds.now.hero and global_position.distance_to(Sounds.now.hero.global_position) > Sounds.NEAR_STEPS:
		return
	if _feet.is_empty():
		for b: String in ["LeftFoot", "RightFoot"]:
			var i := _skel.find_bone(b)
			_feet.append([i, _skel.get_bone_global_rest(i).origin.y, false])
	for f: Array in _feet:
		if f[0] < 0:
			continue
		var up: float = _skel.get_bone_global_pose(f[0]).origin.y - float(f[1])
		if not grounded or up > LIFT:
			f[2] = true
		elif f[2] and up < LIFT * 0.55:
			f[2] = false
			if speed > 0.3 and stance != "ride":
				Sounds.step(global_position, speed, sneaking, bare_feet, 0.0 if self == _hero_body() else -5.0)

static func _hero_body() -> Node:
	return Sounds.now.hero.get("_body") if Sounds.now.hero else null

func animate(dt: float, speed: float, sneaking: bool, grounded: bool) -> void:
	_cast_near()
	_steps(speed, sneaking, grounded)
	if _player == null:
		return
	_air = 0.0 if grounded else _air + dt
	if _lying:
		_lying.step(dt, action == "fall", self)
	if action != "":
		_action_left -= dt
		if _action_left > 0.0 or _hold_last:
			return
		action = ""
	if stance == "block":
		_play("block", 0.12, 1.0)
		return
	if stance == "ride":   # on horseback: the seat, rocking with the horse's stride (speed: its rate)
		_play("ride", BLEND, maxf(speed, 0.05))
		return
	if work != "" and (speed <= 0.1 or WorkMoves.is_walk(work)):
		_play_work(speed)
		return
	var c := Gait.pick(speed, sneaking, _air, choice, speeds)
	if stance == "guard" and c == "idle":
		_play("guard", BLEND, 1.0)
		return
	if stance == "bow" and c == "idle":
		_play("bow_hold", BLEND, 1.0)
		return
	_play(c, BLEND, Gait.rate(c, speed, speeds))

## Daily work (WorkMoves): "hoe", "sit_drink"... plays while standing still, "carry_pails" and the
## like while walking. What is held for it is in `holding` (WorkThings).
var work := "":
	set(v):
		if v != work:
			work = v
			choice = ""
			WorkThings.put_down(self)
			if _room:
				_room.seated = WorkMoves.lays_skirt(v)

const WORK := "work"
var work_rate := 1.0       # how briskly it is done

## How far through the piece of work (0..1).
func work_share() -> float:
	return _player.current_animation_position / maxf(_player.current_animation_length, 0.01) if _player and _player.current_animation.begins_with(WORK) else 0.0

func _play_work(speed: float) -> void:
	var walk := speed > 0.1
	var move := work + (WorkMoves.STILL if WorkMoves.is_walk(work) and not walk else "")
	var key := WORK + "/" + move
	if not _player.has_animation(key):
		if not _player.has_animation_library(WORK):
			_player.add_animation_library(WORK, AnimationLibrary.new())
		_player.get_animation_library(WORK).add_animation(move, WorkMoves.make(move, model_path, _skel, _player.get_animation(_anim_key("walk" if walk else "idle"))))
	if _player.current_animation != key:
		_player.play(key, 0.45)
		WorkThings.hold(self, work, WorkMoves.grip(move, model_path))
		if not walk:      # no two people hoe in step
			_player.seek(fposmod(float(get_instance_id() % 977) * 0.37, _player.get_animation(key).length), true)
	_player.speed_scale = speed / maxf(float(speeds.get("walk", 1.1)), 0.1) if walk else work_rate
	choice = work
	if Sounds.now and Hearing.WORK_BLOWS.has(work):
		var share := _player.current_animation_position / _player.current_animation_length
		if Hearing.struck(work, _share, share):
			Sounds.play(Hearing.WORK_BLOWS[work][1], global_position + global_basis.z * -0.6 + Vector3.UP * 0.8)
		_share = share

var _share := 0.0      # how far through the piece of work

var _lying: Lying      # keeps the fallen on the ground, not in it

func skeleton() -> Skeleton3D:
	return _skel

## The sword: in the hand when drawn, at the left hip when sheathed.
var sword: Node3D
var _hand: BoneAttachment3D
var _hip: BoneAttachment3D
## At the left hip, the hilt to the front and the point down behind the leg.
static func hip_xform() -> Transform3D:
	return Transform3D(Basis.from_euler(Vector3(deg_to_rad(194), 0, deg_to_rad(-8))), Vector3(0.17, 0.05, 0.07))


func give_sword() -> void:
	if _skel == null or sword != null:
		return
	sword = WeaponFactory.sword()
	_hand = WeaponFactory.put_in_hand(_skel, Node3D.new())
	_hip = BoneAttachment3D.new()
	_hip.bone_name = "Hips"
	_skel.add_child(_hip)
	_hip.add_child(sword)
	sword.transform = hip_xform()

func set_drawn(drawn: bool) -> void:
	if sword == null:
		return
	if drawn != is_drawn() and is_inside_tree():
		Sounds.play("draw" if drawn else "sheathe", global_position + Vector3.UP)
	sword.get_parent().remove_child(sword)
	if drawn:
		_hand.add_child(sword)
		sword.transform = WeaponFactory.GRIP_XFORM()
	else:
		_hip.add_child(sword)
		sword.transform = hip_xform()
	stance = "guard" if drawn else ""

func is_drawn() -> bool:
	return sword != null and sword.get_parent() == _hand

## World position of the sword's tip (for the glint), or the hand if no sword.
func blade_tip() -> Vector3:
	if sword == null:
		return global_position + Vector3(0, 1.4, 0)
	return sword.global_transform * Vector3(0, WeaponFactory.GRIP * 0.5 + WeaponFactory.BLADE_LENGTH * 0.85, 0)

## A Shirriff's cap: a small round felt cap with a feather stuck in its band (the Shirriffs'
## only uniform). On the head bone, so it moves with the head.
var cap: Node3D
func give_cap(colour := Color(0.3, 0.24, 0.16)) -> void:
	if _skel == null or cap != null:
		return
	var at := BoneAttachment3D.new()
	at.bone_name = "Head"
	_skel.add_child(at)
	cap = Node3D.new()
	at.add_child(cap)
	cap.position = Vector3(0.0, 0.155, 0.0)
	var felt := StandardMaterial3D.new()
	felt.albedo_color = colour
	felt.roughness = 1.0
	var crown := MeshInstance3D.new()
	var cm := CylinderMesh.new()
	cm.top_radius = 0.085
	cm.bottom_radius = 0.105
	cm.height = 0.09
	crown.mesh = cm
	crown.material_override = felt
	cap.add_child(crown)
	var brim := MeshInstance3D.new()
	var bm := CylinderMesh.new()
	bm.top_radius = 0.135
	bm.bottom_radius = 0.135
	bm.height = 0.012
	brim.mesh = bm
	brim.material_override = felt
	brim.position.y = -0.04
	cap.add_child(brim)
	var feather := MeshInstance3D.new()
	var fm := BoxMesh.new()
	fm.size = Vector3(0.006, 0.17, 0.035)
	feather.mesh = fm
	var fmat := StandardMaterial3D.new()
	fmat.albedo_color = Color(0.85, 0.82, 0.74)
	feather.material_override = fmat
	feather.position = Vector3(0.09, 0.05, -0.02)
	feather.rotation = Vector3(-0.5, 0.0, -0.35)
	cap.add_child(feather)

## The bow: on the back when not in use, in the left hand when out. Its string runs tip to tip,
## and back to the right hand while drawing, with an arrow on the string.
var bow: Node3D
var _left_hand: BoneAttachment3D
var _back: BoneAttachment3D
var _string: MeshInstance3D
var _string_mesh: ImmediateMesh
var nocked: Node3D
const BACK_XFORM := Transform3D(Basis(Vector3(0, 0, 1), deg_to_rad(-30)) * Basis(Vector3(0, 1, 0), PI), Vector3(0.0, 0.1, -0.16))

func give_bow() -> void:
	if _skel == null or bow != null:
		return
	bow = WeaponFactory.bow()
	_left_hand = WeaponFactory.put_in_left_hand(_skel, Node3D.new())
	_back = BoneAttachment3D.new()
	_back.bone_name = "Spine1"
	_skel.add_child(_back)
	_back.add_child(bow)
	bow.transform = BACK_XFORM
	_string_mesh = ImmediateMesh.new()
	_string = MeshInstance3D.new()
	_string.mesh = _string_mesh
	_string.top_level = true
	var m := StandardMaterial3D.new()
	m.albedo_color = Color(0.5, 0.45, 0.35)      # waxed hemp, lit as all else is: it once shone white at night
	m.roughness = 0.8
	_string.material_override = m
	add_child(_string)
	nocked = WeaponFactory.arrow()
	nocked.top_level = true
	nocked.visible = false
	add_child(nocked)

func set_bow_out(out: bool) -> void:
	if bow == null:
		return
	if out != is_bow_out() and is_inside_tree():
		Sounds.play("cloth", global_position + Vector3.UP, 4.0)
	bow.get_parent().remove_child(bow)
	if out:
		_left_hand.add_child(bow)
		bow.transform = WeaponFactory.BOW_XFORM()
		if is_drawn():
			set_drawn(false)
	else:
		_back.add_child(bow)
		bow.transform = BACK_XFORM
	stance = "bow" if out else ("guard" if is_drawn() else "")

func is_bow_out() -> bool:
	return bow != null and bow.get_parent() == _left_hand

## Where the string hand is (the fingers on the string), in world space.
func string_hand() -> Vector3:
	var i := _skel.find_bone("RightHand") if _skel else -1
	if i < 0:
		return global_position + Vector3(0, 1.5, 0)
	return _skel.global_transform * (_skel.get_bone_global_pose(i) * Vector3(0, 0.07, 0))

func bow_grip() -> Vector3:
	return bow.global_position if bow else global_position + Vector3(0, 1.4, 0)

## A length of the bowstring, three-sided.
const CORD := 0.0017
func _cord(a: Vector3, b: Vector3) -> void:
	var along := (b - a).normalized()
	var side := along.cross(Vector3.UP if absf(along.y) < 0.9 else Vector3.RIGHT).normalized()
	for i in 3:
		var p := side.rotated(along, TAU * i / 3.0)
		var q := side.rotated(along, TAU * (i + 1) / 3.0)
		for v: Array in [[a, p], [b, p], [b, q], [a, p], [b, q], [a, q]]:
			_string_mesh.surface_set_normal(v[1])
			_string_mesh.surface_add_vertex(v[0] + v[1] * CORD)

func _process(dt: float) -> void:
	if _springs:
		_settle_cloth(global_position, global_transform.basis.z.normalized(), dt)   # people face -z
	if bow == null:
		return
	var up := bow.global_transform * WeaponFactory.bow_tip(true)
	var down := bow.global_transform * WeaponFactory.bow_tip(false)
	var drawing := action == "bow_draw" and is_bow_out()
	var nock := string_hand() if drawing else (up + down) * 0.5
	_string_mesh.clear_surfaces()
	_string_mesh.surface_begin(Mesh.PRIMITIVE_TRIANGLES)
	for part: Array in [[up, nock], [nock, down]]:
		_cord(part[0], part[1])
	_string_mesh.surface_end()
	nocked.visible = drawing
	if drawing:
		var grip := bow_grip()
		if nock.distance_to(grip) > 0.05:
			nocked.global_position = nock
			nocked.look_at(grip, Vector3.UP)
