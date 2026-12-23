## A Pony Comes Home (spring and summer 3019): in the book, Sam's pony Bill, sent off at the gate of
## Moria, found his own way back to Bree, and Butterbur kept him. Here: a thin, wild-shy pony seen
## at the Chetwood's edge near Bree. Run at him and he shies away; walk up slowly, with an apple, and
## he will follow you to Brannock's stable, where Barliman keeps him for whoever owns him. Pure rules.
class_name PonyHome
extends RefCounted

const QUEST := "pony_home"
const COLOUR := Color(0.55, 0.45, 0.38)   # Bill, as he left Bree with the hobbits
const SHY_NEAR := 14.0       # metres: inside this, a hero moving faster than a walk sends him off
const SHY_SPEED := 2.4       # m/s
const SHY_STEP := 18.0       # how far he trots off
const TAKE_NEAR := 3.0       # close enough to hold out the apple
const ROAM := 45.0           # he never wanders farther than this from his grazing

## Where he grazes: open ground just outside the Chetwood, on the side towards Bree, clear of the
## town and the Road, on fairly level grass (the first such spot found round the wood's edge).
static func grazing(hm: HeightMap) -> Vector2:
	var c := WorldLayout.CHETWOOD_CENTRE
	var toward := (WorldLayout.TOWN_CENTRE - c).angle()
	for k in 40:
		var a := toward + (k / 2) * 0.05 * (1.0 if k % 2 == 0 else -1.0)
		var p := c + Vector2(cos(a), sin(a)) * (WorldLayout.CHETWOOD_RADIUS + 40.0)
		if WorldLayout.town_ellipse(p) > 1.5 and WorldLayout.road_distance(p) > 60.0 and hm.normal(p.x, p.y).y > 0.96:
			return p
	return c + Vector2(cos(toward), sin(toward)) * (WorldLayout.CHETWOOD_RADIUS + 40.0)

## Whether a hero this far off, moving this fast, startles him.
static func shies(distance: float, hero_speed: float) -> bool:
	return distance < SHY_NEAR and hero_speed > SHY_SPEED

## Where he trots to when startled: away from the hero, but held near his grazing.
static func shy_to(pony: Vector2, hero: Vector2, home: Vector2) -> Vector2:
	var away := (pony - hero).normalized() * SHY_STEP
	var to := pony + away
	if to.distance_to(home) > ROAM:
		to = home + (to - home).normalized() * ROAM
	return to

## In the open between the hobbits' going and the four coming home: from the Lockholes beat (the
## Mayor shut up, mid-February) until the four ride back.
static func open(beat: int) -> bool:
	return beat >= Tale.LOCKHOLES and beat < Tale.HOMECOMING
