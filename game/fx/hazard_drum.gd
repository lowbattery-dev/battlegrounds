extends "res://fx/hazard_vessel.gd"
## A fuel drum. A bullet lets burning petrol out of the hole; after a few seconds, or at once when
## hit hard, it goes up in a petrol fireball, is thrown into the air turning over, falls and lies
## there black and burning.

const T := preload("res://fx/textures.gd")
const RADIUS := 5.0
## Damage at once, or together, that sets it off without waiting.
const HARD := 80.0
const TOO_MUCH := 130.0
## Seconds the small fires on the wreck last.
const BURNS := 25.0

var leaking_since: float = -1.0
var _fuse: float = 0.0
var _taken: float = 0.0
var _hole := Vector3.ZERO
var _out := Vector3.FORWARD
var _away := Vector3.FORWARD
var _bangs := PackedFloat32Array()
var _fires: Array[Node] = []
var _spray: float = 0.0
var _hiss: AudioStreamPlayer3D

static var _data: WeaponData


func _ready() -> void:
	super()
	build("drum_red" if rng.randi() % 5 < 3 else "drum_blue")


static func data() -> WeaponData:
	if _data == null:
		_data = weapon(&"drum", "Fuel drum", RADIUS, 200.0, 50.0)
	return _data


func shot(hit: HitInfo) -> void:
	if blown_at >= 0.0:
		return
	by = hit.shooter
	_taken += hit.damage
	_away = Vector3(hit.direction.x, 0.0, hit.direction.z).normalized()
	if leaking_since < 0.0:
		_leak(hit.position, hit.normal)
	if hit.damage >= HARD or _taken >= TOO_MUCH:
		_fuse = minf(_fuse, 0.05)


func blast(at: Vector3, radius: float, shooter: Node) -> void:
	if blown_at >= 0.0:
		return
	var much := felt(at, radius)
	if much <= 0.0:
		return
	by = shooter
	var push := middle() - at
	_away = Vector3(push.x, 0.0, push.z).normalized()
	if leaking_since < 0.0:
		_leak(middle() - _away * wide, -_away)
	# A moment later, the nearer the sooner: a chain that can be seen running.
	_fuse = minf(_fuse, rng.randf_range(0.14, 0.26) + (1.0 - much) * 0.25 if much > 0.3 else _fuse)


func _leak(at: Vector3, normal: Vector3) -> void:
	leaking_since = Fx.now
	_fuse = rng.randf_range(1.5, 4.0)
	var off := at - middle()
	_out = Vector3(normal.x, 0.0, normal.z).normalized()
	if _out == Vector3.ZERO:
		_out = Vector3(off.x, 0.0, off.z).normalized()
	if _out == Vector3.ZERO:
		_out = Vector3.FORWARD
	_hole = middle() + _out * (wide + 0.01) + Vector3.UP * clampf(off.y, -tall * 0.4, tall * 0.35)
	_hiss = sound("leak", _hole, -2.0, true)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if blown_at < 0.0:
		_fuse -= delta
		_spurt(delta)
		if Fx.now - leaking_since > 0.5 and _fires.is_empty():
			_burn_on_floor(_hole + _out * 0.45, 0.45, _fuse + 6.0)
		if _fuse <= 0.0:
			_blow()
		return
	var since := Fx.now - blown_at
	pivot.global_transform = along(path, since)
	for bang: float in _bangs:
		if bang <= since and bang > since - delta:
			sound("clang_%d" % (1 + rng.randi() % 2), middle(), -3.0)
	if since < 1.4:
		_trail(delta)
	if since * 30.0 >= path.size():
		settle()
		var at := middle()
		_burn_on_floor(at - Vector3.UP * wide, 0.5, BURNS)
		_burn_on_floor(at + pivot.global_basis.y * tall * 0.35, 0.3, BURNS * 0.6)
		set_physics_process(false)


## Burning petrol out of the hole, in an arc to the floor.
func _spurt(delta: float) -> void:
	_spray -= delta
	while _spray <= 0.0:
		_spray += 0.03
		var way := (_out + Vector3(rng.randf_range(-0.12, 0.12), rng.randf_range(0.0, 0.35), rng.randf_range(-0.12, 0.12)))
		Fx.puffs.emit(Fx.now, _hole, way * rng.randf_range(1.2, 2.2), rng.randf_range(0.28, 0.42), 7.0, 0.8,
				0.07, rng.randf_range(0.2, 0.34), Color(0.5, 0.44, 0.38, 0.95),
				Color(-1.0 - T.FIREBALL, 0.5, global_position.y, 1.15))
		if rng.randf() < 0.16:
			Fx.puffs.emit(Fx.now, _hole + way * 0.3 + Vector3.UP * 0.15, Vector3(way.x * 0.3, 0.7, way.z * 0.3), 1.6, -0.2, 1.2,
					0.14, 0.7, Color(0.05, 0.045, 0.04, 0.5), Color(-1.0 - T.SMOKEBURST, 0.0, global_position.y, 0.0))


func _burn_on_floor(at: Vector3, size: float, seconds: float) -> void:
	var down := solid(at + Vector3.UP * 0.4, at + Vector3.DOWN * 2.0)
	if not down.is_empty():
		at = down.position
	_fires.append(Flames.make(get_parent(), at, size, seconds))


func _blow() -> void:
	blown_at = Fx.now
	hush()
	let_go()
	burnt_look(true)
	_fly()
	go_off(data())


## Fire and black smoke dragged along behind it while it is in the air.
func _trail(delta: float) -> void:
	_spray -= delta
	if _spray > 0.0:
		return
	_spray = 0.022
	var at := middle() + pivot.global_basis.y * rng.randf_range(-0.4, 0.4) * tall
	Fx.puffs.emit(Fx.now, at, Vector3(0.0, 0.5, 0.0), 0.5, -0.3, 1.5, 0.3, 0.75, Color(0.5, 0.44, 0.38, 0.9),
			Color(-1.0 - T.FIREBALL, 0.45, global_position.y, 1.0))
	Fx.puffs.emit(Fx.now + 0.05, at, Vector3(0.0, 0.7, 0.0), 1.8, -0.2, 1.2, 0.34, 1.2, Color(0.045, 0.04, 0.035, 0.38),
			Color(-1.0 - T.SMOKEBURST, 0.0, global_position.y, 0.0))


## Work out the whole flight at once, so that a replay can show any moment of it.
func _fly() -> void:
	var pose := pivot.global_transform
	var at := pose.origin
	var turn := pose.basis
	var velocity := _away * rng.randf_range(1.5, 3.0) + Vector3.UP * rng.randf_range(8.0, 10.0)
	var axis := _away.cross(Vector3.UP).rotated(Vector3.UP, rng.randf_range(-0.6, 0.6)).normalized()
	if axis == Vector3.ZERO:
		axis = Vector3.RIGHT
	var spin := rng.randf_range(4.0, 7.5) * (-1.0 if rng.randf() < 0.5 else 1.0)
	var step := 1.0 / 30.0
	var lie := 0.0
	path.clear()
	_bangs.clear()
	path.append(pose)
	for i in 150:
		velocity.y -= 9.8 * step
		var next := at + velocity * step
		# How far the drum reaches along the way it is going.
		var lean := absf(turn.y.normalized().dot(Vector3.UP))
		var reach := lerpf(wide, tall * 0.5, lean)
		var floor_ := solid(at, next + Vector3.DOWN * reach) if velocity.y <= 0.0 else {}
		var wall := solid(at, next + Vector3(velocity.x, maxf(velocity.y, 0.0), velocity.z).normalized() * wide)
		if not floor_.is_empty() and floor_.normal.y > 0.6:
			next = Vector3(next.x, floor_.position.y + reach, next.z)
			if velocity.y < -2.0:
				_bangs.append(i * step)
				velocity = Vector3(velocity.x * 0.6, -velocity.y * 0.28, velocity.z * 0.6)
				spin *= 0.45
			else:
				velocity = Vector3(velocity.x * 0.8, 0.0, velocity.z * 0.8)
				lie += step
				spin *= 0.7
		elif not wall.is_empty():
			velocity = velocity.bounce(wall.normal) * 0.35
			next = at + velocity * step
			_bangs.append(i * step)
		at = next
		turn = Basis(axis, spin * step) * turn
		# Coming to rest it rolls over onto its side.
		if lie > 0.0:
			var along_ := Vector3(turn.y.x, 0.0, turn.y.z)
			along_ = axis.cross(Vector3.UP).normalized() if along_.length() < 0.05 else along_.normalized()
			var flat := Basis(Quaternion(turn.y.normalized(), along_)) * turn
			turn = turn.orthonormalized().slerp(flat.orthonormalized(), minf(lie * 3.0, 1.0))
		path.append(Transform3D(turn.orthonormalized(), at))
		if lie > 0.45:
			break
	# Down on the ground whatever the sum said.
	var last: Transform3D = path[path.size() - 1]
	var under := solid(last.origin, last.origin + Vector3.DOWN * 8.0)
	if not under.is_empty():
		var lean := absf(last.basis.y.dot(Vector3.UP))
		last.origin.y = under.position.y + lerpf(wide, tall * 0.5, lean)
		path.append(last)


func reset() -> void:
	set_physics_process(false)
	leaking_since = -1.0
	_taken = 0.0
	for fire in _fires:
		if is_instance_valid(fire):
			fire.queue_free()
	_fires.clear()
	_bangs.clear()
	whole_again()


func threat() -> Vector3:
	return middle() if leaking_since >= 0.0 and blown_at < 0.0 else Vector3.INF


func tempting() -> Vector3:
	return middle() if blown_at < 0.0 else Vector3.INF


func show_at(when: float, step: float) -> void:
	var gone := blown_at >= 0.0 and when >= blown_at
	pivot.global_transform = along(path, when - blown_at) if gone else global_transform * Transform3D(Basis.IDENTITY, Vector3.UP * tall * 0.5)
	burnt_look(gone)
	for fire in _fires:
		if is_instance_valid(fire):
			(fire as Node3D).visible = gone or (leaking_since >= 0.0 and when > leaking_since + 0.5 and blown_at < 0.0)
	if leaking_since >= 0.0 and when >= leaking_since and not gone:
		_spurt(step)
	if gone and when - step < blown_at:
		Fx.explosion(path[0].origin, RADIUS, &"drum")
		Sfx.play_at(&"explosion", path[0].origin, 3.0)


func show_live() -> void:
	burnt_look(blown_at >= 0.0)
	if blown_at >= 0.0:
		pivot.global_transform = along(path, Fx.now - blown_at)
	else:
		pivot.transform = Transform3D(Basis.IDENTITY, Vector3.UP * tall * 0.5)
	for fire in _fires:
		if is_instance_valid(fire):
			(fire as Node3D).visible = true
