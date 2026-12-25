## A piece of cloth: a net of points held at its top rows, that falls, swings and lies on what is under it.
## Skirts and cloaks were hung on a few springs of bones: limbs came out between them, and a cloak stood
## round its wearer like a board (Marcus, 25 Dec 2026). Here no point can be inside a limb, whatever the
## body does: a limb always pushes the cloth to its own outer side (`off_limbs`), even when it has already
## passed through. It is plain sums on arrays, so that it can be worked out beside the game (world/outfit.gd).
##
## Everything is in metres with the axes of the world, measured from the wearer, who moves by `shift` a step.
class_name ClothSim
extends RefCounted

const STEP := 1.0 / 60.0
const GRAVITY := 9.8
const DRAG := 1.15             # how strongly the air holds it back: at a run (5 m/s) it hangs 30 degrees out
const LOSS := 0.965            # what it keeps of its own swinging each step
const ROUNDS := 3
const FASTEST := 7.0           # metres a second, against its wearer
const REACH := 0.62            # how far a limb may push cloth that is on its wrong side

var cols: int
var rows: int
var drag := DRAG
var loss := LOSS
var weight := 1.0
var thrown := 0.35             # how much of a limb's push it flies on with
var closed: bool               # a skirt goes all round, a cloak is open before
var held: int                  # rows from the top that lie on the body
var at: PackedVector3Array
var was: PackedVector3Array
var down: PackedFloat32Array   # as cut: from each point to the one below it
var across: PackedFloat32Array # and to the next one along
var slant: PackedFloat32Array

## A skirt holds itself out, with what is worn under it: drawn a little (`body`) toward its shape as cut, `cut`,
## set where the hips are now. Without that it was sucked in between the legs like trousers.
var _last := STEP
var body := 0.0
var cut: PackedVector3Array
var ease := 1.05               # and how far apart: cloth gives a little, and spread over a lap a good deal
var gather := 0.62             # how near its neighbours a point may be drawn, of what it was cut

func _init(shape: PackedVector3Array, columns: int, held_rows: int, is_closed: bool) -> void:
	cols = columns
	rows = shape.size() / columns
	held = held_rows
	closed = is_closed
	at = shape.duplicate()
	was = shape.duplicate()
	for r in rows:
		for c in cols:
			var p := shape[r * cols + c]
			var on := (c + 1) % cols
			across.append(p.distance_to(shape[r * cols + on]))
			down.append(p.distance_to(shape[(r + 1) * cols + c]) if r + 1 < rows else 0.0)
			slant.append(p.distance_to(shape[(r + 1) * cols + on]) if r + 1 < rows else 0.0)

## Moves the whole cloth with its wearer, as when set down somewhere else.
func carry(by: Transform3D) -> void:
	for i in at.size():
		at[i] = by * at[i]
		was[i] = at[i]

## A skirt laid over the lap of one who has sat down: it goes out along the thighs and falls from the knees.
func lap(pins: PackedVector3Array, out: PackedVector3Array, ahead: Vector3, knee: float) -> void:
	for c in cols:
		var p := pins[c]
		var front := knee * sqrt(clampf(out[c].dot(ahead) + 0.25, 0.0, 1.0))
		var gone := 0.0
		for r in range(1, rows):
			var long := down[(r - 1) * cols + c]
			gone += long
			if gone < front:
				p += (ahead * 0.98 + Vector3.UP * 0.05) * long
			else:
				p += (Vector3.DOWN + out[c] * 0.15).normalized() * long
			at[r * cols + c] = p
			was[r * cols + c] = p

## Whether a thigh raised from `hip` to `knee` is under the cloth, and has not come up past it.
func covers(hip: Vector3, knee: Vector3, ahead: Vector3) -> bool:
	var long := (knee - hip).dot(ahead)
	for i in range(cols, at.size()):
		var f := (at[i] - hip).dot(ahead) / maxf(long, 0.01)
		if f > 0.6 and at[i].y > lerpf(hip.y, knee.y, f):
			return true
	return false

## One step of time. `pins` are the held rows, `out` the way out from the body for each column (level),
## `air` how fast the wearer goes through it.
func step(pins: PackedVector3Array, shift: Vector3, air: Vector3, under: ClothUnder, out: PackedVector3Array, h := STEP) -> void:
	var n := at.size()
	var first := held * cols
	var most := FASTEST * h
	var keeps := pow(loss, h / STEP)
	var pull := (Vector3.DOWN * GRAVITY * weight - air * drag) * h * h
	var hold := drag * h
	var pace := h / _last
	_last = h
	for i in range(first, n):
		var p := at[i]
		var v := ((p - was[i]) * pace - shift) * keeps      # (against the wearer, who has gone on by `shift`: a start or a stop is felt)
		v -= v * hold
		v += pull
		if v.length_squared() > most * most:
			v = v.normalized() * most
		was[i] = p - shift
		at[i] = p + v
	if body > 0.0:
		for i in range(first, n):
			at[i] = at[i].lerp(cut[i], body * h / STEP)
	for i in first:
		at[i] = pins[i]
		was[i] = pins[i]
	under.ways(out)
	for turn in ROUNDS:
		_tie_down()
		_tie_across(turn == ROUNDS - 1)
		if turn == 0:
			_collide(under, first, n)
	_tie_down()
	_collide(under, first, n)

func _tie_down() -> void:
	# From the top down, each point drawn mostly by the one above it: a hanging cloth does not stretch.
	for r in range(held - 1, rows - 1):
		var share := 0.0 if r < held else 0.18
		var o := r * cols
		for c in cols:
			var i := o + c
			var j := i + cols
			var d := at[j] - at[i]
			var long := d.length()
			var want := down[i]
			if long > want or long < want * 0.8:
				if long < want:
					want *= 0.8
				d *= (long - want) / maxf(long, 0.0001)
				at[i] += d * share
				at[j] -= d * (1.0 - share)

func _tie_across(slants: bool) -> void:
	var last := cols if closed else cols - 1
	for r in range(held, rows):
		var o := r * cols
		for c in last:
			var i := o + c
			var j := o + (c + 1) % cols
			var d := at[j] - at[i]
			var long := d.length()
			var want := across[i]
			var give := 0.0
			if long > want * ease:
				give = (long - want * ease) * 0.4
			elif long < want * gather:      # (it may gather in folds, but not to nothing)
				give = (long - want * gather) * 0.3
			if give != 0.0:
				d *= give / maxf(long, 0.0001)
				at[i] += d
				at[j] -= d
			if slants and r + 1 < rows:
				var k := o + cols + (c + 1) % cols
				d = at[k] - at[i]
				long = d.length()
				want = slant[i] * (ease + 0.07)
				if long > want:
					d *= (long - want) * 0.3 / long
					at[i] += d
					at[k] -= d

func _collide(under: ClothUnder, first: int, n: int) -> void:
	for i in range(first, n):
		var p := at[i]
		var q := under.clear(p, i % cols)
		if q != p:
			at[i] = q
			was[i] += (q - p) * (1.0 - thrown)
