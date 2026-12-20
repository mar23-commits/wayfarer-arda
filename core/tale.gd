## The main tale moves on only when the hero moves it (Marcus, 20 Dec 2026): the days and nights
## still pass, but the calendar never runs past the next canon moment until the hero has done
## what leads to it. Each beat has its canon day; the calendar is held short of the next beat's day,
## and a beat begins only when its own condition holds. Pure rules: testable headless.
class_name Tale
extends RefCounted

enum { START, STRANGERS, HOBBITS, RAID, LEFT, GREY_RIDER, EAST, MARSH, LIGHTS, SUMMIT }
const NAMES := ["start", "strangers", "hobbits", "raid", "left", "grey_rider", "east", "marsh", "lights", "summit"]

## The canon day of each beat (day of the year).
const DAY := [
	CanonDays.SEPT + 25,   # START: the hero comes to Bree
	CanonDays.SEPT + 28,   # STRANGERS: the morning after two black riders asked at the West-gate
	CanonDays.SEPT + 29,   # HOBBITS: four hobbits come in at the West-gate at dusk
	CanonDays.SEPT + 30,   # RAID: the Pony raided in the small hours
	CanonDays.SEPT + 30,   # LEFT: the hobbits leave Bree with Strider that morning
	CanonDays.SEPT + 30,   # GREY_RIDER: a grey rider comes to the Pony late that night
	CanonDays.SEPT + 31,   # EAST: 1 October; he rides east, and Ferny's southerner slips away
	CanonDays.SEPT + 32,   # MARSH: 2 October; the hobbits and the Ranger are in the Midgewater
	CanonDays.SEPT + 33,   # LIGHTS: the night of 3 October; flashes over Weathertop
	CanonDays.SEPT + 34,   # SUMMIT: 4 October; the morning after, the hill is quiet
]

static func beat(state: QuestState) -> int:
	return int(state.flags.get("tale", START))

## The last day the calendar may reach while the tale stands at beat `b`: the day before the next
## beat's, so no canon day comes round on its own; beginning the beat turns the calendar to it.
static func day_cap(b: int) -> int:
	if b + 1 >= DAY.size():
		return DAY[b]
	return maxi(DAY[b], DAY[b + 1] - 1)

## The beat the tale is at after this moment. `hour` is the clock's; `near_inn` is
## true while the hero is close to the Prancing Pony.
static func next(state: QuestState, hour: float, near_inn: bool) -> int:
	var b := beat(state)
	match b:
		START:
			# Barliman's worry, taken up: the riders came to the gate the night before.
			if not state.check({"quest": "strangers", "notStarted": true}):
				return STRANGERS
		STRANGERS:
			if state.check({"quest": "strangers", "done": true}) and CanonDays.is_dusk(hour / 24.0):
				return HOBBITS
		HOBBITS:
			# The raid comes in the small hours, once the hero has met the hobbits or Strider.
			if state.flags.has("met_hobbits") and hour >= 2.5 and hour < 6.0:
				return RAID
		RAID:
			# The hobbits set off in the morning, when the hero comes by the Pony.
			if state.flags.has("inn_raided") and near_inn and hour >= 7.0 and hour < 17.0:
				return LEFT
		LEFT:
			# That night, when the hero comes back to the Pony, a grey rider is by the fire.
			if near_inn and (hour >= 20.0 or hour < 4.0):
				return GREY_RIDER
		GREY_RIDER:
			# Once the hero has met him (or let him be), the next morning comes round.
			if state.flags.has("met_gandalf") and hour >= 6.0 and hour < 12.0:
				return EAST
		EAST:
			# The road east: when the hero comes into the Midgewater, it is the next day there.
			if state.flags.has("in_marsh"):
				return MARSH
		MARSH:
			# Out east of the marsh at night, with Weathertop in view: that night is the 3rd.
			if state.flags.has("weathertop_in_view") and Weathertop.is_night(hour):
				return LIGHTS
		LIGHTS:
			# The next morning the flashes are over.
			if hour >= 6.0 and hour < 12.0:
				return SUMMIT
	return b

## Moves the tale to beat `b`: the flag, and the day it begins on (never earlier than now).
static func begin(state: QuestState, b: int, day: int) -> int:
	state.flags["tale"] = b
	return maxi(day, DAY[b])
