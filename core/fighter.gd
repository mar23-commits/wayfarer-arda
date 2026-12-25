## One fighter's state in real-time fighting (spec section 9): health, Breath, and what they are
## doing now (a blow winding up, striking, recovering; blocking; rolling; staggered). Pure rules,
## no nodes: the world asks it what happens and moves the body to match.
class_name Fighter
extends RefCounted

enum Act { IDLE, WINDUP, STRIKE, RECOVER, BLOCK, ROLL, STAGGER, DOWN }
enum Blow { QUICK, POWER, GREAT, KICK }

## Timings in seconds: [wind-up, strike (the blade can hit), recover]. Foes wind up visibly
## (about half a second for ordinary blows; a long, obvious wind-up with a glint for great ones).
const HERO_TIMING := {Blow.QUICK: [0.22, 0.14, 0.32], Blow.POWER: [0.15, 0.2, 0.6]}
const FOE_TIMING := {Blow.QUICK: [0.5, 0.15, 0.45], Blow.POWER: [0.7, 0.2, 0.6], Blow.GREAT: [1.25, 0.25, 0.9], Blow.KICK: [0.42, 0.12, 0.5]}
const DAMAGE := {Blow.QUICK: 1.0, Blow.POWER: 2.2, Blow.GREAT: 3.0, Blow.KICK: 0.4}   # times the weapon's damage
## A brigand's own move (spec section 9, foes' own moves): a front kick that a guard cannot stop.
## It breaks the guard and staggers you; step or roll away from it instead. Short reach.
const KICK_REACH := 1.3
const BREATH_COST := {Blow.QUICK: 0.0, Blow.POWER: 25.0, Blow.GREAT: 30.0}
const POWER_HOLD := 0.45        # hold the left button this long for a power attack
const TIMED_BLOCK := 0.25       # raise the guard this soon before a blow lands: the foe staggers
const BLOCK_KEEPS := 0.12       # share of a blocked blow's damage that still gets through
const GREAT_BLOCK_KEEPS := 0.5  # great blows mostly break through a guard
const STAGGER_TIME := 1.0
const ROLL_TIME := 0.6
const ROLL_SAFE := Vector2(0.08, 0.45)   # the part of a roll where blows miss
const ROLL_COST := 20.0
const BREATH_MAX := 100.0
const BREATH_REGEN := 18.0      # per second, after a short rest
const BREATH_REST := 0.8
const SNEAK_MULT := 3.0

var health := 100.0
var health_max := 100.0
var breath := BREATH_MAX
var weapon_damage := 12.0
var reach := 1.7
var is_hero := false
## What skill and gear make of a fighter (core/prowess.gd lays these on the hero; for all others they rest).
var breath_max := BREATH_MAX
var pace := 1.0                   # how quickly blows come
var power_cost := 1.0
var roll_cost := 1.0
var armour := 0.0                 # the share of a blow that armour turns
var guard_cost := 1.0
var timed_block := TIMED_BLOCK
var holds_great := false          # great blows do not break this guard while there is Breath behind it
var breath_own := 1.0
var steady := false               # so heavy that only a great blow, or its own turned aside, makes it reel
var breath_regen := 1.0           # a meal leaves you fed: breath comes back faster (core/quarry.gd)
var breath_env := 1.0             # where you are: midges in the Midgewater slow it (core/marsh.gd)
var act := Act.IDLE
var blow := Blow.QUICK
var t := 0.0                    # time in the current act
var block_since := -1.0         # how long the guard has been up (-1: not blocking)
var timing_table := {}          # a creature's own timings (e.g. a wolf's lunge); empty: man timings
var _rest := 0.0
var _hit_done := false          # one hit per strike

func timing(b: int) -> Array:
	if not timing_table.is_empty():
		return timing_table.get(b, timing_table.values()[0])
	var plain: Array = (HERO_TIMING if is_hero else FOE_TIMING).get(b, FOE_TIMING[Blow.QUICK])
	if pace == 1.0:
		return plain
	if b == Blow.QUICK:
		return [plain[0] / pace, plain[1], plain[2] / pace]
	return [plain[0], plain[1], plain[2] / pace]      # (a heavy blow is held as long as it is held)

func can_act() -> bool:
	return act in [Act.IDLE, Act.BLOCK]

## What a blow costs in Breath.
func cost_of(b: int) -> float:
	return float(BREATH_COST.get(b, 0.0)) * power_cost

## Starts a blow. Returns false if busy or out of Breath for it.
func start_blow(b: int) -> bool:
	if not can_act() or act == Act.DOWN:
		return false
	var cost := cost_of(b)
	if breath < cost:
		return false
	breath -= cost
	_rest = 0.0
	blow = b
	act = Act.WINDUP
	t = 0.0
	block_since = -1.0
	_hit_done = false
	return true

func start_block() -> void:
	if act in [Act.IDLE]:
		act = Act.BLOCK
		t = 0.0
		block_since = 0.0

func end_block() -> void:
	if act == Act.BLOCK:
		act = Act.IDLE
		t = 0.0
	block_since = -1.0

func start_roll() -> bool:
	if not can_act() or breath < ROLL_COST * roll_cost:
		return false
	breath -= ROLL_COST * roll_cost
	_rest = 0.0
	act = Act.ROLL
	t = 0.0
	block_since = -1.0
	return true

func is_safe_in_roll() -> bool:
	return act == Act.ROLL and t >= ROLL_SAFE.x and t <= ROLL_SAFE.y

## True once per strike, in the moment the blade can hit.
func strike_ready() -> bool:
	if act == Act.STRIKE and not _hit_done:
		_hit_done = true
		return true
	return false

## Shows the glint (great blows only, during their wind-up).
func glinting() -> bool:
	return act == Act.WINDUP and blow == Blow.GREAT

func update(dt: float) -> void:
	t += dt
	if block_since >= 0.0:
		block_since += dt
	match act:
		Act.WINDUP:
			if t >= timing(blow)[0]:
				act = Act.STRIKE
				t = 0.0
		Act.STRIKE:
			if t >= timing(blow)[1]:
				act = Act.RECOVER
				t = 0.0
		Act.RECOVER:
			if t >= timing(blow)[2]:
				act = Act.IDLE
				t = 0.0
		Act.ROLL:
			if t >= ROLL_TIME:
				act = Act.IDLE
				t = 0.0
		Act.STAGGER:
			if t >= STAGGER_TIME:
				act = Act.IDLE
				t = 0.0
	# Breath comes back after a short rest, slower behind a raised guard.
	if act in [Act.IDLE, Act.BLOCK, Act.RECOVER]:
		_rest += dt
		if _rest > BREATH_REST:
			breath = minf(breath_max, breath + BREATH_REGEN * breath_own * breath_regen * breath_env * dt * (0.5 if act == Act.BLOCK else 1.0))
	else:
		_rest = 0.0

## No breath is won back by itself for a while yet (in swimming, which has its own count).
func rest() -> void:
	_rest = 0.0

## Result of a blow reaching this fighter. Returns a Dictionary:
## {hit: bool, damage: float, blocked: bool, timed: bool, guard_broken: bool, attacker_staggers: bool}
func receive(b: int, attacker_damage: float, unaware := false) -> Dictionary:
	var out := {"hit": false, "damage": 0.0, "blocked": false, "timed": false, "guard_broken": false, "attacker_staggers": false}
	if act == Act.DOWN or is_safe_in_roll():
		return out
	var weight: float = attacker_damage * DAMAGE[b] * (SNEAK_MULT if unaware else 1.0)      # what falls on a guard
	var dmg := weight * (1.0 - armour)      # what gets through to the body
	if act == Act.BLOCK and b == Blow.KICK:
		out.blocked = true
		out.guard_broken = true
		act = Act.STAGGER
		t = 0.0
		block_since = -1.0
		out.hit = true
		out.damage = dmg
		health = maxf(0.0, health - dmg)
		if health <= 0.0:
			act = Act.DOWN
		return out
	if act == Act.BLOCK:
		out.blocked = true
		if b != Blow.GREAT and block_since >= 0.0 and block_since <= timed_block:
			out.timed = true
			out.attacker_staggers = true
			return out
		var keep := GREAT_BLOCK_KEEPS if b == Blow.GREAT else BLOCK_KEEPS
		var cost := weight * (2.0 if b == Blow.GREAT else 1.0) * guard_cost
		breath -= cost
		if breath < 0.0 or b == Blow.GREAT and not holds_great:
			out.guard_broken = true
			breath = maxf(breath, 0.0)
			act = Act.STAGGER
			t = 0.0
			block_since = -1.0
		dmg *= BLOCK_KEEPS if holds_great and not out.guard_broken else keep
	out.hit = true
	out.damage = dmg
	health = maxf(0.0, health - dmg)
	if health <= 0.0:
		act = Act.DOWN
		t = 0.0
	elif b != Blow.QUICK and act != Act.STAGGER and (not steady or b == Blow.GREAT):
		# Heavy blows interrupt what the fighter was doing.
		act = Act.STAGGER
		t = 0.0
	return out

## An arrow (or other missile): a guard does not stop it; a roll's safe moment does. Strong hits
## stagger. Returns the same kind of result as receive().
const MISSILE_STAGGER := 18.0
func receive_missile(dmg: float, unaware := false) -> Dictionary:
	var out := {"hit": false, "damage": 0.0, "blocked": false, "timed": false, "guard_broken": false, "attacker_staggers": false}
	if act == Act.DOWN or is_safe_in_roll():
		return out
	dmg *= (SNEAK_MULT if unaware else 1.0) * (1.0 - armour)
	out.hit = true
	out.damage = dmg
	health = maxf(0.0, health - dmg)
	if health <= 0.0:
		act = Act.DOWN
		t = 0.0
	elif dmg >= MISSILE_STAGGER and act != Act.STAGGER and not steady:
		act = Act.STAGGER
		t = 0.0
		block_since = -1.0
	return out

func stagger() -> void:
	if act != Act.DOWN:
		act = Act.STAGGER
		t = 0.0
		block_since = -1.0

## How far a blow reaches: the weapon's reach, or a leg's for a kick.
func reach_for(b: int) -> float:
	return KICK_REACH if b == Blow.KICK else reach

## Does a blow from `from` facing `facing` (unit, on the ground plane) reach a target at `to`?
## Blows land where the blade goes: in front, within the weapon's reach and swing arc.
static func in_arc(from: Vector2, facing: Vector2, to: Vector2, weapon_reach: float, half_angle_deg := 55.0, girth := 0.0) -> bool:
	var d := to - from
	if d.length() > weapon_reach + girth:
		return false
	if d.length() < 0.3:
		return true
	return rad_to_deg(facing.angle_to(d.normalized())) <= half_angle_deg and rad_to_deg(facing.angle_to(d.normalized())) >= -half_angle_deg
