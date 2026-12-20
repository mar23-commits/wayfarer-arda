## The days of the main tale in Bree-land (chapter 1, late September 3018), as times in
## QuestState's clock: day of the year plus hour / 24. The world waits for them: the Riders, the
## hobbits and the raid come on their day whatever the hero is doing (spec: canon moments wait for
## their day). Pure data.
class_name CanonDays
extends RefCounted

const SEPT := 243                          # 1 September is day 244 (no leap year)
const START := SEPT + 25 + 9.0 / 24.0      # the hero comes to Bree: 25 September, mid-morning
const RIDERS_AT_GATE := SEPT + 28 + 22.0 / 24.0   # two black riders ask at the West-gate, the 28th at night
const STRANGERS_FROM := SEPT + 28 + 6.0 / 24.0    # Barliman talks of them from the 28th's morning on
const HOBBITS_ARRIVE := SEPT + 29 + 19.5 / 24.0   # four hobbits come in at the West-gate, the 29th at dusk
const RAID := SEPT + 30 + 2.5 / 24.0              # the inn is raided in the small hours of 30 September (Tale of Years)
const MORNING_AFTER := SEPT + 30 + 7.0 / 24.0     # the ostler finds the stables empty
const LEAVE_BREE := SEPT + 30 + 10.0 / 24.0       # the hobbits leave Bree on foot with Strider
const DUSK := [18.5, 21.0]                         # hours for keeping watch at the gate

static func start_day() -> int:
	return int(START)

static func start_hour() -> float:
	return fposmod(START, 1.0) * 24.0

static func hobbits_here(t: float) -> bool:
	return t >= HOBBITS_ARRIVE and t < RAID

static func is_dusk(t: float) -> bool:
	var h := fposmod(t, 1.0) * 24.0
	return h >= DUSK[0] and h <= DUSK[1]
