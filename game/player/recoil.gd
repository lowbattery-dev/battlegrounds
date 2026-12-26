class_name Recoil
extends RefCounted
## Turns shots into camera movement.
## "climb" is the slow drift you learn to pull against. "punch" is the jolt that springs back.

const PUNCH_STIFFNESS := 1600.0
const PUNCH_DAMPING := 56.0
## A push of 1 moves this spring 1/87 at its furthest, about 28 ms later. Times 87 makes
## "punch" in the weapon file read as degrees.
const PUNCH_GAIN := 87.0
const CLIMB_FOLLOW := 32.0
const SETTLE_DELAY := 0.09

var climb := Vector2.ZERO
var punch := Vector3.ZERO  # x right, y up, z roll
var _climb_target := Vector2.ZERO
var _velocity := Vector3.ZERO
var _since_shot := 99.0
var _rng := RandomNumberGenerator.new()


func kick(data: WeaponData, shot: int, aim: float, crouched: bool) -> void:
	var strength := Settings.num(&"recoil") * lerpf(data.hip_recoil_multiplier, 1.0, aim)
	if crouched:
		strength *= data.crouch_recoil_multiplier
	var step := data.climb_step(shot)
	step.x += _rng.randf_range(-1.0, 1.0) * data.climb_random.x
	step.y += _rng.randf_range(-1.0, 1.0) * data.climb_random.y
	_climb_target += step * strength
	var jolt := Vector3(_rng.randf_range(-1.0, 1.0) * data.punch.x, data.punch.y, _rng.randf_range(-1.0, 1.0) * data.punch_roll)
	_velocity += jolt * strength * PUNCH_GAIN
	_since_shot = 0.0


func update(delta: float, settle_speed: float) -> void:
	_since_shot += delta
	# Small fixed steps keep the spring the same at any frame rate.
	var left := minf(delta, 0.1)
	while left > 0.0:
		var step := minf(left, 1.0 / 240.0)
		_velocity += (-punch * PUNCH_STIFFNESS - _velocity * PUNCH_DAMPING) * step
		punch += _velocity * step
		left -= step
	climb = climb.lerp(_climb_target, 1.0 - exp(-CLIMB_FOLLOW * delta))
	if _since_shot > SETTLE_DELAY:
		var keep := exp(-settle_speed * delta)
		_climb_target *= keep
		climb *= keep


## The player pulled the mouse. Use it up against the drift first, so the aim
## does not dip below where they were aiming once the gun settles.
func absorb(look: Vector2) -> Vector2:
	var left := look
	if climb.y > 0.0 and look.y < 0.0:
		var used := minf(climb.y, -look.y)
		climb.y -= used
		_climb_target.y = maxf(_climb_target.y - used, 0.0)
		left.y += used
	if climb.x * look.x < 0.0:
		var used_x := minf(absf(climb.x), absf(look.x)) * signf(climb.x)
		climb.x -= used_x
		_climb_target.x = move_toward(_climb_target.x, 0.0, absf(used_x))
		left.x += used_x
	return left


func offset() -> Vector3:
	return Vector3(climb.x + punch.x, climb.y + punch.y, punch.z)


func clear() -> void:
	climb = Vector2.ZERO
	_climb_target = Vector2.ZERO
	punch = Vector3.ZERO
	_velocity = Vector3.ZERO
