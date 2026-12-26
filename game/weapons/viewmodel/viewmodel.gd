class_name Viewmodel
extends Node3D
## The Kestrel and the two gloved hands on screen, animated entirely from code.
## It reads the player and weapon each frame and poses the meshes; it never changes the game.

const L := preload("res://weapons/viewmodel/layout.gd")
const Motion := preload("res://weapons/viewmodel/motion.gd")
const ReloadAnim := preload("res://weapons/viewmodel/reload_anim.gd")
const Muzzle := preload("res://weapons/viewmodel/muzzle.gd")
const GUN_SHADER := preload("res://weapons/viewmodel/gun.gdshader")
const SOFT_SHADER := preload("res://weapons/viewmodel/soft.gdshader")

const BODY := preload("res://weapons/viewmodel/meshes/body.res")
const MAGAZINE := preload("res://weapons/viewmodel/meshes/magazine.res")
const BOLT := preload("res://weapons/viewmodel/meshes/bolt.res")
const TRIGGER := preload("res://weapons/viewmodel/meshes/trigger.res")
const RIGHT_HAND := preload("res://weapons/viewmodel/meshes/right_hand.res")
const RIGHT_INDEX := preload("res://weapons/viewmodel/meshes/right_index.res")
const FOREARM := preload("res://weapons/viewmodel/meshes/forearm.res")
const SIGHT_BLUR := preload("res://weapons/viewmodel/meshes/sight_blur.res")
## Left hand shapes and their wrists, in the order of ReloadAnim.Hand, then the open hand.
const LEFT_HANDS: Array[Mesh] = [
	preload("res://weapons/viewmodel/meshes/left_grip.res"),
	preload("res://weapons/viewmodel/meshes/left_mag.res"),
	preload("res://weapons/viewmodel/meshes/left_hook.res"),
	preload("res://weapons/viewmodel/meshes/left_flat.res"),
]
const OPEN_HAND := 3
## Brass is thrown from this many times further away along the same line of sight.
## At its true distance it would fill the view.
const BRASS_DISTANCE := 1.6

## The weapon's own up-down field of view in degrees. It never changes with the game's.
const VIEW_FOV := 52.0

# Poses of the gun's origin in view space: position, and pitch, yaw, roll in degrees.
const HIP_AT := Vector3(0.125, -0.142, -0.37)
const HIP_TURN := Vector3(1.5, 8.0, -2.0)
## Dead ahead with the sight line on the eye's axis. Do not tilt this pose.
const AIM_AT := Vector3(0.0, -L.SIGHT_HEIGHT, -0.22)
const SPRINT_AT := Vector3(0.085, -0.118, -0.38)
const SPRINT_TURN := Vector3(19.0, 48.0, 22.0)
const MANTLE_AT := Vector3(0.13, -0.24, -0.32)
const MANTLE_TURN := Vector3(-16.0, 14.0, -30.0)
const LOWERED_AT := Vector3(0.1, -0.4, -0.3)
const LOWERED_TURN := Vector3(-42.0, 8.0, 22.0)
## Where the gun turns about: the grip from the hip, the front post when aimed.
const HIP_PIVOT := Vector3(0.0, 0.0, 0.0)
const AIM_PIVOT := Vector3(0.0, L.SIGHT_HEIGHT, L.FRONT_SIGHT_Z)

const RIGHT_ELBOW := Vector3(0.27, -0.5, -0.02)
const RIGHT_ELBOW_AIMED := Vector3(0.22, -0.42, 0.06)
const LEFT_ELBOW := Vector3(-0.25, -0.46, -0.12)
const LEFT_ELBOW_AIMED := Vector3(-0.26, -0.4, -0.22)
## Where the open hand reaches to during a mantle, in view space.
const REACH_AT := Vector3(-0.13, -0.125, -0.43)
const REACH_TURN := Vector3(-8.0, -14.0, 12.0)

var player: Player
var weapon: Weapon

var _material := ShaderMaterial.new()
var _gun := Node3D.new()
var _magazine: MeshInstance3D
var _bolt: MeshInstance3D
var _trigger: MeshInstance3D
var _right: MeshInstance3D
var _index: MeshInstance3D
var _left: MeshInstance3D
var _right_arm: MeshInstance3D
var _left_arm: MeshInstance3D
var _blur: MeshInstance3D
var _muzzle := Muzzle.new()
var _motion := Motion.new()

var _part: ReloadAnim
var _empty: ReloadAnim
var _reload: ReloadAnim
## Seconds into the reload in the animation's own time, and how much of it still shows.
var _reload_time: float = 0.0
var _reload_weight: float = 0.0
var _reloading: bool = false

var _wrists: Array[Vector3] = [L.LEFT_WRIST_GRIP, L.LEFT_WRIST_MAG, L.LEFT_WRIST_HOOK, L.LEFT_WRIST_FLAT]
var _since_shot: float = 9.0
var _since_dry: float = 9.0
var _trigger_pull: float = 0.0
var _raise: float = 0.0
var _mantle: float = 0.0
var _was_raising: bool = false
var _was_aim: float = 0.0
var _aiming_in: bool = false


func _ready() -> void:
	player = owner as Player
	if player == null:
		player = get_parent().get_parent().get_parent() as Player
	_material.shader = GUN_SHADER
	_part = ReloadAnim.part()
	_empty = ReloadAnim.empty()
	_build()
	# Nothing shows until there is a weapon to pose it by.
	visible = false
	# The player's own children are ready after this node, so connect once everything is.
	_connect.call_deferred()


func _build() -> void:
	add_child(_gun)
	_mesh(BODY, _gun)
	_magazine = _mesh(MAGAZINE, _gun)
	_bolt = _mesh(BOLT, _gun)
	_trigger = _mesh(TRIGGER, _gun)
	_right = _mesh(RIGHT_HAND, _gun)
	_right.position = L.RIGHT_WRIST
	_index = _mesh(RIGHT_INDEX, _gun)
	_left = _mesh(LEFT_HANDS[0], _gun)
	_right_arm = _mesh(FOREARM, self)
	_left_arm = _mesh(FOREARM, self)

	var soft := ShaderMaterial.new()
	soft.shader = SOFT_SHADER
	_blur = _mesh(SIGHT_BLUR, _gun)
	_blur.material_override = soft
	_blur.position = Vector3(0.0, L.SIGHT_HEIGHT, L.REAR_SIGHT_Z)

	for node: ShaderMaterial in [_material, soft]:
		node.set_shader_parameter(&"view_fov", VIEW_FOV)
	_muzzle.smoke_parent = self
	_muzzle.position = L.MUZZLE
	_gun.add_child(_muzzle)


func _mesh(mesh: Mesh, parent: Node3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _material
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	# Drawn with its own field of view, so the camera must not cull it by the world's.
	node.extra_cull_margin = 2.0
	parent.add_child(node)
	return node


func _connect() -> void:
	for gun in player.weapons:
		gun.reload_started.connect(_on_reload_started)
		gun.reload_ended.connect(_on_reload_ended)
		gun.dry_fired.connect(_on_dry_fired)
	weapon = player.weapon
	player.weapon_changed.connect(func(gun: Weapon) -> void: weapon = gun)
	player.landed.connect(_motion.land)
	player.jumped.connect(_motion.jump)


## Called by the player on every shot. end_point is where the bullet landed.
func on_fired(shot: int, end_point: Vector3) -> void:
	_since_shot = 0.0
	_motion.kick(player.aim)
	_muzzle.fire(player.aim)
	var camera := player.camera
	var port := camera.global_transform * (to_world_view(_gun.transform * L.PORT) * BRASS_DISTANCE)
	var throw := camera.global_basis * Vector3(randf_range(2.6, 3.6), randf_range(1.0, 1.8), randf_range(0.2, 0.7))
	Fx.casing(Transform3D(camera.global_basis * _gun.basis, port), throw + player.velocity)
	if shot % 3 == 0:
		Fx.tracer(camera.global_transform * to_world_view(_gun.transform * L.MUZZLE), end_point)


## Show the flash without a shot, for the loading cover.
func rehearse() -> void:
	_muzzle.fire(0.0)


## The point in camera space that the world's field of view draws where the weapon's draws "at".
func to_world_view(at: Vector3) -> Vector3:
	var widen := tan(deg_to_rad(player.camera.fov) * 0.5) / tan(deg_to_rad(VIEW_FOV) * 0.5)
	return Vector3(at.x * widen, at.y * widen, at.z)


func _on_reload_started(from_empty: bool, _duration: float) -> void:
	_reload = _empty if from_empty else _part
	_reload_time = 0.0
	_reload_weight = 1.0
	_reloading = true


func _on_reload_ended(completed: bool) -> void:
	_reloading = false
	# Cut after the rounds counted but before the bolt was pulled: it still has to be heard closing.
	if completed and _reload:
		for sound: Array in _reload.sounds:
			if sound[1] == &"reload_bolt" and sound[0] > _reload_time:
				Sfx.play(sound[1])


func _on_dry_fired() -> void:
	_since_dry = 0.0
	Sfx.play(&"dry_fire")


## Called by the player every frame, after the camera has moved.
func update_view(delta: float) -> void:
	if weapon == null:
		return
	visible = true
	_since_shot += delta
	_since_dry += delta
	_tick_sounds()
	_tick_reload(delta)
	_tick_raise(delta)
	_mantle = move_toward(_mantle, 1.0 if player.mantling else 0.0, delta / (0.12 if player.mantling else 0.26))
	_motion.update(delta, player)
	_pose_gun()
	_pose_parts(delta)
	_pose_left_hand()
	_pose_arms()
	_muzzle.update(delta)


func _tick_sounds() -> void:
	var rising := player.aim > _was_aim + 0.001
	var falling := player.aim < _was_aim - 0.001
	if rising and not _aiming_in:
		_aiming_in = true
		Sfx.play(&"aim_in")
	elif falling and _aiming_in:
		_aiming_in = false
		Sfx.play(&"aim_out")
	_was_aim = player.aim


func _tick_raise(delta: float) -> void:
	var raising := weapon.state == Weapon.State.RAISING
	if raising and not _was_raising:
		_raise = 0.0
		_motion.clear()
		Sfx.play(&"raise")
	_was_raising = raising
	_raise = minf(_raise + delta / weapon.data.raise_time, 1.0)


func _tick_reload(delta: float) -> void:
	if _reload == null:
		return
	if _reloading:
		var into := weapon.reload_elapsed + Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second
		var time := maxf(into * _reload.length / weapon.reload_length, _reload_time)
		for sound: Array in _reload.sounds:
			if sound[0] > _reload_time and sound[0] <= time:
				Sfx.play(sound[1])
		_reload_time = time
	else:
		# Finished or thrown away: ease whatever is left back to rest.
		_reload_weight = move_toward(_reload_weight, 0.0, delta / Weapon.CUT_RECOVERY)
		if _reload_weight <= 0.0:
			_reload = null


## How much of the reload pose to show, eased.
func _shown() -> float:
	return smoothstep(0.0, 1.0, _reload_weight) if _reload else 0.0


func _pose_gun() -> void:
	var aim := smoothstep(0.0, 1.0, player.aim)
	var at := HIP_AT.lerp(AIM_AT, aim)
	var turn := HIP_TURN * (1.0 - aim)
	# Coming up to the eye, the gun dips and cants a little on the way.
	var arc := sin(aim * PI)
	at.y -= arc * 0.012
	turn.z -= arc * 5.0

	var mantle := smoothstep(0.0, 1.0, _mantle)
	var sprint := smoothstep(0.0, 1.0, 1.0 - player.gun_ready) * (1.0 - mantle)
	at = at.lerp(SPRINT_AT, sprint).lerp(MANTLE_AT, mantle)
	turn = turn.lerp(SPRINT_TURN, sprint).lerp(MANTLE_TURN, mantle)

	# Raising: up from below, a touch past, then settle.
	var back := _raise - 1.0
	var risen := 1.0 + back * back * (2.2 * back + 1.2)
	at = LOWERED_AT.lerp(at, risen)
	turn = LOWERED_TURN.lerp(turn, risen)

	var shown := _shown()
	if shown > 0.0:
		at += (ReloadAnim.sample(_reload.gun_move, _reload_time) as Vector3) * shown
		turn += (ReloadAnim.sample(_reload.gun_turn, _reload_time) as Vector3) * shown

	at += _motion.move
	turn += _motion.turn
	var pivot := HIP_PIVOT.lerp(AIM_PIVOT, aim)
	var base := Transform3D(_basis(turn), at)
	var extra := Transform3D(_basis(_motion.kick_turn), pivot) * Transform3D(Basis.IDENTITY, -pivot)
	base = base * extra
	base.origin.z += _motion.kick_back
	_gun.transform = base
	_blur.visible = aim > 0.55
	(_blur.material_override as ShaderMaterial).set_shader_parameter(&"strength", smoothstep(0.55, 1.0, aim))


static func _basis(degrees: Vector3) -> Basis:
	return Basis.from_euler(degrees * (PI / 180.0))


func _pose_parts(delta: float) -> void:
	# The bolt snaps back and home with each shot, and stays back when empty.
	var cycle := sin(clampf(_since_shot / 0.07, 0.0, 1.0) * PI)
	var travel := maxf(cycle, 0.0) * L.BOLT_TRAVEL
	if weapon.ammo == 0 and _since_shot > 0.035:
		travel = L.BOLT_TRAVEL
	if _reload and not _reload.bolt.is_empty():
		travel = lerpf(travel, ReloadAnim.sample(_reload.bolt, _reload_time), _shown())
	_bolt.position.z = travel

	var held := player.pressed(&"fire") and weapon.state == Weapon.State.READY and not weapon.blocked
	var wanted := 1.0 if held or _since_shot < 0.06 or _since_dry < 0.12 else 0.0
	_trigger_pull = move_toward(_trigger_pull, wanted, delta / 0.035)
	_trigger.transform = Transform3D(Basis(Vector3.RIGHT, -0.24 * _trigger_pull), L.TRIGGER_PIVOT)
	_index.position = L.INDEX_KNUCKLE + Vector3(0.0, 0.0, 0.0042 * _trigger_pull)


func _pose_left_hand() -> void:
	var shape: int = ReloadAnim.Hand.GRIP
	var wrist := L.LEFT_WRIST_GRIP
	var turn := Quaternion.IDENTITY
	var magazine := Transform3D.IDENTITY
	var shown := _shown()
	if shown > 0.0:
		var keyed: Vector3 = ReloadAnim.sample(_reload.hand_move, _reload_time)
		var keyed_turn := Quaternion(_basis(ReloadAnim.sample(_reload.hand_turn, _reload_time)))
		wrist = wrist.lerp(keyed, shown)
		turn = turn.slerp(keyed_turn, shown)
		if shown > 0.45:
			shape = _reload.shape_at(_reload_time)
		if _reload_time >= _reload.carry.x and _reload_time < _reload.carry.y:
			var carried := Transform3D(Basis(keyed_turn), keyed) * Transform3D(Basis.IDENTITY, -L.LEFT_WRIST_MAG)
			magazine = Transform3D.IDENTITY.interpolate_with(carried, shown)

	var mantle := smoothstep(0.0, 1.0, _mantle)
	if mantle > 0.0:
		var reach := _gun.transform.affine_inverse() * Transform3D(_basis(REACH_TURN), REACH_AT)
		wrist = wrist.lerp(reach.origin, mantle)
		turn = turn.slerp(reach.basis.get_rotation_quaternion(), mantle)
		if mantle > 0.35:
			shape = OPEN_HAND

	_left.mesh = LEFT_HANDS[shape]
	# Each shape is stored round its own wrist, so placing the wrist places the hand.
	_left.transform = Transform3D(Basis(turn), wrist)
	_magazine.transform = magazine


## The sleeves run from each wrist towards an elbow kept off the bottom of the screen.
func _pose_arms() -> void:
	var aim := smoothstep(0.0, 1.0, player.aim)
	var right := _gun.transform * _right.position
	var left := _gun.transform * _left.position
	var left_rest := HIP_AT.lerp(AIM_AT, aim) + _wrists[0]
	var drift := (left - left_rest) * 0.45
	_aim_arm(_right_arm, right, RIGHT_ELBOW.lerp(RIGHT_ELBOW_AIMED, aim))
	_aim_arm(_left_arm, left, LEFT_ELBOW.lerp(LEFT_ELBOW_AIMED, aim) + drift)


func _aim_arm(arm: MeshInstance3D, wrist: Vector3, elbow: Vector3) -> void:
	arm.transform = Transform3D(Basis.looking_at(wrist - elbow, Vector3.UP), wrist)
