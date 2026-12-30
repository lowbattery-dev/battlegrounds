class_name MoveTrack
extends RefCounted
## One recorded movement playing, easing out of the one before it. Holds the frame it last worked out
## and that movement's middle, both mixed while it changes over.

var clip: MoveClip
var name: StringName = &""
var time := 0.0
## A few percent either way, so that two people never move together.
var speed := 1.0
var frame := PackedFloat32Array()
var mean := PackedFloat32Array()

var _old: MoveClip
var _old_time := 0.0
var _fade := 1.0
var _fade_seconds := 0.25
var _spare := PackedFloat32Array()


func _init() -> void:
	frame.resize(MoveClip.WIDE)
	mean.resize(MoveClip.MEAN)
	_spare.resize(MoveClip.WIDE)


func play(next: StringName, fade: float, from: float = 0.0) -> void:
	var found := MoveLibrary.clip(next)
	if found == null:
		return
	_old = clip
	_old_time = time
	clip = found
	name = next
	time = from
	_fade = 0.0 if _old else 1.0
	_fade_seconds = maxf(fade, 0.01)


## Has a movement that does not loop reached its end (or is it within "early" seconds of it)?
func over(early: float = 0.0) -> bool:
	return clip == null or (not clip.loops and time >= clip.seconds() - early)


func tick(delta: float) -> void:
	time += delta * speed
	if _fade < 1.0:
		_old_time += delta * speed
		_fade = minf(_fade + delta / _fade_seconds, 1.0)


## Work out "frame" and "mean" for now.
func read() -> void:
	frame = clip.sample(time, frame)
	for i in mean.size():
		mean[i] = clip.middle[i]
	if _fade >= 1.0:
		_old = null
		return
	_spare = _old.sample(_old_time, _spare)
	var t := smoothstep(0.0, 1.0, _fade)
	frame = mixed(frame, _spare, 1.0 - t)
	mean = mixed(mean, _old.middle, 1.0 - t)


## "into" moved towards "other" by w. Turns are blended the short way round.
static func mixed(into: PackedFloat32Array, other: PackedFloat32Array, w: float) -> PackedFloat32Array:
	var size := into.size()
	for at in MoveClip.TURNS:
		if at >= size:
			break
		if into[at] * other[at] + into[at + 1] * other[at + 1] + into[at + 2] * other[at + 2] + into[at + 3] * other[at + 3] < 0.0:
			for i in range(at, at + 4):
				into[i] = -into[i]
	for i in size:
		into[i] = lerpf(into[i], other[i], w)
	return into


static func turn(from: PackedFloat32Array, at: int) -> Basis:
	return Basis(Quaternion(from[at], from[at + 1], from[at + 2], from[at + 3]).normalized())


static func place(from: PackedFloat32Array, at: int) -> Vector3:
	return Vector3(from[at], from[at + 1], from[at + 2])
