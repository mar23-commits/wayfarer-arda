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
		share(g)

## How far off this part is drawn, and its shadow.
func share(g: GeometryInstance3D) -> void:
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
		return
	if kind == "" or kind == "cards":
		_casters.append([g, SHADOW_WITHIN if kind == "" else CARDS_SHADOW, true])
	else:
		g.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF

## Takes a part off again (another head of hair, clothes cut anew).
func lose(g: Node) -> void:
	_casters = _casters.filter(func(c: Array) -> bool: return c[0] != g)
	g.free()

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

## The hero the player has made (core/hero_shape.gd), and what makes it so. Set `look` before this is added.
var look := {}
var made: HeroLook

func _ready() -> void:
	add_to_group("people")
	if not look.is_empty():
		model_path = HeroLook.model_of(look)
		tints = HeroShape.tints(look)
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
		_hider = HeadHider.new()
		_hider.active = first_person
		_skel.add_child(_hider)
		_fp_arms = FirstPersonArms.new()
		_fp_arms.active = false
		_skel.add_child(_fp_arms)
		if not look.is_empty():
			made = HeroLook.new(self, look)
			_kin()
		_dress(_skel)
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

## The locks of long hair, each a row of bones from the head down (tools/people/make_person.py).
static func hair_chains(sk: Skeleton3D) -> Array:
	if sk.has_meta("hair"):      # (a hero's chosen head of hair: world/hero_look.gd)
		return sk.get_meta("hair")
	var out: Array = []
	for letter: String in "ABCDEFGH":
		var row: Array = []
		while sk.find_bone("Hair%s%d" % [letter, row.size() + 1]) >= 0:
			row.append(sk.find_bone("Hair%s%d" % [letter, row.size() + 1]))
		if not row.is_empty():
			out.append(row)
	return out

## The small peoples' heads and feet are larger beside their bodies than a Man's (core/hero_shape.gd).
var _frame: KinShape
func _kin() -> void:
	if _frame == null:
		_frame = KinShape.new()
		_skel.add_child(_frame)
		_skel.move_child(_frame, 0)      # (before the head is hidden, in the first person's view)
	_frame.head = float(HeroShape.HEAD_SIZE.get(look.people, 1.0))
	_frame.feet = float(HeroShape.FOOT_SIZE.get(look.people, 1.0))
	bare_feet = bool(Skills.people(look.people).get("bare_feet", false))
	for m: MeshInstance3D in _skel.find_children("*", "MeshInstance3D", true, false):
		if m.mesh and m.mesh.get_surface_count() > 0 and m.mesh.surface_get_material(0) and PersonLook.garment_of(m.mesh.surface_get_material(0).resource_name) == "boots":
			m.visible = not bare_feet

var outfit: Outfit             # loose clothes, as cloth
var sway: Sway                 # long hair
var astride: Pony:       # the horse this one is riding (world/reins.gd)
	set(horse):
		astride = horse
		if horse and _skel and not _skel.has_node("SeatedLegs"):
			var legs := SeatedLegs.new()
			legs.name = "SeatedLegs"
			legs.rider = self
			_skel.add_child(legs)
			_skel.move_child(legs, 0)      # (before the cloth, which hangs from it)
## (After the head and arms of the first person's view, which move bones too.)
func _dress(sk: Skeleton3D) -> void:
	var cut := made.form() if made else OutfitForm.of(model_path)
	if Sway.moves(sk):
		sway = Sway.new()
		sway.name = "Sway"
		sway.set_up(sk, cut, self)
		sk.add_child(sway)
	if cut.is_empty() or not Outfit.wears(sk):
		return
	outfit = Outfit.new()
	outfit.name = "Outfit"
	outfit.set_up(sk, cut, self)
	sk.add_child(outfit)

## Loose clothes and hair anew, on a hero whose body or hair has been changed.
func dress() -> void:
	for n: Node in [outfit, sway]:
		if n:
			_skel.remove_child(n)
			n.free()
	_casters = _casters.filter(func(c: Array) -> bool: return is_instance_valid(c[0]))
	outfit = null
	sway = null
	_dress(_skel)

## A part added later throws its shadow as near as the clothes do.
func casts(g: GeometryInstance3D) -> void:
	_casters.append([g, SHADOW_WITHIN, true])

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


## Bent forward, as orcs and trolls go (world/kin_shape.gd).
func stoop(by: float) -> void:
	if _skel == null:
		return
	if _frame == null:
		_frame = KinShape.new()
		_skel.add_child(_frame)
		_skel.move_child(_frame, 0)
	_frame.stoop = by

func give_sword(shape := "sword") -> void:
	if _skel == null or sword != null:
		return
	sword = WeaponFactory.blade(shape)
	_hand = WeaponFactory.put_in_hand(_skel, Node3D.new())
	_hip = BoneAttachment3D.new()
	_hip.bone_name = "Hips"
	_skel.add_child(_hip)
	_hip.add_child(sword)
	sword.transform = hip_xform()

## Another blade in place of this one, in the hand or at the hip as it was.
func change_blade(shape: String) -> void:
	if sword == null or sword.get_meta("shape", "") == shape:
		return
	var at := sword.get_parent()
	var xf := sword.transform
	sword.free()
	sword = WeaponFactory.blade(shape)
	at.add_child(sword)
	sword.transform = xf

func change_bow(size: float, wood: Color) -> void:
	if bow == null:
		return
	_bow_size = size
	WeaponFactory.stain(bow, wood)
	bow.transform = _bow_at(is_bow_out())

var _bow_size := 1.0
func _bow_at(out: bool) -> Transform3D:
	return (WeaponFactory.BOW_XFORM() if out else BACK_XFORM).scaled_local(Vector3(1.0, _bow_size, 1.0))

## The shield: on the left arm while the blade is out, else on the back.
var shield: Node3D
var _arm_at: BoneAttachment3D
func give_shield(made_one: Node3D) -> void:
	if shield:
		shield.free()
	shield = made_one
	if shield == null or _skel == null:
		return
	if _arm_at == null:
		_arm_at = BoneAttachment3D.new()
		_arm_at.bone_name = "LeftForeArm"
		_skel.add_child(_arm_at)
	if _shield_back == null:
		_shield_back = BoneAttachment3D.new()
		_shield_back.bone_name = "Spine1"
		_skel.add_child(_shield_back)
	_shield_back.add_child(shield)
	_carry_shield()
	if is_drawn():
		_close_hands()

var _shield_back: BoneAttachment3D
func _carry_shield() -> void:
	if shield == null:
		return
	var on_arm := is_drawn()
	shield.get_parent().remove_child(shield)
	(_arm_at if on_arm else _shield_back).add_child(shield)
	shield.transform = WeaponFactory.SHIELD_ARM if on_arm else WeaponFactory.SHIELD_BACK

var _grip: Grip
func _close_hands() -> void:
	if _grip == null:
		_grip = Grip.new()
		_skel.add_child(_grip)
	_grip.holds.R = is_drawn()
	_grip.holds.L = is_bow_out() or shield != null and is_drawn()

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
	_carry_shield()
	stance = "guard" if drawn else ""
	_close_hands()

func is_drawn() -> bool:
	return sword != null and sword.get_parent() == _hand

## World position of the sword's tip (for the glint), or the hand if no sword.
func blade_tip() -> Vector3:
	if sword == null:
		return global_position + Vector3(0, 1.4, 0)
	return sword.global_transform * Vector3(0, float(sword.get_meta("tip", WeaponFactory.GRIP * 0.5 + WeaponFactory.BLADE_LENGTH * 0.85)), 0)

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
		bow.transform = _bow_at(true)
		if is_drawn():
			set_drawn(false)
	else:
		_back.add_child(bow)
		bow.transform = _bow_at(false)
	stance = "bow" if out else ("guard" if is_drawn() else "")
	_close_hands()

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

func _process(_dt: float) -> void:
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
