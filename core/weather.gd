## The weather (spec: seasons and weather follow the story). On the tale's own days it is what the
## book tells of (fine and rainy days, mist on the 26th of September, the wet week in the
## Trollshaws...); on every other day, and while the calendar waits for the hero, it is drawn from
## the season by the number of the day, so the same day is always the same. Pure rules.
class_name Weather
extends RefCounted

## The tale's days, by day of the year: spells [from hour, to hour, kind]. Between them it is FAIR.
const CANON := {
	268: [[11.0, 12.6, "grey"], [12.6, 15.6, "rain"], [15.6, 17.0, "grey"], [22.0, 24.0, "mist"]],      # 25 September: rain in the Woody End
	269: [[0.0, 8.6, "mist"], [8.6, 10.0, "grey"]],                                                   # the hobbits enter the Old Forest out of the mist
	270: [[4.0, 5.5, "grey"], [5.5, 18.0, "rain"], [18.0, 20.0, "grey"]],                              # a day of rain in the house by the Withywindle
	271: [[16.0, 24.0, "mist"]],                                                                      # clear and hot, then fog upon the Downs
	272: [[0.0, 6.5, "mist"]],
	273: [], 274: [], 275: [[6.0, 9.0, "mist"]], 276: [], 277: [], 278: [], 279: [[16.0, 20.0, "grey"]],
	286: [[9.0, 24.0, "grey"]],                                                                       # 13 October: the Last Bridge
	287: [[0.0, 10.0, "grey"], [10.0, 21.0, "rain"]], 288: [[2.0, 14.0, "rain"], [14.0, 24.0, "grey"]],
	289: [[0.0, 9.0, "rain"], [9.0, 24.0, "grey"]], 290: [[6.0, 16.0, "rain"]], 291: [], 292: [[0.0, 7.0, "mist"]], 293: [],
	298: [],                                                                                          # the Council: clear morning
	359: [[0.0, 24.0, "grey"]],                                                                       # the Company sets out, cold and grey
	668: [[14.0, 16.0, "grey"], [16.0, 24.0, "rain"]],                                                # 30 October 3019: wet and tired, the Brandywine Bridge
}

## What each kind of weather is: cloud (0..1), how grey the light is, rain and mist.
const KINDS := {
	"fair": {"cloud": 0.42, "grey": 0.0, "rain": 0.0, "mist": 0.0}, "clear": {"cloud": 0.24, "grey": 0.0, "rain": 0.0, "mist": 0.0},
	"clouds": {"cloud": 0.62, "grey": 0.15, "rain": 0.0, "mist": 0.0}, "grey": {"cloud": 0.95, "grey": 0.85, "rain": 0.0, "mist": 0.08},
	"rain": {"cloud": 1.0, "grey": 1.0, "rain": 0.75, "mist": 0.22}, "shower": {"cloud": 0.85, "grey": 0.6, "rain": 0.55, "mist": 0.08},
	"storm": {"cloud": 1.0, "grey": 1.0, "rain": 1.0, "mist": 0.18, "storm": 1.0},      # thunder and lightning (world/thunder.gd)
	"downpour": {"cloud": 1.0, "grey": 1.0, "rain": 1.0, "mist": 0.3}, "mist": {"cloud": 0.6, "grey": 0.55, "rain": 0.0, "mist": 1.0},
}
const TURNS := 0.45      # hours for one weather to give way to the next (half a minute of play)

## How likely a wet day is to turn to thunder, by month: the hot half of the year, hardly ever in winter.
## No day of the tale has any that the book does not tell of.
const THUNDER := [0.03, 0.03, 0.1, 0.25, 0.45, 0.6, 0.65, 0.6, 0.5, 0.35, 0.15, 0.05]

## The spells of a day. `held`: how many days the calendar has waited on this one (core/sky_clock.gd).
static func spells(day: int, held: int) -> Array:
	if held == 0 and CANON.has(day):
		return CANON[day]
	var rng := RandomNumberGenerator.new()
	rng.seed = day * 7919 + held * 104729 + 1420
	var month := BirdLife.month_of(day)
	var wet: float = [0.4, 0.36, 0.34, 0.32, 0.26, 0.22, 0.22, 0.24, 0.27, 0.36, 0.42, 0.42][month - 1]
	var out: Array = []
	var roll := rng.randf()
	if rng.randf() < (0.35 if month in [9, 10, 11, 3] else 0.12):
		out.append([0.0, rng.randf_range(7.0, 9.5), "mist"])
	var from := rng.randf_range(9.6, 15.0)
	if roll < wet * 0.45:      # a wet day: grey, rain for hours, grey again
		out.append([from - 1.5, from, "grey"])
		var to := minf(from + rng.randf_range(3.0, 7.0), 23.0)
		out.append([from, to, "rain" if rng.randf() < 0.75 else "downpour"])
		out.append([to, minf(to + 1.5, 24.0), "grey"])
	elif roll < wet:           # showers, with the sun between them
		for k in 3:
			var to := from + rng.randf_range(0.5, 1.2)
			if to < 22.0:
				out.append([from, to, "shower"])
			from = to + rng.randf_range(1.0, 2.6)
	elif roll < wet + 0.2:
		out.append([from - 3.0 if out.is_empty() else from, 24.0, "grey"])
	elif roll < wet + 0.42:
		out.append([10.0, 19.0, "clouds"])
	elif roll > 0.86:
		out.append([10.0, 24.0, "clear"])
	return _with_thunder(out, day, held, month)

## A storm comes over in the midst of a wet day, or at the end of a hot one.
static func _with_thunder(day_: Array, day: int, held: int, month: int) -> Array:
	var rng := RandomNumberGenerator.new()      # (of its own, so the other weather stays as it was)
	rng.seed = day * 15485863 + held * 32452843 + 3019
	var likely: float = THUNDER[month - 1]
	for i in day_.size():
		if day_[i][2] in ["rain", "downpour", "shower"]:
			if rng.randf() >= likely:
				return day_
			var from: float = day_[i][0]
			var to: float = day_[i][1]
			var end := minf(from + rng.randf_range(1.2, 2.4), 24.0)
			day_[i][2] = "storm"
			if end < to:
				day_[i][1] = end
				day_.insert(i + 1, [end, to, "rain"])
			return day_
	if month in [5, 6, 7, 8, 9] and rng.randf() < likely * 0.3 and (day_.is_empty() or float(day_[-1][1]) < 16.0):
		var at := rng.randf_range(17.0, 20.0)
		day_.append_array([[at - 1.0, at, "grey"], [at, at + rng.randf_range(1.2, 2.2), "storm"]])
	return day_

static func kind_at(day: int, held: int, hour: float) -> String:
	for s: Array in spells(day, held):
		if hour >= float(s[0]) and hour < float(s[1]):
			return s[2]
	return "fair"

## The weather at an hour, one kind running into the next: {cloud, grey, rain, mist}.
static func at(day: int, held: int, hour: float) -> Dictionary:
	var out := {"cloud": 0.0, "grey": 0.0, "rain": 0.0, "mist": 0.0, "storm": 0.0}
	const PARTS := 6
	for i in PARTS:      # (the mean over a little while either side, so nothing jumps)
		var h := clampf(hour + TURNS * (float(i) + 0.5) / PARTS - TURNS * 0.5, 0.0, 23.999)
		var k: Dictionary = KINDS[kind_at(day, held, h)]
		for part: String in out:
			out[part] += float(k.get(part, 0.0)) / PARTS
	return out

## How wet the ground is (0..1): as it rains it is wet within minutes, and it dries over a few hours.
static func wetness(day: int, held: int, hour: float) -> float:
	var out := 0.0
	for i in 12:
		var ago := i * 0.25
		var h := hour - ago
		if h < 0.0:
			break
		out = maxf(out, clampf(float(KINDS[kind_at(day, held, h)].rain) * 1.5, 0.0, 1.0) * (1.0 - ago / 3.0))
	return out

const SOUND := 340.0       # metres a second
## Seconds between one stroke of lightning and the next: by how near the heart of the storm is.
static func between(storm: float, roll: float) -> float:
	return lerpf(6.0, 26.0, roll * roll) / maxf(storm, 0.3)

## How far off a stroke falls (m): most a mile or more away, now and then one close by.
static func stroke_off(roll: float) -> float:
	return lerpf(260.0, 700.0, roll / 0.14) if roll < 0.14 else lerpf(900.0, 4200.0, (roll - 0.14) / 0.86)

## A flash as it is seen, `t` seconds after: up in a moment, a flicker, a second stroke, gone. 0..1.
static func flash(t: float) -> float:
	if t < 0.0 or t > 0.75:
		return 0.0
	var a := exp(-t * 11.0) * smoothstep(0.0, 0.03, t)
	var b := exp(-(t - 0.19) * 8.0) * smoothstep(0.19, 0.22, t) * 0.8
	return clampf(maxf(a, b), 0.0, 1.0) * (1.0 - smoothstep(0.55, 0.75, t))

## Who keeps out in the rain: those with work to do. Those who sit, talk and play go in.
const IDLE := ["sit", "sit_drink", "sit_talk", "sit_pipe", "sit_read", "talk", "listen", "folded", "pipe", "sing", "browse", "play"]
static func drives_in(doing: String, rain: float) -> bool:
	return rain > 0.3 and doing in IDLE
