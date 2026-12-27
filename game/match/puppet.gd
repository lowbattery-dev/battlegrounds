extends Player
## A player that is only a pair of eyes, hands and a gun: nobody steers it and nothing can hit it. The kill
## replay poses it from a recording, and the start screen's armoury keeps the chosen guns in it.

const PLAYER := preload("res://player/player.tscn")

## Degrees of the last turn, for the gun's sway.
var _was := Vector2.ZERO
var _stabs := -1


static func make() -> Player:
	var made: Node = PLAYER.instantiate()
	made.set_script(load("res://match/puppet.gd"))
	return made as Player


## Deliberately not the player's own start: it joins no group, announces itself to nobody and hears no keys.
func _ready() -> void:
	scripted = true
	collision_layer = 0
	collision_mask = 0
	for box: Node in find_children("*", "Hitbox", true, false):
		(box as Area3D).collision_layer = 0
	rig.top_level = true
	for gun in weapons:
		gun.shooter = self
		gun.set_physics_process(false)
	weapon = weapons[0]
	give(1, Loadout.secondary())
	give(0, Loadout.primary())
	health.regenerates = false
	camera.current = false


func _physics_process(_delta: float) -> void:
	pass


func _process(_delta: float) -> void:
	pass


func _unhandled_input(_event: InputEvent) -> void:
	pass


## Stand and look as the recording says, then draw the hands.
func pose(seen: BodyState, delta: float) -> void:
	_hold(seen)
	yaw = seen.yaw
	pitch = seen.pitch
	aim = seen.aim
	level = seen.level
	crouch = clampf(level, 0.0, 1.0)
	prone = clampf(level - 1.0, 0.0, 1.0)
	velocity = seen.velocity
	sprinting = seen.sprinting
	on_ground = seen.on_ground
	mantling = seen.mantling
	diving = seen.diving
	slide.on = seen.sliding
	slide.low = seen.slide
	cook_time = maxf(cook_time, 0.0) + delta if seen.cooking else -1.0
	if melee_time >= 0.0:
		melee_time = melee_time + delta if melee_time < melee_length else -1.0
	if _stabs >= 0 and seen.stabs > _stabs:
		melee_time = 0.0
		melee_kind = seen.stab_kind
		melee_length = STAB_SECONDS if melee_kind == &"stab" else (SLASH_SECONDS if melee_kind.begins_with("slash") else MELEE_SECONDS)
	_stabs = seen.stabs
	if on_ground:
		stride += Vector2(velocity.x, velocity.z).length() * delta / STRIDE_WALK
	global_position = seen.at
	rig.global_position = seen.at + Vector3.UP * eye_height()
	rig.global_rotation_degrees = Vector3(0.0, yaw, 0.0)
	camera.rotation_degrees = Vector3(pitch, 0.0, 0.0)
	camera.fov = vertical_fov(Settings.num(&"fov")) * lerpf(1.0, weapon.data.aim_zoom, smoothstep(0.0, 1.0, aim))
	look_delta = Vector2(wrapf(_was.x - yaw, -180.0, 180.0), pitch - _was.y)
	_was = Vector2(yaw, pitch)
	viewmodel.update_view(delta)


func _hold(seen: BodyState) -> void:
	gear.held = seen.held
	if seen.gun == &"knife":
		if slot != KNIFE_SLOT:
			_draw(KNIFE_SLOT)
	elif slot == KNIFE_SLOT:
		_draw(0)
	if seen.gun != weapon.data.key and StringName(String(seen.gun).get_slice("+", 0)) in Arsenal.IDS:
		var gun := Arsenal.data(seen.gun)
		give(1 if Arsenal.is_secondary(gun) else 0, gun)
		var other := 1 if Arsenal.is_secondary(gun) else 0
		if other != slot:
			_draw(other)
	var reloading := seen.gun_state == Weapon.State.RELOADING
	var was := weapon.state == Weapon.State.RELOADING
	weapon.state = seen.gun_state as Weapon.State
	if not reloading:
		return
	var rounds := weapon.data.reload_style == WeaponData.Reload.ROUNDS
	weapon.reload_length = weapon.data.reload_time
	weapon.reload_elapsed = seen.reload * weapon.reload_length
	weapon.phase = Weapon.Phase.NEXT if rounds else Weapon.Phase.WHOLE
	weapon.phase_length = weapon.data.next_round_time if rounds else weapon.reload_length
	weapon.phase_elapsed = fmod(weapon.reload_elapsed, weapon.phase_length) if rounds else weapon.reload_elapsed
	if not was:
		weapon.reload_started.emit(false, weapon.reload_length)
