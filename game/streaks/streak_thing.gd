class_name StreakThing
extends Node3D
## Something a reward puts into the world: a helicopter, a jet, a sentry, a crate. It is drawn from a short
## memory of where it has been, so a kill replay shows it as it was. The sim moves "at"; the looks follow.

## Seconds its past is kept after it has gone, the length of the match's own recording.
const KEEP := 12.0
const RATE := 30
const FRAMES := int(KEEP * RATE)

var keeper: Streaks
var by: Fighter
var team: int = 0
## Where it is now and how it is turned, and one number for the looks (rotor, smoke, recoil).
var at := Transform3D.IDENTITY
var extra := 0.0
## Everything seen of it hangs here.
var body := Node3D.new()
var born := 0.0
var gone := INF

var _was := Transform3D.IDENTITY
var _times := PackedFloat64Array()
var _poses: Array[Transform3D] = []
var _extras := PackedFloat32Array()
var _written := 0


func _init(of: Streaks, caller: Fighter) -> void:
	keeper = of
	by = caller
	team = caller.team if caller else Teams.NONE


func _ready() -> void:
	_times.resize(FRAMES)
	_poses.resize(FRAMES)
	_extras.resize(FRAMES)
	body.top_level = true
	body.visible = false
	add_child(body)
	born = keeper.clock()
	_build()
	_was = at


## Make the looks, under "body".
func _build() -> void:
	pass


## One tick of what it does, while the fight is on.
func _step(_delta: float) -> void:
	pass


## Draw what is not simply its place: rotor, lamp, smoke. "age" is seconds since it came.
func _dress(_age: float, _delta: float, _value: float) -> void:
	pass


## Can it hurt the other side, so that they should be warned of it?
func threatens() -> bool:
	return false


## Does it still take up one of the places in the air?
func flying() -> bool:
	return gone == INF


func retire() -> void:
	if gone == INF:
		gone = keeper.clock()


func _physics_process(delta: float) -> void:
	if gone < INF:
		if keeper.clock() > gone + KEEP:
			queue_free()
		return
	if not keeper.running():
		return
	_was = at
	_step(delta)
	if _written == 0 or keeper.clock() - _times[(_written - 1) % FRAMES] >= 1.0 / RATE - 0.001:
		var slot := _written % FRAMES
		_times[slot] = keeper.clock()
		_poses[slot] = at
		_extras[slot] = extra
		_written += 1


func _process(delta: float) -> void:
	var replaying := keeper.replaying()
	var time := keeper.shown_time()
	var there := time >= born and time < gone and _written > 0
	if body.visible and not there:
		for voice: AudioStreamPlayer3D in body.find_children("*", "AudioStreamPlayer3D", true, false):
			voice.stop()
	body.visible = there
	if not there:
		return
	var value := extra
	if not replaying and gone == INF:
		body.global_transform = _was.interpolate_with(at, Engine.get_physics_interpolation_fraction())
	else:
		var slot := _slot_at(time)
		var next := mini(slot + 1, _written - 1)
		var a := _poses[slot % FRAMES]
		var gap := _times[next % FRAMES] - _times[slot % FRAMES]
		var share := clampf((time - _times[slot % FRAMES]) / gap, 0.0, 1.0) if gap > 0.0 else 0.0
		body.global_transform = a.interpolate_with(_poses[next % FRAMES], share)
		value = _extras[slot % FRAMES]
	_dress(time - born, delta, value)


func _slot_at(time: float) -> int:
	var low := maxi(_written - FRAMES, 0)
	var high := _written - 1
	while low < high:
		var middle := (low + high + 1) >> 1
		if _times[middle % FRAMES] <= time:
			low = middle
		else:
			high = middle - 1
	return low
