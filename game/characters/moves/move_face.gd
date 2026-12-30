class_name MoveFace
extends RefCounted
## The face of somebody alive: eyes that blink and go to what is looked at, and a jaw that moves with
## the loudness of the line being said (art/moves/lips.js works that out for every line beforehand).

const LIPS := "res://characters/moves/lips.json"
const LIP_RATE := 20.0
## Radians the jaw drops at the loudest, and the lids travel to shut.
const OPEN := 0.11
const SHUT := 0.6
const BLINK := 0.16

static var _lips := {}

var _curve := ""
var _at := 0.0
var _jaw := 0.0
var _blink := 1.0
var _next := 2.0
var _dart := Vector2.ZERO
var _dart_next := 0.5
var _dice := RandomNumberGenerator.new()
var _fitted: SoldierRig
var _jaw_bone := -1
## For each eye: the eye, its lid, the eye's and the lid's place from the head joint.
var _eyes: Array[Array] = []


func _init() -> void:
	_dice.randomize()
	_next = _dice.randf_range(0.5, 4.0)
	if _lips.is_empty() and FileAccess.file_exists(LIPS):
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(LIPS))
		if read is Dictionary:
			_lips = read


## Start moving to a line.
func say(line: StringName) -> void:
	_curve = _lips.get(String(line), "")
	_at = 0.0


func saying() -> bool:
	return _at * LIP_RATE < _curve.length()


func tick(delta: float) -> void:
	var want := 0.0
	if saying():
		want = _curve.unicode_at(int(_at * LIP_RATE)) - 48
		_at += delta
	_jaw = move_toward(_jaw, want / 9.0, delta * 9.0)
	_next -= delta
	if _next <= 0.0:
		_blink = 0.0
		# Now and then twice.
		_next = 0.3 if _dice.randf() < 0.12 else _dice.randf_range(2.2, 5.5)
	_blink += delta
	_dart_next -= delta
	if _dart_next <= 0.0:
		_dart = Vector2(_dice.randf_range(-0.05, 0.05), _dice.randf_range(-0.03, 0.02))
		_dart_next = _dice.randf_range(0.6, 2.4)


## "gaze" is how far the eyes have still to turn after the head, left and up.
func apply(rig: SoldierRig, gaze: Vector2) -> void:
	_fit(rig)
	if _jaw_bone < 0:
		return
	var skeleton := rig.skeleton
	skeleton.set_bone_pose_rotation(_jaw_bone, Quaternion(Vector3.RIGHT, -_jaw * OPEN))
	var look := gaze.clamp(Vector2(-0.45, -0.25), Vector2(0.45, 0.25)) + _dart
	var turn := Quaternion(Vector3.UP, look.x) * Quaternion(Vector3.RIGHT, look.y)
	var shut := sin(clampf(_blink / BLINK, 0.0, 1.0) * PI) * SHUT
	# The lid slides down over the eye: it turns about the eye's middle, not its own.
	var down := Quaternion(Vector3.RIGHT, -shut + look.y * 0.6)
	for eye in _eyes:
		var about: Vector3 = eye[2]
		skeleton.set_bone_pose_rotation(eye[0], turn)
		skeleton.set_bone_pose_position(eye[1], about + down * ((eye[3] as Vector3) - about))
		skeleton.set_bone_pose_rotation(eye[1], down)


func _fit(rig: SoldierRig) -> void:
	if rig == _fitted:
		return
	_fitted = rig
	_eyes.clear()
	_jaw_bone = rig.skeleton.find_bone("jaw")
	if _jaw_bone < 0:
		return
	var head := rig.rest[rig.id("Head")]
	for side: String in SoldierRig.SIDES:
		var eye := rig.skeleton.find_bone("eye_" + side)
		var lid := rig.skeleton.find_bone("lid_top_" + side)
		if eye >= 0 and lid >= 0:
			_eyes.append([eye, lid, rig.rest[eye] - head, rig.rest[lid] - head])
