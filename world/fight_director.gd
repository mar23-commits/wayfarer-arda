## Runs the fights: foes think and move, blows that land are worked out by the rules in
## core/fighter.gd, and turns are shared so no more than two foes press the hero at once.
class_name FightDirector
extends Node

var hero: Hero
var hm: HeightMap
var foes: Array = []
var turns := FightTurns.new()

func add_band(parent: Node, model_list: Array, centre: Vector2, heights: HeightMap) -> void:
	hm = heights
	for i in model_list.size():
		var info: Dictionary = model_list[i]
		var f := Foe.new()
		var a := TAU * i / model_list.size()
		var p := centre + Vector2(cos(a), sin(a)) * 2.5
		parent.add_child(f)
		f.setup(info.model, Townsfolk.to_tints(info.tints), heights, Vector3(p.x, heights.height(p.x, p.y), p.y), foes.size())
		f.facing = a + PI
		foes.append(f)

func _physics_process(dt: float) -> void:
	if hero == null:
		return
	turns.update(dt)
	for f: Foe in foes:
		if f.is_inside_tree():
			f.think(dt, hero, hero.fighter, hero.sneaking, turns, foes)
	var hp := Vector2(hero.global_position.x, hero.global_position.z)
	# The hero's blade.
	if hero.fighter.strike_ready():
		var fwd := Vector2(-sin(hero.body_yaw), -cos(hero.body_yaw))
		for f: Foe in foes:
			if f.is_down():
				continue
			if Fighter.in_arc(hp, fwd, f.ground_pos(), hero.fighter.reach):
				var r := f.fighter.receive(hero.fighter.blow, hero.fighter.weapon_damage, not f.alerted and hero.sneaking)
				if r.attacker_staggers:
					hero.on_staggered()
				f.react(r)
	# The foes' blades.
	for f: Foe in foes:
		if f.fighter.strike_ready() and Fighter.in_arc(f.ground_pos(), f.forward(), hp, f.fighter.reach):
			var r := hero.fighter.receive(f.fighter.blow, f.fighter.weapon_damage)
			if r.attacker_staggers:
				f.stagger()
			hero.on_received(r)
