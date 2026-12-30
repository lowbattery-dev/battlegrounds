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
@export var words: PackedByteArray
@export var fingers: PackedByteArray
## Worked out when packed.
@export var middle: PackedFloat32Array

## What each stored 16 bit number is worth: places in tenth millimetres, the toe in hundredths of a degree.
static var _worth := _worths()


func seconds() -> float:
	return (frames - 1) / rate


## The frame at "time", between two recorded ones, written into "out" and given back.
func sample(time: float, out: PackedFloat32Array) -> PackedFloat32Array:
	var place := time * rate
	place = fposmod(place, float(frames)) if loops else clampf(place, 0.0, frames - 1.0)
	var a := int(place)
	var b := (a + 1) % frames if loops else mini(a + 1, frames - 1)
	var t := place - a
	a *= WIDE * 2
	b *= WIDE * 2
	for i in WIDE:
		out[i] = lerpf(words.decode_s16(a + i * 2), words.decode_s16(b + i * 2), t) * _worth[i]
	# Neighbouring frames were stored on the same side of the sphere, except across a loop's seam.
	if loops and b < a:
		for at in TURNS:
			var dot := 0
			for i in range(at, at + 4):
				dot += words.decode_s16(a + i * 2) * words.decode_s16(b + i * 2)
			if dot < 0:
				for i in range(at, at + 4):
					out[i] = lerpf(words.decode_s16(a + i * 2), -words.decode_s16(b + i * 2), t) * _worth[i]
	return out


## The turn of one finger bone (0 to 14, right then left) in the frame nearest to "time".
func finger(time: float, side: int, bone: int) -> Quaternion:
	var place := roundi(time * rate)
	place = posmod(place, frames) if loops else clampi(place, 0, frames - 1)
	var at := place * FINGERS + side * 60 + bone * 4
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


static func _worths() -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(WIDE)
	out.fill(1.0 / 32767.0)
	for i: int in [0, 1, 2, 15, 16, 17, 42, 43, 44]:
		out[i] = 0.0001
	for i: int in [25, 52]:
		out[i] = 0.01
	return out
