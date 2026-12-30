class_name MovePlayer
extends RefCounted
## Lays recorded movements over a soldier's pose: standing about, talking, listening, sitting, pointing.
## Call lay() on the pose before the trunk is solved and finish() on the rig after the limbs.
## Somebody who holds a gun ("armed") keeps his own feet and grip and takes only the recorded sway,
## breathing and looking about; a free hand may talk. Somebody without takes the whole body.

const FADE := 0.25
const IDLE_FADE := 0.8
## Quiet standing, for the lobby and for people who wait.
const LOBBY: Array[StringName] = [&"breathe", &"weight", &"look_round", &"weight_2", &"look_round_2", &"roll_neck", &"wait", &"shift", &"loosen", &"wait_2", &"shift_2"]
const WAITING: Array[StringName] = [&"breathe", &"weight", &"weight_2", &"shift", &"shift_2", &"look_round"]
## Gestures that need a hand; the others are head and trunk only, or listening.
const HANDY: Array[StringName] = [&"talk_calm", &"talk_calm_2", &"talk_easy", &"talk_urgent", &"talk_keen", &"talk_nervous", &"talk_sure", &"show_left", &"show_right", &"show_left_2", &"show_right_2", &"wave_on", &"wave", &"shrug", &"think", &"knock", &"crouch_talk"]
## How far a head turns to look, and tips.
const MOST_TURN := 1.15
const MOST_TIP := 0.45
## Metres below the shoulder: a recorded hand lower than this is only hanging there.
const RAISED := -0.4

var armed := true
## An armed one at ease stands straighter than one ready to move.
var relaxed := false
## Metres a second over the ground, for a recorded walk.
var pace := 0.0
## The node in whose space the pose is (the body), for looking and pointing at places in the world.
var space: Node3D
## A place in the world to look at, or INF.
var look := Vector3.INF
var arms := MoveArms.new()
var face := MoveFace.new()
## False while fighting: the recordings give way.
var calm := true

var _base := MoveTrack.new()
var _top := MoveTrack.new()
var _top_on := 0.0
var _top_wanted := false
## Seconds the gesture still has, or below 0 for its own length.
var _top_left := -1.0
var _set: Array[StringName] = []
var _recent: Array[StringName] = []
var _posture: StringName = &""
var _then: StringName = &""
## How much the recording counts: it gives way while its wearer walks, runs or fights.
var _weight := 0.0
var _snap := true
var _gaze := Vector2.ZERO
var _fitted: SoldierRig
var _bone := {}
var _leg := 1.0
var _stance: Array[Vector3] = []
var _dice := RandomNumberGenerator.new()


func _init() -> void:
	_dice.randomize()
	_base.speed = _dice.randf_range(0.93, 1.07)
	_top.speed = _dice.randf_range(0.95, 1.05)


## Stand about, going through these in a random order.
func idle(names: Array[StringName] = WAITING) -> void:
	_set = names
	if _posture == &"":
		_next_idle(0.0 if _base.clip == null else IDLE_FADE)


## sit, sit_wait, crouch, work_table, read, lean, hurt_walk, look_out, or "" to stand again.
func posture(name: StringName) -> void:
	if name == _posture:
		return
	var was := _posture
	_posture = name
	_then = &""
	_stance.clear()
	var sitting := was == &"sit" or was == &"sit_wait"
	if name == &"sit" or name == &"sit_wait":
		if sitting or _base.clip == null:
			_base.play(name, 0.5)
		else:
			_base.play(&"sit_down", FADE)
			_then = name
	elif name == &"":
		if sitting:
			_base.play(&"stand_up", FADE)
		else:
			_next_idle(0.5)
	elif name == &"lean":
		# Nobody recorded leaning: a waiting man, tipped back against what is behind him.
		_base.play(&"wait", 0.6)
	else:
		_base.play(name, 0.5)


func posture_now() -> StringName:
	return _posture


## A movement on top. A looping one (listen, crouch_talk) lasts until rest(); "seconds" ends any of them.
func gesture(name: StringName, seconds: float = 0.0) -> void:
	var found := MoveLibrary.clip(name)
	if found == null:
		return
	if _top_on <= 0.0:
		_top.clip = null
	# A long recording of somebody talking starts anywhere in it, so no two lines look alike.
	var spare := found.seconds() - seconds
	_top.play(name, FADE, _dice.randf() * spare * 0.8 if seconds > 0.0 and spare > 1.0 else 0.0)
	_top_wanted = true
	_top_left = seconds if seconds > 0.0 else -1.0


func gesture_now() -> StringName:
	return _top.name if _top_wanted else &""


func rest() -> void:
	_top_wanted = false


## Has the gun to be put away, or is it not there at all?
func gun_away() -> bool:
	return not armed


## How far behind the seat's middle the recorded sitter's hips end up, in his own space.
static func seat_offset() -> Vector3:
	var found := MoveLibrary.clip(&"sit")
	return MoveTrack.place(found.middle, 0) if found else Vector3.ZERO


func tick(delta: float, still: bool = true) -> void:
	still = still and calm
	var want := 1.0 if still or _posture == &"hurt_walk" else 0.0
	_weight = want if _snap else move_toward(_weight, want, delta / FADE)
	_snap = false
	if _base.clip:
		if _posture == &"hurt_walk" and _base.clip.speed > 0.0:
			# The feet keep up with the ground.
			_base.speed = clampf(pace / _base.clip.speed, 0.0, 1.8)
		_base.tick(delta)
		_follow_on()
	if _top.clip:
		_top.tick(delta)
		if _top_left > 0.0:
			_top_left = maxf(_top_left - delta, 0.0)
		if _top_wanted and (_top.over(FADE * _top.speed) or _top_left == 0.0):
			_top_wanted = false
	_top_on = move_toward(_top_on, 1.0 if _top_wanted and still else 0.0, delta / FADE)
	_arm_wishes(still)
	arms.tick(delta)
	face.tick(delta)


func lay(pose: SoldierPose, rig: SoldierRig) -> void:
	if _base.clip == null:
		return
	_fit(rig)
	_read()
	var w := _weight
	if w > 0.0:
		var f := _base.frame
		var m := _base.mean
		var k := _leg
		if armed and _posture == &"":
			if relaxed:
				pose.hips_at.y = lerpf(pose.hips_at.y, _hips_height(f, k), w * 0.75)
			_sway(pose, f, m, k, w)
		else:
			_whole(pose, f, m, k, w)
			if _posture == &"lean":
				_lean(pose, w)
	_look(pose)


## After the limbs are solved: free arms, fingers, eyes and jaw.
func finish(rig: SoldierRig) -> void:
	if _base.clip:
		var from := _top if _top_on > 0.5 else _base
		arms.apply(rig, _base.frame, from, space)
	face.apply(rig, _gaze)


## The joints this body's size is read from, and its leg length against the recorded one's.
func _fit(rig: SoldierRig) -> void:
	if rig == _fitted:
		return
	_fitted = rig
	for name: String in ["pelvis", "thigh_r", "calf_r", "foot_r", "Head"]:
		_bone[name] = rig.rest[rig.id(name)]
	_leg = ((_bone.thigh_r as Vector3).distance_to(_bone.calf_r) + (_bone.calf_r as Vector3).distance_to(_bone.foot_r)) / MoveLibrary.shared().leg


func _next_idle(fade: float) -> void:
	if _set.is_empty():
		_set = WAITING
	var choice := _set.filter(func(n: StringName) -> bool: return not _recent.has(n))
	if choice.is_empty():
		choice = _set.duplicate()
	var name: StringName = choice[_dice.randi() % choice.size()]
	_recent.append(name)
	while _recent.size() > mini(3, _set.size() - 1):
		_recent.pop_front()
	var found := MoveLibrary.clip(name)
	# The very first one starts anywhere in its run.
	_base.play(name, fade, _dice.randf() * found.seconds() * 0.6 if found and fade <= 0.0 else 0.0)


## What comes after the movement underneath runs out.
func _follow_on() -> void:
	if _then != &"":
		if _base.over(FADE):
			_base.play(_then, 0.5)
			_then = &""
	elif _posture == &"":
		if _base.name == &"stand_up":
			if _base.over(FADE):
				_next_idle(0.5)
		elif _base.time >= _base.clip.seconds() - IDLE_FADE:
			_next_idle(IDLE_FADE)


## This moment's recorded numbers: the movement underneath, with the gesture mixed in.
func _read() -> void:
	_base.read()
	if _top_on > 0.0 and _top.clip:
		_top.read()
		var t := smoothstep(0.0, 1.0, _top_on)
		# A gesture's legs are another recording's stance: only its trunk and arms are taken.
		var f := _base.frame.duplicate()
		_base.frame = MoveTrack.mixed(_base.frame, _top.frame, t)
		for i in range(0, 3):
			_base.frame[i] = f[i]
		for i in range(15, 26):
			_base.frame[i] = f[i]
			_base.frame[i + 27] = f[i + 27]
		_base.mean = MoveTrack.mixed(_base.mean, _top.mean, t)


## Armed: his own stance, with the recording's weight shifting, breathing and head on top.
func _sway(pose: SoldierPose, f: PackedFloat32Array, m: PackedFloat32Array, k: float, w: float) -> void:
	pose.hips_at += (MoveTrack.place(f, 0) - MoveTrack.place(m, 0)) * k * w
	pose.hips = pose.hips * _since(m, f, 3, w)
	pose.chest = pose.chest * _since(m, f, 7, w)
	pose.head = pose.head * _since(m, f, 11, w)


static func _since(mean: PackedFloat32Array, now: PackedFloat32Array, at: int, w: float) -> Basis:
	return SoldierPose.mix(Basis.IDENTITY, MoveTrack.turn(mean, at).transposed() * MoveTrack.turn(now, at), w)


## Unarmed, sitting, crouching or at work: everything as recorded, with the feet where they stand.
func _whole(pose: SoldierPose, f: PackedFloat32Array, m: PackedFloat32Array, k: float, w: float) -> void:
	var library := MoveLibrary.shared()
	var pelvis: Vector3 = _bone.pelvis
	var floor_ankle: float = _bone.foot_r.y
	var planted := _base.clip.planted
	var feet: Array[Vector3] = []
	for s in 2:
		var at := MoveTrack.place(f, 15 + s * 27)
		var mean := MoveTrack.place(m, 15 + s * 3)
		if planted:
			# Where he first stood is where he stands: one movement after another, the boots do not creep.
			if _stance.size() <= s:
				_stance.append(mean)
			at = _stance[s] + (at - mean)
		feet.append(Vector3(at.x * k, floor_ankle + (at.y - library.ankle) * k, at.z * k))
	var hips := MoveTrack.place(f, 0)
	if planted:
		var shift := (_stance[0] + _stance[1] - MoveTrack.place(m, 15) - MoveTrack.place(m, 18)) * 0.5
		hips += Vector3(shift.x, 0.0, shift.z)
	var target := Vector3(hips.x * k, _hips_height(f, k), pelvis.z + hips.z * k)
	pose.hips_at = pose.hips_at.lerp(target, w)
	pose.hips = SoldierPose.mix(pose.hips, MoveTrack.turn(f, 3), w)
	pose.chest = SoldierPose.mix(pose.chest, MoveTrack.turn(f, 7), w)
	pose.head = SoldierPose.mix(pose.head, MoveTrack.turn(f, 11), w)
	for s in 2:
		var row := 15 + s * 27
		pose.feet[s] = pose.feet[s].lerp(feet[s], w)
		pose.knees[s] = pose.knees[s].lerp(MoveTrack.place(f, row + 3), w)
		pose.foot_turns[s] = SoldierPose.mix(pose.foot_turns[s], MoveTrack.turn(f, row + 6), w)
		pose.toes[s] = lerpf(pose.toes[s], f[row + 10], w)


## Seat against the wall, shoulders back, chin level.
func _lean(pose: SoldierPose, w: float) -> void:
	pose.hips_at += Vector3(0.0, -0.035, 0.15) * w
	pose.chest = Basis(Vector3.RIGHT, 0.14 * w) * pose.chest
	pose.head = Basis(Vector3.RIGHT, 0.02 * w) * pose.head


## The recorded hips' height, on this body's legs.
func _hips_height(f: PackedFloat32Array, k: float) -> float:
	return _bone.foot_r.y + (f[1] - MoveLibrary.shared().ankle) * k + _bone.pelvis.y - _bone.thigh_r.y


## Head, and a little of the chest, turn to whatever is looked at; the eyes do the rest.
func _look(pose: SoldierPose) -> void:
	var want := Vector2.ZERO
	var eyes := Vector2.ZERO
	if look != Vector3.INF and space and space.is_inside_tree():
		var from: Vector3 = pose.hips_at + Vector3.UP * (_bone.Head.y - _bone.pelvis.y)
		var way := (space.global_transform.affine_inverse() * look - from).normalized()
		var now := pose.head * Vector3.FORWARD
		want.x = wrapf(atan2(-way.x, -way.z) - atan2(-now.x, -now.z), -PI, PI)
		want.y = asin(clampf(way.y, -1.0, 1.0)) - asin(clampf(now.y, -1.0, 1.0))
		# Too far round to look at without turning: leave it.
		if absf(want.x) > 2.4:
			want = Vector2.ZERO
		eyes = want
		want = Vector2(clampf(want.x, -MOST_TURN, MOST_TURN), clampf(want.y, -MOST_TIP, MOST_TIP))
	_gaze = Vector2(eyes.x - want.x * 0.9, eyes.y - want.y * 0.9)
	arms.turned = arms.turned.lerp(want, 0.12)
	var turn := arms.turned
	if turn.length_squared() < 0.0001:
		return
	pose.chest = Basis(Vector3.UP, turn.x * 0.22) * pose.chest
	pose.head = Basis(Vector3.UP, turn.x * 0.9) * pose.head * Basis(Vector3.RIGHT, turn.y)


## Which arms the recording has this moment. Somebody with a gun lets go of it with the left hand only
## while the recorded hand is doing something: a hand hanging at the side would look lost.
func _arm_wishes(still: bool) -> void:
	var free := 0.0 if armed else (1.0 if still else 0.0)
	var talking := _top_wanted and still and HANDY.has(_top.name) and _hand_height(_top.frame) > RAISED
	arms.want[0] = free
	arms.want[1] = maxf(free, 1.0 if talking else 0.0)


## How high the recorded left hand is, in metres above (or below) its shoulder.
static func _hand_height(f: PackedFloat32Array) -> float:
	return MoveTrack.turn(f, 57).x.y * 0.28 + MoveTrack.turn(f, 61).x.y * 0.26
