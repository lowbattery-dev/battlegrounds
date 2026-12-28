class_name Viewmodel
extends Node3D
## The gun in hand and the two gloved hands on screen, animated entirely from code.
## It shows whichever gun the player holds, from its GunModel, and never changes the game.

const Hands := preload("res://weapons/viewmodel/hands.gd")
const Rest := preload("res://weapons/viewmodel/rest.gd")
const Action := preload("res://weapons/viewmodel/action.gd")
const Reloads := preload("res://weapons/viewmodel/actions_reload.gd")
const Chamber := preload("res://weapons/viewmodel/actions_chamber.gd")
const Other := preload("res://weapons/viewmodel/actions_other.gd")
const GearHands := preload("res://gear/hands/gear_hands.gd")
const Poses := preload("res://weapons/viewmodel/poses.gd")
const GunView := preload("res://weapons/viewmodel/gun_view.gd")
const StandIn := preload("res://weapons/viewmodel/stand_in.gd")
const Motion := preload("res://weapons/viewmodel/motion.gd")
const Muzzle := preload("res://fx/muzzle_flash.gd")
const Arms := preload("res://weapons/viewmodel/arms.gd")
const Daylight := preload("res://weapons/viewmodel/daylight.gd")
const Extra := preload("res://weapons/viewmodel/actions_extra.gd")
const Knife := preload("res://weapons/viewmodel/knife.gd")
const AttachModels := preload("res://weapons/attachments/attach_models.gd")
const Leaf := preload("res://weapons/attachments/leaf_sight.gd")
const AimBlur := preload("res://weapons/viewmodel/aim_blur.gd")
const Life := preload("res://weapons/viewmodel/life.gd")
## With the launcher taken up the gun comes up a little, to bring its trigger and sight into view.
const UNDER_HIP := Vector3(-0.012, 0.022, 0.0)
## How far into a full reload the empty pair has gone and the fresh one is what shows.
const NEW_PAIR_AT := 0.35
## A reload of the pair: how long the flick takes, and when each gun is back up, as shares of the whole.
const PAIR_FLICK := 0.16
const PAIR_BACK: Array[float] = [0.66, 0.84]
## Each of a pair of pistols is held this much further out than one alone.
const PAIR_SPREAD := 0.05
## How much further from the eye a pistol is aimed than its model says: at arm's length the two gloves stay small.
const PISTOL_REACH := 0.1
const GUN_SHADER := preload("res://weapons/viewmodel/gun.gdshader")
const KNIFE := preload("res://weapons/viewmodel/meshes/knife.res")
const GRENADE := preload("res://weapons/viewmodel/meshes/grenade.res")
const PIN := preload("res://weapons/viewmodel/meshes/pin.res")
const MODELS := "res://weapons/models/%s.res"

## Brass is thrown from this many times further away along the same line of sight.
## At its true distance it would fill the view.
const BRASS_DISTANCE := 2.1
## The weapon's own up-down field of view in degrees. It never changes with the game's.
const VIEW_FOV := 52.0
## Actions that run on their own clock, from start to end.
const CLOCKED: Array[StringName] = [&"work", &"throw", &"flourish", &"first", &"look"]
## Past this much aim a telescopic sight fills the screen, so the gun is not drawn.
const SCOPE_HIDES := 0.85

const MANTLE_AT := Vector3(0.13, -0.24, -0.32)
const MANTLE_TURN := Vector3(-16.0, 14.0, -30.0)
const DIVE_AT := Vector3(0.09, -0.17, -0.33)
const DIVE_TURN := Vector3(-10.0, 30.0, -34.0)
const CRAWL_AT := Vector3(0.08, -0.17, -0.34)
const CRAWL_TURN := Vector3(-6.0, 34.0, -28.0)
## Where the open hand reaches to during a mantle, in view space.
const REACH_AT := Vector3(-0.13, -0.125, -0.43)
const REACH_TURN := Vector3(-8.0, -14.0, 12.0)
const EASE_IN_SECONDS := 0.09
## Sounds of an action closing, which must be heard even when a reload is cut short.
const CLOSING_SOUNDS: Array[StringName] = [&"reload_bolt", &"bolt_home", &"pump_home", &"break_shut", &"cover_shut"]


## One action being played over the resting pose.
class Layer:
	var tag: StringName
	var action: Action
	var time: float = 0.0
	## Real seconds, for actions that keep their own clock.
	var clock: float = 0.0
	var age: float = 0.0
	var weight: float = 1.0
	var fading: bool = false
	var ease_in: float = 0.0


## The pose being put together this frame.
class Pose:
	var wrist: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
	var turn: Array[Quaternion] = [Quaternion.IDENTITY, Quaternion.IDENTITY]
	var shape: Array[int] = [0, 0]
	var at := {}
	var shown := {}
	var drawn: float = 1.0


var player: Player
var weapon: Weapon

var _material := ShaderMaterial.new()
var _gun := Node3D.new()
var _views := {}
var _view: GunView
var _data: WeaponData
var _arms := Arms.new()
var _knife: MeshInstance3D
var _grenade: MeshInstance3D
var _pin: MeshInstance3D
var _muzzle := Muzzle.new()
var _motion := Motion.new()
var _aim_blur := AimBlur.new()
var _life := Life.new()
## How far a wall ahead has the gun taken aside.
var _aside: float = 0.0
var _layers: Array[Layer] = []

var _since_shot: float = 9.0
var _since_dry: float = 9.0
var _trigger_pull: float = 0.0
## 0 up, 1 put away.
var _down: float = 1.0
## Coming up from fully away, which has its own little overshoot.
var _fresh_draw: bool = true
var _mantle: float = 0.0
## How far into the running pose, 0 to 1.
var _run: float = 0.0
var _dive: float = 0.0
var _slide: float = 0.0
var _crawl: float = 0.0
var _crawl_clock: float = 0.0
var _cylinder: float = 0.0
var _cylinder_to: float = 0.0
var _was_raising: bool = false
var _was_aim: float = 0.0
var _aiming_in: bool = false
var _phase: Weapon.Phase = Weapon.Phase.WHOLE
var _phase_elapsed: float = 0.0
var _reload_from_empty: bool = false
## The second pistol of a pair, and what each of the two is doing.
var _twin: GunView
var _twins := {}
var _side_shot: Array[float] = [9.0, 9.0]
var _pair_share: float = 0.0
var _pair_heard: Array[float] = [0.0, 0.0]
## 0 the hands as usual, 1 the left one on what hangs under the barrel.
var _under_share: float = 0.0


func _ready() -> void:
	player = owner as Player
	if player == null:
		player = get_parent().get_parent().get_parent() as Player
	_material.shader = GUN_SHADER
	_material.set_shader_parameter(&"view_fov", VIEW_FOV)
	add_child(_gun)
	add_child(_arms)
	var daylight := Daylight.new()
	daylight.player = player
	add_child(daylight)
	add_child(_aim_blur)
	_knife = _prop(&"knife", &"body", KNIFE)
	_grenade = _prop(&"m67", &"body", GRENADE)
	_pin = _prop(&"m67", &"pin", PIN)
	_muzzle.smoke_parent = self
	_gun.add_child(_muzzle)
	_muzzle.set_view_fov(VIEW_FOV)
	# Nothing shows until there is a weapon to pose it by.
	visible = false
	# The player's own children are ready after this node, so connect once everything is.
	_connect.call_deferred()


func _mesh(mesh: Mesh) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = _material
	node.layers = GunView.HELD_LAYER
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 2.0
	node.visible = false
	add_child(node)
	return node


## Something small held in the left hand: its real model if there is one, else the plain stand-in.
func _prop(id: StringName, part: StringName, otherwise: Mesh) -> MeshInstance3D:
	var node := _mesh(otherwise)
	var path := MODELS % id
	if ResourceLoader.exists(path):
		var model := load(path) as GunModel
		if model and model.parts.has(part):
			node.mesh = model.parts[part]
			node.material_override = model.skin
	return node


func _connect() -> void:
	for gun in player.weapons:
		gun.reload_started.connect(_on_reload_started.bind(gun))
		gun.reload_ended.connect(_on_reload_ended.bind(gun))
		gun.dry_fired.connect(_on_dry_fired)
		gun.action_worked.connect(_on_action_worked.bind(gun))
		gun.under_changed.connect(_on_under_changed.bind(gun))
	weapon = player.weapon
	player.weapon_changed.connect(_on_weapon_changed)
	player.grenade_thrown.connect(_on_grenade_thrown)
	player.revived.connect(_life.reborn)
	player.landed.connect(_motion.land)
	player.jumped.connect(_motion.jump)
	_preload()


# ---------------------------------------------------------------- guns

## The model of a gun, or a plain stand-in when there is none.
static func model_for(data: WeaponData) -> GunModel:
	if not data.fitted.is_empty():
		return AttachModels.model(data)
	var path := MODELS % data.id
	if ResourceLoader.exists(path):
		var found := load(path) as GunModel
		if found and found.parts.has(&"body"):
			return found
	return StandIn.model(data)


func _view_for(data: WeaponData) -> GunView:
	if not _views.has(data.key):
		var view := GunView.new()
		view.setup(model_for(data), _material)
		view.visible = false
		_gun.add_child(view)
		_views[data.key] = view
		if view.model.twin:
			var twin := GunView.new()
			twin.setup(view.model, _material)
			twin.visible = false
			add_child(twin)
			_twins[data.key] = twin
	return _views[data.key]


## Both carried guns are loaded ahead of time, so switching never stutters.
func _preload() -> void:
	for gun in player.weapons:
		if gun.data:
			_view_for(gun.data)


func _show_gun(data: WeaponData) -> void:
	if _view:
		_view.visible = false
	if _twin:
		_twin.visible = false
	_data = data
	_view = _view_for(data)
	_view.visible = true
	_twin = _twins.get(data.key)
	_side_shot = [9.0, 9.0]
	_under_share = 1.0 if weapon.under else 0.0
	_muzzle.position = _muzzle_of()
	_arms.take(_view.model, _view.rest)
	_layers.clear()
	_motion.clear()
	_down = 1.0
	_fresh_draw = true
	_cylinder = 0.0
	_cylinder_to = 0.0


func _on_weapon_changed(gun: Weapon) -> void:
	weapon = gun
	_show_gun(gun.data)


## Where the next shot comes out, in gun space.
func _muzzle_of() -> Vector3:
	if weapon.under:
		return _view.model.hinges[&"ub_mouth"]
	return _view.model.muzzle


## The other trigger: the numbers have changed places, the gun has not.
func _on_under_changed(_on: bool, gun: Weapon) -> void:
	if gun != weapon or _view == null:
		return
	_data = gun.data
	_drop(&"work")
	_drop(&"reload")
	_muzzle.position = _muzzle_of()
	_play(&"raise")


# ---------------------------------------------------------------- what happens

## Called by the player on every shot. end_point is where the bullet landed.
func on_fired(shot: int, end_point: Vector3) -> void:
	if _view == null:
		return
	var model := _view.model
	var data := weapon.data
	_since_shot = 0.0
	_cylinder_to += 60.0
	var camera := player.camera
	if _twin:
		_fire_one_of_pair(shot, end_point)
		return
	_motion.kick(player.aim, data.group, data.gun_kick)
	if weapon.under:
		_muzzle.position = _muzzle_of()
		_muzzle.fire(1.1, player.aim)
		return
	if model.flash > 0.0:
		_muzzle.position = model.muzzle
		_muzzle.fire(Muzzle.size_for(data.group) * model.flash, player.aim)
	if data.action == WeaponData.Action.SELF and data.shot == WeaponData.Shot.BULLET:
		_throw_case(model.port, Vector3(randf_range(2.6, 3.6), randf_range(1.0, 1.8), randf_range(0.2, 0.7)), model.brass)
		if shot % 3 == 0:
			Fx.tracer(camera.global_transform * to_world_view(_gun.transform * model.muzzle), end_point)
	if model.breech.is_finite() and data.shot == WeaponData.Shot.ROCKET:
		Fx.backblast(camera.global_transform * to_world_view(_gun.transform * model.breech), camera.global_basis.z)


## One of a pair fired: only that one jumps, flashes and throws its case.
func _fire_one_of_pair(shot: int, end_point: Vector3) -> void:
	var model := _view.model
	var side := weapon.last_side
	var gun := _gun.transform if side == 0 else _twin.transform
	_side_shot[side] = 0.0
	if model.flash > 0.0:
		_muzzle.position = _gun.transform.affine_inverse() * (gun * model.muzzle)
		_muzzle.fire(Muzzle.size_for(weapon.data.group) * model.flash, 0.0)
	if model.port.is_finite():
		_throw_case(model.port, Vector3(randf_range(2.6, 3.6), randf_range(1.0, 1.8), randf_range(0.2, 0.7)), model.brass, gun)
	if shot % 3 == 0:
		Fx.tracer(player.camera.global_transform * to_world_view(gun * model.muzzle), end_point)


## at is a place on the gun, throw a speed to the right, up and back.
func _throw_case(at: Vector3, throw: Vector3, kind: int, gun: Transform3D = _gun.transform) -> void:
	if not at.is_finite() or not _gun.visible:
		return
	var camera := player.camera
	var port := camera.global_transform * (to_world_view(gun * at) * BRASS_DISTANCE)
	Fx.casings.eject(Transform3D(camera.global_basis * gun.basis, port), camera.global_basis * throw + player.velocity, kind)


## Show the flash without a shot, for the loading cover.
func rehearse() -> void:
	_muzzle.fire(1.0, 0.0)


## The point in camera space that the world's field of view draws where the weapon's draws "at".
func to_world_view(at: Vector3) -> Vector3:
	var widen := tan(deg_to_rad(player.camera.fov) * 0.5) / tan(deg_to_rad(VIEW_FOV) * 0.5)
	return Vector3(at.x * widen, at.y * widen, at.z)


func _play(sound: StringName, otherwise: StringName = &"reload_foley") -> void:
	Sfx.play(sound if Sfx.SOUNDS.has(sound) else otherwise)


func _on_reload_started(from_empty: bool, _duration: float, gun: Weapon) -> void:
	if gun != weapon or _view == null:
		return
	_reload_from_empty = from_empty
	_drop(&"work")
	_drop(&"reload")
	if gun.data.reload_style == WeaponData.Reload.MAGAZINE and _twin == null:
		_add(&"reload", _whole_reload(gun, from_empty))
	_phase = Weapon.Phase.WHOLE


## Which way a whole reload goes: most guns have their own, some attachments change it.
func _whole_reload(gun: Weapon, from_empty: bool) -> Action:
	var data := gun.data
	if gun.under:
		return Extra.launcher_reload(_view.rest, data.reload_time, data.reload_commit)
	if gun.flipping:
		return Extra.flip(_view.rest, gun.reload_length, data.reload_commit * Weapon.TAPED_PACE)
	if &"speed_loader" in data.fitted:
		return Extra.speed_loader(_view.rest, data.reload_time, data.reload_commit)
	return Reloads.whole(_view.rest, data, from_empty)


func _on_reload_ended(completed: bool, gun: Weapon) -> void:
	if gun != weapon:
		return
	var layer := _playing(&"reload")
	# Cut after the rounds counted but before the bolt was pulled: it still has to be heard closing.
	if completed and layer:
		for sound: Array in layer.action.sounds:
			if sound[1] in CLOSING_SOUNDS and float(sound[0]) > layer.time:
				_play(sound[1], sound[2])
	_drop(&"reload")


func _on_action_worked(duration: float, gun: Weapon) -> void:
	if gun != weapon or _view == null:
		return
	_drop(&"work")
	_add(&"work", Extra.pump(_view.rest, duration) if gun.under else Chamber.work(_view.rest, gun.data, duration))


func _on_dry_fired() -> void:
	_since_dry = 0.0
	Sfx.play(&"dry_fire")


func _on_grenade_thrown() -> void:
	# The throw starts on the pose the cooking hand is in, so it takes over at once.
	_layers = _layers.filter(func(layer: Layer) -> bool: return layer.tag != &"cook")
	_add(&"throw", GearHands.throw(player))


# ---------------------------------------------------------------- the layers

func _add(tag: StringName, action: Action, ease_in: float = 0.0) -> Layer:
	var layer := Layer.new()
	layer.tag = tag
	layer.action = action
	layer.ease_in = ease_in
	_layers.append(layer)
	return layer


func _playing(tag: StringName) -> Layer:
	for layer in _layers:
		if layer.tag == tag and not layer.fading:
			return layer
	return null


## Ease it out. It is gone within Weapon.CUT_RECOVERY.
func _drop(tag: StringName) -> void:
	for layer in _layers:
		if layer.tag == tag:
			layer.fading = true


func _advance(layer: Layer, time: float) -> void:
	for sound: Array in layer.action.sounds:
		if float(sound[0]) > layer.time and float(sound[0]) <= time:
			_play(sound[1], sound[2])
	for casing: Array in layer.action.casings:
		if float(casing[0]) > layer.time and float(casing[0]) <= time:
			_throw_case(casing[1], casing[2], casing[3])
	layer.time = maxf(time, layer.time)


## How much of a layer to show, eased.
func _weight(layer: Layer) -> float:
	var weight := smoothstep(0.0, 1.0, layer.weight)
	if layer.ease_in > 0.0:
		weight *= smoothstep(0.0, 1.0, layer.age / layer.ease_in)
	if layer.action.view_hands:
		# Hands that come from outside the picture leave it the same way.
		if layer.tag != &"cook":
			weight *= smoothstep(0.0, 1.0, (layer.action.length - layer.time) / 0.14)
	return weight


func _tick_layers(delta: float) -> void:
	var into := Engine.get_physics_interpolation_fraction() / Engine.physics_ticks_per_second
	_tick_reload(into)
	_tick_melee(into)
	_tick_cook(into)
	GearHands.tick(self, into)
	for i in range(_layers.size() - 1, -1, -1):
		var layer := _layers[i]
		layer.age += delta
		if layer.fading:
			layer.weight = move_toward(layer.weight, 0.0, delta / Weapon.CUT_RECOVERY)
			if layer.weight <= 0.0:
				_layers.remove_at(i)
		elif layer.tag in CLOCKED:
			layer.clock += delta
			_advance(layer, layer.action.authored(layer.clock))
			if layer.time >= layer.action.length:
				_layers.remove_at(i)


## A first draw or a look over the gun gives way to whatever the player does.
func _tick_life(delta: float) -> void:
	_aside = _life.aside(delta, player)
	if player.aim > 0.02 or player.sprinting or _since_shot < 0.1 or player.hands_busy() \
			or weapon.state == Weapon.State.RELOADING or weapon.state == Weapon.State.LOWERING:
		_drop(&"first")
	if Life.busy(player):
		_drop(&"look")
	if _life.idle(delta, player) and _layers.is_empty() and _twin == null:
		_add(&"look", Life.look_over())


func _tick_reload(into: float) -> void:
	if weapon.state != Weapon.State.RELOADING:
		_drop(&"reload")
		return
	var layer := _playing(&"reload")
	if weapon.data.reload_style == WeaponData.Reload.MAGAZINE:
		if layer:
			_advance(layer, layer.action.authored(weapon.reload_elapsed + into))
		return
	# One round at a time: each step is its own action, joined pose to pose.
	if layer == null or weapon.phase != _phase or weapon.phase_elapsed < _phase_elapsed - 0.001:
		if layer:
			_layers.erase(layer)
		_phase = weapon.phase
		layer = _add(&"reload", Extra.shell(_view.rest, _phase, weapon.phase_length) if weapon.under
				else Reloads.phase(_view.rest, weapon.data, _phase, _reload_from_empty, weapon.phase_length))
	_phase_elapsed = weapon.phase_elapsed
	_advance(layer, layer.action.authored(weapon.phase_elapsed + into))


func _tick_melee(into: float) -> void:
	var layer := _playing(&"melee")
	if player.melee_time < 0.0:
		_drop(&"melee")
		return
	if layer == null or player.melee_time < layer.clock:
		if layer:
			_layers.erase(layer)
		_drop(&"work")
		_drop(&"flourish")
		var action: Action
		match player.melee_kind:
			&"slash_right": action = Knife.slash(true)
			&"slash_left": action = Knife.slash(false)
			&"stab": action = Knife.stab()
			_: action = Other.stab() if weapon.data.shot == WeaponData.Shot.BLADE else Knife.quick()
		# The quick one starts from the grip: two frames to leave it, so nothing jumps.
		layer = _add(&"melee", action, 0.033 if action.view_hands else 0.0)
	layer.clock = player.melee_time
	var time := player.melee_time + into
	if player.melee_hit and time > Knife.HANG_AT:
		# The body holds the blade for an instant.
		time = maxf(Knife.HANG_AT, time - Knife.HANG)
	elif player.melee_kind == &"quick" and player.melee_length > Player.MELEE_SECONDS and time > 0.22:
		# A miss takes a little longer to come back from.
		time = 0.22 + (time - 0.22) * (Player.MELEE_SECONDS - 0.22) / (Player.MELEE_MISS_SECONDS - 0.22)
	_advance(layer, time)


func _tick_cook(into: float) -> void:
	if player.cook_time < 0.0:
		_drop(&"cook")
		return
	var layer := _playing(&"cook")
	if layer == null:
		_drop(&"work")
		_drop(&"throw")
		layer = _add(&"cook", GearHands.cook(player), EASE_IN_SECONDS * 1.6)
	_advance(layer, minf(player.cook_time + into, layer.action.length))


# ---------------------------------------------------------------- every frame

## Called by the player every frame, after the camera has moved.
func update_view(delta: float) -> void:
	if weapon == null:
		return
	visible = true
	_preload()
	if _view == null or weapon.data.key != _data.key:
		_show_gun(weapon.data)
	_data = weapon.data
	_under_share = move_toward(_under_share, 1.0 if weapon.under else 0.0, delta / Weapon.UNDER_SECONDS)
	for side in 2:
		_side_shot[side] += delta
	_since_shot += delta
	_since_dry += delta
	_tick_sounds()
	_tick_raise(delta)
	_tick_body(delta)
	_tick_life(delta)
	_tick_layers(delta)
	_motion.update(delta, player)
	_pose_gun()
	_pose(delta)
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
		_fresh_draw = _down > 0.99
		_motion.clear()
		Sfx.play(&"raise")
		if player.knife_out():
			_drop(&"flourish")
			_add(&"flourish", Knife.flourish())
		elif _view and _twin == null:
			var first := _life.first_draw(_view.rest, _data.key)
			if first:
				_add(&"first", first)
	_was_raising = raising
	if weapon.state == Weapon.State.LOWERING or weapon.state == Weapon.State.STOWED or player.using:
		_down = move_toward(_down, 1.0, delta / weapon.lower_seconds())
		_fresh_draw = false
	else:
		_down = move_toward(_down, 0.0, delta / weapon.raise_seconds())


func _tick_body(delta: float) -> void:
	_mantle = move_toward(_mantle, 1.0 if player.mantling else 0.0, delta / (0.12 if player.mantling else 0.26))
	_dive = move_toward(_dive, 1.0 if player.diving else 0.0, delta / (0.14 if player.diving else 0.34))
	_slide = move_toward(_slide, 1.0 if player.slide.on else 0.0, delta / (0.14 if player.slide.on else 0.24))
	var speed := Vector2(player.velocity.x, player.velocity.z).length()
	var crawling := player.level > 1.5 and speed > 0.25 and player.aim < 0.01 and not player.diving
	_crawl = move_toward(_crawl, 1.0 if crawling else 0.0, delta / 0.28)
	# Its own value, not gun_ready, which also drops while a knife or grenade is out.
	_run = move_toward(_run, 1.0 if player.sprinting else 0.0, delta / weapon.data.sprint_out_time)
	_crawl_clock += delta * speed * 7.0


func _pose_gun() -> void:
	var model := _view.model
	var group := weapon.data.group
	var aim := Player.eased_aim(player.aim)
	var blade := player.knife_out()
	var hip := Knife.HIP if blade else Poses.hip(group)
	var reach := PISTOL_REACH if model.hold == GunModel.Hold.PISTOL and not blade else 0.0
	var aim_at := Vector3(0.0, -model.sight_height, -model.eye_relief - reach - model.rear_sight_z)
	var rear := model.eye_relief + reach
	_aim_blur.focus(player.aim, rear, rear + model.rear_sight_z - model.front_sight_z)
	# The launcher is aimed through its own ladder, which stands beside the gun.
	var ladder := smoothstep(0.0, 1.0, _under_share) if model.hinges.has(&"leaf_bead") else 0.0
	if ladder > 0.0:
		var bead: Vector3 = model.hinges[&"leaf_bead"]
		aim_at = aim_at.lerp(-bead - Vector3(0.0, 0.0, Leaf.EYE), ladder)
	var at := (hip[0] + model.hip_offset + UNDER_HIP * ladder).lerp(aim_at, aim)
	if _twin:
		at.x += PAIR_SPREAD
	var turn := (hip[1] + model.hip_turn) * (1.0 - aim)
	# Coming up to the eye, the gun dips and cants a little on the way.
	var arc := sin(aim * PI)
	at.y -= arc * 0.012
	turn.z -= arc * 5.0

	var mantle := smoothstep(0.0, 1.0, _mantle)
	var sprint := smoothstep(0.0, 1.0, _run) * (1.0 - mantle)
	var running := Knife.SPRINT if blade else Poses.sprint(group)
	at = at.lerp(running[0], sprint)
	turn = turn.lerp(running[1], sprint)
	# Sliding: the gun low at the right, rolled so that its top leans over, still ready.
	var slid := smoothstep(0.0, 1.0, _slide) * (1.0 - aim) * (1.0 - mantle)
	var sliding := Knife.SLIDE if blade else Poses.slide(group)
	at += sliding[0] * slid
	turn += sliding[1] * slid
	var crawl := smoothstep(0.0, 1.0, _crawl)
	at = at.lerp(CRAWL_AT + Vector3(sin(_crawl_clock) * 0.022, absf(cos(_crawl_clock)) * 0.014, 0.0), crawl)
	turn = turn.lerp(CRAWL_TURN + Vector3(0.0, sin(_crawl_clock) * 5.0, cos(_crawl_clock) * 4.0), crawl)
	var dive := smoothstep(0.0, 1.0, _dive)
	at = at.lerp(DIVE_AT, dive).lerp(MANTLE_AT, mantle)
	turn = turn.lerp(DIVE_TURN, dive).lerp(MANTLE_TURN, mantle)

	# Drawing: up from below, a touch past, then settle. Putting away just drops.
	var away := smoothstep(0.0, 1.0, _down)
	if _fresh_draw:
		# Starts gently, so the first frames do not leap.
		var back := -lerpf(_down, smoothstep(0.0, 1.0, _down), 0.6)
		away = -back * back * (2.2 * back + 1.2)
	var low := Knife.LOW if blade else Poses.lowered(group)
	at = at.lerp(low[0], away)
	turn = turn.lerp(low[1], away)
	at += Life.ASIDE_MOVE * _aside
	turn += Life.ASIDE_TURN * _aside

	for layer in _layers:
		var action := layer.action
		if not action.gun_move.is_empty():
			var weight := _weight(layer)
			at += (Action.sample(action.gun_move, layer.time) as Vector3) * weight
			turn += (Action.sample(action.gun_turn, layer.time) as Vector3) * weight
			# A cooking grenade is never quite still.
			if layer.tag == &"cook" and player.cook_time > 0.5:
				turn.x += sin(player.cook_time * 23.0) * 0.25 * weight

	at += _motion.move
	turn += _motion.turn
	if _twin:
		_pose_pair(at, turn)
		return
	var pivot := Vector3.ZERO.lerp(Vector3(0.0, model.sight_height, model.front_sight_z), aim)
	var base := Transform3D(Action.basis_of(turn), at)
	var extra := Transform3D(Action.basis_of(_motion.kick_turn), pivot) * Transform3D(Basis.IDENTITY, -pivot)
	base = base * extra
	base.origin.z += _motion.kick_back
	_gun.transform = base


## Two pistols: the right one where one would be, the left one its mirror, each with its own kick. To load
## them both drop out of sight with a flick that throws the empty magazines, and come back one at a time.
func _pose_pair(at: Vector3, turn: Vector3) -> void:
	var share := weapon.reload_elapsed / maxf(weapon.reload_length, 0.01) if weapon.state == Weapon.State.RELOADING else 0.0
	var away := 0.0
	for tag: StringName in [&"melee", &"cook", &"throw"]:
		if _playing(tag):
			away = 1.0
	var knifing := _playing(&"melee") != null
	for side in 2:
		var mirror := 1.0 if side == 0 else -1.0
		var since := _side_shot[side]
		var kick := since / 0.03 if since < 0.03 else exp(-(since - 0.03) * 17.0)
		var down := _pair_dip(share, side)
		# The flick: muzzle up and outwards as the hand starts down, then below the screen.
		var flick := sin(clampf(share / PAIR_FLICK, 0.0, 1.0) * PI)
		var place := Vector3(at.x * mirror, at.y, at.z) + Vector3(0.0, -0.3, 0.02) * down + Vector3(mirror * 0.012, 0.02, 0.0) * flick + Vector3(0.0, 0.004, 0.03) * kick
		var lean := Vector3(turn.x + 34.0 * flick - 30.0 * down + 7.5 * kick, turn.y * mirror - 8.0 * flick * mirror, turn.z * mirror - 22.0 * flick * mirror)
		if side == 1 or knifing:
			# The grenade needs the left hand and the knife the right: that pistol drops out of the way.
			if side == 1:
				_pair_share = move_toward(_pair_share, away, get_process_delta_time() / 0.14)
			place.y -= 0.35 * _pair_share
		var node: Node3D = _gun if side == 0 else _twin
		node.transform = Transform3D(Action.basis_of(lean), place)


## How far below the screen one of the pair is, 0 to 1. They go down together; the right one is back first.
func _pair_dip(share: float, side: int) -> float:
	var back := PAIR_BACK[side]
	return smoothstep(PAIR_FLICK * 0.4, 0.3, share) * (1.0 - smoothstep(back - 0.14, back + 0.06, share))


## The parts of one of a pair: the slide, hammer and trigger on its own clock, and its magazine.
func _pose_pair_parts(view: GunView, side: int) -> void:
	var model := view.model
	var since := _side_shot[side]
	var rounds := weapon.left_ammo if side == 1 else weapon.ammo - weapon.left_ammo
	var travel := maxf(sin(clampf(since / 0.07, 0.0, 1.0) * PI), 0.0) * model.bolt_travel
	if rounds == 0 and model.locks_open and since > 0.035:
		travel = model.bolt_travel
	view.set_part(&"bolt", Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, travel)), true)
	var trigger := Transform3D(Basis(Vector3.RIGHT, -0.24 if since < 0.08 else 0.0), model.trigger_pivot) * Transform3D(Basis.IDENTITY, -model.trigger_pivot)
	view.set_part(&"trigger", trigger, true)
	view.set_part(&"round", Transform3D.IDENTITY, false)
	view.set_part(&"round2", Transform3D.IDENTITY, false)
	var share := weapon.reload_elapsed / maxf(weapon.reload_length, 0.01) if weapon.state == Weapon.State.RELOADING else 0.0
	# The empty magazine flies out of the grip on the way down; the fresh one is in when the gun is back.
	var falling := smoothstep(PAIR_FLICK * 0.5, 0.3, share) if share < 0.3 else 0.0
	view.set_part(&"magazine", Transform3D(Basis.IDENTITY, model.load_way.normalized() * 0.34 * falling), true)
	var open := smoothstep(0.02, 0.1, share) * (1.0 - smoothstep(PAIR_BACK[side] - 0.1, PAIR_BACK[side], share))
	view.set_part(&"cylinder", _about(&"cylinder", Reloads.CRANE_OPEN * open, Vector3.ZERO), true)
	view.set_part(&"loader", Transform3D.IDENTITY, false)
	# Out, in, and the slide home, each gun heard in its turn.
	var sounds := {0.08 + side * 0.05: &"reload_mag_out", PAIR_BACK[side] - 0.17: &"reload_mag_in", PAIR_BACK[side] + 0.02: &"reload_bolt"}
	if share < _pair_heard[side]:
		_pair_heard[side] = 0.0
	for moment: float in sounds:
		if share >= moment and _pair_heard[side] < moment:
			_play(sounds[moment])
	_pair_heard[side] = share


## The parts as the gun itself leaves them, with no hands working on them.
func _rest_pose(delta: float) -> Pose:
	var model := _view.model
	var rest := _view.rest
	var data := weapon.data
	var pose := Pose.new()
	for side in 2:
		pose.wrist[side] = rest.wrist[side]
		pose.turn[side] = Quaternion(Action.basis_of(rest.turn[side]))
		pose.shape[side] = rest.shape[side]
	if player.knife_out():
		pose.wrist[1] = Knife.wrist()
		pose.shape[1] = Hands.Shape.FIST
	for part: StringName in _view.parts:
		pose.at[part] = Transform3D.IDENTITY
		pose.shown[part] = true
	var loaded := weapon.ammo > 0
	for part: StringName in [&"projectile", &"belt"]:
		if pose.shown.has(part):
			pose.shown[part] = loaded
	for part: StringName in [&"round", &"round2", &"ub_round", &"loader"]:
		if pose.shown.has(part):
			pose.shown[part] = false
	if _under_share > 0.0:
		var share := smoothstep(0.0, 1.0, _under_share)
		pose.wrist[0] = pose.wrist[0].lerp(Extra.palm(rest), share)
		if share > 0.5:
			pose.shape[0] = Hands.Shape.GRIP
	pose.drawn = 1.0 if loaded else 0.0

	# The bolt snaps back and home with each shot, and stays back when empty.
	var travel := 0.0
	if data.action == WeaponData.Action.SELF:
		travel = maxf(sin(clampf(_since_shot / 0.07, 0.0, 1.0) * PI), 0.0) * model.bolt_travel
		if weapon.ammo == 0 and model.locks_open and _since_shot > 0.035:
			travel = model.bolt_travel
	pose.at[&"bolt"] = Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, travel))
	var fallen := clampf(1.0 - _since_shot / 0.12, 0.0, 1.0)
	pose.at[&"hammer"] = _about(&"hammer", Vector3(-40.0 * fallen, 0.0, 0.0), Vector3.ZERO)
	_cylinder = move_toward(_cylinder, _cylinder_to, delta * 60.0 / 0.07)
	var centre: Vector3 = rest.place(&"cylinder", model.load_point)
	pose.at[&"cylinder"] = Transform3D(Basis(Vector3.BACK, deg_to_rad(_cylinder)), centre) * Transform3D(Basis.IDENTITY, -centre)

	var held := player.pressed(&"fire") and weapon.state == Weapon.State.READY and not weapon.blocked
	var wanted := 1.0 if held or _since_shot < 0.06 or _since_dry < 0.12 else 0.0
	_trigger_pull = move_toward(_trigger_pull, wanted, delta / 0.035)
	var pivot := model.trigger_pivot
	var pull := Basis(Vector3.RIGHT, -0.24 * _trigger_pull)
	if weapon.under:
		pivot = model.hinges[&"ub_trigger"]
		pose.at[&"ub_trigger"] = Transform3D(pull, pivot) * Transform3D(Basis.IDENTITY, -pivot)
	else:
		pose.at[&"trigger"] = Transform3D(pull, pivot) * Transform3D(Basis.IDENTITY, -pivot)
	return pose


## The pivot a part turns about during an action.
func _pivot(part: StringName) -> Vector3:
	var model := _view.model
	var rest := _view.rest
	match part:
		&"barrels": return rest.place(&"barrels", model.load_point + Vector3(0.0, -0.035, -0.03))
		&"cover": return rest.place(&"cover", Vector3(0.0, model.sight_height - 0.035, -0.11))
		&"handle": return rest.place(&"lever", model.handle)
		&"cylinder": return rest.place(&"crane", rest.place(&"cylinder", model.load_point) + Vector3(0.0, -0.026, 0.0))
		&"bolt": return rest.place(&"bolt", Vector3(0.0, model.muzzle.y, model.handle.z))
		&"hammer": return rest.place(&"hammer", Vector3(0.0, model.muzzle.y, 0.04))
	return rest.place(part, Vector3.ZERO)


func _about(part: StringName, degrees: Vector3, move: Vector3) -> Transform3D:
	var pivot := _pivot(part)
	return Transform3D(Action.basis_of(degrees), pivot + move) * Transform3D(Basis.IDENTITY, -pivot)


## Lay one action over the pose.
func _blend(pose: Pose, layer: Layer, weight: float) -> void:
	var action := layer.action
	var time := layer.time
	for side in 2:
		if action.hand_move[side].is_empty():
			continue
		var wrist: Vector3 = Action.sample(action.hand_move[side], time)
		var turn := Quaternion(Action.basis_of(Action.sample(action.hand_turn[side], time)))
		if action.view_hands:
			var placed := _gun.transform.affine_inverse() * Transform3D(Basis(turn), wrist)
			wrist = placed.origin
			turn = placed.basis.get_rotation_quaternion()
		pose.wrist[side] = pose.wrist[side].lerp(wrist, weight)
		pose.turn[side] = pose.turn[side].slerp(turn, weight)
		var shape := action.shape_at(side, time)
		if shape >= 0 and weight > 0.45:
			pose.shape[side] = shape

	var touched := {}
	for part: StringName in action.moves:
		touched[part] = true
	for part: StringName in action.turns:
		touched[part] = true
	for part: StringName in touched:
		var move := Vector3.ZERO
		if action.moves.has(part):
			move = Action.sample(action.moves[part], time)
		if part == &"string":
			pose.drawn = lerpf(pose.drawn, move.x, weight)
			continue
		var degrees := Vector3.ZERO
		if action.turns.has(part):
			degrees = Action.sample(action.turns[part], time)
		var here: Transform3D = pose.at.get(part, Transform3D.IDENTITY)
		pose.at[part] = here.interpolate_with(_about(part, degrees, move), weight)
	for carry: Array in action.carries:
		if time < float(carry[1]) or time >= float(carry[2]):
			continue
		var side: int = carry[3]
		var hand := Transform3D(Action.basis_of(Action.sample(action.hand_turn[side], time)), Action.sample(action.hand_move[side], time))
		var held: Transform3D = pose.at.get(carry[0], Transform3D.IDENTITY)
		pose.at[carry[0]] = held.interpolate_with(hand * (carry[4] as Transform3D), weight)
	for part: StringName in action.shows:
		var shown := action.shown_at(part, time)
		if shown >= 0 and weight >= 0.5:
			pose.shown[part] = shown == 1


func _pose(delta: float) -> void:
	var pose := _rest_pose(delta)
	var view := _view
	for layer in _layers:
		_blend(pose, layer, _weight(layer))
	_ride_spare(pose)
	# The ladder lies flat along the gun until the launcher is taken up.
	if view.model.hinges.has(&"leaf"):
		var foot: Vector3 = view.model.hinges[&"leaf"]
		var fold := Basis(Vector3.RIGHT, -PI * 0.5 * (1.0 - smoothstep(0.0, 1.0, _under_share)))
		pose.at[&"leaf"] = Transform3D(fold, foot) * Transform3D(Basis.IDENTITY, -foot)
	# A hand on a pump rides it.
	if (view.model.hold == GunModel.Hold.PUMP or view.model.ride_pump) and _under_share == 0.0 and _playing(&"work") == null and _playing(&"reload") == null:
		pose.wrist[0] += (pose.at.get(&"pump", Transform3D.IDENTITY) as Transform3D).origin

	var mantle := smoothstep(0.0, 1.0, _mantle)
	if mantle > 0.0:
		var reach := _gun.transform.affine_inverse() * Transform3D(Action.basis_of(REACH_TURN), REACH_AT)
		pose.wrist[0] = pose.wrist[0].lerp(reach.origin, mantle)
		pose.turn[0] = pose.turn[0].slerp(reach.basis.get_rotation_quaternion(), mantle)
		if mantle > 0.35:
			pose.shape[0] = Hands.Shape.FLAT

	for part: StringName in view.parts:
		view.set_part(part, pose.at[part], pose.shown[part])
	view.set_string(pose.drawn)

	var scoped := weapon.data.scoped and player.aim > SCOPE_HIDES
	_gun.visible = not scoped
	if scoped:
		_arms.hide_all()
	else:
		var aim := Player.eased_aim(player.aim)
		var home := Poses.hip(_data.group)[0].lerp(Vector3(0.0, -view.model.sight_height, -0.22), aim)
		for side in 2:
			if side == 0 and _twin and _pair_share < 0.5:
				_arms.pose_mirrored(_twin.transform, 1.0 if _side_shot[1] < 0.08 else 0.0, home * Vector3(-1.0, 1.0, 1.0) + view.rest.wrist[side])
				continue
			_arms.pose(side, _gun.transform, pose.wrist[side], pose.turn[side], pose.shape[side], _trigger_pull, aim, home + view.rest.wrist[side])
	if _twin:
		_twin.visible = _gun.visible
		_pose_pair_parts(view, 0)
		_pose_pair_parts(_twin, 1)
	_pose_props(pose)
	GearHands.dress(self, pose)


## Once a taped pair has been changed over, the spare is in the gun and the empty one hangs on the other
## side, until a whole new pair comes from the pouch.
func _ride_spare(pose: Pose) -> void:
	var shift: Vector3 = _view.model.hinges.get(&"spare_shift", Vector3.ZERO)
	if shift == Vector3.ZERO or not weapon.spare_in():
		return
	if weapon.state == Weapon.State.RELOADING:
		# The quick change carries the pair across itself; a whole one swaps it while it is out of sight.
		if weapon.flipping or weapon.reload_elapsed > weapon.reload_length * NEW_PAIR_AT:
			return
	pose.at[&"magazine"] = Transform3D(Basis.IDENTITY, shift) * (pose.at[&"magazine"] as Transform3D)


## The knife rides in the right hand and the grenade in the left.
func _pose_props(pose: Pose) -> void:
	var hand := _arms.turned[0] * _gun.transform * Transform3D(Basis(pose.turn[0]), pose.wrist[0])
	var melee := _playing(&"melee")
	# The blade is only there while it crosses.
	_knife.visible = melee != null and melee.action.view_hands and pose.shape[1] == Hands.Shape.FIST \
			and melee.time > 0.012 and melee.time < 0.2
	if _knife.visible:
		_knife.transform = _gun.transform * Transform3D(Basis(pose.turn[1]), pose.wrist[1]) * Transform3D(Basis.IDENTITY, -Knife.wrist())
	var throwing := _playing(&"throw") != null
	var layer := _playing(&"throw") if throwing else _playing(&"cook")
	_grenade.visible = layer != null and pose.shape[0] == Hands.Shape.BELOW and not (throwing and layer.time > Thrown.LEAVES)
	_pin.visible = false
	if not _grenade.visible:
		return
	_grenade.transform = hand * Transform3D(Basis.IDENTITY, -Hands.WRISTS[Hands.Shape.BELOW] + Vector3(0.0, 0.034, 0.0))
	if not throwing:
		var pulled := clampf((layer.time - 0.25) / 0.14, 0.0, 1.0)
		_pin.visible = pulled < 1.0
		_pin.transform = _grenade.transform.translated(Vector3(0.14, 0.03, 0.02) * pulled * pulled)
