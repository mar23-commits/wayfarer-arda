## The year turning (21 Dec 2026): the tale runs from late September 3018 into 3019, so the land
## must follow the seasons. Broad leaves turn in October and fall in November and stand bare until
## spring; pines keep their needles; the grass goes to straw over the winter; garden flowers bloom
## from April to October. Pure rules by day of the year (Places.in_year), shown by
## world/season_rig.gd.
class_name Season
extends RefCounted

## Share of broad leaves turned yellow-brown (0 green .. 1 all turned).
static func leaves_turned(day: int) -> float:
	var d := Places.in_year(day)
	if d < 100:
		return 0.95                           # the last dead leaves of winter (few are left)
	if d < 250:
		return clampf(0.95 - (d - 100) * 0.05, 0.0, 0.95)   # new green leaves come in April
	# Turning: a few by late September, half by 20 October, nearly all by 10 November.
	return _table(d, [[250, 0.0], [268, 0.07], [293, 0.55], [314, 0.9], [365, 0.95]])

static func _table(d: float, pts: Array) -> float:
	if d <= float(pts[0][0]):
		return float(pts[0][1])
	for i in range(1, pts.size()):
		if d <= float(pts[i][0]):
			var a: Array = pts[i - 1]
			var b: Array = pts[i]
			return lerpf(float(a[1]), float(b[1]), (d - float(a[0])) / (float(b[0]) - float(a[0])))
	return float(pts[-1][1])

## Share of broad leaves still on the trees (1 full .. 0 bare).
## A Shire hedge (hawthorn, holly, hazel and blackthorn together) is never bare: in winter it
## thins to its twigs and its holly, but it still hides what is behind it.
const HEDGE_LEAST := 0.6
static func hedge_leaves(day: int) -> float:
	return maxf(HEDGE_LEAST, leaves_left(day))

static func leaves_left(day: int) -> float:
	var d := Places.in_year(day)
	if d >= 298:                              # falling from 25 October to 30 November
		return clampf(1.0 - (d - 298) / 36.0, 0.0, 1.0)
	if d < 100:
		return 0.0                            # bare through winter
	if d < 135:
		return clampf((d - 100) / 35.0, 0.0, 1.0)   # leafing out, 10 April to mid-May
	return 1.0

## Share of grass gone to straw.
static func grass_dryness(day: int) -> float:
	var d := Places.in_year(day)
	if d >= 244:
		return clampf(0.1 + (d - 244) * 0.006, 0.0, 0.55)
	if d < 80:
		return 0.55
	return clampf(0.55 - (d - 80) * 0.01, 0.1, 0.55)

## Whether garden flowers are in bloom.
static func blooms(day: int) -> bool:
	var d := Places.in_year(day)
	return d >= 91 and d <= 304               # 1 April to 31 October
