## Those of the town who are at the inn this hour (their evening, or a carrier with a sack: see
## core/day_plan.gd), seated in its common room (InsidePlan's "seats") while the hero is there. They
## are the same people one meets by day, with the same names.
class_name InnGuests
extends Node3D

const DOES := ["sit_drink", "sit_talk", "sit_drink", "sit_pipe", "sit_talk", "sit_drink", "sit"]

var room: Inside
var life: TownLife
var town := "bree"
var guests: Array[Person] = []
var _was_in := false

func setup(the_room: Inside, folk: TownLife, id: String) -> void:
	room = the_room
	life = folk
	town = id

func _process(dt: float) -> void:
	if room == null:
		return
	if room.is_in != _was_in:
		_was_in = room.is_in
		if _was_in:
			_come_in()
		else:
			_go()
	for p in guests:
		p.animate(dt, 0.0, false, true)

func _go() -> void:
	for p in guests:
		p.queue_free()
	guests.clear()

func _come_in() -> void:
	_go()
	var seats: Array = room.plan.get("seats", [])
	var here := life.at_inn(town)
	for i in mini(seats.size(), here.size()):
		var one: Dictionary = here[i]
		var s: Dictionary = seats[i]
		var p := life.make_person(one, room)
		p.work = DOES[i % DOES.size()] if s.has("seat") else ("folded" if i % 2 == 0 else "talk")
		var y := 0.0
		if s.has("seat"):
			y = float(s.seat) - WorkMoves.seat_of(p)
		p.position = Vector3(s.at.x, y, s.at.y)
		p.rotation.y = float(s.facing) + PI
		guests.append(p)
