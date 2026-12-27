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


## Each group jumps in its own way, scaled by the gun's own kick.
func kick(aim: float, group: WeaponData.Group = WeaponData.Group.RIFLE, strength: float = 1.0) -> void:
	# Times: push back, muzzle rise, wobble sideways, roll, and lift of the whole gun.
	var back_share := 1.0
	var up_hip := 2.6
	var up_aimed := 0.28
	var side_share := 0.8
	var roll_share := 1.0
	var rise := 0.0
	match group:
		WeaponData.Group.SMG:
			back_share = 0.8
			up_hip = 2.0
			side_share = 1.7
			roll_share = 1.5
		WeaponData.Group.LMG:
			back_share = 1.15
			up_hip = 2.4
			side_share = 1.3
		WeaponData.Group.PISTOL:
			back_share = 0.85
			up_hip = 7.5
			up_aimed = 2.2
			roll_share = 0.6
		WeaponData.Group.SHOTGUN:
			back_share = 1.45
			up_hip = 4.6
			up_aimed = 0.8
			rise = 0.008
		WeaponData.Group.SNIPER:
			back_share = 1.4
			up_hip = 3.8
			up_aimed = 0.6
			roll_share = 0.6
			rise = 0.006
		WeaponData.Group.LAUNCHER:
			back_share = 2.0
			up_hip = 4.0
			up_aimed = 1.0
			rise = 0.012
		WeaponData.Group.SPECIAL:
			back_share = 0.7
			up_hip = 2.0
	# A push of rate * e * peak reaches "peak" on a spring that does not overshoot.
	# Never so far that it would jump there within one frame.
	var back := minf(lerpf(0.027, 0.019, aim) * back_share * strength, 0.052)
	_back.push(Vector3(back, rise * strength * (1.0 - aim * 0.8), 0.0) * 55.0 * 2.72)
	var up := lerpf(up_hip, up_aimed, aim)
	var side := _rng.randf_range(-side_share, side_share) * (1.0 - aim)
	var roll := _rng.randf_range(1.2, 3.2) * (1.0 if _rng.randf() < 0.5 else -1.0) * lerpf(1.0, 0.45, aim) * roll_share
	_flip.push(Vector3(up, side, roll) * strength * 48.0 * 2.4)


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
	var back := _back.update(delta)
	kick_back = back.x
	kick_turn = _flip.update(delta)

	# Sway: the gun trails behind the mouse, then catches up with a little overshoot.
	var rate := player.look_delta / maxf(delta, 0.001)
	var trail := Vector3(clampf(rate.x * 0.022, -5.5, 5.5), clampf(-rate.y * 0.02, -4.0, 4.0), 0.0)
	var sway := _sway.update(delta, trail)
	turn = Vector3(sway.y, sway.x, sway.x * 0.7) * loose
	move = Vector3(-sway.x * 0.0022, -sway.y * 0.0018, 0.0) * loose

	move.y += back.y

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
	# No steps in a slide: the gun only shakes with the ground.
	var speed := Vector2(player.velocity.x, player.velocity.z).length() if player.on_ground and not player.slide.on else 0.0
	if player.slide.on:
		var shake := player.slide.pace / maxf(player.slide.top, 0.1) * lerpf(1.0, 0.2, aim)
		move += Vector3(sin(_clock * 71.0) * 0.0012, sin(_clock * 97.0 + 2.0) * 0.0018, 0.0) * shake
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
