## The days at Rivendell before the Council, 24 and 25 October, as a guest of the house sees them.
## On the 24th the little one from the Ford wakes; his friends, the old hobbit who lives in the
## house and the grey wizard are about the terraces, and there is a feast in the evening. On the
## 25th the Council meets on the porch the whole morning. The hero is never at the Council: an Elf
## of the house keeps the steps, and the hero waits in the gardens until it breaks up at noon.
## Places are in the house's own frame (world/rivendell.gd: x along the front, +z toward the
## river, y over the floor). Pure rules: testable headless.
class_name Council
extends RefCounted

## Who sits at the Council, in their ring on the porch (Elrond first, at the middle of the back).
const SEATED := ["elrond", "gandalf", "glorfindel", "legolas", "gimli", "gloin", "boromir", "strider", "bilbo", "frodo"]
const RING_CENTRE := Vector3(0.0, 0.3, 8.4)
const RING_X := 8.0             # half the ring's length along the porch
const RING_Z := 1.6             # half its depth (the porch is 5 m deep)
const KEEP_OUT := 10.0          # how near the porch's middle a guest may come while it sits
const STEPS := Vector3(0.0, 0.1, 12.6)   # where the Elf keeps the steps
const BEGINS := 8.0             # the bell rings in the morning...
const ENDS := 13.0              # ...and they come out at about noon

## In the valley: near enough to the house to be counted there.
const VALLEY := 380.0

## The 24th: where each is about the terrace by day (frodo with Sam and Bilbo, the younger two
## together, the wizard and the Ranger a little apart), and the point in the frame each looks at.
const ABOUT := {
	"frodo": [Vector3(-9.0, 0.1, 15.5), Vector3(-8.6, 0.1, 16.4)],
	"sam": [Vector3(-10.2, 0.1, 16.6), Vector3(-8.6, 0.1, 16.4)],
	"bilbo": [Vector3(-7.6, 0.1, 16.8), Vector3(-9.4, 0.1, 15.9)],
	"merry": [Vector3(-3.0, 0.1, 18.4), Vector3(-2.0, 0.1, 17.2)],
	"pippin": [Vector3(-2.0, 0.1, 17.2), Vector3(-3.0, 0.1, 18.4)],
	"gandalf": [Vector3(5.5, 0.1, 14.2), Vector3(7.0, 0.1, 15.0)],
	"strider": [Vector3(7.0, 0.1, 15.0), Vector3(5.5, 0.1, 14.2)],
}

## Seat i of the ring: an ellipse along the porch, open toward the steps, the seats spaced evenly
## along it. Elrond sits at the middle of the back; the rest take turns either side of him.
const GAP := 1.3                # the opening toward the steps, as an angle
static func _ring_point(a: float) -> Vector3:
	return RING_CENTRE + Vector3(cos(a) * RING_X, 0.0, sin(a) * RING_Z)

static func seat(i: int) -> Vector3:
	var n := SEATED.size()
	var j := 0 if i == 0 else ((i + 1) / 2 if i % 2 == 1 else -(i / 2))
	# Walk the ring from the back's middle until the arc length reaches this seat's share.
	var whole := 0.0
	var steps := 400
	var span := (TAU - GAP) * 0.5
	for k in steps:
		whole += _ring_point(PI * 1.5 + span * k / steps).distance_to(_ring_point(PI * 1.5 + span * (k + 1) / steps))
	var want := absf(float(j)) * whole * 2.0 * 0.96 / float(n)
	var side := 1.0 if j >= 0 else -1.0
	var gone := 0.0
	var a := PI * 1.5
	for k in steps:
		var b := PI * 1.5 + side * span * (k + 1) / steps
		var step := _ring_point(a).distance_to(_ring_point(b))
		if gone + step >= want:
			return _ring_point(lerpf(a, b, (want - gone) / step))
		gone += step
		a = b
	return _ring_point(a)

static func sitting(hour: float) -> bool:
	return hour >= BEGINS and hour < ENDS

## Where a guest who has come too near is put back: on the line from the porch's middle, at the
## edge of the kept ground. `p` and the result are in the frame, on the floor.
static func keep_out(p: Vector3) -> Vector3:
	var c := Vector3(RING_CENTRE.x, p.y, RING_CENTRE.z)
	var d := p - c
	if d.length() >= KEEP_OUT:
		return p
	if d.length() < 0.01:
		d = Vector3(0, 0, 1)
	return c + d.normalized() * KEEP_OUT
