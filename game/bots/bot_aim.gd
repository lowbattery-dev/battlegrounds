class_name BotAim
extends RefCounted
## The hand on the mouse. The view turns with weight, settles with a little overshoot, trails a moving
## target, wanders around it, and pulls the kick back down only partly.

var bot: Bot
## Where the hand points, before the pull against recoil.
var yaw: float = 0.0
var pitch: float = 0.0
var _turn := Vector2.ZERO
var _wanted := Vector2.ZERO
var _wanted_speed := Vector2.ZERO
## 0 to 1: how much of the target's own movement the hand keeps up with.
var _follow: float = 0.0
## How they believe the target is moving.
var _seen_moving := Vector3.ZERO
var _pull := Vector2.ZERO
## Extra error from a new target or being hit, in metres, and where the hand has wandered to.
var _extra: float = 0.0
var _wander := Vector2.ZERO
var _wander_goal := Vector2.ZERO
var _wander_left: float = 0.0


func _init(owner: Bot) -> void:
	bot = owner


func reset() -> void:
	yaw = bot.yaw
	pitch = bot.pitch
	_turn = Vector2.ZERO
	_wanted = Vector2(yaw, pitch)
	_wanted_speed = Vector2.ZERO
	_pull = Vector2.ZERO
	_extra = 0.0
	_follow = 0.0


## Look towards a place, at an easy pace or as fast as they can.
func look_at(point: Vector3) -> void:
	_set_wanted(angles_to(point), 0.0)


func angles_to(point: Vector3) -> Vector2:
	var to := point - bot.eyes()
	return Vector2(rad_to_deg(atan2(-to.x, -to.z)), rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length())))


func look_way(new_yaw: float, new_pitch: float = 0.0) -> void:
	_set_wanted(Vector2(new_yaw, new_pitch), 0.0)


## A new target: the first swing is rough, more so the further they had to turn.
func acquire(point: Vector3) -> void:
	_seen_moving = Vector3.ZERO
	var to := angles_to(point)
	var swing := absf(wrapf(to.x - yaw, -180.0, 180.0)) + absf(to.y - pitch)
	_extra = bot.skill.first_error * clampf(0.5 + swing / 60.0, 0.5, 2.0)
	_wander_left = 0.0


func flinch(force: float) -> void:
	# Being shot at spoils the aim badly for a moment.
	_extra += bot.skill.first_error * 0.65 * force


## Keep on a target that is in sight. "point" is the body point wanted, "moving" how it moves.
func track(point: Vector3, moving: Vector3, delta: float) -> void:
	var far := bot.eyes().distance_to(point)
	var off := error_size(far, point, moving)
	_wander_left -= delta
	if _wander_left <= 0.0:
		_wander_left = bot.rng.randf_range(0.14, 0.32)
		var angle := bot.rng.randf() * TAU
		_wander_goal = Vector2(cos(angle), sin(angle) * 0.8) * sqrt(bot.rng.randf()) * 1.6
	_wander = _wander.lerp(_wander_goal, 1.0 - exp(-delta * 12.0))
	_extra *= exp(-delta * 1.1 / bot.skill.settle)
	# The eye is a moment behind a change of direction, not behind a steady walk.
	_seen_moving = _seen_moving.lerp(moving, 1.0 - exp(-delta / maxf(bot.skill.lag, 0.01)))
	var spot := point + (_seen_moving - moving) * bot.skill.lag
	var side := (spot - bot.eyes()).cross(Vector3.UP).normalized()
	spot += side * _wander.x * off + Vector3.UP * _wander.y * off * 0.7
	_set_wanted(angles_to(spot), clampf(1.0 - bot.skill.lag, 0.8, 1.0), delta)


## How far off the hand is likely to be, in metres at the target.
func error_size(far: float, point: Vector3, moving: Vector3) -> float:
	var way := (point - bot.eyes()).normalized()
	var sideways := (moving - way * moving.dot(way)).length()
	var own := Vector2(bot.velocity.x, bot.velocity.z).length()
	var size := bot.skill.error * (1.0 + sideways * 0.09) * (1.0 + own * 0.07)
	# Close up, a body fills the view and the error shrinks with it.
	size *= clampf(far / 18.0, 0.2, 1.0) * (1.0 + maxf(far - 22.0, 0.0) / 18.0)
	size *= lerpf(1.25, 1.0, bot.aim)
	return size + _extra * clampf(far / 18.0, 0.25, 1.3)


## Degrees between where the gun points and a place.
func off_by(point: Vector3) -> float:
	var view := bot.view()
	return rad_to_deg((-view.basis.z).angle_to(point - view.origin))


func _set_wanted(to: Vector2, follow: float, delta: float = 0.0) -> void:
	if delta > 0.0:
		var change := Vector2(wrapf(to.x - _wanted.x, -180.0, 180.0), to.y - _wanted.y) / delta
		_wanted_speed = _wanted_speed.lerp(change.limit_length(120.0), 1.0 - exp(-delta * 30.0))
	else:
		_wanted_speed = Vector2.ZERO
	_wanted = to
	_follow = follow


## Once a tick: turn the view. "urgent" is for fights; otherwise the head moves at an easy pace.
func tick(delta: float, urgent: bool) -> void:
	var stiffness := bot.skill.turn_stiffness * (1.0 if urgent else 0.6)
	var top := bot.skill.turn_speed * (1.0 if urgent else 0.55)
	var error := Vector2(wrapf(_wanted.x - yaw, -180.0, 180.0), _wanted.y - pitch)
	var push := error * stiffness * stiffness - (_turn - _wanted_speed * _follow) * 2.0 * 0.76 * stiffness
	_turn = (_turn + push * delta).limit_length(top)
	yaw = wrapf(yaw + _turn.x * delta, -180.0, 180.0)
	pitch = clampf(pitch + _turn.y * delta, -80.0, 80.0)
	# The kick is pulled against after it is felt.
	var kick := bot.recoil.angle * bot.skill.recoil_control
	_pull = _pull.lerp(kick, 1.0 - exp(-delta * (14.0 + bot.skill.grade * 12.0)))
	bot.yaw = wrapf(yaw + _pull.x, -180.0, 180.0)
	bot.pitch = clampf(pitch - _pull.y, -85.0, 85.0)
