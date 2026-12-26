extends RefCounted
## Everything that moves the gun a little on top of its pose: recoil kick, mouse sway, breathing,
## the step bob, leaning into a strafe, and jumps and landings. All much smaller when aimed.

const Spring := preload("res://weapons/viewmodel/spring.gd")

## Added to the gun's position (metres) and to its pitch, yaw and roll (degrees).
var move := Vector3.ZERO
var turn := Vector3.ZERO
## The shot kick: how far back, and a turn about the sight or grip.
var kick_back: float = 0.0
var kick_turn := Vector3.ZERO

# Kick springs return without overshoot and are over in about 90 ms.
var _back := Spring.new(55.0, 1.0)
var _flip := Spring.new(48.0, 0.85)
var _sway := Spring.new(13.0, 0.68)
var _jolt := Spring.new(15.0, 0.5)
var _air := Spring.new(11.0, 0.8)
var _lean := Spring.new(10.0, 0.75)
var _pace: float = 0.0
var _clock: float = 0.0
var _rng := RandomNumberGenerator.new()


func kick(aim: float) -> void:
	# A push of rate * e * peak reaches "peak" on a spring that does not overshoot.
	var back := lerpf(0.027, 0.019, aim)
	_back.push(Vector3(back * 55.0 * 2.72, 0.0, 0.0))
	var up := lerpf(2.6, 0.28, aim)
	var side := _rng.randf_range(-0.8, 0.8) * (1.0 - aim)
	var roll := _rng.randf_range(1.2, 3.2) * (1.0 if _rng.randf() < 0.5 else -1.0) * lerpf(1.0, 0.45, aim)
	_flip.push(Vector3(up, side, roll) * 48.0 * 2.4)


func land(speed: float) -> void:
	_jolt.push(Vector3(-clampf(speed * 0.17, 0.3, 1.5), 0.0, 0.0))


func jump() -> void:
	_jolt.push(Vector3(-0.38, 0.0, 0.0))


func clear() -> void:
	for spring: Spring in [_back, _flip, _sway, _jolt, _air, _lean]:
		spring.clear()


func update(delta: float, player: Player) -> void:
	_clock += delta
	var aim := smoothstep(0.0, 1.0, player.aim)
	var loose := lerpf(1.0, 0.12, aim)
	kick_back = _back.update(delta).x
	kick_turn = _flip.update(delta)

	# Sway: the gun trails behind the mouse, then catches up with a little overshoot.
	var rate := player.look_delta / maxf(delta, 0.001)
	var trail := Vector3(clampf(rate.x * 0.022, -5.5, 5.5), clampf(-rate.y * 0.02, -4.0, 4.0), 0.0)
	var sway := _sway.update(delta, trail)
	turn = Vector3(sway.y, sway.x, sway.x * 0.7) * loose
	move = Vector3(-sway.x * 0.0022, -sway.y * 0.0018, 0.0) * loose

	# Breathing.
	var breath := lerpf(1.0, 0.07, aim)
	turn += Vector3(sin(_clock * 1.7) * 0.35, sin(_clock * 0.85 + 1.0) * 0.28, 0.0) * breath
	move.y += sin(_clock * 1.7 - 0.6) * 0.0018 * breath

	_bob(delta, player, aim)

	# Leaning against sideways movement, and settling back when walking forward.
	var local := Basis(Vector3.UP, deg_to_rad(player.yaw)).inverse() * player.velocity
	var lean := _lean.update(delta, Vector3(local.x, 0.0, local.z) / Player.WALK_SPEED)
	turn.z -= lean.x * 3.2 * loose
	move.x -= lean.x * 0.005 * loose
	move.z -= clampf(lean.z, -1.0, 1.0) * 0.007 * loose

	# Crouching pulls the gun in and cants it.
	var low := smoothstep(0.0, 1.0, player.crouch) * (1.0 - aim)
	move += Vector3(-0.014, 0.01, 0.006) * low
	turn.z += 5.0 * low

	# In the air the gun floats; on landing it drops and bounces back.
	var fall := 0.0 if player.on_ground or player.mantling else clampf(player.velocity.y / 5.0, -1.2, 1.2)
	var air := _air.update(delta, Vector3(-fall * 0.022, fall * 2.5, 0.0))
	var jolt := _jolt.update(delta).x
	var soft := lerpf(1.0, 0.2, aim)
	move.y += (air.x + jolt) * soft
	turn.x += (air.y + jolt * 70.0) * soft


## A figure of eight, two steps wide, in time with the footsteps.
func _bob(delta: float, player: Player, aim: float) -> void:
	var speed := Vector2(player.velocity.x, player.velocity.z).length() if player.on_ground else 0.0
	_pace = lerpf(_pace, minf(speed / Player.WALK_SPEED, 1.45), 1.0 - exp(-9.0 * delta))
	var run := smoothstep(0.0, 1.0, 1.0 - player.gun_ready)
	var amount := _pace * lerpf(1.0, 0.1, aim) * Settings.num(&"view_bob")
	var side := sin(player.stride * PI)
	var up := -cos((player.stride - 0.12) * TAU)
	move.x += side * amount * lerpf(0.0085, 0.024, run)
	move.y += up * amount * lerpf(0.0055, 0.012, run)
	turn.x += up * amount * lerpf(-0.45, -2.4, run)
	turn.y += side * amount * lerpf(0.7, 6.0, run)
	turn.z += side * amount * lerpf(1.2, 4.5, run)
