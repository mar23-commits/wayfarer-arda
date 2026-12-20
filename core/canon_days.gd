## The calendar of the main tale in Bree-land (late September 3018). The tale moves only when the
## hero moves it (core/tale.gd holds each beat's day); this file keeps the start and the hours of
## dusk. Pure data.
class_name CanonDays
extends RefCounted

const SEPT := 243                          # 1 September is day 244 (no leap year)
const START := SEPT + 25 + 9.0 / 24.0      # the hero comes to Bree: 25 September, mid-morning
const DUSK := [18.5, 21.0]                 # hours for keeping watch at the gate

static func start_day() -> int:
	return int(START)

static func start_hour() -> float:
	return fposmod(START, 1.0) * 24.0

static func is_dusk(t: float) -> bool:
	var h := fposmod(t, 1.0) * 24.0
	return h >= DUSK[0] and h <= DUSK[1]
