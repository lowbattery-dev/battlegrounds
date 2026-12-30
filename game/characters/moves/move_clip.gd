class_name MoveClip
extends Resource
## One recorded movement (art/moves/moves.py): how the hips, chest, head, legs, arms and fingers have
## turned from standing, a fixed number of times a second. Positions are those of the recorded body.

## Numbers in one frame: hips place and turn, chest, head, then per side the foot (place, knee, turn,
## toe) and the arm (collar, upper, fore, hand).
const WIDE := 69
## Where the turns start in a frame.
const TURNS: Array[int] = [3, 7, 11, 21, 26, 30, 34, 38, 48, 53, 57, 61, 65]
## Bytes of finger turns in a frame: fifteen joints a hand.
const FINGERS := 120
## Numbers in a movement's middle: hips place and turn, chest, head, and the places of both feet.
const MEAN := 21

@export var frames := 0
@export var rate := 15.0
@export var loops := false
## Metres a second, for a walk.
@export var speed := 0.0
## Both feet stay where they are all the way through.
@export var planted := true
## Every frame after the other, WIDE numbers each.
@export var values: PackedFloat32Array
@export var fingers: PackedByteArray
## Worked out when packed.
@export var middle: PackedFloat32Array

func seconds() -> float:
	return (frames - 1) / rate


## The frame at "time", between two recorded ones, written into "out" and given back.
func sample(time: float, out: PackedFloat32Array) -> PackedFloat32Array:
	var place := time * rate
	place = fposmod(place, float(frames)) if loops else clampf(place, 0.0, frames - 1.0)
	var a := int(place)
	var b := (a + 1) % frames if loops else mini(a + 1, frames - 1)
	var t := place - a
	var seam := loops and b < a
	a *= WIDE
	b *= WIDE
	for i in WIDE:
		out[i] = lerpf(values[a + i], values[b + i], t)
	# Neighbouring frames were stored on the same side of the sphere, except across a loop's seam.
	if seam:
		for at in TURNS:
			if values[a + at] * values[b + at] + values[a + at + 1] * values[b + at + 1] + values[a + at + 2] * values[b + at + 2] + values[a + at + 3] * values[b + at + 3] < 0.0:
				for i in range(at, at + 4):
					out[i] = lerpf(values[a + i], -values[b + i], t)
	return out


## The frame nearest to "time": fingers are read from it as it is.
func nearest(time: float) -> int:
	var place := roundi(time * rate)
	return posmod(place, frames) if loops else clampi(place, 0, frames - 1)


## The turn of one finger bone (0 to 14) of one side in a frame.
func finger(frame: int, side: int, bone: int) -> Quaternion:
	var at := frame * FINGERS + side * 60 + bone * 4
	return Quaternion(fingers.decode_s8(at), fingers.decode_s8(at + 1), fingers.decode_s8(at + 2), fingers.decode_s8(at + 3)).normalized()


## The middle of the movement, for pack.gd to keep.
func work_out_middle() -> void:
	var one := PackedFloat32Array()
	one.resize(WIDE)
	middle.resize(MEAN)
	middle.fill(0.0)
	for f in frames:
		one = sample(f / rate, one)
		for i in 15:
			middle[i] += one[i] / frames
		for i in 3:
			middle[15 + i] += one[15 + i] / frames
			middle[18 + i] += one[42 + i] / frames
	for at: int in [3, 7, 11]:
		var q := Quaternion(middle[at], middle[at + 1], middle[at + 2], middle[at + 3]).normalized()
		middle[at] = q.x
		middle[at + 1] = q.y
		middle[at + 2] = q.z
		middle[at + 3] = q.w

