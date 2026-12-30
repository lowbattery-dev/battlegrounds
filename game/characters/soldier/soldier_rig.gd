class_name SoldierRig
extends RefCounted
## The soldier's skeleton and the arithmetic that fits it to a pose: the spine shares out its bend,
## and arms and legs are solved as two bones reaching for a wrist or ankle.
## Every bone rests unturned, so a bone's turn is simply how far it has turned from standing.

const SIDES: Array[String] = ["r", "l"]
## Where elbows and knees point while standing at rest.
const ARM_POLE := Vector3(0.0, 0.0, 1.0)
const LEG_POLE := Vector3(0.0, 0.0, -1.0)
## The eyes, from the head joint.
const EYE := Vector3(0.0, 0.072, -0.115)

## The poses of movement are made for one build of body; this rig fits them to its own. Off for a pose
## already made for this body.
var as_standard := true
var skeleton := Skeleton3D.new()
## Each bone's turn and place in the body's space, filled in by solve_trunk() and solve_limbs().
var turns: Array[Basis] = []
var places := PackedVector3Array()
var rest := PackedVector3Array()
var parents := PackedInt32Array()
## How each hand frame lies on the resting body.
var hand_rest: Array[Basis] = [Basis.IDENTITY, Basis.IDENTITY]

var _ids := {}
## How much higher this body's hips and ankles stand than the standard build's.
var _stature := 0.0
var _ankle := 0.0
var _written: Array[Quaternion] = []
var _curled: Array[float] = [0.0, 0.0]
var _root := 0
var _pelvis := 0
var _spine: Array[int] = []
var _neck := 0
var _head := 0
var _clavicle: Array[int] = []
## The top of each upper arm, which swings with the arm but takes only half its roll, so the sleeve
## and the shoulder of the jacket do not wring.
var _shoulder: Array[int] = []
var _upper: Array[int] = []
var _lower: Array[int] = []
var _hand: Array[int] = []
var _thigh: Array[int] = []
var _calf: Array[int] = []
var _foot: Array[int] = []
var _ball: Array[int] = []
var _fingers: Array = [[], []]
## Each finger bone's turn closed round what the hand holds, by bone number.
var _closed: Array[Dictionary] = [{}, {}]
## The bones a pose moves. Fingers join them only while a hand opens.
var _moved := PackedInt32Array()
## For each limb bone, its resting frame turned inside out.
var _unrest: Array[Basis] = []


func _init(model: SoldierModel) -> void:
	rest = model.joints
	parents = model.parents
	hand_rest = [model.right_hand.orthonormalized(), model.left_hand.orthonormalized()]
	for i in model.bones.size():
		var bone := skeleton.add_bone(model.bones[i])
		_ids[model.bones[i]] = bone
		var parent := parents[i]
		var offset := rest[i] - (rest[parent] if parent >= 0 else Vector3.ZERO)
		if parent >= 0:
			skeleton.set_bone_parent(bone, parent)
		skeleton.set_bone_rest(bone, Transform3D(Basis.IDENTITY, offset))
		skeleton.set_bone_pose_position(bone, offset)
		turns.append(Basis.IDENTITY)
		_written.append(Quaternion.IDENTITY)
		places.append(rest[i])
	var thigh := rest[id("thigh_r")]
	var calf := rest[id("calf_r")]
	var foot := rest[id("foot_r")]
	_ankle = foot.y - 0.095
	_stature = foot.y + thigh.distance_to(calf) + calf.distance_to(foot) + rest[id("pelvis")].y - thigh.y - 0.968
	_root = id("root")
	_pelvis = id("pelvis")
	_spine = [id("spine_01"), id("spine_02"), id("spine_03")]
	_neck = id("neck_01")
	_head = id("Head")
	for side in SIDES:
		_clavicle.append(id("clavicle_" + side))
		_shoulder.append(id("shoulder_" + side))
		_upper.append(id("upperarm_" + side))
		_lower.append(id("lowerarm_" + side))
		_hand.append(id("hand_" + side))
		_thigh.append(id("thigh_" + side))
		_calf.append(id("calf_" + side))
		_foot.append(id("foot_" + side))
		_ball.append(id("ball_" + side))
	for s in 2:
		for finger: String in ["thumb_01_", "index_01_", "middle_01_", "ring_01_", "pinky_01_"]:
			if _ids.has(finger + SIDES[s]):
				_fingers[s].append(id(finger + SIDES[s]))
	_moved = PackedInt32Array([_pelvis, _spine[0], _spine[1], _spine[2], _neck, _head])
	_unrest.resize(rest.size())
	for s in 2:
		_moved.append_array(PackedInt32Array([_clavicle[s], _shoulder[s], _upper[s], _lower[s], _hand[s], _thigh[s], _calf[s], _foot[s], _ball[s]]))
		for limb: Array in [[_upper[s], _lower[s], _hand[s], ARM_POLE], [_thigh[s], _calf[s], _foot[s], LEG_POLE]]:
			_unrest[limb[0]] = _frame(rest[limb[1]] - rest[limb[0]], limb[3]).transposed()
			_unrest[limb[1]] = _frame(rest[limb[2]] - rest[limb[1]], limb[3]).transposed()


func id(bone: String) -> int:
	return _ids[bone]


## The skin that binds the meshes to these bones.
func skin() -> Skin:
	var made := Skin.new()
	for i in rest.size():
		made.add_bind(i, Transform3D(Basis.IDENTITY, -rest[i]))
	return made


func eye() -> Vector3:
	return places[_head] + turns[_head] * EYE


func shoulder(side: int) -> Vector3:
	return places[_upper[side]]


func _place(bone: int) -> void:
	var parent := parents[bone]
	places[bone] = places[parent] + turns[parent] * (rest[bone] - rest[parent])


## Hips, spine, neck and head. Do this first: the gun is placed from where they end up.
func solve_trunk(pose: SoldierPose) -> void:
	turns[_root] = Basis.IDENTITY
	places[_root] = Vector3.ZERO
	turns[_pelvis] = pose.hips
	places[_pelvis] = pose.hips_at
	if as_standard:
		# Upright it counts in full, lying down not at all.
		places[_pelvis].y += _stature * smoothstep(0.2, 0.6, pose.hips_at.y)
	var from := pose.hips.get_rotation_quaternion()
	var to := pose.chest.get_rotation_quaternion()
	turns[_spine[0]] = Basis(from.slerp(to, 0.3))
	turns[_spine[1]] = Basis(from.slerp(to, 0.65))
	turns[_spine[2]] = pose.chest
	turns[_neck] = Basis(to.slerp(pose.head.get_rotation_quaternion(), 0.45))
	turns[_head] = pose.head
	for bone in [_spine[0], _spine[1], _spine[2], _neck, _head]:
		_place(bone)
	for s in 2:
		turns[_clavicle[s]] = pose.chest
		_place(_clavicle[s])
		_place(_upper[s])


## Arms to the wrists, legs to the ankles, then fingers. Writes the whole pose to the skeleton.
func solve_limbs(pose: SoldierPose) -> void:
	for s in 2:
		_solve_arm(s, pose)
		_solve_leg(s, pose)
	for bone in _moved:
		_write(bone)
	skeleton.set_bone_pose_position(_pelvis, places[_pelvis])


## Many bones have not moved since last time.
func _write(bone: int) -> void:
	var turn := (turns[parents[bone]].transposed() * turns[bone]).get_rotation_quaternion()
	if not turn.is_equal_approx(_written[bone]):
		_written[bone] = turn
		skeleton.set_bone_pose_rotation(bone, turn)


func _solve_arm(s: int, pose: SoldierPose) -> void:
	var clavicle := _clavicle[s]
	var upper := _upper[s]
	var target := pose.hands[s].origin
	# The shoulder girdle rises for a hand held high and comes forward for one far out in front.
	var sign := 1.0 if s == 0 else -1.0
	var to := turns[clavicle].transposed() * (target - places[upper])
	var rise := clampf((to.y + 0.22) / 0.5, 0.0, 1.0) * 0.32
	var out := clampf((-to.z - 0.15) / 0.35, 0.0, 1.0) * 0.22
	turns[clavicle] = turns[clavicle] * Basis(Vector3.BACK, rise * sign) * Basis(Vector3.UP, out * sign)
	_place(upper)
	var a := rest[_lower[s]].distance_to(rest[upper])
	var b := rest[_hand[s]].distance_to(rest[_lower[s]])
	# The shoulder reaches forward for what the arm alone cannot.
	var short := clampf((places[upper].distance_to(target) - (a + b) * 0.86) / 0.14, 0.0, 1.0)
	if short > 0.0:
		var now := places[upper] - places[clavicle]
		var want := target - places[clavicle]
		var axis := now.cross(want)
		if axis.length_squared() > 0.000001:
			turns[clavicle] = Basis(axis.normalized(), minf(now.angle_to(want), 0.5) * short) * turns[clavicle]
			_place(upper)
	_two_bones(upper, _lower[s], _hand[s], target, pose.elbows[s])
	settle_shoulder(s)
	var hand := _hand[s]
	turns[hand] = (pose.hands[s].basis * hand_rest[s].transposed()).orthonormalized()
	# The forearm turns with the wrist, or the glove would twist off the sleeve.
	var lower := _lower[s]
	var axis := (places[hand] - places[lower]).normalized()
	var mine := (turns[lower] * hand_rest[s].y).slide(axis)
	var theirs := (turns[hand] * hand_rest[s].y).slide(axis)
	if mine.length_squared() > 0.0001 and theirs.length_squared() > 0.0001:
		turns[lower] = Basis(axis, mine.signed_angle_to(theirs, axis) * 0.65) * turns[lower]
	var curl := deg_to_rad(pose.open_hands[s])
	# A closed hand stays as it closed on the gun: the fingers just ride on it, with nothing to write.
	if curl == _curled[s]:
		return
	_curled[s] = curl
	var across := hand_rest[s].x.normalized()
	for i in _fingers[s].size():
		var finger: int = _fingers[s][i]
		var closed: Quaternion = _closed[s].get(finger, Quaternion.IDENTITY)
		skeleton.set_bone_pose_rotation(finger, Quaternion(across, curl * (0.6 if i == 0 else 1.0)) * closed)


## Close one hand's fingers: bone names to their turns, as SoldierGrip works them out.
func grip(side: int, turns_of: Dictionary) -> void:
	_closed[side].clear()
	_curled[side] = 0.0
	for bone: String in turns_of:
		var i := id(bone)
		_closed[side][i] = turns_of[bone]
		skeleton.set_bone_pose_rotation(i, turns_of[bone])


## Half way between an arm that only swung out from the chest and one that rolled as well.
func settle_shoulder(s: int) -> void:
	var clavicle := _clavicle[s]
	var along := rest[_lower[s]] - rest[_upper[s]]
	var swung := Basis(Quaternion((turns[clavicle] * along).normalized(), (turns[_upper[s]] * along).normalized())) * turns[clavicle]
	var bone := _shoulder[s]
	turns[bone] = Basis(swung.get_rotation_quaternion().slerp(turns[_upper[s]].get_rotation_quaternion(), 0.5))
	places[bone] = places[_upper[s]]


func _solve_leg(s: int, pose: SoldierPose) -> void:
	_place(_thigh[s])
	var ankle := pose.feet[s] + Vector3(0.0, _ankle if as_standard else 0.0, 0.0)
	_two_bones(_thigh[s], _calf[s], _foot[s], ankle, pose.knees[s])
	turns[_foot[s]] = pose.foot_turns[s]
	_place(_ball[s])
	turns[_ball[s]] = pose.foot_turns[s] * Basis(Vector3.RIGHT, deg_to_rad(pose.toes[s]))


func _two_bones(upper: int, lower: int, end: int, target: Vector3, pole: Vector3) -> void:
	var first := rest[lower] - rest[upper]
	var second := rest[end] - rest[lower]
	var a := first.length()
	var b := second.length()
	var start := places[upper]
	var line := target - start
	var far := clampf(line.length(), absf(a - b) + 0.01, a + b - 0.004)
	var way := line.normalized()
	var side := pole.slide(way)
	if side.length_squared() < 0.0001:
		side = Vector3.RIGHT.slide(way)
	side = side.normalized()
	var cosine := clampf((a * a + far * far - b * b) / (2.0 * a * far), -1.0, 1.0)
	var joint := start + way * a * cosine + side * a * sqrt(1.0 - cosine * cosine)
	var tip := start + way * far
	turns[upper] = _frame(joint - start, side) * _unrest[upper]
	places[lower] = joint
	turns[lower] = _frame(tip - joint, side) * _unrest[lower]
	places[end] = tip


func _frame(along: Vector3, pole: Vector3) -> Basis:
	var x := along.normalized()
	var y := pole.slide(x)
	if y.length_squared() < 0.000001:
		y = Vector3.UP.slide(x)
	y = y.normalized()
	return Basis(x, y, x.cross(y))


## Forget what was last written, after something else has posed the skeleton.
func forget() -> void:
	_written.fill(Quaternion(0.0, 0.0, 0.0, 0.0))


## The body-space placing of a bone after solving.
func bone_place(bone: int) -> Transform3D:
	return Transform3D(turns[bone], places[bone])
