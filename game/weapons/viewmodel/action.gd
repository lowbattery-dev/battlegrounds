extends RefCounted
## One hand-set animation: timed keys for the gun, both hands and any part, with its sounds.
## Sample it with seconds into the action; the same time always gives the same pose.

const Hands := preload("res://weapons/viewmodel/hands.gd")

enum Ease { SMOOTH, IN, OUT, OVER }

const LEFT := 0
const RIGHT := 1

## Seconds in the animation's own time.
var length: float = 1.0
## (real seconds, animation seconds) pairs that stretch it to the gun's own times.
var warp: Array[Vector2] = []
## The left hand's keys are places in front of the eye, not places on the gun.
var view_hands: bool = false

## Tracks are lists of [time, value, ease into this key].
var gun_move: Array = []
var gun_turn: Array = []
var hand_move: Array = [[], []]
var hand_turn: Array = [[], []]
## [time, shape] per hand.
var shapes: Array = [[], []]
## Part name to a track of offsets, of turns in degrees, and of [time, visible].
var moves := {}
var turns := {}
var shows := {}
## [part, from, to, hand, anchor]: while inside, the part is held at "anchor" in the hand.
var carries: Array = []
## [time, sound, sound to use if that one does not exist]
var sounds: Array = []
## [time, place on the gun, speed thrown in gun space, case kind]
var casings: Array = []


## Where in the animation a moment of real time falls.
func authored(real: float) -> float:
	if warp.is_empty():
		return real
	var from := Vector2.ZERO
	for to in warp:
		if real < to.x:
			return remap(real, from.x, to.x, from.y, to.y)
		from = to
	return from.y + real - from.x


## Stretch so that "real_marks" seconds of game time reach "own_marks" of the animation.
func stretch(real_marks: Array, own_marks: Array) -> void:
	warp.clear()
	for i in real_marks.size():
		warp.append(Vector2(real_marks[i], own_marks[i]))


static func key(track: Array, time: float, value: Variant, ease_in: int = Ease.SMOOTH) -> void:
	var at := track.size()
	while at > 0 and float(track[at - 1][0]) > time:
		at -= 1
	track.insert(at, [time, value, ease_in])


func gun(time: float, move: Vector3, turn: Vector3, ease_in: int = Ease.SMOOTH) -> void:
	key(gun_move, time, move, ease_in)
	key(gun_turn, time, turn, ease_in)


## Put a wrist somewhere with a shape. The hand changes shape halfway there.
func hand(side: int, time: float, wrist: Vector3, shape: int, turn: Vector3 = Vector3.ZERO, ease_in: int = Ease.SMOOTH) -> void:
	var track: Array = hand_move[side]
	var before := 0.0
	for k: Array in track:
		if float(k[0]) < time:
			before = k[0]
	var last := shape_at(side, before)
	key(track, time, wrist, ease_in)
	key(hand_turn[side], time, turn, ease_in)
	if shape != last:
		key(shapes[side], lerpf(before, time, 0.5) if last >= 0 else time, shape)


## Put a hand so its shape touches "point".
func touch(side: int, time: float, point: Vector3, shape: int, turn: Vector3 = Vector3.ZERO, ease_in: int = Ease.SMOOTH) -> void:
	hand(side, time, Hands.wrist(shape, point, side == RIGHT), shape, turn, ease_in)


func part_move(part: StringName, time: float, offset: Vector3, ease_in: int = Ease.SMOOTH) -> void:
	if not moves.has(part):
		moves[part] = []
	key(moves[part], time, offset, ease_in)


func part_turn(part: StringName, time: float, degrees: Vector3, ease_in: int = Ease.SMOOTH) -> void:
	if not turns.has(part):
		turns[part] = []
	key(turns[part], time, degrees, ease_in)


func show_part(part: StringName, time: float, on: bool) -> void:
	if not shows.has(part):
		shows[part] = []
	key(shows[part], time, on)


## Between from and to the part is in the hand. "anchor" places it relative to the wrist.
func carry(part: StringName, from: float, to: float, side: int, anchor: Transform3D) -> void:
	carries.append([part, from, to, side, anchor])


## An anchor that leaves a part, modelled in its place, exactly there when the hand is at "wrist".
static func anchor_at(wrist: Vector3, turn: Vector3 = Vector3.ZERO) -> Transform3D:
	return Transform3D(basis_of(turn), wrist).affine_inverse()


static func basis_of(degrees: Vector3) -> Basis:
	return Basis.from_euler(degrees * (PI / 180.0))


func sound(time: float, name: StringName, otherwise: StringName = &"reload_foley") -> void:
	sounds.append([time, name, otherwise])


func casing(time: float, at: Vector3, throw: Vector3, kind: int) -> void:
	casings.append([time, at, throw, kind])


## -1 when the hand has no shape of its own here.
func shape_at(side: int, time: float) -> int:
	var shape := -1
	for k: Array in shapes[side]:
		if time >= float(k[0]):
			shape = k[1]
	return shape


## -1 when this action says nothing about showing the part, else 0 or 1.
func shown_at(part: StringName, time: float) -> int:
	var shown := -1
	for k: Array in shows.get(part, []):
		if time >= float(k[0]):
			shown = int(k[1])
	return shown


## The value of a track at a time. Works for numbers and vectors. The track must not be empty.
static func sample(track: Array, time: float) -> Variant:
	if time <= float(track[0][0]):
		return track[0][1]
	for i in range(1, track.size()):
		var next: Array = track[i]
		if time < float(next[0]):
			var last: Array = track[i - 1]
			var share := (time - float(last[0])) / (float(next[0]) - float(last[0]))
			return lerp(last[1], next[1], curve(share, next[2]))
	return track[-1][1]


static func curve(x: float, kind: int) -> float:
	match kind:
		Ease.IN:
			return x * x * (0.4 + 0.6 * x)
		Ease.OUT:
			return 1.0 - (1.0 - x) * (1.0 - x) * (1.0 - x)
		Ease.OVER:
			# Arrive, go a little past, and come back.
			var back := x - 1.0
			return 1.0 + back * back * (2.4 * back + 1.4)
	return x * x * (3.0 - 2.0 * x)
