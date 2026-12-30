class_name MoveArms
extends RefCounted
## The arms and fingers as recorded, laid over the arms the rig solved; also pointing and hands up,
## which no recording has, aimed at real places. Side 0 is the right.

const DIGITS: Array[String] = ["thumb", "index", "middle", "ring", "pinky"]
## Seconds a pointing arm takes to come up and to sink.
const RAISE := 0.35
const SINK := 0.5

## How much of each arm the recording is asked for, and has.
var want: Array[float] = [0.0, 0.0]
var weight: Array[float] = [0.0, 0.0]
## The head's turn towards what is looked at, kept here between poses.
var turned := Vector2.ZERO
var hands_up := false

var _up := 0.0
var _ear := 0.0
var _ear_left := 0.0
var _point := Vector3.INF
var _point_side := 1
var _point_left := 0.0
var _point_on := 0.0
var _saved: Array[Dictionary] = [{}, {}]
## What each hand's fingers were last set from: they change far less often than the body is posed.
var _shown: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
var _frames := {}
var _bones := {}
## Each side's finger joints, thumb to little finger; empty on a glove that has none.
var _digits: Array[PackedInt32Array] = [PackedInt32Array(), PackedInt32Array()]
var _rig: SoldierRig


## Point at a place in the world for a while; "side" is the arm.
func point(at: Vector3, side: int, seconds: float) -> void:
	_point = at
	_point_side = side
	_point_left = seconds


func stop_pointing() -> void:
	_point_left = 0.0


## A hand to the ear piece, for as long as somebody talks into it.
func to_ear(seconds: float) -> void:
	_ear_left = seconds


func pointing() -> bool:
	return _point_left > 0.0


func tick(delta: float) -> void:
	for s in 2:
		weight[s] = move_toward(weight[s], want[s], delta / 0.25)
	_point_left = maxf(_point_left - delta, 0.0)
	_point_on = move_toward(_point_on, 1.0 if _point_left > 0.0 else 0.0, delta / (RAISE if _point_left > 0.0 else SINK))
	_up = move_toward(_up, 1.0 if hands_up else 0.0, delta / 0.45)
	_ear_left = maxf(_ear_left - delta, 0.0)
	_ear = move_toward(_ear, 1.0 if _ear_left > 0.0 else 0.0, delta / RAISE)


## Is any hand somewhere other than on the gun?
func busy() -> bool:
	return weight[0] > 0.0 or weight[1] > 0.0 or _point_on > 0.0 or _up > 0.0 or _ear > 0.0


func apply(rig: SoldierRig, frame: PackedFloat32Array, fingers: MoveTrack, space: Node3D) -> void:
	_fit(rig)
	var chest := rig.turns[rig.id("spine_03")]
	var fix := chest * MoveTrack.turn(frame, 7).transposed()
	for s in 2:
		var bones: Array = _bones[s]
		var aim := _point_on if s == _point_side else 0.0
		var ear := _ear if s == 1 else 0.0
		if weight[s] <= 0.0 and aim <= 0.0 and _up <= 0.0 and ear <= 0.0:
			_release(rig, s)
			continue
		if weight[s] > 0.0:
			_recorded(rig, s, frame, fix, smoothstep(0.0, 1.0, weight[s]))
		if aim > 0.0 and space:
			_aim(rig, s, space, smoothstep(0.0, 1.0, aim))
		if _up > 0.0:
			_raise(rig, s, chest, smoothstep(0.0, 1.0, _up))
		if ear > 0.0:
			_listen_in(rig, chest, smoothstep(0.0, 1.0, ear))
		rig.settle_shoulder(s)
		rig._write(bones[0])
		rig._write(bones[4])
		for i in range(1, 4):
			rig._write(bones[i])
		_hand_shape(rig, s, fingers, maxf(maxf(weight[s], aim), maxf(_up, ear)), aim)


func _fit(rig: SoldierRig) -> void:
	if rig == _rig:
		return
	_rig = rig
	_saved = [{}, {}]
	_shown = [Vector3.ZERO, Vector3.ZERO]
	for s in 2:
		var side: String = SoldierRig.SIDES[s]
		# Collar, upper arm, forearm, hand, and the sleeve's top.
		_bones[s] = [rig.id("clavicle_" + side), rig.id("upperarm_" + side), rig.id("lowerarm_" + side), rig.id("hand_" + side), rig.id("shoulder_" + side)]
		var b: Array = _bones[s]
		_frames[s] = [_along(rig.rest[b[2]] - rig.rest[b[1]]), _along(rig.rest[b[3]] - rig.rest[b[2]])]
		_digits[s] = PackedInt32Array()
		if rig.skeleton.find_bone("index_02_" + side) >= 0:
			for digit in DIGITS:
				for j in 3:
					_digits[s].append(rig.skeleton.find_bone("%s_%02d_%s" % [digit, j + 1, side]))


## A basis with x along a bone and y to the front, as art/moves/moves.py makes it.
static func _along(way: Vector3) -> Basis:
	var x := way.normalized()
	var y := Vector3.FORWARD.slide(x).normalized()
	return Basis(x, y, x.cross(y))


func _recorded(rig: SoldierRig, s: int, f: PackedFloat32Array, fix: Basis, w: float) -> void:
	var b: Array = _bones[s]
	var row := 15 + s * 27
	rig.turns[b[0]] = SoldierPose.mix(rig.turns[b[0]], fix * MoveTrack.turn(f, row + 11), w)
	rig._place(b[1])
	var upper: Basis = _frames[s][0]
	var fore: Basis = _frames[s][1]
	rig.turns[b[1]] = SoldierPose.mix(rig.turns[b[1]], fix * MoveTrack.turn(f, row + 15) * upper.transposed(), w)
	rig._place(b[2])
	rig.turns[b[2]] = SoldierPose.mix(rig.turns[b[2]], fix * MoveTrack.turn(f, row + 19) * fore.transposed(), w)
	rig._place(b[3])
	rig.turns[b[3]] = SoldierPose.mix(rig.turns[b[3]], fix * MoveTrack.turn(f, row + 23) * rig.hand_rest[s].transposed(), w)


## Turn a bone of the arm so that it runs the way "goal" says.
static func _turn_to(rig: SoldierRig, bone: int, now: Vector3, goal: Vector3, w: float) -> void:
	var swung := Basis(Quaternion(now.normalized(), goal.normalized())) * rig.turns[bone]
	rig.turns[bone] = SoldierPose.mix(rig.turns[bone], swung, w)


func _aim(rig: SoldierRig, s: int, space: Node3D, w: float) -> void:
	var b: Array = _bones[s]
	var target := space.global_transform.affine_inverse() * _point
	var way := (target - rig.places[b[1]]).normalized()
	_turn_to(rig, b[1], rig.turns[b[1]] * (rig.rest[b[2]] - rig.rest[b[1]]), way + Vector3.DOWN * 0.16, w)
	rig._place(b[2])
	_turn_to(rig, b[2], rig.turns[b[2]] * (rig.rest[b[3]] - rig.rest[b[2]]), way + Vector3.UP * 0.05, w)
	rig._place(b[3])
	_turn_to(rig, b[3], rig.turns[b[3]] * rig.hand_rest[s] * Vector3.FORWARD, way, w)


func _raise(rig: SoldierRig, s: int, chest: Basis, w: float) -> void:
	var b: Array = _bones[s]
	var out := 1.0 if s == 0 else -1.0
	_turn_to(rig, b[1], rig.turns[b[1]] * (rig.rest[b[2]] - rig.rest[b[1]]), chest * Vector3(out * 0.85, 0.12, -0.3), w)
	rig._place(b[2])
	_turn_to(rig, b[2], rig.turns[b[2]] * (rig.rest[b[3]] - rig.rest[b[2]]), chest * Vector3(out * 0.04, 1.0, -0.2), w)
	rig._place(b[3])
	# Palms to the front, fingers up.
	var held := chest * Basis(Vector3.RIGHT, Vector3.BACK, Vector3.DOWN) * rig.hand_rest[s].transposed()
	rig.turns[b[3]] = SoldierPose.mix(rig.turns[b[3]], held, w)


## Two fingers to the ear piece: the wrist is put beside the left ear, the elbow hanging in front.
func _listen_in(rig: SoldierRig, chest: Basis, w: float) -> void:
	var b: Array = _bones[1]
	var was: Array[Basis] = [rig.turns[b[1]], rig.turns[b[2]], rig.turns[b[3]]]
	var wrist := rig.places[rig.id("Head")] + chest * Vector3(-0.11, -0.055, -0.07)
	rig._two_bones(b[1], b[2], b[3], wrist, chest * Vector3(-0.5, -0.8, -0.35))
	rig.turns[b[1]] = SoldierPose.mix(was[0], rig.turns[b[1]], w)
	rig._place(b[2])
	rig.turns[b[2]] = SoldierPose.mix(was[1], rig.turns[b[2]], w)
	rig._place(b[3])
	var way := chest * Vector3(0.3, 1.0, 0.25).normalized()
	_turn_to(rig, b[3], was[2] * rig.hand_rest[1] * Vector3.FORWARD, way, w)


## Fingers: as recorded, or one finger out to point. A glove without finger joints stays as it is.
func _hand_shape(rig: SoldierRig, s: int, from: MoveTrack, w: float, aim: float) -> void:
	if _digits[s].is_empty():
		return
	var frame := from.clip.nearest(from.time)
	var key := Vector3(frame, snappedf(w, 0.02), snappedf(aim + _up, 0.02))
	if key == _shown[s]:
		return
	_shown[s] = key
	var across := rig.hand_rest[s].x.normalized()
	for d in DIGITS.size():
		var before := Quaternion.IDENTITY
		for j in 3:
			var bone := _digits[s][d * 3 + j]
			if not _saved[s].has(bone):
				_saved[s][bone] = rig.skeleton.get_bone_pose_rotation(bone)
			var turn := from.clip.finger(frame, s, d * 3 + j)
			var local := before.inverse() * turn
			before = turn
			if aim > 0.0:
				var curl := 0.0 if d == 1 else (0.3 if d == 0 else 1.25)
				local = local.slerp(Quaternion(across, -curl), aim)
			elif _up > 0.0:
				local = local.slerp(Quaternion(across, -0.12), _up)
			rig.skeleton.set_bone_pose_rotation(bone, (_saved[s][bone] as Quaternion).slerp(local, w))


## Give the fingers back to the grip they had.
func _release(rig: SoldierRig, s: int) -> void:
	if _saved[s].is_empty():
		return
	for bone: int in _saved[s]:
		rig.skeleton.set_bone_pose_rotation(bone, _saved[s][bone])
	_saved[s].clear()
	_shown[s] = Vector3.ZERO
