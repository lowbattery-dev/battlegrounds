extends RefCounted
## The knife and the grenade. Their left-hand keys are places in front of the eye, because the
## gun is put aside while they happen.

const Hands := preload("res://weapons/viewmodel/hands.gd")
const Action := preload("res://weapons/viewmodel/action.gd")

const E := Action.Ease
const L := Action.LEFT
const S := Hands.Shape
const THROW_SECONDS := 0.5
## Where the grenade waits while it cooks.
const READY := Vector3(-0.105, -0.062, -0.33)


## Put the shape's touching point at "point", however the hand is turned.
static func _touch(a: Action, time: float, point: Vector3, shape: int, turn: Vector3, ease_in: int = E.SMOOTH) -> void:
	a.hand(L, time, point + Action.basis_of(turn) * Hands.WRISTS[shape], shape, turn, ease_in)


## A thrust from the left, landing at Player.MELEE_LANDS.
static func melee() -> Action:
	var a := Action.new()
	var lands := Player.MELEE_LANDS
	a.view_hands = true
	a.length = Player.MELEE_SECONDS
	_touch(a, 0.0, Vector3(-0.24, -0.2, -0.3), S.FIST, Vector3(10, -30, -30))
	_touch(a, lands * 0.5, Vector3(-0.19, -0.055, -0.33), S.FIST, Vector3(16, -48, -40), E.OUT)
	_touch(a, lands, Vector3(-0.012, -0.036, -0.45), S.FIST, Vector3(14, -30, -72), E.IN)
	_touch(a, lands + 0.09, Vector3(0.05, -0.058, -0.43), S.FIST, Vector3(6, -48, -86), E.OUT)
	_touch(a, 0.44, Vector3(-0.11, -0.13, -0.34), S.FIST, Vector3(0, -30, -50))
	_touch(a, a.length, Vector3(-0.27, -0.3, -0.25), S.FIST, Vector3(-20, -20, -20))
	a.gun(0.0, Vector3.ZERO, Vector3.ZERO)
	a.gun(lands + 0.05, Vector3(0.085, -0.085, 0.05), Vector3(-24, -20, -34))
	a.gun(0.45, Vector3(0.08, -0.08, 0.045), Vector3(-22, -18, -30))
	a.gun(a.length, Vector3.ZERO, Vector3.ZERO)
	return a


## A ballistic knife does its own stabbing.
static func stab() -> Action:
	var a := Action.new()
	var lands := Player.MELEE_LANDS
	a.length = Player.MELEE_SECONDS
	a.gun(0.0, Vector3.ZERO, Vector3.ZERO)
	a.gun(lands * 0.45, Vector3(0.015, 0.012, 0.07), Vector3(2, -8, 8), E.OUT)
	a.gun(lands, Vector3(-0.11, 0.04, -0.17), Vector3(4, 8, -34), E.IN)
	a.gun(lands + 0.09, Vector3(-0.135, 0.028, -0.155), Vector3(1, 12, -40), E.OUT)
	a.gun(0.45, Vector3(-0.02, -0.012, 0.03), Vector3(-3, 0, -6))
	a.gun(a.length, Vector3.ZERO, Vector3.ZERO)
	return a


## The grenade comes up and the pin is pulled. Holds its last pose while it cooks.
static func cook() -> Action:
	var a := Action.new()
	a.view_hands = true
	a.length = 0.5
	_touch(a, 0.0, Vector3(-0.2, -0.3, -0.3), S.BELOW, Vector3(0, 0, 20))
	_touch(a, 0.18, Vector3(-0.07, -0.072, -0.36), S.BELOW, Vector3(0, -8, -6), E.OUT)
	_touch(a, 0.25, Vector3(-0.068, -0.07, -0.36), S.BELOW, Vector3(0, -8, -6))
	_touch(a, 0.3, Vector3(-0.092, -0.082, -0.355), S.BELOW, Vector3(0, -4, 6), E.OUT)
	_touch(a, 0.5, READY, S.BELOW, Vector3(6, 0, 0))
	a.gun(0.0, Vector3.ZERO, Vector3.ZERO)
	a.gun(0.24, Vector3(0.07, -0.085, 0.03), Vector3(-18, -15, -24), E.OUT)
	a.gun(0.5, Vector3(0.065, -0.08, 0.03), Vector3(-16, -14, -22))
	a.sound(0.02, &"reload_foley")
	return a


## Back, over and away, then the gun returns.
static func throw() -> Action:
	var a := Action.new()
	a.view_hands = true
	a.length = THROW_SECONDS
	_touch(a, 0.0, READY, S.BELOW, Vector3(6, 0, 0))
	# Back a little, over, and on down to the lower left: the forearm stays below the hand all the way.
	_touch(a, 0.06, Vector3(-0.17, -0.02, -0.34), S.BELOW, Vector3(30, 6, 22), E.OUT)
	_touch(a, 0.15, Vector3(-0.11, -0.02, -0.52), S.BELOW, Vector3(18, 16, 28), E.IN)
	_touch(a, 0.26, Vector3(-0.19, -0.14, -0.49), S.FLAT, Vector3(28, -20, -12), E.OUT)
	_touch(a, 0.36, Vector3(-0.29, -0.3, -0.42), S.FLAT, Vector3(14, -22, -12))
	_touch(a, THROW_SECONDS, Vector3(-0.3, -0.42, -0.32), S.FLAT, Vector3(0, -20, 0))
	a.gun(0.0, Vector3(0.065, -0.08, 0.03), Vector3(-16, -14, -22))
	a.gun(0.2, Vector3(0.08, -0.095, 0.03), Vector3(-20, -18, -26))
	a.gun(0.48, Vector3.ZERO, Vector3.ZERO, E.OVER)
	return a
