class_name Afflictions
extends RefCounted
## What a flash, a stun or gas is doing to someone, and what that takes from them. Seconds left of each,
## and how strong it is right now from 0 to 1.

## A flash: white for most of this, then clearing over the last BLIND_FADE seconds.
const BLIND_SECONDS := 4.2
const BLIND_FADE := 1.8
const DAZE_SECONDS := 4.5
const CHOKE_LINGER := 1.6
const CLEAR_HEAD := 0.45

var blind_left: float = 0.0
var daze_left: float = 0.0
var choke_left: float = 0.0
## Grows by one for each new flash, so the screen knows to take its picture.
var flashes: int = 0
var _head: float = 1.0


func set_clear_head(on: bool) -> void:
	_head = CLEAR_HEAD if on else 1.0


func flash(strength: float) -> void:
	var seconds := BLIND_SECONDS * strength * _head
	if seconds > blind_left:
		blind_left = seconds
		flashes += 1


func stun(strength: float) -> void:
	daze_left = maxf(daze_left, DAZE_SECONDS * strength * _head)


## Called for as long as they stand in gas.
func choke() -> void:
	choke_left = maxf(choke_left, CHOKE_LINGER * _head)


func tick(delta: float) -> void:
	blind_left = maxf(blind_left - delta, 0.0)
	daze_left = maxf(daze_left - delta, 0.0)
	choke_left = maxf(choke_left - delta, 0.0)


func clear() -> void:
	blind_left = 0.0
	daze_left = 0.0
	choke_left = 0.0


func blind() -> float:
	return clampf(blind_left / BLIND_FADE, 0.0, 1.0)


func daze() -> float:
	return clampf(daze_left, 0.0, 1.0)


func choke_now() -> float:
	return clampf(choke_left, 0.0, 1.0) * (_head if _head < 1.0 else 1.0)


## Share of the usual walking pace.
func move_share() -> float:
	return lerpf(1.0, 0.45 if _head == 1.0 else 0.75, daze()) * lerpf(1.0, 0.7, choke_now())


## Share of the usual speed of turning the view.
func turn_share() -> float:
	return lerpf(1.0, 0.32 if _head == 1.0 else 0.7, daze())


func any() -> bool:
	return blind_left > 0.0 or daze_left > 0.0 or choke_left > 0.0
