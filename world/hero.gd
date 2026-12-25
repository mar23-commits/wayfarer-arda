## The hero: moving and camera as agreed in the spec (section 8).
## Mouse looks (caught by a click on the view, freed by Esc or any page). WASD walks in any
## direction relative to the camera and slides along walls. Shift sprints forward. Space jumps.
## Ctrl or C toggles sneaking. The wheel zooms; all the way in is first person.
## Fighting (section 9): left click a quick blow, hold left for a power attack, hold right to
## block, Alt to dodge (sideways with A/D, else back), R to draw or sheathe the sword.
class_name Hero
extends CharacterBody3D

signal pause_requested
signal menu_requested
signal keys_requested
signal journal_requested
signal map_requested
signal swam(from: Vector2, to: Vector2)      # out of deep water, and where they went into it
signal bag_requested
signal skills_requested
signal friends_called
signal came_to                 # on their feet again after a fall (world/main.gd says where)

const STAND_HEIGHT := 1.8
const SNEAK_HEIGHT := 1.2
const EYE := 1.66
const EYE_SNEAK := 1.12
const FALLEN_EYE := 0.35        # metres over the ground, that the view turns about when you lie there
const FALLEN_PITCH := -0.62
const FALLEN_ZOOM := 3.6
const MAX_ZOOM := 7.0
const DEFAULT_ZOOM := 3.2
const SHORT_SEAT := 0.6         # so much higher sits one of no height at all (short legs: world/mounts.gd)
const WELL_FED := 1.2
const COMES_TO := 0.6         # of full health, on waking after a fall

var mouse_sensitivity := 1.0
var yaw := 0.0          # camera yaw
var pitch := -0.1
var zoom := DEFAULT_ZOOM
var sneaking := false
var ground_factor := 1.0   # soft ground slows walking (the Midgewater off its plank way: core/marsh.gd)
var dread := 0.0          # 0..1: a cold dread that holds the hero back (Weathertop, the Last Bridge)
var dread_from := {}      # each source of dread by name (the strongest one holds the hero)
var flying := false     # test tool: F flies over the land (not part of the game)
var cam: Camera3D
var hm: HeightMap
var body_yaw := 0.0
var _pivot: Node3D
var _arm: SpringArm3D
var _body: Person
var _shape: CapsuleShape3D
var _col: CollisionShape3D
var _walked := 0.0
var _eye := EYE
var _zoom_smooth := DEFAULT_ZOOM
var _ground_speed := 0.0
var _fp_eye := Vector3.ZERO
var fighter := Fighter.new()
var _lmb_down := false
var _lmb_time := 0.0
var _power_started := false
var _roll_dir := Vector3.ZERO
var _down_time := 0.0
var spawn := Vector3.ZERO
## The bow (B switches between sword and bow). Hold the left button to draw, release to loose.
var arrows: Arrows
var quiver := Archery.QUIVER
var _drawing := false
var _draw_time := 0.0
var draw_amount := 0.0
## Arts on the hotkeys (core/arts.gd): Spirit, cooldowns, and what each does.
var arts := Arts.new()
var director: FightDirector
var world_root: Node3D
var hush_left := 0.0
var _heal_left := 0.0
var _heal_rate := 0.0
var last_art_note := ""          # what the HUD says about the last key pressed ("" when nothing)
var _note_time := 0.0
## What the hero knows and wears stands in the story's state; what it comes to, in `prowess`
## (core/prowess.gd). `refresh` lays it on after any change.
var state := QuestState.new():
	set(s):
		state = s
		refresh()
var prowess := Prowess.new()
var ceiling := 1.0:               # the share of full health there is to be had (the barrow gold's cold)
	set(c):
		ceiling = c
		refresh()
var well_fed := false:            # with the last rung of wildcraft, a meal strengthens one while it lasts
	set(f):
		if f != well_fed:
			well_fed = f
			refresh()
var size := 1.0                   # how tall beside a Man (hobbits, dwarves, elves)
var ward_left := 0.0
var _practice := {}               # walking, swimming, going softly: counted up, and learnt from now and then
var _arrows_saved := 0
## What E would use now (spec section 8), and the prompt for it ("" when nothing).
var steed: Steed               # the hero's own horse, once bought; ridden with E, whistled for with V
var riding := false
var swimming: Swimming          # in deep water (world/swimming.gd)
var _seat_up := 0.0            # the camera rises into the saddle and down again
var _fallen := 0.0            # how far the view has come down to you, fallen
var current_use: Usable
var use_prompt := ""
const ART_KEYS := {KEY_1: 0, KEY_2: 1, KEY_3: 2, KEY_4: 3, KEY_5: 4, KEY_6: 5, KEY_7: 6, KEY_8: 7, KEY_9: 8, KEY_0: 9, KEY_MINUS: 10, KEY_EQUAL: 11}

## How easily foes notice you now (a hush makes it harder).
func quiet(beast := false) -> float:
	return (float(Arts.ARTS["hush"].mult) if hush_left > 0.0 else 1.0) * prowess.quiet(beast)

## What one is, knows and wears, laid on the body and the arm.
func refresh() -> void:
	prowess = Prowess.new(state.people, state.calling, state.skills, state.worn)
	prowess.friends = Fellows.boons(state)
	prowess.lay_on(fighter, ceiling * (WELL_FED if well_fed else 1.0))
	arts.spirit_max = prowess.spirit_max()
	arts.spirit = minf(arts.spirit, arts.spirit_max)
	arts.regen = prowess.spirit_regen()
	arts.rest = prowess.art_rest()
	arts.learn(state.skills)
	size = prowess.size()
	if _shape:
		_shape.radius = 0.32 * lerpf(1.0, size, 0.6)
	if _body:
		GearLook.dress(_body, state.worn, state.people)

## A deed teaches (Skills.LEARN); a rung reached shows on the screen (world/story.gd).
func learn(skill: String, points: float) -> void:
	var was := Skills.level(state.skills, skill)
	state.learn(skill, points)
	if Skills.level(state.skills, skill) != was:
		refresh()

## Goods used out of the bag: "" when it is done, else why not.
func use_goods(id: String) -> String:
	if int(state.items.get(id, 0)) <= 0:
		return "You have none left."
	match id:
		"salve":
			if fighter.health >= fighter.health_max - 0.5:
				return "You are not hurt."
			if _heal_left > 0.0:
				return "Give the last one time to work."
			_heal_left = SALVE_OVER
			_heal_rate = Gear.SALVE_HEALS / SALVE_OVER
		"orc_draught":          # (foul, burning, and it does what it says)
			fighter.health = maxf(1.0, fighter.health - 6.0)
			fighter.breath = fighter.breath_max if "breath_max" in fighter else 100.0
			_heal_left = SALVE_OVER
			_heal_rate = Gear.DRAUGHT_HEALS / SALVE_OVER
		"arrow_sheaf":
			if quiver >= Gear.QUIVER_HOLDS:
				return "Your quiver holds no more."
			quiver = mini(Gear.QUIVER_HOLDS, quiver + Gear.SHEAF)
		_:
			return "It is of no use here."
	state.apply([{"take": id}])
	return ""
const SALVE_OVER := 6.0

## Practice that is counted by the second or the metre.
func _practise(skill: String, points: float) -> void:
	_practice[skill] = float(_practice.get(skill, 0.0)) + points
	if _practice[skill] >= 3.0:
		learn(skill, _practice[skill])
		_practice[skill] = 0.0

func _use_art(slot: int) -> void:
	var why := arts.blocked(slot)
	if why == "":
		var id: String = arts.slots[slot]
		var d: Dictionary = Arts.ARTS[id]
		if d.kind == "fire":
			var p := _fire_point(float(d.reach))
			if not Fire.allowed_at(p):
				_note("No fires in town")
				return
			arts.use(slot)
			var f := Fire.new()
			f.radius = d.radius
			f.burn = d.burn
			f.dps = d.dps
			f.director = director
			(world_root if world_root else get_parent()).add_child(f)
			f.global_position = p
		else:
			arts.use(slot)
			match d.kind:
				"heal":
					_heal_left = d.over
					_heal_rate = float(d.amount) * prowess.mending() / float(d.over)
				"ward":
					ward_left = float(d["for"])
				"command":
					if director:
						for foe in director.foes:
							if foe.visible and not foe.is_down() and foe.alerted and foe.global_position.distance_to(global_position) < float(d["range"]):
								foe.stagger()
				"scare":
					if director:
						for w in director.pack:
							if not w.is_down() and w.global_position.distance_to(global_position) < float(d["range"]):
								w.scare(global_position, float(d["for"]))
				"hush":
					hush_left = float(d["for"])
		_note(d.name)
		learn("lore", Skills.LEARN.art)
	elif why == "cooling":
		_note("%s: not yet" % Arts.ARTS[arts.slots[slot]].name)
	elif why == "spirit":
		_note("Not enough Spirit")

func _note(text: String) -> void:
	last_art_note = text
	_note_time = 2.0

## Where a fire-art lands: where you look, no further than its reach, on the ground.
func _fire_point(reach: float) -> Vector3:
	var p := aim_point()
	var from := global_position
	if p.distance_to(from) > reach:
		p = from + (p - from).normalized() * reach
	if hm:
		p.y = hm.height(p.x, p.z)
	return p

func _ready() -> void:
	_col = CollisionShape3D.new()
	_shape = CapsuleShape3D.new()
	_shape.radius = 0.32
	_shape.height = STAND_HEIGHT * size
	_col.shape = _shape
	_col.position.y = STAND_HEIGHT * 0.5 * size
	add_child(_col)
	put_on(SaveKeeper.look)
	swimming = Swimming.new(self)
	fighter.is_hero = true
	refresh()
	_pivot = Node3D.new()
	_pivot.top_level = true
	_pivot.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
	add_child(_pivot)
	_arm = SpringArm3D.new()
	_arm.margin = 0.15
	var probe := SphereShape3D.new()
	probe.radius = 0.18
	_arm.shape = probe
	_arm.add_excluded_object(get_rid())
	_pivot.add_child(_arm)
	cam = Camera3D.new()
	cam.fov = 70.0
	cam.near = 0.06
	cam.far = 6000.0
	_arm.add_child(cam)
	cam.current = true
	floor_snap_length = 0.45
	floor_max_angle = deg_to_rad(46.0)
	floor_stop_on_slope = true
	wall_min_slide_angle = deg_to_rad(5.0)
	body_yaw = yaw

func is_first_person() -> bool:
	return _zoom_smooth < 0.35

func _unhandled_input(e: InputEvent) -> void:
	if e is InputEventMouseButton and not e.pressed and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		if e.button_index == MOUSE_BUTTON_LEFT:
			if _body.is_bow_out():
				_release_bow()
			else:
				_release_attack()
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			if _drawing:
				_cancel_draw()
			fighter.end_block()
			_at_rest()
	if e is InputEventMouseButton and e.pressed:
		if Input.mouse_mode != Input.MOUSE_MODE_CAPTURED:
			if e.button_index == MOUSE_BUTTON_LEFT:
				Input.mouse_mode = Input.MOUSE_MODE_CAPTURED
			return
		if e.button_index == MOUSE_BUTTON_LEFT:
			if _body.is_bow_out():
				_press_bow()
			else:
				_press_attack()
		elif e.button_index == MOUSE_BUTTON_RIGHT:
			if _body.is_drawn() and fighter.act == Fighter.Act.IDLE and not riding and not swimming.on:
				fighter.start_block()
				_body.stance = "block"
				body_yaw = yaw
		elif e.button_index == MOUSE_BUTTON_WHEEL_UP:
			zoom = maxf(0.0, zoom - (0.5 if zoom < 2.0 else 0.8))
			if zoom < 0.6:
				zoom = 0.0
		elif e.button_index == MOUSE_BUTTON_WHEEL_DOWN:
			zoom = minf(MAX_ZOOM, maxf(0.9, zoom + 0.8))
	elif e is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var s := 0.0022 * mouse_sensitivity
		yaw -= e.relative.x * s
		pitch = clampf(pitch - e.relative.y * s, -1.45, 1.35)
	elif e is InputEventKey and e.pressed and not e.echo:
		if swimming.on and (e.physical_keycode in [KEY_R, KEY_B, KEY_C, KEY_CTRL, KEY_ALT] or ART_KEYS.has(e.physical_keycode)):
			_note("Not in the water")
			return
		match e.physical_keycode:
			KEY_ESCAPE:
				menu_requested.emit()
			KEY_P:
				pause_requested.emit()
			KEY_H:
				keys_requested.emit()
			KEY_C, KEY_CTRL:
				# Ctrl+W closes a browser tab in the old game; here both keys work.
				sneaking = not sneaking
			KEY_F:
				flying = not flying
				velocity = Vector3.ZERO
			KEY_R:
				if fighter.can_act() and not _drawing:
					if _body.is_bow_out():
						_body.set_bow_out(false)
					else:
						_body.set_drawn(not _body.is_drawn())
						_at_rest()
			KEY_B:
				# Switch weapon: the bow from the back, or the sword from the hip.
				if riding:
					last_art_note = "The bow needs both your hands: get down first."
					_note_time = 2.5
				elif fighter.can_act() and not _drawing:
					if _body.is_bow_out():
						_body.set_bow_out(false)
						_body.set_drawn(true)
					else:
						_body.set_bow_out(true)
			KEY_ALT:
				_dodge()
			KEY_J:
				journal_requested.emit()
			KEY_I, KEY_TAB:
				bag_requested.emit()
			KEY_G:
				friends_called.emit()
			KEY_K:
				skills_requested.emit()
			KEY_M:
				map_requested.emit()
			KEY_V:
				whistle()
			KEY_E:
				if riding:
					get_off()
				elif current_use and fighter.can_act():
					current_use.use(self)
			_:
				if ART_KEYS.has(e.physical_keycode):
					_use_art(ART_KEYS[e.physical_keycode])

func _physics_process(dt: float) -> void:
	var input := Input.get_vector("move_left", "move_right", "move_forward", "move_back")
	if flying:
		var fb := Basis.from_euler(Vector3(pitch, yaw, 0))
		var v := fb * Vector3(input.x, 0, input.y)
		if Input.is_action_pressed("jump"):
			v.y += 1.0
		global_position += v * 40.0 * (4.0 if Input.is_action_pressed("sprint") else 1.0) * dt
		velocity = Vector3.ZERO
		_ground_speed = 0.0
		return
	# Stand up only if there is room above.
	if not sneaking and _shape.height < STAND_HEIGHT * size and not _room_to_stand():
		sneaking = true
	var target_h := (SNEAK_HEIGHT if sneaking else STAND_HEIGHT) * size
	_shape.height = move_toward(_shape.height, target_h, dt * 3.0)
	_col.position.y = _shape.height * 0.5
	_fight_step(dt)
	if riding:
		_ride(dt, input)
		return
	var dir := HeroMotion.move_direction(input, yaw)
	if swimming.look(dt):
		_swim(dt, dir, Waters.pace(input, Input.is_action_pressed("sprint")))
		return
	var spd := HeroMotion.speed(input, Input.is_action_pressed("sprint") and fighter.act == Fighter.Act.IDLE, sneaking)
	if spd > HeroMotion.WALK:
		spd = lerpf(HeroMotion.WALK, spd * prowess.sprint(), 0.0 if spd * prowess.sprint() < HeroMotion.WALK else 1.0)
	elif sneaking:
		spd *= prowess.soft_step()
	spd *= HeroMotion.fight_speed_factor(fighter.act)
	dread = 0.0
	for v: float in dread_from.values():
		dread = maxf(dread, v)
	spd *= ground_factor * (1.0 - 0.88 * dread)
	if _drawing:
		spd = minf(spd, HeroMotion.WALK * 0.45)
	var horiz := dir * spd
	if fighter.act == Fighter.Act.ROLL:
		horiz = _roll_dir * HeroMotion.DODGE_SPEED
	var accel := 14.0 if is_on_floor() else 3.0
	horiz = _wade(horiz)
	velocity.x = move_toward(velocity.x, horiz.x, accel * dt * maxf(spd, HeroMotion.WALK))
	velocity.z = move_toward(velocity.z, horiz.z, accel * dt * maxf(spd, HeroMotion.WALK))
	if is_on_floor():
		if Input.is_action_just_pressed("jump") and not sneaking and fighter.act == Fighter.Act.IDLE:
			velocity.y = HeroMotion.JUMP_SPEED
	else:
		velocity.y -= HeroMotion.GRAVITY * dt
	var falling := velocity.y
	move_and_slide()
	_go_round_people()
	if is_on_floor() and falling < -3.0:
		Sounds.play("land", global_position, clampf(-falling - 6.0, -6.0, 5.0))
	var ground_speed := Vector2(velocity.x, velocity.z).length()
	_walked += ground_speed * dt
	if is_on_floor() and ground_speed > 0.5:
		_practise("wayfaring", ground_speed * dt * 0.01 * Skills.LEARN.hundred_metres * (1.5 if ground_speed > HeroMotion.WALK + 0.5 else 1.0))
		if sneaking and director and director.unaware_near(global_position):
			_practise("stealth", dt * Skills.LEARN.unseen_second)
	# The body turns toward where it walks; in first person it faces where you look.
	if is_first_person() or _drawing or (fighter.act in [Fighter.Act.WINDUP, Fighter.Act.STRIKE, Fighter.Act.BLOCK] or _lmb_down):
		# Blows and the guard go where you look.
		body_yaw = HeroMotion.turn_toward(body_yaw, yaw, 20.0, dt)
	elif fighter.act == Fighter.Act.ROLL:
		pass
	elif ground_speed > 0.3:
		body_yaw = HeroMotion.turn_toward(body_yaw, atan2(-velocity.x, -velocity.z), HeroMotion.TURN_RATE, dt)
	_body.rotation.y = body_yaw
	_body.animate(dt, ground_speed, sneaking, is_on_floor())
	_ground_speed = ground_speed

## Nobody is walked or ridden through (core/crowd.gd): those who do not step aside are gone round.
func _go_round_people() -> void:
	if Vector2(velocity.x, velocity.z).length() < 0.1:
		return      # (one who stands still is not shoved about)
	var others: Array = []
	for n in get_tree().get_nodes_in_group("people"):
		var p := n as Person
		if p == null or p == _body or not p.is_visible_in_tree() or p.stance == "ride" or p.get_parent() is CollisionObject3D:
			continue
		var d := p.global_position - global_position
		if absf(d.y) < 1.2 and d.length_squared() < 4.0:
			others.append(Vector2(p.global_position.x, p.global_position.z))
	if others.is_empty():
		return
	var at := Vector2(global_position.x, global_position.z)
	var to := Crowd.clear_of(at, others, riding) - at
	if to != Vector2.ZERO:
		move_and_collide(Vector3(to.x, 0.0, to.y))

## In deep water: nothing in the hands, no blows, no arts of fire.
func _swim(dt: float, dir: Vector3, speed: float) -> void:
	swimming.step(dt, dir, speed)
	_practise("wayfaring", dt * Skills.LEARN.swum_second)
	_ground_speed = 0.0
	_walked = 0.0
	if fighter.act == Fighter.Act.DOWN:
		return
	if fighter.breath <= 0.0:
		_note("You are going under! Stop, and tread water.")
	elif fighter.breath < 30.0 and speed > 0.1:
		_note("You are tiring. Make for the bank, or rest a while on the water.")

func body() -> Person:
	return _body

## The hero as the player has made them ({}: as modelled), now or in the middle of a tale.
func put_on(look: Dictionary) -> void:
	var was := _body
	if was:
		remove_child(was)
		was.queue_free()
	_body = Person.new()
	_body.look = HeroShape.sound(look, HeroLook.now(look.get("body", "man"))) if not look.is_empty() else {}
	add_child(_body)
	_body.give_sword()
	_body.give_bow()
	if was:
		_body.stance = was.stance
		_body.rotation = was.rotation
		_body.set_drawn(was.is_drawn())
		_body.first_person = was.first_person
	GearLook.dress(_body, state.worn, state.people)

func hands_free() -> void:
	_cancel_draw()
	_lmb_down = false
	if fighter.act == Fighter.Act.BLOCK:
		fighter.end_block()
	_body.set_bow_out(false)
	_body.set_drawn(false)
	_body.action = ""
	_at_rest()
	sneaking = false

## The body at a move on the water ("" once it stands on its feet again).
func lie_on_water(move: String, rate: float) -> void:
	_body.work = move
	_body.work_rate = rate
	if move == "":
		_body.position = Vector3.ZERO
		_body.rotation = Vector3(0, body_yaw, 0)

## Water holds the legs (core/waters.gd), unless on a bridge or a boat above it.
func _wade(v: Vector3) -> Vector3:
	if hm == null or _bridged() or v.length() < 0.01 or not sky_over():
		return v
	var at := Vector2(global_position.x, global_position.z)
	var land := func(p: Vector2) -> float: return hm.height(p.x, p.y)
	var d := Waters.depth(at, land.call(at))
	return v * Waters.drag(d)

## Riding ---------------------------------------------------------------------------------
func get_on(s: Steed) -> void:
	if riding or not fighter.can_act() or not sky_over():
		return
	steed = s
	riding = true
	s.ridden = true
	s.reins.rider = _body
	s.coming = false
	s.mount.remove_from_group("usable")
	_cancel_draw()
	_body.set_bow_out(false)
	_body.set_drawn(false)
	_body.stance = "ride"
	sneaking = false
	global_position = Vector3(s.global_position.x, s.global_position.y + 0.05, s.global_position.z)
	velocity = Vector3.ZERO
	body_yaw = s.facing
	reset_physics_interpolation()

## Down on the near side, or wherever there is room.
func get_off() -> void:
	if not riding:
		return
	riding = false
	steed.ridden = false
	steed.reins.rider = null
	steed.speed = 0.0
	steed.mount.add_to_group("usable")
	_at_rest()
	_body.position = Vector3.ZERO
	_body.rotation = Vector3(0, body_yaw, 0)
	var f := Vector3(-sin(steed.facing), 0, -cos(steed.facing))
	var left := Vector3(f.z, 0, -f.x)
	for off: Vector3 in [left, -left, -f * 1.6, Vector3.ZERO]:
		var way := off * 1.05
		if not test_move(global_transform.translated(Vector3.UP * 0.3), way):
			global_position += way
			break
	if hm:
		global_position.y = maxf(global_position.y, hm.height(global_position.x, global_position.z) + 0.05)
	reset_physics_interpolation()

## Out under the sky (the insides lie deep under their houses).
func sky_over() -> bool:
	return hm == null or not hm.roofed and global_position.y > hm.height(global_position.x, global_position.z) - 8.0

func _ride(dt: float, input: Vector2) -> void:
	if fighter.act == Fighter.Act.DOWN:
		get_off()
		return
	var want := Riding.wanted(-input.y, Input.is_action_pressed("sprint"), sneaking) * ground_factor * (1.0 - 0.88 * dread)
	if input.length() > 0.1 and input.y < 0.1:
		var to := yaw + atan2(-input.x, -input.y if absf(input.y) > 0.1 else 0.35)
		steed.facing = Riding.turn(steed.facing, to, steed.speed, dt)
		if absf(input.y) <= 0.1:      # turned on the spot, or round as it slows
			want = minf(maxf(steed.speed, 0.6), Riding.WALK)
	steed.speed = Riding.gather(steed.speed, want, dt)
	var f := Vector3(-sin(steed.facing), 0, -cos(steed.facing))
	var p := global_position
	if hm and absf(steed.speed) > 0.05 and not _bridged():
		var on := p + f * signf(steed.speed) * 2.2
		if not Riding.goes(hm.height(p.x, p.z), hm.height(on.x, on.z), 2.2, Waters.level_at(Vector2(on.x, on.z))):
			steed.speed = move_toward(steed.speed, 0.0, 30.0 * dt)
			if absf(steed.speed) < 0.5:
				steed.speed = 0.0
	velocity.x = f.x * steed.speed
	velocity.z = f.z * steed.speed
	velocity.y = 0.0 if is_on_floor() else velocity.y - HeroMotion.GRAVITY * dt
	move_and_slide()
	_go_round_people()
	var went := Vector2(global_position.x - p.x, global_position.z - p.z).length() / maxf(dt, 0.001)
	if went < absf(steed.speed) * 0.5:      # a wall, a tree: it stops
		steed.speed = signf(steed.speed) * went
	body_yaw = steed.facing
	steed.go(global_position, dt)
	var lean := steed.rotation.x
	var seat := Mounts.SEAT * steed.size + SHORT_SEAT * (1.0 - size)
	_practise("wayfaring", absf(steed.speed) * dt * 0.004 * Skills.LEARN.hundred_metres)
	_body.position = Basis.from_euler(Vector3(lean, body_yaw, 0)) * Vector3(0, seat, Mounts.SEAT_BACK * steed.size)
	_body.rotation = Vector3(lean * 0.6, body_yaw, 0)
	_body.animate(dt, clampf(absf(steed.speed) / 12.0 * (1.0 if absf(steed.speed) > 3.4 else 2.2), 0.05, 1.6), false, true)
	_ground_speed = 0.0
	_walked = 0.0

## On a bridge or a floor above the land, where the land's own slope says nothing.
func _bridged() -> bool:
	return global_position.y > hm.height(global_position.x, global_position.z) + 0.6

func whistle() -> void:
	if steed == null or riding:
		return
	if sky_over():
		steed.come()
		last_art_note = "You whistle for your horse."
		_note_time = 2.5

## Fighting -------------------------------------------------------------------------------
## How it stands when nothing is being done: in the saddle, on guard, or at ease.
func _at_rest() -> void:
	_body.stance = "ride" if riding else "guard" if _body.is_drawn() else ""

func _press_attack() -> void:
	if swimming.on:
		return
	if not _body.is_drawn():
		if fighter.can_act():
			_body.set_drawn(true)
			_at_rest()
		return
	if riding:      # from the saddle there is one blow, down to whichever side the foe is
		if fighter.can_act() and fighter.start_blow(Fighter.Blow.QUICK):
			_body.play_action("attack_quick", 0.2 / fighter.timing(Fighter.Blow.QUICK)[0], 0.08)
		return
	if not fighter.can_act():
		return
	if fighter.act == Fighter.Act.BLOCK:
		fighter.end_block()
	_lmb_down = true
	_lmb_time = 0.0
	_power_started = false
	# Begin raising the sword; a quick release turns it into a quick blow.
	if fighter.breath >= fighter.cost_of(Fighter.Blow.POWER):
		_body.play_action("attack_power", 1.0, 0.1, true)

func _release_attack() -> void:
	if not _lmb_down:
		return
	_lmb_down = false
	if _power_started:
		return
	if fighter.start_blow(Fighter.Blow.QUICK):
		body_yaw = yaw
		_body.play_action("attack_quick", 0.2 / fighter.timing(Fighter.Blow.QUICK)[0], 0.08)
	else:
		_body.action = ""

func _press_bow() -> void:
	if riding or swimming.on or not fighter.can_act() or quiver <= 0:
		return
	if fighter.act == Fighter.Act.BLOCK:
		fighter.end_block()
	_drawing = true
	_draw_time = 0.0
	draw_amount = 0.0
	body_yaw = yaw
	Sounds.play("bow_draw", global_position + Vector3.UP * 1.4)
	_body.play_action("bow_draw", 1.0, 0.12, true)

func _release_bow() -> void:
	if not _drawing:
		return
	_drawing = false
	_body.action = ""
	if not Archery.can_loose(_draw_time) or arrows == null:
		draw_amount = 0.0
		return
	quiver -= 1
	var from := _body.bow_grip() + Vector3(0, 0.02, 0)
	var dir := (aim_point() - from).normalized()
	arrows.loose(from, dir * Archery.speed(draw_amount), Archery.damage(draw_amount) * prowess.bow_damage(), sneaking, self)
	draw_amount = 0.0

## With skill, every other arrow that hits can be used again.
func arrow_back() -> void:
	if Skills.has(state.skills, "bow", 3):
		_arrows_saved += 1
		if _arrows_saved % 2 == 0:
			quiver = mini(Gear.QUIVER_HOLDS, quiver + 1)

func _cancel_draw() -> void:
	_drawing = false
	draw_amount = 0.0
	_body.action = ""

## The point under the crosshair: the first thing the view's centre line meets, or far away.
func aim_point() -> Vector3:
	var o := cam.global_position
	var d := -cam.global_transform.basis.z
	var far := o + d * 400.0
	var q := PhysicsRayQueryParameters3D.create(o, far)
	q.exclude = [get_rid()]
	var hit := get_world_3d().direct_space_state.intersect_ray(q)
	if not hit.is_empty():
		far = hit.position
	# The land itself, marched in steps along the line.
	if hm:
		var step := 2.0
		var t := 2.0
		while t < o.distance_to(far):
			var p := o + d * t
			if p.y < hm.height(p.x, p.z):
				return p
			t += step
	return far

func _dodge() -> void:
	if riding or not fighter.start_roll():
		return
	var side := Input.get_axis("move_left", "move_right")
	var basis := Basis(Vector3.UP, yaw)
	_roll_dir = (basis * (Vector3(signf(side), 0, 0) if absf(side) > 0.3 else Vector3(0, 0, 1))).normalized()
	Sounds.play("cloth", global_position + Vector3.UP, 5.0)
	_body.play_action("dodge", 1.0, 0.06)

## While talking, a still camera frames the person's face from beside the hero's shoulder.
var _talk_cam: Camera3D

func frame_talk(face: Vector3) -> void:
	if _talk_cam == null:
		_talk_cam = Camera3D.new()
		_talk_cam.fov = 50.0
		_talk_cam.near = 0.05
		_talk_cam.far = 6000.0
		_talk_cam.top_level = true
		add_child(_talk_cam)
	var head := global_position + Vector3.UP * (STAND_HEIGHT * 0.9 * size)
	var back := Vector3(head.x - face.x, 0, head.z - face.z).normalized()
	var side := back.cross(Vector3.UP).normalized()
	var at := face + back * 2.0 + side * 0.6 + Vector3.UP * 0.1
	_talk_cam.global_position = at
	# Aim below the face so it sits in the upper part of the view, above the talk page.
	_talk_cam.look_at(face + side * 0.1 - Vector3.UP * 0.5, Vector3.UP)
	_talk_cam.current = true

func end_talk() -> void:
	cam.current = true

## Finds what E would use: near the hero's eyes, where the view points.
func _find_use() -> void:
	if riding:      # (E gets down)
		current_use = null
		use_prompt = ""
		return
	var list: Array = []
	var nodes: Array = []
	var eye := global_position + Vector3.UP * (STAND_HEIGHT * 0.9 * size)
	for n in get_tree().get_nodes_in_group("usable"):
		var u := n as Usable
		if u == null or not u.is_visible_in_tree():
			continue
		if u.global_position.distance_squared_to(eye) > 64.0:
			continue
		list.append(u.candidate())
		nodes.append(u)
	var i := UsePick.pick(eye, -cam.global_transform.basis.z, list)
	current_use = nodes[i] if i >= 0 else null
	use_prompt = UsePick.prompt(list[i]) if i >= 0 else ""

func _fight_step(dt: float) -> void:
	_find_use()
	fighter.update(dt)
	arts.update(dt)
	hush_left = maxf(0.0, hush_left - dt)
	if ward_left > 0.0:
		ward_left -= dt
	fighter.armour = minf(0.7, prowess.armour_share() + (float(Arts.ARTS.staunch.turns) if ward_left > 0.0 else 0.0))
	_note_time -= dt
	if _note_time <= 0.0:
		last_art_note = ""
	if _heal_left > 0.0 and fighter.act != Fighter.Act.DOWN:
		_heal_left -= dt
		fighter.health = minf(fighter.health_max, fighter.health + _heal_rate * dt)
	if _drawing:
		_draw_time += dt
		var slow := prowess.draw_time()
		draw_amount = Archery.draw_amount(_draw_time / slow)
		if _draw_time > Archery.FULL_DRAW * slow + Archery.HOLD_BREATH_AFTER * prowess.hold_time():
			fighter.breath = maxf(0.0, fighter.breath - Archery.HOLD_COST * dt)
			if fighter.breath <= 0.0:
				_cancel_draw()
		if fighter.act in [Fighter.Act.STAGGER, Fighter.Act.DOWN, Fighter.Act.ROLL]:
			_cancel_draw()
	if _lmb_down:
		_lmb_time += dt
		if not _power_started and _lmb_time >= Fighter.POWER_HOLD:
			_power_started = true
			if fighter.start_blow(Fighter.Blow.POWER):
				_body.play_action("attack_power", 1.0, 0.0)
				_body._player.seek(Fighter.POWER_HOLD, true)
			else:
				_body.action = ""
	if fighter.act == Fighter.Act.DOWN:
		_down_time += dt
		if _down_time > 5.0:
			if came_to.get_connections().is_empty():
				global_position = spawn
			velocity = Vector3.ZERO
			fighter.health = fighter.health_max * COMES_TO
			fighter.breath = fighter.breath_max
			fighter.act = Fighter.Act.IDLE
			_body.action = ""
			_down_time = 0.0
			came_to.emit()

## A foe's blow reached the hero.
func on_received(r: Dictionary) -> void:
	Sounds.play(Hearing.blow(r), global_position + Vector3.UP * 1.2)
	if r.timed or r.blocked:
		learn("guard", Skills.LEARN.timed if r.timed else Skills.LEARN.guarded)
	elif r.hit and fighter.armour > 0.05:
		learn("guard", Skills.LEARN.armour_hit)
	if not r.hit:
		return
	if fighter.act == Fighter.Act.DOWN:
		_body.play_action("fall", 1.0, 0.1, true)
	elif fighter.act == Fighter.Act.STAGGER:
		_at_rest()
		_body.play_action("stagger", 1.2)
	else:
		_body.play_action("hit", 1.0)

## A foe's timed block threw the hero's blow back.
func on_staggered() -> void:
	Sounds.play("clash", global_position + Vector3.UP * 1.2)
	fighter.stagger()
	_body.play_action("stagger", 1.2)

## The camera follows every rendered frame, from the smoothed (interpolated) body position.
func _process(dt: float) -> void:
	_update_camera(dt, _ground_speed)

func _room_to_stand() -> bool:
	var q := PhysicsShapeQueryParameters3D.new()
	# Only the space between a crouching head and a standing one matters: a capsule that reached
	# down to the feet would touch the ground on any slope, and you could never stand up again.
	var s := CapsuleShape3D.new()
	s.radius = _shape.radius * 0.9
	s.height = (STAND_HEIGHT - SNEAK_HEIGHT) * size + 2.0 * s.radius
	q.shape = s
	q.transform = Transform3D(Basis(), global_position + Vector3(0, (SNEAK_HEIGHT + STAND_HEIGHT) * 0.5 * size, 0))
	q.exclude = [get_rid()]
	return get_world_3d().direct_space_state.intersect_shape(q, 1).is_empty()

func _update_camera(dt: float, ground_speed: float) -> void:
	_zoom_smooth = lerpf(_zoom_smooth, zoom, 1.0 - exp(-dt * 12.0))
	if absf(_zoom_smooth - zoom) < 0.01:
		_zoom_smooth = zoom
	_eye = move_toward(_eye, (EYE_SNEAK if sneaking else EYE) * size, dt * 2.5)
	_seat_up = move_toward(_seat_up, Mounts.SEAT * steed.size + SHORT_SEAT * (1.0 - size) if riding else 0.0, dt * 3.0)
	# Fallen: the view draws back and looks down at you where you lie, and comes up again with you.
	_fallen = move_toward(_fallen, 1.0 if fighter.act == Fighter.Act.DOWN and not swimming.on else 0.0, dt * 1.4)
	var fp := is_first_person() and _fallen <= 0.0
	var fell := smoothstep(0.0, 1.0, _fallen)
	var shoulder := clampf(_zoom_smooth / 1.5, 0.0, 1.0)
	var b := HeroMotion.bob(_walked, ground_speed)
	var xf := get_global_transform_interpolated()
	_body.first_person = fp and not flying
	if _body.bow:      # (it would cross the eyes of one lying on the water)
		_body.bow.visible = not (fp and swimming.on)
	var bow_out := _body.is_bow_out()
	_body.set_view(fp and not flying and (_body.is_drawn() or bow_out), pitch, 0.0 if bow_out else FirstPersonArms.BASE_RAISE)
	if fp and not flying:
		# True first person: the camera is at the hero's own eyes (the head is hidden), so looking
		# down shows the body, arms and legs. The head's own movement is the bob; smoothed a little.
		var want := _body.eye_point_local(pitch)
		_fp_eye = want if _fp_eye == Vector3.ZERO else _fp_eye.lerp(want, 1.0 - exp(-dt * 14.0))
		_pivot.global_position = xf * _fp_eye
		b = Vector2.ZERO
	else:
		_fp_eye = Vector3.ZERO
		_pivot.global_position = xf.origin + Vector3(0, _eye + b.y + _seat_up, 0)
	_pivot.global_position.y -= fell * (_eye - FALLEN_EYE)
	var up := pitch
	if swimming.on:      # over the water, always
		_pivot.global_position.y = maxf(_pivot.global_position.y, swimming.level + (0.2 if fp else 0.45))
		up = minf(pitch, swimming.highest_pitch(_pivot.global_position.y, _zoom_smooth))
	_pivot.rotation = Vector3(lerpf(up, FALLEN_PITCH, fell), yaw, 0)
	# Over the right shoulder in third person.
	_arm.position = Vector3(0.5 * shoulder * (1.0 - fell) * lerpf(1.0, size, 0.7) + b.x, 0.12 * shoulder, 0)
	_arm.spring_length = lerpf(_zoom_smooth * lerpf(1.0, size, 0.7), maxf(_zoom_smooth, FALLEN_ZOOM), fell) + (1.5 * _seat_up if not fp else 0.0)
	_body.visible = true
