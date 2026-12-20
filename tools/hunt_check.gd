## A deer and a boar near a hunter, run with a live scene tree: the deer should scent a walking
## hunter and run; the boar, struck by an arrow, should charge and gore. Prints what happens.
## godot --headless --path . --script res://tools/hunt_check.gd
extends SceneTree
func _init():
	run.call_deferred()
func run():
	var hm := HeightMap.new(); hm.load_baked()
	var fd := FightDirector.new()
	var h := Hero.new()          # not in the tree: stands at the origin
	fd.hero = h
	var holder := Node3D.new()
	get_root().add_child(holder)
	var deer := Beast.new(); holder.add_child(deer); deer.setup("deer", hm, Vector2(14, 0), 1)
	var boar := Beast.new(); holder.add_child(boar); boar.setup("boar", hm, Vector2(-16, 0), 2)
	fd.game = [deer, boar]
	var hp0 := h.fighter.health
	for i in 30 * 12:
		await process_frame
		if i == 30 * 3:
			boar.react(boar.fighter.receive_missile(20.0, false))
			print("arrow in the boar: health ", boar.fighter.health, " mind ", boar.mind)
		fd._physics_process(1.0 / 30.0)
		if i % 45 == 0:
			print("t=%.1f deer mind %d at %.1f m   boar mind %d at %.1f m   hero health %.0f" % [i / 30.0, deer.mind, deer.ground_pos().length(), boar.mind, boar.ground_pos().length(), h.fighter.health])
	print("deer fled: ", deer.ground_pos().length() > 40.0, "   boar gored: ", h.fighter.health < hp0)
	quit()
