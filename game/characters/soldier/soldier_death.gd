class_name SoldierDeath
extends RefCounted
## The moment between the shot and the fall. A standing body is thrown into a shape that shows where it
## was hit (staggered back, pitched forward, spun, doubled over, dropped) before it goes limp. A body
## already lying down has nowhere to fall, so its whole death is here: a jerk, then it slumps flat.

## Seconds the shape takes, and whether the body falls on its own afterwards.
var seconds := 0.24
var goes_limp := true

var _from: SoldierPose
var _to: SoldierPose


## way is which way the blow was going, in the body's space; kind is BodyState.hit_kind.
func _init(from: SoldierPose, way: Vector3, zone: StringName, blast: bool, lying: bool, kind: StringName = &"rifle") -> void:
	_from = from.copy()
	_to = from.copy()
	if lying:
		_slump(way)
		return
	var side := signf(way.x) if absf(way.x) > 0.2 else (1.0 if randf() < 0.5 else -1.0)
	if blast:
		seconds = 0.12
		# Thrown off the feet, chest open to the sky, both arms wide.
		_bend(randf_range(0.45, 0.75) * (1.0 if way.z >= 0.0 else -1.0), 0.45, side * randf_range(0.3, 0.9))
		_to.hips_at += Vector3(way.x * 0.12, -0.05, way.z * 0.16)
		_flail(0.35)
	elif kind == &"knife":
		# No blow to throw them: they sag off the blade, folding forward onto the knees.
		seconds = 0.55
		_bend(-randf_range(0.55, 0.8), -0.25, side * randf_range(0.15, 0.45))
		_to.hips_at += Vector3(side * 0.06, -0.45, -0.08)
		for i in 2:
			_hand(i, Vector3(randf_range(0.0, 0.1), -0.46, -0.16))
	elif kind == &"pistol" and zone != &"head":
		# A small round does not throw anybody: the legs give and they go down where they stand.
		seconds = 0.3
		_bend(randf_range(-0.3, 0.2), randf_range(-0.3, 0.4), side * randf_range(0.2, 0.6))
		_to.hips_at += Vector3(side * 0.06, -0.34, way.z * 0.05)
		_flail(-0.3)
	elif zone == &"head":
		# Straight down: the legs simply stop holding.
		seconds = 0.16
		_bend(way.z * 0.2 - 0.15, way.z * 0.8, side * 0.3)
		_to.hips_at += Vector3(side * 0.07, -0.32, -0.05)
		_flail(-0.25)
	elif zone == &"stomach":
		_bend(-0.75, -0.3, side * 0.25)
		_to.hips_at += Vector3(0.0, -0.2, 0.12)
		for i in 2:
			_hand(i, Vector3(0.06, -0.38, -0.2))
	elif absf(way.x) > absf(way.z):
		# From the side: spun round by the shoulder.
		_bend(randf_range(-0.2, 0.15), 0.1, side * 1.0)
		_to.hips = Basis(Vector3.UP, side * 0.45) * _to.hips
		_to.chest = Basis(Vector3.BACK, -side * 0.28) * _to.chest
		_to.hips_at += Vector3(side * 0.12, -0.12, 0.0)
		_flail(0.1)
	elif way.z > 0.0:
		# From the front: knocked back off the heels.
		_bend(randf_range(0.55, 0.8), 0.45, side * randf_range(0.15, 0.6))
		_to.hips_at += Vector3(side * 0.05, -0.14, 0.2)
		# The arms are thrown up and wide.
		_flail(randf_range(0.12, 0.34))
	else:
		_bend(-randf_range(0.45, 0.65), -0.35, side * 0.2)
		_to.hips_at += Vector3(0.0, -0.14, -0.14)
		_flail(-0.1)
	if zone == &"limb":
		# That side's knee gives first.
		_to.hips = Basis(Vector3.BACK, side * 0.22) * _to.hips
		_to.hips_at += Vector3(-side * 0.08, -0.14, 0.0)


func _bend(chest: float, head: float, twist: float) -> void:
	_to.chest = Basis(Vector3.UP, twist) * Basis(Vector3.RIGHT, chest) * _to.chest
	_to.head = Basis(Vector3.UP, twist * 1.2) * Basis(Vector3.RIGHT, chest + head) * _to.head


## Where a shoulder of the new shape is, near enough to hang a hand from.
func _shoulder(side: int) -> Vector3:
	return _to.hips_at + _to.chest * Vector3(0.2 if side == 0 else -0.2, 0.48, 0.0)


func _hand(side: int, from_shoulder: Vector3) -> void:
	var sign := 1.0 if side == 0 else -1.0
	var turn := _to.chest * Basis(Vector3.RIGHT, -0.9) * Basis(Vector3.BACK, sign * 1.3)
	_to.hands[side] = Transform3D(turn, _shoulder(side) + _to.chest * Vector3(from_shoulder.x * sign, from_shoulder.y, from_shoulder.z))
	_to.elbows[side] = _to.chest * Vector3(sign * 0.8, -0.3, 0.5)
	_to.open_hands[side] = 25.0


## The arms let go of everything, out and up by "high".
func _flail(high: float) -> void:
	for i in 2:
		_hand(i, Vector3(randf_range(0.2, 0.42), high + randf_range(-0.25, 0.12), randf_range(-0.25, 0.1)))


func _slump(way: Vector3) -> void:
	seconds = 0.6
	goes_limp = false
	var side := signf(way.x) if absf(way.x) > 0.2 else (1.0 if randf() < 0.5 else -1.0)
	var flat := Basis(Vector3.RIGHT, -PI / 2.0)
	var at := _to.hips_at
	_to.hips_at = Vector3(at.x + side * 0.08, 0.135, at.z)
	_to.hips = Basis(Vector3.UP, side * 0.1) * Basis(Vector3.BACK, side * 0.3) * flat
	_to.chest = Basis(Vector3.UP, -side * 0.18) * Basis(Vector3.BACK, side * 0.16) * flat
	# The head drops and rolls onto a cheek.
	_to.head = _to.chest * Basis(Vector3.UP, side * 1.15) * Basis(Vector3.RIGHT, 0.2)
	var chest_z := at.z - 0.45
	# One arm lies up past the head, the other back beside the hip.
	var spots := [Vector3(side * 0.34, 0.06, chest_z - 0.34), Vector3(-side * 0.42, 0.06, at.z - 0.08)]
	for n in 2:
		var i := n if side > 0.0 else 1 - n
		var sign := 1.0 if i == 0 else -1.0
		_to.hands[i] = Transform3D(Basis(Vector3.UP, -sign * (0.5 if n == 0 else 2.6)), spots[n])
		_to.elbows[i] = Vector3(sign, 0.15, 0.2 if n == 0 else -0.3)
		_to.open_hands[i] = 18.0
		# The leg on the same side as the raised arm draws up.
		var bent := n == 0
		_to.feet[i] = Vector3(sign * (0.36 if bent else 0.17), 0.13, at.z + (0.6 if bent else 0.87))
		_to.foot_turns[i] = Basis(Vector3.UP, -sign * 1.35) * Basis(Vector3.RIGHT, -1.45)
		_to.knees[i] = Vector3(sign, -0.15, -0.2) if bent else Vector3(sign * 0.4, -1.0, 0.0)
		_to.toes[i] = 0.0


## The pose this far along, 0 to 1. travelled is how far the body has slid on since, in its own space:
## the feet stay where they were put.
func pose(t: float, travelled: Vector3) -> SoldierPose:
	var out := _from.copy()
	# Hardest at the start: the blow must be seen in the very next frame.
	var eased := 1.0 - (1.0 - t) * (1.0 - t) if goes_limp else t * t
	out.blend_legs(_to, eased)
	if goes_limp:
		for i in 2:
			out.feet[i] = _from.feet[i] - travelled
	for i in 2:
		out.blend_hand(i, _to.hands[i], 1.0 - pow(1.0 - minf(t * 1.25, 1.0), 2.0))
		out.elbows[i] = _from.elbows[i].lerp(_to.elbows[i], eased)
		out.open_hands[i] = lerpf(_from.open_hands[i], _to.open_hands[i], eased)
	if not goes_limp:
		# The blow lifts the shoulders and head for an instant before they drop.
		var jerk := sin(PI * minf(t * 2.6, 1.0))
		out.chest = Basis(Vector3.RIGHT, 0.4 * jerk) * out.chest
		out.head = Basis(Vector3.RIGHT, 0.6 * jerk) * out.head
	return out
