## Horses with riders on them, moved by whoever owns them (the Last Bridge, the Ford): the horse
## plays idle, walk or canter by its speed; the rider sits the saddle with the "ride" clip.
class_name Mounts
extends RefCounted

const SEAT := 0.78             # the rider's root above the horse's feet (a full-sized horse)
const HOBBIT_SEAT := 1.0       # a hobbit on a full-sized horse (shorter legs, lower hips)
const SEAT_BACK := 0.16         # behind the horse's origin: in the dip of its back

## A horse (coat colour) with story person `id` on it, under `parent`. Returns [Pony, Person].
## seat: the rider's root above the horse's feet (a hobbit sits higher: HOBBIT_SEAT).
static func make(parent: Node, hm: HeightMap, story_info: Dictionary, id: String, at: Vector2, coat: Color, seat := SEAT) -> Array:
	var horse := Pony.new()
	horse.size = 1.0
	parent.add_child(horse)
	horse.setup(hm, at, PI * 0.5, coat)
	horse.set_physics_process(false)   # moved by its owner, not led
	var rider: Person = null
	if story_info.has(id):
		var info: Dictionary = story_info[id]
		rider = Person.new()
		rider.model_path = info.model
		rider.tints = Townsfolk.to_tints(info.tints)
		rider.stance = "ride"
		parent.add_child(rider)
		rider.scale = Vector3.ONE * float(info.get("scale", 1.0))
	Saddle.put_on(horse, Color(0.05, 0.05, 0.055) if coat.v < 0.3 else Color(0.2, 0.27, 0.22), Color(0.03, 0.03, 0.035) if coat.v < 0.3 else Color(0.5, 0.52, 0.48))
	Reins.on(horse, rider)
	return [horse, rider, seat]

## Sets the horse at `at` on ground height y, facing `facing`, moving at `speed` m/s.
static func place(m: Array, at: Vector2, y: float, facing: float, speed: float, dt: float) -> void:
	var horse: Pony = m[0]
	horse.global_position = Vector3(at.x, y, at.y)
	horse.facing = facing
	horse.rotation.y = facing
	if speed < 0.3:
		horse._play("idle", 1.0)
	elif speed < 6.0:
		horse._play("walk", clampf(speed / (Pony.WALK / Pony.SIZE), 0.5, 2.0))
	else:
		horse._play("canter", clampf(speed / 12.0, 0.8, 1.8))
	var rider: Person = m[1]
	if rider:
		var back := -horse.forward() * SEAT_BACK
		rider.global_position = Vector3(at.x + back.x, y + (float(m[2]) if m.size() > 2 else SEAT), at.y + back.y)
		rider.rotation.y = facing
		rider.animate(dt, clampf(speed / 12.0, 0.15, 1.6), false, true)

## Which way to face going from a to b (keeps `fallback` when standing).
static func facing(a: Vector2, b: Vector2, fallback: float) -> float:
	var d := b - a
	if d.length() < 0.01:
		return fallback
	return atan2(-d.x, -d.y)

static func free_all(m: Array) -> void:
	for n in m:
		if n is Node and is_instance_valid(n):
			n.queue_free()
