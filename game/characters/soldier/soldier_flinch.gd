class_name SoldierFlinch
extends RefCounted
## What a bullet does to a living body. The part that was hit is knocked away along the bullet in the very next
## frame, is held there for a twentieth of a second and comes back over a quarter of a second. Hits that follow
## each other add up to a stagger: the knees give, the trunk is driven back and the gun is off its line.

## Seconds held hard, and seconds to come back.
const HOLD := 0.05
const BACK := 0.26
const MOST := 4
## How much of a stagger one rifle round adds, and how fast it wears off.
const STAGGER_EACH := 0.34
const STAGGER_FADES := 1.7

var _age := PackedFloat32Array()
var _force := PackedFloat32Array()
var _side := PackedFloat32Array()
var _height := PackedFloat32Array()
var _way := PackedVector3Array()
var _zone: Array[StringName] = []
var _next := 0
var _count := -1
var _stagger := 0.0
## Whether any hit is still being felt: with none there is nothing to work out.
var _busy := false
var _stagger_way := Vector3.BACK
## This moment's knock: of the trunk, the head, the hips and each hand.
var _chest := Vector3.ZERO
var _head := Vector3.ZERO
var _hips := Vector3.ZERO
var _lean := 0.0
var _hands: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]


func _init() -> void:
	_age.resize(MOST)
	_force.resize(MOST)
	_side.resize(MOST)
	_height.resize(MOST)
	_way.resize(MOST)
	_zone.resize(MOST)
	reset()


func reset() -> void:
	_age.fill(HOLD + BACK)
	_count = -1
	_stagger = 0.0
	_busy = false
	_chest = Vector3.ZERO
	_head = Vector3.ZERO
	_hips = Vector3.ZERO
	_lean = 0.0
	_hands.fill(Vector3.ZERO)


## True if the body has been hit since it was last posed, so that it is posed at once.
func waiting(state: BodyState) -> bool:
	return _count >= 0 and state.hurts > _count


## Notice new hits and work out where everything is knocked to at this moment.
func tick(state: BodyState, delta: float) -> void:
	if not _busy and not waiting(state):
		_count = state.hurts
		return
	for i in MOST:
		_age[i] += delta
	_stagger = maxf(_stagger - STAGGER_FADES * delta * maxf(_stagger, 0.35), 0.0)
	if _count >= 0 and state.hurts > _count:
		_take(state, state.hurts - _count)
	_count = state.hurts
	_chest = Vector3.ZERO
	_head = Vector3.ZERO
	_hips = Vector3.ZERO
	_lean = 0.0
	_hands.fill(Vector3.ZERO)
	_busy = _stagger > 0.0
	for i in MOST:
		_busy = _busy or _age[i] < HOLD + BACK
		var share := _share(_age[i])
		if share != 0.0:
			_add(i, share * _force[i])
	# The stagger: knees give and the trunk is driven the way the bullets go.
	if _stagger > 0.0:
		_hips += _stagger_way * 0.09 * _stagger + Vector3(0.0, -0.075 * _stagger, 0.0)
		_chest.x += _stagger_way.z * 0.17 * _stagger
		_chest.z -= _stagger_way.x * 0.14 * _stagger


## How much of a hit is left this long after it: nearly all at once, held, then eased back past the middle.
func _share(age: float) -> float:
	if age >= HOLD + BACK:
		return 0.0
	if age < HOLD:
		return lerpf(0.75, 1.0, age / HOLD)
	var back := (age - HOLD) / BACK
	return 1.0 - smoothstep(0.0, 0.8, back) - 0.12 * sin(PI * clampf((back - 0.55) / 0.45, 0.0, 1.0))


func _take(state: BodyState, many: int) -> void:
	var turn := Basis(Vector3.UP, -deg_to_rad(state.yaw))
	var way := turn * state.hit_way
	way.y = 0.0
	way = way.normalized() if way.length_squared() > 0.01 else Vector3.BACK
	var at := turn * (state.hit_at - state.at)
	_way[_next] = way
	_zone[_next] = state.hit_zone
	# Several pellets in one moment hit harder than one.
	_force[_next] = clampf(0.55 + 0.55 * state.hit_force + 0.18 * (mini(many, 6) - 1), 0.75, 1.8)
	# A hit dead in the middle still turns them one way or the other: a knock straight back cannot be seen from in front.
	var side := clampf(at.x / 0.16, -1.0, 1.0) if state.hit_at != Vector3.ZERO else 0.0
	if absf(side) < 0.6:
		side = (0.6 + 0.3 * randf()) * (signf(side) if absf(side) > 0.25 else (1.0 if randf() < 0.5 else -1.0))
	_side[_next] = side
	_height[_next] = at.y if state.hit_at != Vector3.ZERO else 1.2
	_age[_next] = 0.0
	_next = (_next + 1) % MOST
	_stagger = minf(_stagger + STAGGER_EACH * clampf(state.hit_force, 0.5, 1.5) * mini(many, 3), 1.0)
	_stagger_way = way


## One hit's part in the knock. Turns are about x (tip back), y (twist) and z (lean aside).
func _add(i: int, much: float) -> void:
	var way := _way[i]
	var side := _side[i]
	# Which shoulder goes back: the one that was struck, or the far one for a shot from behind.
	var twist := -side * (1.0 if way.z >= 0.0 else -1.0)
	match _zone[i]:
		&"head":
			_head += Vector3(way.z * 0.7, twist * 0.55, -way.x * 0.5 + side * 0.42) * much
			_chest += Vector3(way.z * 0.16, twist * 0.15, -way.x * 0.1) * much
			_hips += way * 0.04 * much + Vector3(-side * 0.02, -0.03, 0.0) * much
		&"chest":
			_chest += Vector3(way.z * 0.32, twist * 0.55, -way.x * 0.24 + side * 0.13) * much
			# The head is left behind and nods the other way.
			_head += Vector3(-way.z * 0.2, twist * 0.1, side * 0.2) * much
			_hips += way * 0.08 * much + Vector3(-side * 0.035, -0.055, 0.0) * much
		&"stomach":
			_chest += Vector3(-0.46, twist * 0.3, -way.x * 0.2 + side * 0.1) * much
			_head += Vector3(-0.18, 0.0, 0.0) * much
			_hips += way * 0.1 * much + Vector3(-side * 0.04, -0.1, 0.0) * much
		_:
			var right := side > 0.0
			if _height[i] < 0.9:
				# A leg buckles and the body drops to that side.
				_hips += Vector3((0.07 if right else -0.07) * much, -0.17 * much, way.z * 0.05 * much)
				_lean += (-0.16 if right else 0.16) * much
				_chest += Vector3(-0.14 * much, 0.0, (-0.14 if right else 0.14) * much)
			else:
				# An arm is flung back off the gun and takes the shoulder with it.
				_chest += Vector3(way.z * 0.08, twist * 0.45, -way.x * 0.15) * much
				_hands[0 if right else 1] += (way * 0.19 + Vector3(0.0, -0.08, 0.0)) * much


## Bend the trunk, before it is solved.
func bend(pose: SoldierPose) -> void:
	if _chest == Vector3.ZERO and _head == Vector3.ZERO and _hips == Vector3.ZERO:
		return
	var chest := Basis(Vector3.UP, _chest.y) * Basis(Vector3.RIGHT, _chest.x) * Basis(Vector3.BACK, _chest.z)
	var head := Basis(Vector3.UP, _head.y) * Basis(Vector3.RIGHT, _head.x) * Basis(Vector3.BACK, _head.z)
	pose.chest = chest * pose.chest
	pose.head = head * chest * pose.head
	pose.hips = Basis(Vector3.BACK, _lean) * Basis(Vector3.UP, _chest.y * 0.3) * pose.hips
	pose.hips_at += _hips


## Knock a struck arm's hand away, after the hands have been placed on the gun.
func knock(pose: SoldierPose) -> void:
	for i in 2:
		if _hands[i] != Vector3.ZERO:
			pose.hands[i].origin += _hands[i]
			pose.open_hands[i] += _hands[i].length() * 140.0
