class_name Weapon
extends Node
## The rules of one gun: when it can fire, where bullets go, what they do.
## It knows nothing about models or the screen, so bots can use it too.

signal fired(shot: int, end_point: Vector3)
signal dry_fired
## The pump or bolt is being worked by hand after a shot.
signal action_worked(duration: float)
signal raised
signal lowered
signal reload_started(from_empty: bool, duration: float)
## The magazine is in, or one more round is.
signal reload_committed
signal reload_ended(completed: bool)

enum State { RAISING, READY, RELOADING, LOWERING, STOWED }
## Where a one-round-at-a-time reload has got to. A magazine reload stays in WHOLE.
enum Phase { WHOLE, FIRST, NEXT, FINISH }

const BULLET_MASK := 0b101
const SHOT_STREAK_RESET := 0.22
## A tap that comes a moment too early, as the gun is still coming up, counts for this long.
const TAP_MEMORY := 0.2
## A shot that cuts a reload short waits this long, so the gun is back on line first.
const CUT_RECOVERY := 0.15
## Hip fire tightens again this long after the last shot, at this many degrees a second.
const BLOOM_HOLD := 0.11
const BLOOM_RECOVER := 11.0
const CROUCH_SPREAD := 0.83
const PRONE_SPREAD := 0.66
## A bullet goes through at most this many things.
const MAX_LEGS := 4
## Working a pump after loading from empty.
const CHAMBER_SECONDS := 0.4
const LOCK_SECONDS := 1.2
const LOCK_ANGLE := 6.0

@export var data: WeaponData

var state: State = State.STOWED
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
var prone: bool = false

## Returns the Transform3D bullets leave from. Forward is -Z.
var get_muzzle_ray: Callable
var shooter: CollisionObject3D
## Hitboxes to ignore, so nobody shoots themself.
var ignore: Array[RID] = []

var shots_in_streak: int = 0
var reload_elapsed: float = 0.0
var reload_length: float = 0.0
var phase: Phase = Phase.WHOLE
var phase_elapsed: float = 0.0
var phase_length: float = 0.0
## What a launcher is locked on to, and how far along the lock is, 0 to 1.
var lock_target: Node3D
var lock_progress: float = 0.0

var _reload_empty: bool = false
var _committed: bool = false
var _cooldown: float = 0.0
var _burst_left: int = 0
var _since_shot: float = 99.0
var _state_left: float = 0.0
var _bloom: float = 0.0
var _dry_ready: bool = true
var _tap: float = 0.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	if data:
		refill()


## Hold a different gun, full and put away.
func equip(gun: WeaponData) -> void:
	data = gun
	state = State.STOWED
	refill()
	_cooldown = 0.0
	_burst_left = 0
	_bloom = 0.0
	_tap = 0.0
	_since_shot = 99.0
	lock_target = null
	lock_progress = 0.0


func refill() -> void:
	ammo = data.magazine
	reserve = data.reserve


func raise() -> void:
	state = State.RAISING
	_state_left = data.raise_time
	_tap = 0.0


## Put it away. "lowered" follows when it is out of sight.
func lower() -> void:
	if state == State.RELOADING:
		cancel_reload()
	state = State.LOWERING
	_state_left = data.lower_time
	_burst_left = 0


## Call once each time the trigger is pressed. Holding it is the trigger variable.
func pull_trigger(remember: float = TAP_MEMORY) -> void:
	_tap = remember


func is_out() -> bool:
	return state != State.STOWED and state != State.LOWERING


func has_spare() -> bool:
	return reserve > 0 or infinite_reserve


func _physics_process(delta: float) -> void:
	_since_shot += delta
	_cooldown -= delta
	if _since_shot > BLOOM_HOLD:
		_bloom = move_toward(_bloom, 0.0, BLOOM_RECOVER * delta)
	if _since_shot > SHOT_STREAK_RESET:
		shots_in_streak = 0

	match state:
		State.RAISING:
			_state_left -= delta
			if _state_left <= 0.0:
				state = State.READY
				raised.emit()
		State.LOWERING:
			_state_left -= delta
			if _state_left <= 0.0:
				state = State.STOWED
				lowered.emit()
		State.RELOADING:
			_tick_reload(delta)
	if data.lock != WeaponData.Lock.NONE:
		_tick_lock(delta)
	_tick_trigger()
	_tap -= delta


func _tick_trigger() -> void:
	if _burst_left > 0 and state == State.READY and not blocked:
		_shoot_while_due()
		return
	var wants := _tap > 0.0 or (trigger and data.fire_mode == WeaponData.FireMode.AUTO)
	if not trigger:
		_dry_ready = true
	if not wants:
		# Leftover time only carries over while the trigger stays down, which keeps the rate exact.
		_cooldown = maxf(_cooldown, 0.0)
		return
	if ammo > 0:
		if _tap > 0.0 and reload_can_be_cut():
			cancel_reload()
			_cooldown = maxf(_cooldown, CUT_RECOVERY)
			# Keep the click alive through the wait.
			_tap = _cooldown + TAP_MEMORY
		if state != State.READY or blocked:
			_cooldown = maxf(_cooldown, 0.0)
		elif data.lock == WeaponData.Lock.NEEDED and lock_progress < 1.0:
			_tap = 0.0
			_click()
		elif _cooldown <= 0.0:
			_burst_left = data.burst_count if data.fire_mode == WeaponData.FireMode.BURST else 0
			_shoot_while_due()
	elif state == State.READY and not blocked and _cooldown <= 0.0:
		_cooldown = 0.0
		_click()
		if _tap > 0.0 or _since_shot > 0.35:
			_tap = 0.0
			start_reload()


func _shoot_while_due() -> void:
	while _cooldown <= 0.0 and ammo > 0:
		_fire()
		_cooldown += data.seconds_per_shot()
		if data.fire_mode == WeaponData.FireMode.BURST:
			_burst_left -= 1
			if _burst_left <= 0 or ammo == 0:
				_burst_left = 0
				_cooldown = data.burst_pause
				return
		elif data.fire_mode == WeaponData.FireMode.SEMI:
			return
	if ammo == 0:
		_burst_left = 0


func _click() -> void:
	if _dry_ready:
		_dry_ready = false
		dry_fired.emit()


# ---------------------------------------------------------------- reloading

func can_reload() -> bool:
	return state == State.READY and _burst_left == 0 and ammo < data.magazine and has_spare()


func start_reload() -> bool:
	if not can_reload():
		return false
	state = State.RELOADING
	_reload_empty = ammo == 0
	_committed = false
	reload_elapsed = 0.0
	if data.reload_style == WeaponData.Reload.ROUNDS:
		var missing := data.magazine - ammo
		if not infinite_reserve:
			missing = mini(missing, reserve)
		reload_length = data.first_round_time + data.next_round_time * (missing - 1) + data.finish_time
		_enter(Phase.FIRST, data.first_round_time)
	else:
		reload_length = data.reload_empty_time if _reload_empty else data.reload_time
		_enter(Phase.WHOLE, reload_length)
	reload_started.emit(_reload_empty, reload_length)
	return true


## Before the new rounds are in, this throws the reload away. After, it just skips the end.
func cancel_reload() -> void:
	if state != State.RELOADING:
		return
	state = State.READY
	if data.reload_style == WeaponData.Reload.ROUNDS and _reload_empty and _committed and data.action == WeaponData.Action.PUMP and phase != Phase.FINISH:
		_cooldown = CHAMBER_SECONDS
		action_worked.emit(CHAMBER_SECONDS)
	reload_ended.emit(_committed)


func reload_can_be_cut() -> bool:
	return state == State.RELOADING and (_committed or (data.reload_style == WeaponData.Reload.ROUNDS and ammo > 0))


func _enter(next: Phase, length: float) -> void:
	# Time past the end of the last step counts towards this one, so long reloads stay exact.
	phase_elapsed = 0.0 if next == Phase.FIRST or next == Phase.WHOLE else phase_elapsed - phase_length
	phase = next
	phase_length = length


func _tick_reload(delta: float) -> void:
	reload_elapsed += delta
	phase_elapsed += delta
	if phase == Phase.WHOLE:
		if not _committed and phase_elapsed >= data.reload_commit:
			_load_rounds(data.magazine - ammo)
		if phase_elapsed >= phase_length:
			_finish_reload()
		return
	if phase_elapsed < phase_length:
		return
	if phase == Phase.FINISH:
		_finish_reload()
		return
	_load_rounds(1)
	if ammo < data.magazine and has_spare():
		_enter(Phase.NEXT, data.next_round_time)
	else:
		_enter(Phase.FINISH, data.finish_time)


func _load_rounds(wanted: int) -> void:
	var taken := wanted if infinite_reserve else mini(wanted, reserve)
	ammo += taken
	if not infinite_reserve:
		reserve -= taken
	_committed = true
	reload_committed.emit()


func _finish_reload() -> void:
	state = State.READY
	reload_ended.emit(true)


# ---------------------------------------------------------------- shooting

## Spread right now, in degrees from the centre to the edge of the cone.
func spread() -> float:
	var hip := data.hip_spread + data.hip_spread_moving * moving + _bloom
	if airborne:
		hip += data.hip_spread_air
	elif prone:
		hip *= PRONE_SPREAD
	elif crouched:
		hip *= CROUCH_SPREAD
	hip = minf(hip, data.hip_spread_max + (data.hip_spread_air if airborne else 0.0))
	return lerpf(hip, data.aim_spread, smoothstep(0.35, 1.0, aim))


func _fire() -> void:
	ammo -= 1
	_tap = 0.0
	_since_shot = 0.0
	var ray: Transform3D = get_muzzle_ray.call()
	var end_point := _launch(ray) if data.shot != WeaponData.Shot.BULLET else _shoot(ray)
	_bloom = minf(_bloom + data.hip_spread_per_shot, data.hip_spread_max)
	fired.emit(shots_in_streak, end_point)
	shots_in_streak += 1
	Events.shot_fired.emit(shooter, ray.origin, 1.0)
	if data.action != WeaponData.Action.SELF and ammo > 0:
		action_worked.emit(data.seconds_per_shot())


## All the bullets of one shot. Whatever they hit, the shooter hears about it once.
func _shoot(ray: Transform3D) -> Vector3:
	var report := ShotReport.new()
	var end_point := Vector3.ZERO
	var cone := spread()
	for i in data.pellets:
		end_point = _trace(ray.origin, _scatter(ray, cone), report, i < 3)
	report.tell(shooter)
	return end_point


func _launch(ray: Transform3D) -> Vector3:
	var way := _scatter(ray, spread())
	var thing := Projectile.new()
	thing.setup(data, shooter, ray.origin, way, ignore, lock_target if lock_progress >= 1.0 else null)
	shooter.get_parent().add_child(thing)
	return ray.origin + way * 100.0


func _scatter(ray: Transform3D, cone: float) -> Vector3:
	var angle := _rng.randf() * TAU
	var offset := tan(deg_to_rad(cone)) * _rng.randf()
	return (-ray.basis.z + ray.basis.x * cos(angle) * offset + ray.basis.y * sin(angle) * offset).normalized()


## Follow one bullet through whatever it can go through. Returns where it stopped.
func _trace(from: Vector3, way: Vector3, report: ShotReport, audible: bool) -> Vector3:
	var space := shooter.get_world_3d().direct_space_state
	var end_point := from + way * data.max_range
	var query := PhysicsRayQueryParameters3D.create(from, end_point, BULLET_MASK)
	query.collide_with_areas = true
	query.exclude = ignore
	var strength := 1.0
	for leg in MAX_LEGS:
		var found := space.intersect_ray(query)
		if found.is_empty():
			return end_point
		var hit := HitInfo.new()
		hit.position = found.position
		hit.normal = found.normal
		hit.direction = way
		hit.distance = from.distance_to(found.position)
		hit.surface = Surface.of(found.collider)
		hit.shooter = shooter
		hit.weapon = data
		Fx.impact(hit.position, hit.normal, hit.surface, way, found.collider)
		if audible and leg == 0:
			Sfx.impact(hit.surface, hit.position)
		if found.collider.has_method(&"take_hit"):
			var body := found.collider as Hitbox
			hit.damage = data.damage_at(hit.distance, body.zone if body else &"chest") * strength
			report.add(found.collider.take_hit(hit), hit)
			# On through the body, but not into another part of the same one.
			strength *= 0.5
			query.exclude = _past(query.exclude, found.collider)
			query.from = hit.position
			continue
		var reach := data.penetration * Surface.softness(hit.surface) * strength
		var exit := _far_side(space, hit.position, way, reach, found.collider)
		if exit == Vector3.INF:
			return hit.position
		strength *= 1.0 - 0.5 * hit.position.distance_to(exit) / reach
		query.from = exit + way * 0.01
	return query.from


func _past(skipped: Array[RID], collider: CollisionObject3D) -> Array[RID]:
	var result := skipped.duplicate()
	result.append(collider.get_rid())
	var box := collider as Hitbox
	if box and box.health:
		for other in box.health.boxes:
			result.append(other.get_rid())
	return result


## Look back from as deep as the bullet can go. INF if it would still be inside.
func _far_side(space: PhysicsDirectSpaceState3D, at: Vector3, way: Vector3, reach: float, wall: Object) -> Vector3:
	if reach < 0.01:
		return Vector3.INF
	var back := PhysicsRayQueryParameters3D.create(at + way * reach, at, 1)
	var found := space.intersect_ray(back)
	return found.position if not found.is_empty() and found.collider == wall else Vector3.INF


# ---------------------------------------------------------------- locking on

func _tick_lock(delta: float) -> void:
	var seen: Node3D = null
	if aim > 0.9 and state == State.READY and ammo > 0:
		var ray: Transform3D = get_muzzle_ray.call()
		var best := deg_to_rad(LOCK_ANGLE)
		for craft: Node3D in get_tree().get_nodes_in_group(&"aircraft"):
			var angle := (-ray.basis.z).angle_to(craft.global_position - ray.origin)
			if angle < best and craft.is_visible_in_tree() and _clear_to(ray.origin, craft.global_position):
				best = angle
				seen = craft
	if seen == null or seen != lock_target:
		lock_progress = 0.0
	lock_target = seen
	if seen:
		lock_progress = minf(lock_progress + delta / LOCK_SECONDS, 1.0)


func _clear_to(from: Vector3, to: Vector3) -> bool:
	return shooter.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()
