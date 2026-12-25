## The world's clock and where the sun and moon stand. No nodes: testable headless.
## A full day and night lasts DAY_SECONDS of real play (Marcus chose about 30 minutes).
class_name SkyClock
extends RefCounted

const DAY_SECONDS := 1800.0
const LATITUDE_DEG := 50.0     # Bree-land lies about as far north as southern England

var hour := CanonDays.start_hour()   # 0..24
var held := 0      # how many days the calendar has waited on this one (core/weather.gd)
var day_of_year := CanonDays.start_day():   # 25 September 3018: the hero comes to Bree days before the hobbits
	set(v):
		if v != day_of_year:
			held = 0
		day_of_year = v
var running := true
## The tale holds the calendar here until the hero moves the story on (core/tale.gd); the hours
## still turn. days_lived counts every day that passes, held or not (for echoes, herds...).
var day_cap := 9999
var days_lived := CanonDays.start_day()

func advance(real_seconds: float) -> void:
	if not running:
		return
	hour += real_seconds * 24.0 / DAY_SECONDS
	while hour >= 24.0:
		hour -= 24.0
		days_lived += 1
		if day_of_year < day_cap:
			day_of_year += 1   # counts on past the year's end (366 is 1 January 3019); see Places.date
		else:
			held += 1

## The sun's declination for the day of the year (degrees).
func declination_deg() -> float:
	return -23.44 * cos(TAU * (day_of_year + 10) / 365.0)

## Unit vector pointing at the sun (+X east, -Z north, +Y up).
func sun_direction() -> Vector3:
	return _body_direction(hour, declination_deg())

## The moon opposite-ish to the sun, offset by its phase.
func moon_direction(phase: float) -> Vector3:
	var h := fmod(hour + 12.0 - (phase - 0.5) * 24.0 + 24.0, 24.0)
	return _body_direction(h, -declination_deg())

func _body_direction(h: float, decl_deg: float) -> Vector3:
	var lat := deg_to_rad(LATITUDE_DEG)
	var dec := deg_to_rad(decl_deg)
	var ha := deg_to_rad((h - 12.0) * 15.0)
	var alt := asin(sin(lat) * sin(dec) + cos(lat) * cos(dec) * cos(ha))
	var az := atan2(sin(ha), cos(ha) * sin(lat) - tan(dec) * cos(lat))   # from south, westward positive
	# South is +Z, west is -X.
	var horiz := cos(alt)
	return Vector3(-sin(az) * horiz, sin(alt), cos(az) * horiz).normalized()

func is_night() -> bool:
	return sun_direction().y < -0.05

func time_label() -> String:
	var h := int(hour)
	var m := int((hour - h) * 60.0)
	return "%02d:%02d" % [h, m]
