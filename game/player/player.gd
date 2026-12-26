class_name Player
extends CharacterBody3D
## The person at the keyboard: moving, looking, and holding a weapon.
## The body moves 60 times a second. The camera moves every frame, so looking stays smooth.

signal footstep(surface: StringName, loudness: float)
signal landed(speed: float)
signal jumped

const WALK_SPEED := 4.8
const SPRINT_SPEED := 7.0
const CROUCH_SPEED := 2.3
const GROUND_ACCEL := 52.0
const GROUND_BRAKE := 44.0
const AIR_ACCEL := 11.0
const JUMP_SPEED := 5.4
const GRAVITY := 15.5
const SPRINT_SECONDS := 6.0
const SPRINT_RECOVERY := 0.8

const STAND_HEIGHT := 1.8
const CROUCH_HEIGHT := 1.2
const STAND_EYE := 1.62
const CROUCH_EYE := 1.02
const CROUCH_RATE := 5.5
const RADIUS := 0.34
const STEP_HEIGHT := 0.42
const MANTLE_MIN := 0.5
const MANTLE_MAX := 1.75
const MANTLE_REACH := 0.75

const STRIDE_WALK := 1.75
const STRIDE_SPRINT := 2.35

@export var weapon_data: WeaponData

@onready var shape: CollisionShape3D = $Shape
@onready var rig: Node3D = $Rig
@onready var camera: Camera3D = $Rig/Camera
@onready var weapon: Weapon = $Weapon
@onready var health: Health = $Health
@onready var viewmodel: Node3D = $Rig/Camera/Viewmodel

var recoil := Recoil.new()
## Where the player looks, in degrees, before recoil is added.
var yaw: float = 0.0
var pitch: float = 0.0
## 0 is from the hip, 1 is fully aimed.
var aim: float = 0.0
var crouch: float = 0.0
var sprinting: bool = false
## 0 while sprinting, 1 when the gun is up and can fire.
var gun_ready: float = 1.0
var on_ground: bool = true
var mantling: bool = false
## Grows by one for each step. The gun and head bob follow it, so they match the sound.
var stride: float = 0.0
## Mouse movement this frame in degrees, for gun sway.
var look_delta := Vector2.ZERO
## True while a menu is open. Letting go also clears click-to-aim and click-to-crouch.
var frozen: bool = false:
	set(value):
		frozen = value
		_aim_toggled = false
		_crouch_toggled = false

## Test runs drive the player through these instead of the keyboard.
var scripted: bool = false
var script_move := Vector2.ZERO
var script_buttons := {}

var _shape: CylinderShape3D
var _sprint_left: float = SPRINT_SECONDS
var _aim_toggled: bool = false
var _crouch_toggled: bool = false
var _prev_position := Vector3.ZERO
var _step_offset: float = 0.0
var _dip: float = 0.0
var _dip_velocity: float = 0.0
var _fall_speed: float = 0.0
var _air_time: float = 0.0
var _jump_buffer: float = 0.0
var _last_step: int = 0
var _mantle_from := Vector3.ZERO
var _mantle_to := Vector3.ZERO
var _mantle_time: float = 0.0
var _mantle_length: float = 0.0


func _ready() -> void:
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(47.0)
	floor_snap_length = STEP_HEIGHT
	_shape = CylinderShape3D.new()
	_shape.radius = RADIUS
	_shape.height = STAND_HEIGHT
	shape.shape = _shape
	shape.position.y = STAND_HEIGHT * 0.5
	rig.top_level = true
	weapon.data = weapon_data
	weapon.shooter = self
	weapon.get_muzzle_ray = func() -> Transform3D: return camera.global_transform
	weapon.refill()
	weapon.raise()
	for box in find_children("*", "Hitbox", true, false):
		weapon.ignore.append((box as Hitbox).get_rid())
	weapon.fired.connect(_on_fired)
	health.damaged.connect(_on_damaged)
	teleport(global_transform)
	Events.player_spawned.emit.call_deferred(self)


func teleport(to: Transform3D) -> void:
	global_position = to.origin
	velocity = Vector3.ZERO
	_prev_position = global_position
	yaw = rad_to_deg(to.basis.get_euler().y)
	pitch = 0.0
	recoil.clear()
	mantling = false
	_step_offset = 0.0


func _unhandled_input(event: InputEvent) -> void:
	if frozen or scripted:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# screen_relative keeps the mouse the same at any window size.
		var turn := (event as InputEventMouseMotion).screen_relative * 0.022 * Settings.num(&"mouse_sensitivity")
		turn *= lerpf(1.0, Settings.num(&"aim_sensitivity") * current_zoom(), aim)
		look(Vector2(turn.x, turn.y if Settings.on(&"invert_y") else -turn.y))


## Turn by this many degrees: x right, y up.
func look(degrees: Vector2) -> void:
	look_delta += degrees
	var rest := recoil.absorb(degrees)
	yaw = wrapf(yaw - rest.x, -180.0, 180.0)
	pitch = clampf(pitch + rest.y, -88.0, 88.0)


func pressed(action: StringName) -> bool:
	if scripted:
		return script_buttons.get(action, false)
	return not frozen and Input.is_action_pressed(action)


func just_pressed(action: StringName) -> bool:
	if scripted:
		if script_buttons.get(action, false) and not script_buttons.get("_" + action, false):
			script_buttons["_" + action] = true
			return true
		if not script_buttons.get(action, false):
			script_buttons.erase("_" + action)
		return false
	return not frozen and Input.is_action_just_pressed(action)


func current_zoom() -> float:
	return weapon.data.aim_zoom


# ---------------------------------------------------------------- 60 times a second

func _physics_process(delta: float) -> void:
	_prev_position = global_position
	var stick := script_move if scripted else (Vector2.ZERO if frozen else Input.get_vector(&"move_left", &"move_right", &"move_back", &"move_forward"))
	_tick_stance(delta, stick)
	if mantling:
		_tick_mantle(delta)
	else:
		_tick_movement(delta, stick)
	_tick_weapon(delta)


func _tick_stance(delta: float, stick: Vector2) -> void:
	var want_aim := pressed(&"aim")
	if not Settings.on(&"hold_to_aim") and not scripted:
		if just_pressed(&"aim"):
			_aim_toggled = not _aim_toggled
		want_aim = _aim_toggled
	var want_crouch := pressed(&"crouch")
	if not Settings.on(&"hold_to_crouch") and not scripted:
		if just_pressed(&"crouch"):
			_crouch_toggled = not _crouch_toggled
		want_crouch = _crouch_toggled

	var want_sprint := pressed(&"sprint") and stick.y > 0.5 and absf(stick.x) < 0.8 and not pressed(&"fire") and not want_aim
	if want_sprint and weapon.state == Weapon.State.RELOADING:
		if weapon.reload_can_be_cut():
			weapon.cancel_reload()
		else:
			want_sprint = false
	if want_sprint and want_crouch and crouch > 0.5:
		# Sprinting stands you up when crouch is a toggle.
		_crouch_toggled = false
		want_crouch = pressed(&"crouch") and Settings.on(&"hold_to_crouch")
		want_sprint = not want_crouch
	if sprinting:
		_sprint_left -= delta
		sprinting = want_sprint and _sprint_left > 0.0 and not mantling
	else:
		_sprint_left = minf(_sprint_left + delta * SPRINT_RECOVERY, SPRINT_SECONDS)
		sprinting = want_sprint and _sprint_left > 0.6 and on_ground and not mantling and crouch < 0.5

	var target_crouch := 1.0 if want_crouch else 0.0
	if target_crouch < crouch and not _room_to_stand():
		target_crouch = crouch
	crouch = move_toward(crouch, target_crouch, CROUCH_RATE * delta)
	var height := lerpf(STAND_HEIGHT, CROUCH_HEIGHT, crouch)
	if not is_equal_approx(height, _shape.height):
		_shape.height = height
		shape.position.y = height * 0.5

	var up := weapon.data.sprint_out_time
	gun_ready = move_toward(gun_ready, 0.0 if sprinting or mantling else 1.0, delta / up)
	var can_aim := want_aim and gun_ready > 0.6 and weapon.state != Weapon.State.RELOADING and weapon.state != Weapon.State.RAISING and not mantling
	if can_aim:
		aim = move_toward(aim, 1.0, delta / weapon.data.aim_time)
	else:
		aim = move_toward(aim, 0.0, delta / (weapon.data.aim_time * 0.75))


func _tick_movement(delta: float, stick: Vector2) -> void:
	if just_pressed(&"jump"):
		_jump_buffer = 0.12
	_jump_buffer -= delta

	var facing := Basis(Vector3.UP, deg_to_rad(yaw))
	var wish := facing * Vector3(stick.x, 0.0, -stick.y)
	if wish.length_squared() > 1.0:
		wish = wish.normalized()
	var top := SPRINT_SPEED if sprinting else WALK_SPEED
	top = lerpf(top, CROUCH_SPEED, crouch)
	top *= weapon.data.move_multiplier * lerpf(1.0, weapon.data.aim_move_multiplier, aim)
	if stick.y < 0.0:
		top *= 0.85

	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var target := wish * top
	if on_ground:
		var rate := GROUND_ACCEL if target.length_squared() > flat.length_squared() * 0.5 and wish != Vector3.ZERO else GROUND_BRAKE
		flat = flat.move_toward(target, rate * delta)
	elif wish != Vector3.ZERO:
		flat = flat.move_toward(wish * maxf(top, flat.length()), AIR_ACCEL * delta)
	velocity.x = flat.x
	velocity.z = flat.z

	if on_ground:
		velocity.y = 0.0
	else:
		velocity.y -= GRAVITY * delta

	if _jump_buffer > 0.0:
		if stick.y > 0.3 and _try_mantle(facing):
			_jump_buffer = 0.0
			return
		if on_ground and crouch > 0.5:
			_jump_buffer = 0.0
			_crouch_toggled = false
		elif on_ground:
			velocity.y = JUMP_SPEED
			_jump_buffer = 0.0
			on_ground = false
			jumped.emit()
			Sfx.footstep(_floor_surface(), global_position, 0.8, true)
	elif not on_ground and pressed(&"jump") and stick.y > 0.3 and _try_mantle(facing):
		return

	_fall_speed = -velocity.y
	var was_on_ground := on_ground
	if on_ground:
		_climb_step(delta)
	var before := global_position.y
	move_and_slide()
	on_ground = is_on_floor()
	if was_on_ground and not on_ground and velocity.y <= 0.0:
		on_ground = _step_down()
	if was_on_ground and on_ground and velocity.y <= 0.0:
		var drop := global_position.y - before
		if absf(drop) > 0.06 and (not is_on_floor() or get_floor_normal().y > 0.99):
			_smooth_step(drop)
	if on_ground and not was_on_ground:
		_on_landed()
	_air_time = 0.0 if on_ground else _air_time + delta

	var speed := Vector2(velocity.x, velocity.z).length()
	if on_ground and speed > 0.4:
		stride += speed * delta / lerpf(STRIDE_WALK, STRIDE_SPRINT, clampf((speed - WALK_SPEED) / (SPRINT_SPEED - WALK_SPEED), 0.0, 1.0))
		if int(stride) != _last_step:
			_last_step = int(stride)
			var loudness := clampf(speed / SPRINT_SPEED, 0.2, 1.0) * lerpf(1.0, 0.45, crouch)
			var surface := _floor_surface()
			footstep.emit(surface, loudness)
			Sfx.footstep(surface, global_position, loudness, true)


func _tick_weapon(_delta: float) -> void:
	weapon.trigger = pressed(&"fire")
	if just_pressed(&"fire"):
		weapon.pull_trigger()
	weapon.blocked = gun_ready < 1.0 or mantling
	weapon.aim = aim
	weapon.airborne = not on_ground
	weapon.crouched = crouch > 0.5
	weapon.moving = clampf(Vector2(velocity.x, velocity.z).length() / WALK_SPEED, 0.0, 1.3)
	if just_pressed(&"reload") and not mantling:
		weapon.start_reload()


## Stairs and kerbs: if something low blocks the way, lift the body onto it.
func _climb_step(delta: float) -> void:
	var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
	if motion.length_squared() < 0.000001 or not test_move(global_transform, motion):
		return
	var lift := Vector3.UP * STEP_HEIGHT
	if test_move(global_transform, lift):
		return
	var ahead := motion.normalized() * maxf(motion.length(), 0.08)
	var raised := global_transform.translated(lift)
	if test_move(raised, ahead):
		return
	var landing := KinematicCollision3D.new()
	if not test_move(raised.translated(ahead), -lift, landing):
		return
	var gain := STEP_HEIGHT - landing.get_travel().length()
	if gain < 0.02 or landing.get_normal().y < 0.7:
		return
	global_position.y += gain
	_smooth_step(gain)


## Godot lets go of the floor at sharp stair edges, so follow the steps down ourselves.
func _step_down() -> bool:
	var landing := KinematicCollision3D.new()
	if not test_move(global_transform, Vector3.DOWN * STEP_HEIGHT, landing):
		return false
	if landing.get_normal().y < 0.7:
		# Touching an edge gives a slanted answer, so look at the top just past that edge.
		var touch := landing.get_position()
		var outward := Vector3(touch.x - global_position.x, 0.0, touch.z - global_position.z).normalized() * 0.03
		var from := touch + outward + Vector3.UP * 0.1
		var under := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.2, 1))
		if under.is_empty() or under.normal.y < 0.7:
			return false
	global_position += landing.get_travel()
	velocity.y = 0.0
	return true


## The body jumps onto a step at once. The camera starts where it was and catches up.
func _smooth_step(height: float) -> void:
	_prev_position.y += height
	_step_offset -= height


func _try_mantle(facing: Basis) -> bool:
	var space := get_world_3d().direct_space_state
	var ahead := -facing.z
	var feet := global_position
	# Something solid in front, somewhere between knee and chest.
	var wall := {}
	for height: float in [0.45, 0.9, 1.35]:
		var from := feet + Vector3.UP * height
		wall = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + ahead * (RADIUS + MANTLE_REACH), 1))
		if not wall.is_empty() and absf(wall.normal.y) < 0.4:
			break
		wall = {}
	if wall.is_empty() or ahead.dot(-wall.normal) < 0.6:
		return false
	# Find the top of it.
	var over: Vector3 = Vector3(wall.position.x, feet.y + MANTLE_MAX + 0.1, wall.position.z) - wall.normal * 0.2
	var top := space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * (MANTLE_MAX + 0.1 - MANTLE_MIN), 1))
	if top.is_empty() or top.normal.y < 0.8:
		return false
	var rise: float = top.position.y - feet.y
	if rise < MANTLE_MIN or rise > MANTLE_MAX:
		return false
	# Is there room to be there, at least crouched?
	var spot: Vector3 = Vector3(top.position.x, top.position.y + 0.03, top.position.z) - wall.normal * 0.12
	var room := CylinderShape3D.new()
	room.radius = RADIUS * 0.9
	room.height = CROUCH_HEIGHT - 0.05
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room
	query.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * (CROUCH_HEIGHT * 0.5))
	query.collision_mask = 1
	if not space.intersect_shape(query, 1).is_empty():
		return false
	mantling = true
	_mantle_from = feet
	_mantle_to = spot
	_mantle_time = 0.0
	_mantle_length = lerpf(0.28, 0.52, (rise - MANTLE_MIN) / (MANTLE_MAX - MANTLE_MIN))
	velocity = Vector3.ZERO
	weapon.cancel_reload()
	query.transform.origin = spot + Vector3.UP * (STAND_HEIGHT * 0.5)
	room.height = STAND_HEIGHT - 0.05
	if not space.intersect_shape(query, 1).is_empty():
		crouch = 1.0
		_shape.height = CROUCH_HEIGHT
		shape.position.y = CROUCH_HEIGHT * 0.5
	Sfx.play_at(&"mantle", global_position)
	return true


func _tick_mantle(delta: float) -> void:
	_mantle_time += delta
	var t := clampf(_mantle_time / _mantle_length, 0.0, 1.0)
	# Up first, then forward.
	var up := ease(clampf(t / 0.7, 0.0, 1.0), 0.45)
	var along := smoothstep(0.35, 1.0, t)
	global_position = Vector3(
		lerpf(_mantle_from.x, _mantle_to.x, along),
		lerpf(_mantle_from.y, _mantle_to.y, up),
		lerpf(_mantle_from.z, _mantle_to.z, along))
	if t >= 1.0:
		mantling = false
		on_ground = true
		velocity = -Basis(Vector3.UP, deg_to_rad(yaw)).z * 2.0
		_dip_velocity -= 0.9
		Sfx.footstep(_floor_surface(), global_position, 0.7, true)


func _room_to_stand() -> bool:
	return not test_move(global_transform, Vector3.UP * (STAND_HEIGHT - _shape.height))


func _floor_surface() -> StringName:
	var from := global_position + Vector3.UP * 0.3
	var found := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.9, 1))
	return Surface.of(found.get("collider"))


func _on_landed() -> void:
	if _air_time < 0.12:
		return
	_dip_velocity -= clampf(_fall_speed * 0.28, 0.4, 3.2)
	landed.emit(_fall_speed)
	Sfx.land(_floor_surface(), global_position, clampf(_fall_speed / 9.0, 0.2, 1.0))


func _on_fired(shot: int, end_point: Vector3) -> void:
	recoil.kick(weapon.data, shot, aim, crouch > 0.5)
	Sfx.shot(weapon.data.id, camera.global_position, true)
	viewmodel.on_fired(shot, end_point)


func _on_damaged(hit: HitInfo) -> void:
	var from: Vector3 = (hit.shooter as Node3D).global_position if hit.shooter is Node3D else global_position - hit.direction
	Events.player_hurt.emit(hit.damage, from)


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	recoil.update(delta, weapon.data.settle_speed)

	_step_offset = lerpf(_step_offset, 0.0, 1.0 - exp(-16.0 * delta))
	_step_offset = clampf(_step_offset, -STEP_HEIGHT * 1.5, STEP_HEIGHT * 1.5)
	var left := minf(delta, 0.1)
	while left > 0.0:
		var step := minf(left, 1.0 / 120.0)
		_dip_velocity += (-_dip * 190.0 - _dip_velocity * 20.0) * step
		_dip += _dip_velocity * step
		left -= step

	var speed_share := clampf(Vector2(velocity.x, velocity.z).length() / SPRINT_SPEED, 0.0, 1.0) if on_ground else 0.0
	var bob := Settings.num(&"view_bob") * speed_share * lerpf(1.0, 0.25, aim)
	var bob_y := -absf(sin(stride * PI)) * 0.035 * bob
	var bob_roll := sin(stride * PI) * 0.35 * bob

	var body := _prev_position.lerp(global_position, Engine.get_physics_interpolation_fraction())
	var eye := lerpf(STAND_EYE, CROUCH_EYE, smoothstep(0.0, 1.0, crouch))
	rig.global_position = body + Vector3.UP * (eye + _step_offset + _dip + bob_y)

	var kick := recoil.offset()
	var mantle_tilt := sin(clampf(_mantle_time / maxf(_mantle_length, 0.01), 0.0, 1.0) * PI) * 3.0 if mantling else 0.0
	rig.global_rotation_degrees = Vector3(0.0, yaw - kick.x, 0.0)
	camera.rotation_degrees = Vector3(clampf(pitch + kick.y + _dip * 14.0 - mantle_tilt, -89.0, 89.0), 0.0, bob_roll - kick.z + mantle_tilt * 0.6)

	var zoom := lerpf(1.0, current_zoom(), smoothstep(0.0, 1.0, aim))
	camera.fov = vertical_fov(Settings.num(&"fov")) * zoom
	viewmodel.update_view(delta)
	look_delta = Vector2.ZERO


## Settings store the sideways angle on a 16:9 screen. Godot wants the up-down angle.
static func vertical_fov(horizontal: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(horizontal) * 0.5) * 9.0 / 16.0))
