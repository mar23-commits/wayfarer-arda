## The compass band at the top of the view (spec section 10, option B): the letters N, NE, E...
## slide as you turn, and markers slide along it where things lie. Pure rules, no nodes.
## Yaw follows the hero's convention: yaw 0 looks toward -Z (north), positive yaw turns left (west).
class_name Compass
extends RefCounted

const SPAN := 180.0        # degrees of the world shown across the band
const LETTERS := ["N", "NE", "E", "SE", "S", "SW", "W", "NW"]
const FOE_NEAR := 40.0     # foes show only this close (red), brighter once they have seen you

## Compass bearing of a direction on the ground, degrees clockwise from north (-Z), 0..360.
static func bearing(dir: Vector2) -> float:
	return fposmod(rad_to_deg(atan2(dir.x, -dir.y)), 360.0)

## The bearing the hero faces for a view yaw.
static func facing(yaw: float) -> float:
	return fposmod(-rad_to_deg(yaw), 360.0)

## Where along the band (-1 left edge .. 1 right edge) a bearing shows for a facing; NAN if off the band.
static func place(facing_deg: float, bearing_deg: float) -> float:
	var d := fposmod(bearing_deg - facing_deg + 180.0, 360.0) - 180.0
	if absf(d) > SPAN * 0.5:
		return NAN
	return d / (SPAN * 0.5)

## The letters that show: [[text, x(-1..1), major: bool]].
static func letters(facing_deg: float) -> Array:
	var out: Array = []
	for i in LETTERS.size():
		var x := place(facing_deg, i * 45.0)
		if not is_nan(x):
			out.append([LETTERS[i], x, i % 2 == 0])
	return out

## Whether a foe's marker shows, and how bright: 0 hidden, 0.6 near, 1 near and has seen you.
static func foe_shade(distance: float, alerted: bool) -> float:
	if distance > FOE_NEAR:
		return 0.0
	return 1.0 if alerted else 0.6

## Season and day for the band's right side, from a day count (day 1 = the first day of the tale).
static func day_text(day: int, season: String) -> String:
	return "Day %d · %s" % [day, season]
