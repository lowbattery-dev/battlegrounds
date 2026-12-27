class_name Player
extends Fighter
## The person at the keyboard: reads keys and mouse, and shows the world through a camera and the gun in hand.
## The body moves 60 times a second (core/fighter.gd). The camera moves every frame, so looking stays smooth.


const BREATH_SECONDS := 4.5
## Degrees the head leans in a slide, and how much wider the view opens.
const SLIDE_LEAN := 2.5
const SLIDE_WIDER := 0.07

@onready var rig: Node3D = $Rig
@onready var camera: Camera3D = $Rig/Camera
@onready var viewmodel: Node3D = $Rig/Camera/Viewmodel

## Mouse movement this frame in degrees, for gun sway.
var look_delta := Vector2.ZERO
## A telescopic sight wandering, in degrees, and how much breath is left to hold it still.
var sway := Vector2.ZERO
var breath: float = BREATH_SECONDS
var holding_breath: bool = false

var _step_offset: float = 0.0
var _dip: float = 0.0
var _dip_velocity: float = 0.0
var _shake: float = 0.0
var _shake_fade: float = 1.0
var _winded: bool = false
var _sway_clock: float = 0.0
var _sway_amount: float = 0.0
## How far the view has sunk to the ground after dying, 0 to 1.
var _fallen: float = 0.0
var _reel_clock: float = 0.0
## How much wider the view has opened for a slide, 0 to 1, and the clock of its bumps.
var _wide: float = 0.0
var _rough_clock: float = 0.0


func _ready() -> void:
	own_ears = true
	super()
	rig.top_level = true
	Fx.shake.connect(_on_shake)
	give(1, Loadout.secondary())
	give(0, Loadout.primary())
	add_child(GearScreen.new(self))
	Events.player_spawned.emit.call_deferred(self)


func teleport(to: Transform3D) -> void:
	super(to)
	_step_offset = 0.0
	_fallen = 0.0


## Bullets go where the middle of the screen points, with all its kick and sway.
func view() -> Transform3D:
	return camera.global_transform


# ---------------------------------------------------------------- input

func _unhandled_input(event: InputEvent) -> void:
	if frozen or scripted:
		return
	if event is InputEventMouseMotion and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		# screen_relative keeps the mouse the same at any window size.
		var turn := (event as InputEventMouseMotion).screen_relative * 0.022 * Settings.num(&"mouse_sensitivity")
		turn *= lerpf(1.0, Settings.num(&"aim_sensitivity") * current_zoom(), aim)
		turn *= gear.effects.turn_share()
		look(Vector2(turn.x, turn.y if Settings.on(&"invert_y") else -turn.y))
	elif event.is_action_pressed(&"weapon_next") or event.is_action_pressed(&"weapon_previous"):
		# The wheel goes round all three.
		switch_to(posmod(_next_slot + (1 if event.is_action_pressed(&"weapon_next") else -1), weapons.size()))


## Turn by this many degrees: x right, y up.
func look(degrees: Vector2) -> void:
	look_delta += degrees
	var rest := recoil.absorb(degrees)
	yaw = wrapf(yaw - rest.x, -180.0, 180.0)
	pitch = clampf(pitch + rest.y, -88.0, 88.0)


func _stick() -> Vector2:
	if scripted:
		return super()
	return Vector2.ZERO if frozen else Input.get_vector(&"move_left", &"move_right", &"move_back", &"move_forward")


func pressed(action: StringName) -> bool:
	if scripted:
		return super(action)
	return not frozen and Input.is_action_pressed(action)


func just_pressed(action: StringName) -> bool:
	if scripted:
		return super(action)
	return not frozen and not _just_thawed and Input.is_action_just_pressed(action)


func current_zoom() -> float:
	return weapon.data.aim_zoom


## A telescopic sight drifts. Holding sprint holds the breath and steadies it, for a while.
func _tick_breath(delta: float) -> void:
	var looking := weapon.data.scoped and aim > 0.5
	var held := holding_breath
	holding_breath = looking and pressed(&"sprint") and not _winded
	if holding_breath and not held:
		Sfx.play(&"breath_in")
	if holding_breath:
		breath -= delta
		if breath <= (-BREATH_SECONDS if has_perk(&"long_breath") else 0.0):
			_winded = true
			Sfx.play(&"breath_out")
	else:
		breath = minf(breath + delta * 1.2, BREATH_SECONDS)
		if breath > BREATH_SECONDS * 0.5:
			_winded = false
	var wanted := 0.0
	if looking:
		wanted = weapon.data.sway * lerpf(1.0, 0.72, crouch) * lerpf(1.0, 0.55, prone)
		if holding_breath:
			wanted *= 0.06
		elif _winded:
			wanted *= 2.2
	_sway_amount = lerpf(_sway_amount, wanted, 1.0 - exp(-7.0 * delta))
	_sway_clock += delta


## The camera's own kick is worked out every frame, in _process.
func _tick_recoil(_delta: float) -> void:
	pass


## The body jumps onto a step at once. The camera starts where it was and catches up.
func _smooth_step(height: float) -> void:
	super(height)
	_step_offset -= height


func _jolt(strength: float) -> void:
	_dip_velocity -= strength


func _fit_boxes(height: float) -> void:
	($BodyHitbox as Node3D).position.y = height * 0.39 - 0.7
	($HeadHitbox as Node3D).position.y = eye_height() - 1.62


func _on_fired(shot: int, end_point: Vector3) -> void:
	viewmodel.on_fired(shot, end_point)
	super(shot, end_point)


func _on_damaged(hit: HitInfo) -> void:
	super(hit)
	var from: Vector3 = (hit.shooter as Node3D).global_position if hit.shooter is Node3D else global_position - hit.direction
	Events.player_hurt.emit(hit.damage, from)


# ---------------------------------------------------------------- every frame

func _on_shake(amount: float, seconds: float) -> void:
	_shake = maxf(_shake, amount)
	_shake_fade = _shake / maxf(seconds, 0.05)


func _process(delta: float) -> void:
	recoil.update(delta)

	_step_offset = lerpf(_step_offset, 0.0, 1.0 - exp(-16.0 * delta))
	_step_offset = clampf(_step_offset, -STEP_HEIGHT * 1.5, STEP_HEIGHT * 1.5)
	var left := minf(delta, 0.1)
	while left > 0.0:
		var step := minf(left, 1.0 / 120.0)
		_dip_velocity += (-_dip * 190.0 - _dip_velocity * 20.0) * step
		_dip += _dip_velocity * step
		left -= step

	var speed_share := clampf(Vector2(velocity.x, velocity.z).length() / (WALK_SPEED * SPRINT_SHARE), 0.0, 1.0) if on_ground and not slide.on else 0.0
	# Sliding, the ground is felt under the seat: small fast bumps that die with the pace.
	_rough_clock += delta
	var rough := slide.pace / maxf(slide.top, 0.1) if slide.on else 0.0
	var bumps := (sin(_rough_clock * 67.0) + sin(_rough_clock * 101.0 + 1.0)) * 0.0035 * rough * Settings.num(&"view_bob")
	var leaning := smoothstep(0.0, 1.0, slide.low)
	_wide = lerpf(_wide, 1.0 if slide.on else 0.0, 1.0 - exp(-(14.0 if slide.on else 6.0) * delta))
	# Gassed or stunned, the head will not stay still.
	var reel := maxf(gear.effects.daze(), gear.effects.choke_now())
	_reel_clock += delta
	var bob := Settings.num(&"view_bob") * speed_share * lerpf(1.0, 0.25, aim)
	var bob_y := -absf(sin(stride * PI)) * 0.035 * bob
	var bob_roll := sin(stride * PI) * 0.35 * bob

	var body := _prev_position.lerp(global_position, Engine.get_physics_interpolation_fraction())
	# Dead, the eyes sink to the ground and the head rolls over.
	_fallen = move_toward(_fallen, 1.0 if down else 0.0, delta / 0.55)
	var sunk := smoothstep(0.0, 1.0, _fallen)
	var eye := lerpf(_prev_eye, eye_height(), Engine.get_physics_interpolation_fraction())
	rig.global_position = body + Vector3.UP * lerpf(eye + _step_offset + _dip + bob_y + bumps, 0.22, sunk)

	sway = Vector2(sin(_sway_clock * 0.95) + 0.45 * sin(_sway_clock * 2.3 + 1.0), sin(_sway_clock * 1.35 + 2.0) + 0.4 * sin(_sway_clock * 0.6)) * _sway_amount
	var mantle_tilt := sin(clampf(_mantle_time / maxf(_mantle_length, 0.01), 0.0, 1.0) * PI) * 3.0 if mantling else 0.0
	rig.global_rotation_degrees = Vector3(0.0, yaw - recoil.angle.x - sway.x, 0.0)
	camera.rotation_degrees = Vector3(clampf(pitch + recoil.angle.y + sway.y + _dip * 14.0 - mantle_tilt, -89.0, 89.0), 0.0, bob_roll + recoil.roll + mantle_tilt * 0.6 + sunk * 58.0 + leaning * SLIDE_LEAN * (1.0 - aim * 0.6))
	camera.rotation_degrees += Vector3(sin(_reel_clock * 2.1) * 1.6, sin(_reel_clock * 1.3) * 2.0, sin(_reel_clock * 0.9) * 4.0) * reel
	if gear.last_stand:
		camera.rotation_degrees.z += 14.0

	var zoom := lerpf(1.0, current_zoom(), smoothstep(0.0, 1.0, aim))
	camera.fov = vertical_fov(Settings.num(&"fov")) * zoom * (1.0 + SLIDE_WIDER * _wide * (1.0 - aim))
	# A blast near by rattles the view without moving the aim.
	camera.h_offset = randf_range(-SHAKE, SHAKE) * _shake
	camera.v_offset = randf_range(-SHAKE, SHAKE) * _shake
	_shake = move_toward(_shake, 0.0, delta * _shake_fade)
	viewmodel.visible = not down
	if not down:
		viewmodel.update_view(delta)
	look_delta = Vector2.ZERO


## Settings store the sideways angle on a 16:9 screen. Godot wants the up-down angle.
static func vertical_fov(horizontal: float) -> float:
	return rad_to_deg(2.0 * atan(tan(deg_to_rad(horizontal) * 0.5) * 9.0 / 16.0))
