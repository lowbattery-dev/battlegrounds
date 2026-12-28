extends Object
## The knife on screen: how it is carried when it is the weapon in hand, its slashes and stab, and the
## quick slash made with a gun in hand, where the gun drops away and the blade crosses from the right.
## Poses are [position, pitch yaw roll in degrees] of the knife's handle in view space; the blade is -Z.

const Hands := preload("res://weapons/viewmodel/hands.gd")
const Action := preload("res://weapons/viewmodel/action.gd")
const E := Action.Ease
const S := Hands.Shape
const R := Action.RIGHT

## Held, running, put away, and added while sliding.
const HIP: Array[Vector3] = [Vector3(0.165, -0.125, -0.36), Vector3(34.0, 22.0, -12.0)]
const SPRINT: Array[Vector3] = [Vector3(0.17, -0.15, -0.33), Vector3(58.0, 8.0, -28.0)]
const LOW: Array[Vector3] = [Vector3(0.18, -0.42, -0.28), Vector3(-20.0, 20.0, 24.0)]
const SLIDE: Array[Vector3] = [Vector3(0.012, 0.0, 0.01), Vector3(2.0, 6.0, 16.0)]

## Seconds the blade is stopped by a body, and when in the slash that happens.
const HANG := 0.04
const HANG_AT := 0.105


## The right wrist round a handle that lies along the knife's own Z.
static func wrist() -> Vector3:
	return Hands.wrist(S.FIST, Vector3.ZERO, true)


## A pose of the knife as keys of the pose in hand.
static func _blade(a: Action, time: float, at: Vector3, turn: Vector3, ease_in: int = E.SMOOTH) -> void:
	a.gun(time, at - HIP[0], turn - HIP[1], ease_in)


## The right hand, holding the knife there in front of the eye.
static func _hand(a: Action, time: float, at: Vector3, turn: Vector3, ease_in: int = E.SMOOTH) -> void:
	a.hand(R, time, at + Action.basis_of(turn) * wrist(), S.FIST, turn, ease_in)


## With a gun in hand: the gun drops to the lower left in two frames, the blade crosses from the right,
## large and almost flat, and the gun is back when it is over.
static func quick() -> Action:
	var a := Action.new()
	a.view_hands = true
	a.length = Player.MELEE_SECONDS
	_hand(a, 0.0, Vector3(0.38, -0.2, -0.36), Vector3(12.0, 35.0, -15.0))
	_hand(a, 0.04, Vector3(0.31, -0.1, -0.42), Vector3(8.0, 66.0, -4.0), E.OUT)
	_hand(a, 0.095, Vector3(0.1, -0.095, -0.45), Vector3(4.0, 94.0, 4.0), E.IN)
	_hand(a, 0.13, Vector3(-0.1, -0.105, -0.44), Vector3(-2.0, 110.0, 8.0))
	_hand(a, 0.18, Vector3(-0.46, -0.2, -0.36), Vector3(-10.0, 128.0, 12.0), E.OUT)
	_hand(a, 0.36, Vector3(-0.3, -0.46, -0.3), Vector3(-20.0, 60.0, 0.0))
	_hand(a, a.length, Vector3(0.1, -0.42, -0.3), Vector3(-10.0, 20.0, 0.0))
	a.gun(0.0, Vector3.ZERO, Vector3.ZERO)
	a.gun(0.066, Vector3(-0.15, -0.17, 0.04), Vector3(-30.0, 28.0, 34.0), E.OUT)
	a.gun(0.42, Vector3(-0.14, -0.18, 0.04), Vector3(-28.0, 26.0, 32.0))
	a.gun(a.length, Vector3.ZERO, Vector3.ZERO, E.OVER)
	return a


## The knife in hand, left click: from one side and then from the other.
static func slash(from_right: bool) -> Action:
	var a := Action.new()
	a.length = Player.SLASH_SECONDS
	_blade(a, 0.0, HIP[0], HIP[1])
	if from_right:
		_blade(a, 0.05, Vector3(0.25, -0.06, -0.39), Vector3(12.0, 68.0, -6.0), E.OUT)
		_blade(a, 0.1, Vector3(0.02, -0.075, -0.45), Vector3(2.0, 100.0, 6.0), E.IN)
		_blade(a, 0.17, Vector3(-0.22, -0.13, -0.41), Vector3(-10.0, 124.0, 14.0), E.OUT)
		_blade(a, 0.27, Vector3(-0.12, -0.19, -0.38), Vector3(6.0, 80.0, 0.0))
	else:
		_blade(a, 0.05, Vector3(-0.17, -0.05, -0.4), Vector3(14.0, -48.0, 30.0), E.OUT)
		_blade(a, 0.1, Vector3(0.02, -0.075, -0.45), Vector3(2.0, -88.0, 10.0), E.IN)
		_blade(a, 0.17, Vector3(0.24, -0.14, -0.41), Vector3(-12.0, -118.0, -8.0), E.OUT)
		_blade(a, 0.27, Vector3(0.23, -0.16, -0.39), Vector3(10.0, -40.0, -10.0))
	_blade(a, a.length, HIP[0], HIP[1])
	return a


## Right click: drawn back and driven straight in, point first, the forearm coming up from below behind it.
static func stab() -> Action:
	var a := Action.new()
	a.length = Player.STAB_SECONDS
	_blade(a, 0.0, HIP[0], HIP[1])
	_blade(a, 0.17, Vector3(0.21, -0.11, -0.3), Vector3(16.0, 6.0, 14.0), E.OUT)
	_blade(a, Player.STAB_LANDS, Vector3(0.095, -0.12, -0.5), Vector3(15.0, 34.0, 4.0), E.IN)
	_blade(a, 0.46, Vector3(0.105, -0.125, -0.485), Vector3(14.0, 36.0, 4.0), E.OUT)
	_blade(a, 0.66, Vector3(0.14, -0.13, -0.4), Vector3(24.0, 18.0, -6.0))
	_blade(a, a.length, HIP[0], HIP[1])
	return a


## A short turn in the fingers as it comes out.
static func flourish() -> Action:
	var a := Action.new()
	a.length = 0.36
	a.gun(0.0, Vector3(0.0, -0.03, 0.0), Vector3(-30.0, 0.0, 170.0))
	a.gun(0.22, Vector3(0.0, 0.01, 0.0), Vector3(6.0, 0.0, -14.0), E.OUT)
	a.gun(a.length, Vector3.ZERO, Vector3.ZERO)
	return a
