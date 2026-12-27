class_name Recoil
extends RefCounted
## Turns shots into camera movement. Each shot throws the view at a random speed within the gun's
## limits. A steady pull slows it, then brings it back to where the player was aiming.
## Guns that fire faster than they can settle climb; slower ones bounce on the spot.

## Coming back is gentler than the kick, or the view would snap. A share of full speed.
const RETURN := 0.1
const FURTHEST := 12.0
const STEP := 1.0 / 480.0
const ROLL_SHARE := 0.35

## How far the view is off, in degrees: x right, y up.
var angle := Vector2.ZERO
var roll: float = 0.0
var _speed := Vector2.ZERO
var _center: float = 1500.0
var _left_over: float = 0.0
var _rng := RandomNumberGenerator.new()


## "share" is what is left of the kick, as when a bipod takes most of it.
func kick(data: WeaponData, share: float = 1.0) -> void:
	# Travel grows with the square of the speed, so this makes the slider read as distance.
	var strength := sqrt(Settings.num(&"recoil") * share)
	_center = data.center_speed
	_speed = Vector2(_rng.randf_range(data.kick_side.x, data.kick_side.y), _rng.randf_range(data.kick_up.x, data.kick_up.y)) * strength
	roll -= signf(_speed.x) * absf(_speed.x) / 60.0 * ROLL_SHARE


func update(delta: float) -> void:
	roll *= exp(-14.0 * delta)
	if angle == Vector2.ZERO and _speed == Vector2.ZERO:
		_left_over = 0.0
		return
	# Always the same small steps, so it feels the same at any frame rate.
	_left_over = minf(_left_over + delta, 0.25)
	while _left_over >= STEP:
		_left_over -= STEP
		var x := _pull(angle.x, _speed.x)
		var y := _pull(angle.y, _speed.y)
		angle = Vector2(x.x, y.x)
		_speed = Vector2(x.y, y.y)


## One small step along one direction. Returns the new angle and the new speed.
func _pull(at: float, speed: float) -> Vector2:
	if at == 0.0 and speed == 0.0:
		return Vector2.ZERO
	speed -= signf(at if at != 0.0 else speed) * _center * STEP
	var move := speed * STEP
	var returning := at != 0.0 and (at < 0.0) != (speed < 0.0)
	if returning:
		move *= RETURN
		if absf(move) >= absf(at):
			return Vector2.ZERO
	return Vector2(clampf(at + move, -FURTHEST, FURTHEST), speed)


## The player pulled the mouse. Use it up against the kick first, so the aim does not dip
## below where they were aiming once the gun settles.
func absorb(look: Vector2) -> Vector2:
	var left := look
	if angle.y > 0.0 and look.y < 0.0:
		var used := minf(angle.y, -look.y)
		angle.y -= used
		left.y += used
	if angle.x * look.x < 0.0:
		var used_x := minf(absf(angle.x), absf(look.x)) * signf(angle.x)
		angle.x -= used_x
		left.x += used_x
	return left


func clear() -> void:
	angle = Vector2.ZERO
	_speed = Vector2.ZERO
	roll = 0.0
