## A wolf rush out of the field nearer Nat than the hero, run for 25 s with a live scene tree:
## prints each wolf's prey, distances and Nat's health, and every bite on Nat. (The tests run without
## a live tree, so they check the rules in core/prey.gd; this checks the fight itself.)
extends SceneTree
func _init():
	run.call_deferred()
func run():
	var hm := HeightMap.new(); hm.load_baked()
	var fd := FightDirector.new()
	var h := Hero.new()
	fd.hero = h
	var nat_node := Node3D.new()
	get_root().add_child(nat_node)
	nat_node.global_position = Vector3(12, hm.height(12, 0), 0)
	var nf := Fighter.new()
	nf.health = 60.0
	nf.health_max = 60.0
	fd.ally_hit.connect(func(n, fell): print('HIT fell=', fell, ' hp ', nf.health))
	fd.add_ally(nat_node, nf)
	var holder := Node3D.new()
	get_root().add_child(holder)
	var made: Array = fd.add_wave(holder, "res://assets/creatures/wolf.glb", 3, Vector2(30, 0), hm)
	var i := 0
	while i < 30 * 25:
		await process_frame
		fd._physics_process(1.0 / 30.0)
		i += 1
		if i % 60 == 0:
			var s := ""
			for w in made:
				s += "[prey %d dn %.1f dh %.1f mind %d act %d] " % [w.get_meta("prey", -9), w.ground_pos().distance_to(Vector2(12,0)), w.ground_pos().length(), w.mind, w.fighter.act]
			print(i, " ", s, " nat hp ", nf.health)
	quit()
