class_name SweepPlane
extends StreakThing
## The little spotter plane of Sweep and High Sweep: it flies in, circles high over the yard while the
## sweep lasts, and leaves.

const HEIGHT := 48.0
const RADIUS := 30.0
const SPEED := 24.0
const FAR := 190.0

var seconds := 25.0
var _age := 0.0
var _angle := 0.0
var _voice: AudioStreamPlayer3D


func _init(of: Streaks, caller: Fighter, lasts: float) -> void:
	super(of, caller)
	seconds = lasts


func _build() -> void:
	var model := StreakModels.make(&"drone")
	body.add_child(model)
	_voice = StreakSound.loop(&"drone_prop", body, -14.0, 30.0)
	_angle = randf() * TAU
	at = _place(0.0)


func _step(delta: float) -> void:
	_age += delta
	at = _place(_age)
	if _age > seconds + FAR / SPEED:
		retire()


## Straight in from far off, round and round, straight out.
func _place(age: float) -> Transform3D:
	var centre := keeper.centre()
	var turn := SPEED / RADIUS
	var away := 0.0
	var round_for := clampf(age, 0.0, seconds)
	var angle := _angle + round_for * turn
	if age < 3.0:
		away = (1.0 - age / 3.0) * -FAR * 0.4
	elif age > seconds:
		away = (age - seconds) * SPEED
	var out := Vector3(cos(angle), 0.0, sin(angle))
	var ahead := Vector3(-sin(angle), 0.0, cos(angle))
	var here := centre + out * RADIUS + ahead * away + Vector3.UP * (HEIGHT + absf(away) * 0.06)
	var bank := 0.0 if away != 0.0 else 0.35
	return Transform3D(Basis.looking_at(ahead).rotated(ahead, bank), here)


func _dress(_since: float, delta: float, _value: float) -> void:
	var prop := body.get_child(0).find_child("prop", true, false) as Node3D
	if prop:
		prop.rotate_object_local(Vector3.FORWARD, delta * 47.0)
