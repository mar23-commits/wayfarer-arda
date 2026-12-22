## The main tale moves on only when the hero moves it (Marcus, 20 Dec 2026): the days and nights
## still pass, but the calendar never runs past the next canon moment until the hero has done
## what leads to it. Each beat has its canon day; the calendar is held short of the next beat's day,
## and a beat begins only when its own condition holds. Pure rules: testable headless.
class_name Tale
extends RefCounted

enum { START, STRANGERS, HOBBITS, RAID, LEFT, GREY_RIDER, EAST, MARSH, LIGHTS, SUMMIT, DELL_NIGHT, DELL_MORNING, BRIDGE_HELD, WHITE_RIDER, PARTY_CROSSES, FORD, WAKING, COUNCIL, COMPANY, RUFFIANS, BOUNDS, LOCKHOLES, MARISH, SOWING, RULES, MILL, ROW, HARVEST, ARMS, HOMECOMING, BYWATER, NEW_ROW, WEDDING, PLENTY, FAREWELL, HAVENS }
const NAMES := ["start", "strangers", "hobbits", "raid", "left", "grey_rider", "east", "marsh", "lights", "summit", "dell_night", "dell_morning", "bridge_held", "white_rider", "party_crosses", "ford", "waking", "council", "company", "ruffians", "bounds", "lockholes", "marish", "sowing", "rules", "mill", "row", "harvest", "arms", "homecoming", "bywater", "new_row", "wedding", "plenty", "farewell", "havens"]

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
	CanonDays.SEPT + 36,   # DELL_NIGHT: 6 October; the Ranger and the hobbits camp in the dell, and are attacked
	CanonDays.SEPT + 37,   # DELL_MORNING: 7 October; they have gone on
	CanonDays.SEPT + 38,   # BRIDGE_HELD: 8 October; three black riders hold the Last Bridge
	CanonDays.SEPT + 41,   # WHITE_RIDER: 11 October; a rider of the Elves drives them off the bridge
	CanonDays.SEPT + 43,   # PARTY_CROSSES: 13 October; the Ranger and the hobbits cross the Last Bridge
	CanonDays.SEPT + 50,   # FORD: 20 October; the flight to the Ford of Bruinen, and the flood
	CanonDays.SEPT + 54,   # WAKING: 24 October; the little one wakes in the house of Elrond; a feast
	CanonDays.SEPT + 55,   # COUNCIL: 25 October; the Council of Elrond meets on the porch
	CanonDays.SEPT + 116,  # COMPANY: 25 December; the Company sets out from Rivendell at dusk
	CanonDays.SEPT + 146,  # RUFFIANS: 24 January 3019; the Chief's Men are in the Shire, gathering
	CanonDays.SEPT + 155,  # BOUNDS: 2 February 3019; a night's watch on the bounds of Tookland
	CanonDays.SEPT + 170,  # LOCKHOLES: 17 February 3019; the Mayor shut in the Lockholes at Michel Delving
	CanonDays.SEPT + 184,  # MARISH: early March 3019; the Thain's letter to Buckland, by Farmer Maggot
	CanonDays.SEPT + 201,  # SOWING: 20 March 3019; Bywater's seed corn out of the Men's shed
	CanonDays.SEPT + 218,  # RULES: 6 April 3019; the Shirriffs and the Chief's Rules at Frogmorton
	CanonDays.SEPT + 236,  # MILL: 24 April 3019; the Chief's new mill going up beside the old one at Hobbiton
	CanonDays.SEPT + 293,  # ROW: 20 June 3019; Bagshot Row to be emptied by Midsummer, the Gaffer turned out
	CanonDays.SEPT + 358,  # HARVEST: 24 August 3019; the barley in at Bywater, and the Gatherers coming for it
	CanonDays.SEPT + 407,  # ARMS: 12 October 3019; old bows from Tookland hidden at Bywater, against the day
	CanonDays.SEPT + 427,  # HOMECOMING: 1 November 3019; the four come home to Bywater, the horn, the Shire rises
	CanonDays.SEPT + 429,  # BYWATER: 3 November 3019; the Battle of Bywater (the hero holds the Road behind it)
	CanonDays.SEPT + 583,  # NEW_ROW: 6 April 3020; Bagshot Row dug out fresh, old Gamgee home to Number Three
	CanonDays.SEPT + 608,  # WEDDING: 1 May 3020; Sam and Rose married in the Party Field
	CanonDays.SEPT + 752,  # PLENTY: 22 September 3020; the year of plenty, the harvest in
	CanonDays.SEPT + 1116, # FAREWELL: 21 September 3021; Frodo and Sam ride out of Bag End at dusk
	CanonDays.SEPT + 1124, # HAVENS: 29 September 3021; the last ship at the Grey Havens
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
		SUMMIT:
			# Once the hero has read the hill's signs, the next evening near the hill is the 6th:
			# smoke from the dell. (The tale waits for the hero, so the 5th passes unremarked.)
			if state.check({"quest": "weathertop_lights", "done": true}) and state.flags.has("near_weathertop") and hour >= 18.0:
				return DELL_NIGHT
		DELL_NIGHT:
			if hour >= 6.0 and hour < 12.0:
				return DELL_MORNING
		DELL_MORNING:
			# Once the hero has read the empty camp, coming within sight of the Last Bridge: the riders.
			if state.check({"quest": "dell_night", "done": true}) and state.flags.has("bridge_in_view"):
				return BRIDGE_HELD
		BRIDGE_HELD:
			# After a night within sight of the bridge (the tale waits; the 9th and 10th pass
			# unremarked), the next day while the hero watches the bridge: the white rider.
			if state.flags.has("bridge_waited") and state.flags.has("bridge_in_view") and hour >= 9.0 and hour < 16.0:
				return WHITE_RIDER
		WHITE_RIDER:
			# After the stone is laid and another night has passed, the next day while the hero is
			# within sight of the bridge: the Ranger's party comes down the Road and crosses.
			if state.check({"quest": "last_bridge", "done": true}) and state.flags.has("stone_night") and state.flags.has("bridge_in_view") and hour >= 8.0 and hour < 15.0:
				return PARTY_CROSSES
		PARTY_CROSSES:
			# Once the hero has found the stone trolls, coming down the Road near the Ford in the
			# afternoon (the days between pass unremarked): the flight to the Ford.
			if state.check({"quest": "three_trolls", "done": true}) and state.flags.has("near_ford") and hour >= 13.0 and hour < 18.0:
				return FORD
		FORD:
			# A guest of the house, after a night in the valley (the days between pass
			# unremarked), the next morning there: he has woken.
			if state.check({"quest": "rivendell", "done": true}) and state.flags.has("rivendell_night") and state.flags.has("in_rivendell") and hour >= 7.0 and hour < 12.0:
				return WAKING
		WAKING:
			# Once the hero has met the old hobbit and the night of the feast has passed, the next
			# morning in the valley: the Council.
			if state.check({"quest": "many_meetings", "done": true}) and state.flags.has("feast_night") and state.flags.has("in_rivendell") and hour >= 6.0 and hour < Council.BEGINS + 2.0:
				return COUNCIL
		COUNCIL:
			# After the Council, once the hero has chosen to stay the winter in the valley (the two
			# months pass as a rest), a morning there: the day the Company sets out.
			if state.check({"quest": "the_council", "done": true}) and state.flags.has("winter_rest") and state.flags.has("in_rivendell") and hour >= 7.0 and hour < 14.0:
				return COMPANY
		COMPANY:
			# Once the Company has gone and word of trouble in the west has come, the hero crossing
			# into the Shire by day (the month between passes on the road): the Chief's Men.
			if state.check({"quest": "the_company", "done": true}) and state.flags.has("in_shire") and hour >= 8.0 and hour < 16.0:
				return RUFFIANS
		RUFFIANS:
			# Once the hero has said they will stand a night with the Took's watch, coming to the
			# bounds-stone at dusk (the days between pass unremarked): the night of the watch.
			if state.check({"quest": "thain_bounds", "stage": "post"}) and state.flags.has("near_bounds") and (hour >= 15.5 or hour < 3.0):
				return BOUNDS
		BOUNDS:
			# With the Green Dragon's basket, coming to Michel Delving (the days between pass
			# unremarked): the Mayor in the Lockholes.
			if state.check({"quest": "lockholes", "stage": "go"}) and state.flags.has("near_lockholes"):
				return LOCKHOLES
		LOCKHOLES:
			# With the Thain's letter, coming into Bamfurlong (the days between pass unremarked):
			# spring in the Marish, and Men watching Maggot's farm.
			if state.check({"quest": "word_buckland", "stage": "maggot"}) and state.flags.has("near_bamfurlong"):
				return MARISH
		MARISH:
			# Asked to get Bywater's seed corn back, coming to the Men's shed (the days between
			# pass unremarked): the sowing, late in March.
			if state.check({"quest": "seed_corn", "stage": "go"}) and state.flags.has("near_seed_shed"):
				return SOWING
		SOWING:
			# Once the seed corn is home, coming along the Road into Frogmorton by day (the days
			# between pass unremarked): the Shirriffs and the Chief's Rules.
			if state.check({"quest": "seed_corn", "done": true}) and state.flags.has("near_frogmorton") and hour >= 7.0 and hour < 19.0:
				return RULES
		RULES:
			# Asked to save the old mill's date-stone, coming to the building site at Hobbiton by
			# day, while they are at work (the days between pass unremarked): the new mill.
			if state.check({"quest": "old_mill", "stage": "go"}) and state.flags.has("near_mill") and hour >= 8.0 and hour < 18.0:
				return MILL
		MILL:
			# Asked to see to old Gamgee, coming to Bagshot Row by day (the days between pass
			# unremarked): the Row to be dug away, just before Midsummer.
			if state.check({"quest": "bagshot_row", "stage": "go"}) and state.flags.has("near_bagshot") and hour >= 8.0 and hour < 18.0:
				return ROW
		ROW:
			# Asked to help Farmer Cotton hide his barley, coming to his farm by day (the days
			# between pass unremarked): harvest, late in August.
			if state.check({"quest": "cotton_harvest", "stage": "go"}) and state.flags.has("near_cotton") and hour >= 8.0 and hour < 19.0:
				return HARVEST
		HARVEST:
			# Carrying the Tooks' bows to Farmer Cotton, coming to his farm by day (the days between
			# pass unremarked): October, and the Men searching all who come up the lane.
			if state.check({"quest": "bows_for_bywater", "stage": "carry"}) and state.flags.has("near_cotton") and hour >= 8.0 and hour < 19.0:
				return ARMS
		ARMS:
			# Once the bows are hidden, coming to Farmer Cotton's in the late afternoon or evening
			# (the days between pass unremarked): the four ride home into Bywater.
			if state.check({"quest": "bows_for_bywater", "done": true}) and state.flags.has("near_cotton") and hour >= 15.0 and hour < 23.0:
				return HOMECOMING
		HOMECOMING:
			# Asked to hold the Road west of Bywater, standing there by day: the morning of the
			# battle, two days on, and the Men coming from Waymeet.
			if state.check({"quest": "the_rising", "stage": "hold"}) and state.flags.has("near_waymeet_road") and hour >= 7.0 and hour < 17.0:
				return BYWATER
		BYWATER:
			# Asked by Sam to help his old dad home, coming to Bagshot Row by day (the winter passes
			# unremarked): the spring, and the Row built new.
			if state.check({"quest": "new_row", "stage": "go"}) and state.flags.has("near_bagshot") and hour >= 8.0 and hour < 18.0:
				return NEW_ROW
		NEW_ROW:
			# The wedding things carried up to the Party Field, coming there in the afternoon (the
			# days between pass unremarked): the first of May, and Sam and Rose married.
			if state.check({"quest": "the_wedding", "stage": "feast"}) and state.flags.has("near_party_field") and hour >= 12.0 and hour < 19.0:
				return WEDDING
		WEDDING:
			# After the wedding, coming to Farmer Cotton's by day (the summer passes unremarked): the
			# harvest of the year of plenty.
			if state.check({"quest": "the_wedding", "done": true}) and state.flags.has("near_cotton") and hour >= 8.0 and hour < 18.0:
				return PLENTY
		PLENTY:
			# After the harvest, coming to Bag End's gate towards evening (the year goes round
			# unremarked): Frodo and Sam ride out, a year on.
			if state.check({"quest": "year_of_plenty", "done": true}) and state.flags.has("near_bag_end") and hour >= 16.0 and hour < 22.0:
				return FAREWELL
		FAREWELL:
			# Riding west with Merry and Pippin, coming to the Havens in the afternoon or evening:
			# the twenty-ninth, and the ship ready.
			if state.check({"quest": "the_last_ship", "stage": "ride"}) and state.flags.has("near_havens") and hour >= 14.0 and hour < 21.0:
				return HAVENS
	return b

## Moves the tale to beat `b`: the flag, and the day it begins on (never earlier than now).
static func begin(state: QuestState, b: int, day: int) -> int:
	state.flags["tale"] = b
	return maxi(day, DAY[b])
