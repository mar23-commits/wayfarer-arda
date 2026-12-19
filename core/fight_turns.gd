## In a group, foes take turns: no more than two press the hero at once (the Witcher's way), so
## a fight can be read. The rest circle at a distance until a turn comes free.
class_name FightTurns
extends RefCounted

const MAX_PRESSING := 2
const TURN_LENGTH := 7.0      # seconds a foe may press before it gives way to another
var max_pressing := MAX_PRESSING   # wolves: one lunges at a time

var _holders := {}            # foe id -> time it began pressing
var now := 0.0

func update(dt: float) -> void:
	now += dt

## Asks to press the hero. Granted if a turn is free (or this foe already has one).
func request(id: int) -> bool:
	if _holders.has(id):
		return true
	_expire()
	if _holders.size() < max_pressing:
		_holders[id] = now
		return true
	return false

func release(id: int) -> void:
	_holders.erase(id)

func is_pressing(id: int) -> bool:
	return _holders.has(id)

func pressing_count() -> int:
	return _holders.size()

## Foes that pressed too long step back so others get a turn (only when someone is waiting).
func _expire() -> void:
	for id in _holders.keys():
		if now - float(_holders[id]) > TURN_LENGTH:
			_holders.erase(id)
