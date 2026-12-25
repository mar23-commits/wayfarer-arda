## The hero in deep water (core/waters.gd holds the rules): lies on it and swims with the breaststroke,
## or treads water when still, with rings and splashes from each stroke.
class_name Swimming
extends RefCounted

const CHEST := 1.38          # metres up the body, that it is laid down about
const LAID := deg_to_rad(70.0)
const UPRIGHT := deg_to_rad(9.0)
const RINGS := 14
const PULL := 0.2            # shares of the stroke at which the arms pull and the legs kick
const KICK := 0.66

var on := false
var level := 0.0             # the surface
var _hero: Hero
var _laid := 0.0             # 0 upright .. 1 upon the water
var _share := 0.0
var _rings: Array = []       # [node, age, how long it lasts, how wide it grows]
var _look: Shader
var _next := 0
var _from := Vector2.ZERO    # where the feet last stood
var _under := 0.0            # seconds since the breath gave out

func _init(hero: Hero) -> void:
	_hero = hero

## Looks whether the hero is afloat. True while they swim.
func look(dt: float) -> bool:
	_rings_go(dt)
	var h := _hero
	if h.hm == null or h.flying or h.riding or not h.sky_over():
		if on:
			_leave()
		return false
	var at := Vector2(h.global_position.x, h.global_position.z)
	var top := Waters.level_at(at)
	var now := top > -INF and Waters.floats(on, top - h.hm.height(at.x, at.y), top - h.global_position.y)
	if now:
		level = top
		if not on:
			_enter()
	elif on:
		_leave()
	else:
		_from = at
	return on

func _enter() -> void:
	on = true
	_share = 0.0
	var fell := -_hero.velocity.y
	if fell > 2.5:
		Sounds.play("splash", Vector3(_hero.global_position.x, level, _hero.global_position.z), clampf(fell - 7.0, -5.0, 4.0))
		for i in 3:
			ring(Vector2.ZERO, 2.2 + i * 0.7, 3.0 + i)
	_hero.hands_free()

func _leave() -> void:
	on = false
	_hero.lie_on_water("", 1.0)
	_hero.swam.emit(_from, Vector2(_hero.global_position.x, _hero.global_position.z))

## One tick of it. `dir`: the way to go over the water, `speed` in metres a second.
func step(dt: float, dir: Vector3, speed: float) -> void:
	var h := _hero
	var down: bool = h.fighter.act == Fighter.Act.DOWN
	if down:
		speed = 0.0
	else:
		var toll := Waters.toll(speed, h.fighter.breath)
		h.fighter.breath = clampf(h.fighter.breath + float(toll.breath) * (h.prowess.swim_cost() if float(toll.breath) < 0.0 else 1.0) * dt, 0.0, h.fighter.breath_max)
		h.fighter.rest()
		if float(toll.health) > 0.0:
			_under += dt
			h.fighter.health = maxf(0.0, h.fighter.health - float(toll.health) * dt)
			if h.fighter.health <= 0.0:
				h.fighter.act = Fighter.Act.DOWN
		else:
			_under = 0.0
	# Over the ground the body leans on the water; the arms pull it along and it glides.
	var share := h.body().work_share()
	var surge := 1.0 + 0.28 * sin((share - 0.3) * TAU) if speed > 0.1 else 1.0
	var want := dir * speed * surge
	h.velocity.x = move_toward(h.velocity.x, want.x, dt * 2.4)
	h.velocity.z = move_toward(h.velocity.z, want.z, dt * 2.4)
	# Up to the surface and at rest upon it; those who drown go under slowly.
	var bob := 0.025 * sin(Time.get_ticks_msec() * 0.0017) + (0.035 * sin(share * TAU) if speed > 0.1 else 0.0)
	var to := level - Waters.SINK + bob - (0.9 if down else 0.08 * float(_under > 0.0))
	var rise := clampf((to - h.global_position.y) * 3.0, -0.35 if down else -1.2, 1.6)
	h.velocity.y = move_toward(h.velocity.y, rise, dt * 16.0)
	h.move_and_slide()
	var going := Vector2(h.velocity.x, h.velocity.z).length()
	_laid = move_toward(_laid, 1.0 if speed > 0.1 else 0.0, dt * 1.3)
	h.lie_on_water("swim" if speed > 0.1 else "tread", clampf(going / Waters.SWIM, 0.75, 1.45) if speed > 0.1 else (0.5 if down else 1.0))
	if speed > 0.1:
		h.body_yaw = HeroMotion.turn_toward(h.body_yaw, atan2(-dir.x, -dir.z), 3.2, dt)
	var tilt := lerpf(UPRIGHT, LAID, smoothstep(0.0, 1.0, _laid))
	var turn := Basis(Vector3.UP, h.body_yaw) * Basis(Vector3.RIGHT, -tilt)
	h.body().transform = Transform3D(turn.scaled(h.body().scale), Vector3(0.0, CHEST - 0.06 * _laid, 0.0) - turn * Vector3(0.0, CHEST, 0.0))
	h.body().animate(dt, 0.0, false, true)
	var ahead := Vector2(-sin(h.body_yaw), -cos(h.body_yaw))
	if speed > 0.1:
		if Hearing.passed(PULL, _share, share):
			ring(ahead * 0.55, 1.5, 2.4)
			Sounds.play("stroke", h.global_position + Vector3.UP * Waters.SINK, 2.0 if speed > Waters.SWIM * 1.15 else -3.0)
		elif Hearing.passed(KICK, _share, share):
			ring(ahead * -0.95, 1.2, 2.0)
	elif Hearing.passed(0.5, _share, share):
		ring(Vector2.ZERO, 1.1, 2.6)
	_share = share

## The view keeps over the water, however far one looks up: the steepest pitch for a camera so far off.
func highest_pitch(eye: float, away: float) -> float:
	return 1.35 if away < 0.3 else asin(clampf((eye - level - 0.16) / away, -0.9, 0.95))

## A ring spreading on the water, `off` from the hero.
func ring(off: Vector2, wide: float, secs: float) -> void:
	if not _hero.is_inside_tree():
		return
	if _rings.is_empty():
		_look = load("res://shaders/ripple.gdshader")
		var quad := QuadMesh.new()
		quad.orientation = PlaneMesh.FACE_Y
		for i in RINGS:
			var one := MeshInstance3D.new()
			one.mesh = quad
			var m := ShaderMaterial.new()
			m.shader = _look
			one.material_override = m
			one.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
			one.physics_interpolation_mode = Node.PHYSICS_INTERPOLATION_MODE_OFF
			one.top_level = true
			one.visible = false
			_hero.add_child(one)
			_rings.append([one, 0.0, 1.0, 1.0])
	var r: Array = _rings[_next]
	_next = (_next + 1) % RINGS
	r[1] = 0.0
	r[2] = secs
	r[3] = wide
	(r[0] as Node3D).global_position = Vector3(_hero.global_position.x + off.x, level + 0.012 + 0.002 * _next, _hero.global_position.z + off.y)
	(r[0] as Node3D).visible = true

func _rings_go(dt: float) -> void:
	for r: Array in _rings:
		var one: MeshInstance3D = r[0]
		if not one.visible:
			continue
		r[1] += dt
		var t: float = r[1] / r[2]
		if t >= 1.0:
			one.visible = false
			continue
		one.scale = Vector3.ONE * (0.25 + 2.0 * float(r[3]) * sqrt(t))
		(one.material_override as ShaderMaterial).set_shader_parameter("strength", (1.0 - t) * minf(t * 8.0, 1.0))
