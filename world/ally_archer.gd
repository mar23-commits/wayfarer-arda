## An ally who shoots beside the hero (Nat at the Archet farm, the young Took on the Thain's
## bounds): turns to the nearest standing target, draws, and looses an arrow with lift for the
## drop, every few seconds. The arrows fly and hit by the same rules as the hero's (world/arrows.gd).
class_name AllyArcher
extends RefCounted

var who: Person
var arrows: Arrows
var reach := 35.0          # shoots at nothing farther than this
var aim_height := 0.45     # how high on the target to aim (a wolf's chest; a man's is higher)
var damage := 0.8          # Archery.damage of a shot
var strength := 1.0        # the bow's, beside the hero's plain one
var draw_time := 0.9
var cool_time := 2.8
var _cool := 0.0
var _shot := 0.0
var _target: Node3D

func _init(person: Person, the_arrows: Arrows) -> void:
	who = person
	arrows = the_arrows

## One step: shoots at the nearest of `targets` (each has is_down()) that is still standing.
func step(dt: float, targets: Array) -> void:
	_cool -= dt
	var best: Node3D = null
	var bd := reach
	for t: Node3D in targets:
		if not is_instance_valid(t) or t.is_down():
			continue
		var d := t.global_position.distance_to(who.global_position)
		if d < bd:
			bd = d
			best = t
	if best == null:
		return
	var to := best.global_position - who.global_position
	who.global_rotation.y = atan2(-to.x, -to.z)
	if _shot > 0.0:
		_shot -= dt
		if _shot <= 0.0 and arrows and is_instance_valid(_target) and not _target.is_down():
			loose_at(_target.global_position + Vector3(0, aim_height, 0))
		return
	if _cool <= 0.0:
		_target = best
		who.play_action("bow_draw", 1.0)
		_shot = draw_time
		_cool = cool_time

## Looses one arrow at a point, lifted for the drop.
func loose_at(aim: Vector3) -> void:
	if arrows == null:
		return
	var from := who.global_position + Vector3(0, 1.5 * who.scale.y, 0)
	var d := aim - from
	var flat := Vector2(d.x, d.z).length()
	var v := Archery.speed(1.0)
	var dir := (d + Vector3(0, flat * flat * 4.9 / (v * v), 0)).normalized()
	arrows.loose(from + dir * 0.6, dir * v, Archery.damage(damage) * strength, false)

## Stops a draw in hand (the archer was hit or the fight is over).
func stop() -> void:
	_shot = 0.0
