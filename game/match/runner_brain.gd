class_name RunnerBrain
extends RefCounted
## A very simple stand-in mind: runs from place to place and shoots at whoever it sees. It steers any
## fighter through the same controls a bot uses, so whole matches can be played before the real bots exist.

const LOOK_EVERY := 0.2
const SIGHT := 60.0
## Half of the field of view, in degrees.
const WIDE := 100.0
## Degrees a second it can turn.
const TURN := 320.0
const ARRIVED := 1.5

var reaction: float = 0.45
## How far off its aim is, in degrees.
var error: float = 3.0

var _map: BattleMap
var _path := PackedVector3Array()
var _leg: int = 0
var _target: Fighter
var _seen_for: float = 0.0
var _look_in: float = 0.0
var _off := Vector2.ZERO
var _stuck_for: float = 0.0
var _rng := RandomNumberGenerator.new()


func _init(on_map: BattleMap, skill: int, random_seed: int) -> void:
	_map = on_map
	reaction = [0.7, 0.45, 0.28, 0.2][skill]
	error = [5.0, 3.0, 1.8, 1.0][skill]
	_rng.seed = random_seed
	_look_in = _rng.randf() * LOOK_EVERY


func think(who: Fighter, delta: float) -> void:
	_look_in -= delta
	if _look_in <= 0.0:
		_look_in = LOOK_EVERY
		_look(who)
	who.script_buttons.clear()
	if is_instance_valid(_target) and not _target.down:
		_seen_for += delta
		_fight(who, delta)
	else:
		_seen_for = 0.0
		_wander(who, delta)
	if who.weapon.ammo == 0:
		who.script_buttons[&"reload"] = true


## Choose the nearest enemy in view.
func _look(who: Fighter) -> void:
	var best: Fighter = null
	var nearest := SIGHT
	var eye := who.eyes()
	var ahead := Vector3.FORWARD.rotated(Vector3.UP, deg_to_rad(who.yaw))
	var space := who.get_world_3d().direct_space_state
	for node: Node in who.get_tree().get_nodes_in_group(&"fighters"):
		var other := node as Fighter
		if other == who or other.down or Teams.friends(who, other):
			continue
		var to := other.eyes() - eye
		if to.length() >= nearest or (other != _target and ahead.angle_to(to * Vector3(1, 0, 1)) > deg_to_rad(WIDE)):
			continue
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, other.eyes() + Vector3.DOWN * 0.3, 1)).is_empty():
			best = other
			nearest = to.length()
	if best != _target:
		_seen_for = 0.0
	_target = best
	_off = Vector2(_rng.randfn(0.0, error), _rng.randfn(0.0, error * 0.6))


func _fight(who: Fighter, delta: float) -> void:
	var to := _target.eyes() + Vector3.DOWN * 0.35 - who.eyes()
	var off := _turn(who, rad_to_deg(atan2(-to.x, -to.z)) + _off.x,
			rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length())) + _off.y, delta)
	who.script_move = Vector2(sin(_seen_for * 2.5) * 0.7, 0.4 if to.length() > 14.0 else 0.0)
	if _seen_for < reaction:
		return
	if to.length() > 12.0:
		who.script_buttons[&"aim"] = true
	# Bursts, with a breath between, and a fresh press for guns that fire once a pull.
	if off < 6.0 and fmod(_seen_for, 0.7) < 0.45 and (who.weapon.data.fire_mode == WeaponData.FireMode.AUTO or Engine.get_physics_frames() % 12 < 6):
		who.script_buttons[&"fire"] = true
	if who.weapon.ammo == 0 and who.weapons[1 - who.slot].ammo > 0:
		who.script_buttons[&"weapon_2" if who.slot == 0 else &"weapon_1"] = true


func _wander(who: Fighter, delta: float) -> void:
	if _leg >= _path.size():
		_new_path(who)
	if _leg >= _path.size():
		who.script_move = Vector2.ZERO
		return
	var to := _path[_leg] - who.global_position
	to.y = 0.0
	if to.length() < ARRIVED:
		_leg += 1
		return
	var off := _turn(who, rad_to_deg(atan2(-to.x, -to.z)), 0.0, delta)
	who.script_move = Vector2(0.0, 1.0) if off < 60.0 else Vector2.ZERO
	if off < 20.0 and to.length() > 6.0:
		who.script_buttons[&"sprint"] = true
	_stuck_for = _stuck_for + delta if who.velocity.length() < 0.8 and off < 60.0 else 0.0
	if _stuck_for > 0.4:
		# Hop it, then go somewhere else.
		who.script_buttons[&"jump"] = true
		if _stuck_for > 1.2:
			_path = PackedVector3Array()
			_leg = 0
			_stuck_for = 0.0


## Turn towards these angles. Returns how far there is still to go, in degrees.
func _turn(who: Fighter, yaw: float, pitch: float, delta: float) -> float:
	var across := wrapf(yaw - who.yaw, -180.0, 180.0)
	who.yaw = wrapf(who.yaw + clampf(across, -TURN * delta, TURN * delta), -180.0, 180.0)
	who.pitch = move_toward(who.pitch, clampf(pitch, -60.0, 60.0), TURN * 0.5 * delta)
	return absf(wrapf(yaw - who.yaw, -180.0, 180.0))


## Off towards an enemy's part of the map, more often than not.
func _new_path(who: Fighter) -> void:
	_leg = 0
	var goal := _map.spawns[_rng.randi() % _map.spawns.size()].at.origin
	if _rng.randf() < 0.6:
		var others := who.get_tree().get_nodes_in_group(&"fighters").filter(
				func(node: Node) -> bool: return not (node as Fighter).down and not Teams.friends(who, node as Fighter) and node != who)
		if not others.is_empty():
			goal = (others[_rng.randi() % others.size()] as Fighter).global_position
	_path = PackedVector3Array()
	if _map.region:
		_path = NavigationServer3D.map_get_path(_map.region.get_navigation_map(), who.global_position, goal, true)
	if _path.is_empty():
		_path = PackedVector3Array([goal])
