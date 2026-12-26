class_name Weapon
extends Node
## The rules of one gun: when it can fire, where bullets go, what they do.
## It knows nothing about models or the screen, so bots can use it too.

signal fired(shot: int, end_point: Vector3)
signal dry_fired
signal raised
signal reload_started(from_empty: bool, duration: float)
signal reload_committed
signal reload_ended(completed: bool)

enum State { RAISING, READY, RELOADING }

const BULLET_MASK := 0b101
const SHOT_STREAK_RESET := 0.22
## A tap that comes a moment too early, as the gun is still coming up, counts for this long.
const TAP_MEMORY := 0.2

@export var data: WeaponData

var state: State = State.RAISING
var ammo: int = 0
var reserve: int = 0
var infinite_reserve: bool = false

## Set every tick by whoever holds the gun.
var trigger: bool = false
var blocked: bool = false
var aim: float = 0.0
var moving: float = 0.0
var airborne: bool = false
var crouched: bool = false

## Returns the Transform3D bullets leave from. Forward is -Z.
var get_muzzle_ray: Callable
var shooter: CollisionObject3D
## Hitboxes to ignore, so nobody shoots themself.
var ignore: Array[RID] = []

var shots_in_streak: int = 0
var reload_elapsed: float = 0.0
var reload_length: float = 0.0
var _reload_empty: bool = false
var _committed: bool = false
var _cooldown: float = 0.0
var _since_shot: float = 99.0
var _raise_left: float = 0.0
var _bloom: float = 0.0
var _dry_ready: bool = true
var _tap: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	refill()
	raise()


func refill() -> void:
	ammo = data.magazine
	reserve = data.reserve


func raise() -> void:
	state = State.RAISING
	_raise_left = data.raise_time


## Call once each time the trigger is pressed. Holding it is the trigger variable.
func pull_trigger() -> void:
	_tap = TAP_MEMORY


func _physics_process(delta: float) -> void:
	_since_shot += delta
	_cooldown -= delta
	_bloom = move_toward(_bloom, 0.0, delta * (4.0 + _bloom * 5.0))
	if _since_shot > SHOT_STREAK_RESET:
		shots_in_streak = 0

	match state:
		State.RAISING:
			_raise_left -= delta
			if _raise_left <= 0.0:
				state = State.READY
				raised.emit()
		State.RELOADING:
			_tick_reload(delta)

	var wants := _tap > 0.0 or (trigger and data.fire_mode == WeaponData.FireMode.AUTO)
	if not wants:
		# Leftover time only carries over while the trigger stays down, which keeps the rate exact.
		_cooldown = maxf(_cooldown, 0.0)
		if not trigger:
			_dry_ready = true
	elif ammo > 0:
		if state == State.RELOADING and _committed and _tap > 0.0:
			cancel_reload()
		if state == State.READY and not blocked:
			while _cooldown <= 0.0 and ammo > 0:
				_fire()
				_cooldown += data.seconds_per_shot()
				if data.fire_mode == WeaponData.FireMode.SEMI:
					break
		else:
			_cooldown = maxf(_cooldown, 0.0)
	elif state == State.READY and not blocked and _cooldown <= 0.0:
		_cooldown = 0.0
		if _dry_ready:
			_dry_ready = false
			dry_fired.emit()
		if _tap > 0.0 or _since_shot > 0.35:
			_tap = 0.0
			start_reload()
	_tap -= delta


func can_reload() -> bool:
	return state == State.READY and ammo < data.magazine and (reserve > 0 or infinite_reserve)


func start_reload() -> bool:
	if not can_reload():
		return false
	state = State.RELOADING
	_reload_empty = ammo == 0
	_committed = false
	reload_elapsed = 0.0
	reload_length = data.reload_empty_time if _reload_empty else data.reload_time
	reload_started.emit(_reload_empty, reload_length)
	return true


## Before the magazine is in, this throws the reload away. After, it just skips the end.
func cancel_reload() -> void:
	if state != State.RELOADING:
		return
	state = State.READY
	reload_ended.emit(_committed)


func reload_can_be_cut() -> bool:
	return state == State.RELOADING and _committed


## Spread right now, in degrees from the centre to the edge of the cone.
func spread() -> float:
	var hip := data.hip_spread + data.hip_spread_moving * moving + _bloom
	if airborne:
		hip += data.hip_spread_air
	elif crouched:
		hip *= data.crouch_spread_multiplier
	hip = minf(hip, data.hip_spread_max + (data.hip_spread_air if airborne else 0.0))
	return lerpf(hip, data.aim_spread, smoothstep(0.35, 1.0, aim))


func _tick_reload(delta: float) -> void:
	reload_elapsed += delta
	var commit := data.reload_empty_commit if _reload_empty else data.reload_commit
	if not _committed and reload_elapsed >= commit:
		_committed = true
		var needed := data.magazine - ammo
		var taken := needed if infinite_reserve else mini(needed, reserve)
		ammo += taken
		if not infinite_reserve:
			reserve -= taken
		reload_committed.emit()
	if reload_elapsed >= reload_length:
		state = State.READY
		reload_ended.emit(true)


func _fire() -> void:
	ammo -= 1
	_tap = 0.0
	_since_shot = 0.0
	var ray: Transform3D = get_muzzle_ray.call()
	var end_point := ray.origin - ray.basis.z * data.max_range
	var cone := spread()
	for i in data.pellets:
		end_point = _trace(ray, cone)
	_bloom = minf(_bloom + data.hip_spread_per_shot, data.hip_spread_max)
	fired.emit(shots_in_streak, end_point)
	shots_in_streak += 1
	Events.shot_fired.emit(shooter, ray.origin, 1.0)


func _trace(ray: Transform3D, cone: float) -> Vector3:
	var angle := _rng.randf() * TAU
	var offset := tan(deg_to_rad(cone)) * _rng.randf()
	var direction := (-ray.basis.z + ray.basis.x * cos(angle) * offset + ray.basis.y * sin(angle) * offset).normalized()
	var query := PhysicsRayQueryParameters3D.create(ray.origin, ray.origin + direction * data.max_range, BULLET_MASK)
	query.collide_with_areas = true
	query.exclude = ignore
	var found := shooter.get_world_3d().direct_space_state.intersect_ray(query)
	if found.is_empty():
		return ray.origin + direction * data.max_range

	var hit := HitInfo.new()
	hit.position = found.position
	hit.normal = found.normal
	hit.direction = direction
	hit.distance = ray.origin.distance_to(found.position)
	hit.surface = Surface.of(found.collider)
	hit.shooter = shooter
	hit.weapon = data
	Fx.impact(hit.position, hit.normal, hit.surface, direction, found.collider)
	Sfx.impact(hit.surface, hit.position)
	if found.collider.has_method(&"take_hit"):
		var zone: StringName = found.collider.zone if found.collider is Hitbox else &"chest"
		hit.damage = data.damage_at(hit.distance, zone)
		var result: Health.Result = found.collider.take_hit(hit)
		if shooter is Player and result != Health.Result.NONE:
			Events.player_hit.emit(result, hit)
	return hit.position
