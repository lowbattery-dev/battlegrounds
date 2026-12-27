extends RefCounted
## Explosions and the back blast of a launcher: what goes off, in what order, and what is left.

const T := preload("res://fx/textures.gd")
const Bits := preload("res://fx/weather/bits.gd")

var _fx: Node
## Sparks and embers that are really simulated (the "weather_detail" switch).
var _bits := Bits.new()
var _rng := RandomNumberGenerator.new()
var _ray := PhysicsRayQueryParameters3D.new()
var _scale: float = 1.0
var _drop: float = 100.0
var _share: float = 1.0
## 0 in full sun, down to -0.9 in shadow.
var _shade: float = 0.0


func _init(fx: Node) -> void:
	_fx = fx
	_rng.seed = 4321
	_ray.collision_mask = 1
	_bits.name = "BlastBits"
	fx.add_child(_bits)


## The blast out of the back of a launcher.
func backblast(at: Vector3, direction: Vector3) -> void:
	_scale = 1.0
	_share = 1.0
	_shade = _shadow_at(at, Vector3.UP)
	_flash(at + direction * 0.2, 0.9)
	for i in 10:
		var reach := _rng.randf_range(2.0, 14.0)
		_anim(at + direction * 0.3, direction * reach + _jitter(0.8), _rng.randf_range(0.6, 1.8), -0.2, 4.0,
				0.25, _rng.randf_range(0.8, 1.7), Color(0.7, 0.68, 0.63, 0.55), T.PUFF_B if i % 2 else T.BILLOW)
	for i in 14:
		_spark(at, (direction + _jitter(0.35)) * _rng.randf_range(6.0, 16.0), _rng.randf_range(0.1, 0.35), 0.016)


func explosion(at: Vector3, radius: float) -> void:
	_scale = 1.0
	_share = 1.0
	_shade = _shadow_at(at + Vector3.UP * 0.5, Vector3.UP)
	var r := radius
	_drop = 0.05
	var up := at + Vector3.UP * r * 0.16
	# Beat one: two frames of white-yellow.
	_still(up, Vector3.ZERO, 0.08, 0.0, 0.0, r * 0.8, r * 1.2, Color(1.0, 0.85, 0.5, 0.9), T.GLOW, 0.0, 0.6)
	_still(up, Vector3.ZERO, 0.07, 0.0, 0.0, r * 0.7, r * 0.95, Color(1.0, 0.8, 0.45, 1.0), T.FLASH + _rng.randi() % 4, 0.0, 1.0)
	# Dust racing out along the ground, low and wide.
	for i in 16:
		var angle := TAU * (i + _rng.randf()) / 16.0
		var out := Vector3(cos(angle), 0.0, sin(angle))
		_sprite(at + out * r * 0.12 + Vector3.UP * 0.2, out * r * _rng.randf_range(1.8, 2.9) + Vector3.UP * 0.25,
				_rng.randf_range(1.4, 2.6), 0.0, 3.2, r * 0.14, r * _rng.randf_range(0.36, 0.5),
				Color(0.44, 0.37, 0.27, 0.7), T.PUFF_B + 16 * 256, 0.0, 0.0, _shade, -2.0)
	# Earth thrown straight up.
	for i in 3:
		var lean := Vector3(_rng.randf_range(-0.45, 0.45), 1.0, _rng.randf_range(-0.45, 0.45)).normalized()
		_sprite(at + _jitter(r * 0.06), lean, _rng.randf_range(0.9, 1.3), 0.0, 0.0, r * 0.3, r * _rng.randf_range(0.65, 0.9),
				Color(0.19, 0.145, 0.095, 0.85), T.COLUMN + 16 * 256, 0.0, 0.0, _shade, -1.0)
	# The fireball, which boils and turns to black-brown smoke. Sent after the earth, so it shows in front.
	_fire(up, Vector3.UP * r * 0.2, 1.7, r * 0.55, r * 1.2, Color(0.16, 0.13, 0.11, 1.0), 0.0)
	for i in 3:
		var out := _dome()
		_fire(up + out * r * 0.1, out * r * 0.35, _rng.randf_range(1.2, 1.6), r * 0.3, r * _rng.randf_range(0.6, 0.78),
				Color(0.14, 0.11, 0.09, 1.0), _rng.randf_range(0.0, 0.06))
	# The column that lingers and leans off with the wind.
	for i in 12:
		var high := _rng.randf()
		var grey := _rng.randf_range(0.1, 0.19)
		_anim(at + _jitter(r * 0.1) + Vector3.UP * high * r * 0.25, Vector3.UP * (0.5 + high * 2.6) + _jitter(0.3),
				_rng.randf_range(3.0, 5.5), -0.12, 0.9, r * 0.18, r * _rng.randf_range(0.4, 0.62),
				Color(grey * 1.1, grey, grey * 0.86, 0.6), T.BILLOW if i % 2 else T.PUFF_A, _rng.randf_range(-0.2, 0.2),
				_rng.randf_range(0.15, 0.9))
	# Clods with dust trailing behind them: the trail is laid along the path they will fly.
	for i in 9:
		var velocity := (_dome() + Vector3.UP * 0.5) * _rng.randf_range(5.0, 11.0)
		_still(up, velocity, 1.1, 9.8, 0.6, 0.13, 0.11, Color(0.16, 0.12, 0.08, 1.0), T.CRUMB + _rng.randi() % 6, 0.0, 0.0, 8.0)
		for step in 6:
			var t := 0.04 + step * 0.085
			_anim(_flight(up, velocity, 9.8, 0.6, t), velocity * 0.05, _rng.randf_range(0.6, 1.1), 0.3, 2.0,
					0.1, 0.55 - step * 0.05, Color(0.3, 0.24, 0.17, 0.65), T.PUFF_A, 0.0, t)
	for i in 34:
		_spark(up, _dome() * _rng.randf_range(7.0, 19.0), _rng.randf_range(0.2, 0.75), 0.028)
	for i in 34:
		var shade := _rng.randf_range(0.1, 0.28)
		_chip(up, _dome() * _rng.randf_range(3.0, 11.0), _rng.randf_range(1.0, 2.2), _rng.randf_range(0.04, 0.11),
				Color(shade, shade * 0.9, shade * 0.75), 1.0)
	_embers(at, r)
	_scorch(at, r)


## Take away what is still flying.
func clear() -> void:
	_bits.clear()


## Embers and ash that the hot air of a blast carries up and round, and a push for whatever
## lies loose nearby.
func _embers(at: Vector3, radius: float) -> void:
	if not _detailed():
		return
	for i in 26:
		var out := _dome()
		_bits.emit(Bits.Kind.EMBER, at + out * radius * 0.12 + Vector3.UP * 0.2, out * _rng.randf_range(1.0, 5.5),
				_rng.randf_range(1.2, 4.0), _rng.randf_range(0.018, 0.04), _rng.randf_range(0.0, 0.25))
	for i in 18:
		var out := _dome()
		_bits.emit(Bits.Kind.ASH, at + out * radius * 0.25 + Vector3.UP * 0.6, out * _rng.randf_range(0.5, 3.0),
				_rng.randf_range(2.5, 6.0), _rng.randf_range(0.012, 0.035), _rng.randf_range(0.1, 0.7))
	_fx.get_tree().call_group(&"blown", &"blast", at, radius)


func _scorch(at: Vector3, radius: float) -> void:
	var world: World3D = _fx.get_viewport().find_world_3d()
	if world == null:
		return
	_ray.from = at + Vector3.UP * 0.4
	_ray.to = at + Vector3.DOWN * radius * 0.5
	var found := world.direct_space_state.intersect_ray(_ray)
	if found.is_empty():
		return
	var across := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU)
	_fx.marks.add_scorch(found.position, found.normal, across, radius * 0.8, T.SCORCH + _rng.randi() % 4, found.collider)


## One sprite. cell is the picture code the shader reads; w is glow (above 0) or shade.
func _sprite(at: Vector3, velocity: Vector3, life: float, gravity: float, drag: float, size_from: float,
		size_to: float, colour: Color, cell: int, spin: float, delay: float, w: float, mode: float) -> void:
	if _share > 0.0:
		_fx.puffs.emit(_fx.now + delay, at, velocity, life, gravity, drag, size_from * _scale, size_to * _scale,
				colour, Color(cell, spin, mode, w))


## Smoke or dust that develops through its 16 pictures.
func _anim(at: Vector3, velocity: Vector3, life: float, gravity: float, drag: float, size_from: float,
		size_to: float, colour: Color, row: int, spin: float = 0.0, delay: float = 0.0) -> void:
	_sprite(at, velocity, life, gravity, drag, size_from, size_to, colour, row + 16 * 256, spin, delay, _shade, 0.0)


func _still(at: Vector3, velocity: Vector3, life: float, gravity: float, drag: float, size_from: float,
		size_to: float, colour: Color, cell: int, spin: float = 0.0, glow: float = 0.0, turning: float = 0.0) -> void:
	_sprite(at, velocity, life, gravity, drag, size_from, size_to, colour, cell + 256, spin + turning, 0.0,
			glow if glow > 0.0 else _shade, 0.0)


## The bright knot of the first frame.
func _flash(at: Vector3, size: float) -> void:
	_still(at, Vector3.ZERO, 0.05, 0.0, 0.0, size, size * 0.8, Color(1.0, 0.78, 0.42, 1.0), T.FLASH + _rng.randi() % 4, 0.0, 0.8)


func _spark(at: Vector3, velocity: Vector3, life: float, width: float) -> void:
	if _detailed():
		# Simulated ones live longer: long enough to fall, bounce and cool.
		if _share > 0.0:
			var long_ := _rng.randf()
			_bits.emit(Bits.Kind.SPARK, at, velocity * lerpf(0.6, 1.15, long_), life * (0.5 + 2.6 * long_ * long_ * long_),
					width * _rng.randf_range(0.45, 1.05) * _scale)
		return
	_sprite(at, velocity, life, 9.8, 1.6, width * 1.6, width, Color(1.0, _rng.randf_range(0.62, 0.86), 0.28, 1.0),
			T.STREAK + 256, 0.0, 0.0, 0.9, 0.028)


func _chip(at: Vector3, velocity: Vector3, life: float, size: float, colour: Color, length: float) -> void:
	_fx.chips.emit(_fx.now, at, velocity, life, 9.8, 0.8, size * _scale, size * _scale, colour,
			Color(length, _rng.randf_range(-22.0, 22.0), 0.0, _drop))


func _detailed() -> bool:
	return Settings.values.get(&"weather_detail", true)


## -0.75 where something stands between the point and the sun, else 0.
func _shadow_at(at: Vector3, normal: Vector3) -> float:
	var to_sun: Vector3 = _fx.to_sun
	if normal.dot(to_sun) < -0.05:
		return -0.75
	var world: World3D = _fx.get_viewport().find_world_3d()
	if world == null:
		return 0.0
	_ray.from = at
	_ray.to = at + to_sun * 40.0
	return 0.0 if world.direct_space_state.intersect_ray(_ray).is_empty() else -0.75


func _jitter(amount: float) -> Vector3:
	return Vector3(_rng.randf_range(-amount, amount), _rng.randf_range(-amount, amount), _rng.randf_range(-amount, amount))


func _fire(at: Vector3, velocity: Vector3, life: float, size_from: float, size_to: float, smoke_colour: Color,
		delay: float) -> void:
	_sprite(at, velocity, life, -0.6, 1.8, size_from, size_to, smoke_colour, 65536 + 48 * 256, 0.0, delay, _shade, 0.0)


## Where something thrown will be after t seconds, the same sum as the shader's.
func _flight(at: Vector3, velocity: Vector3, gravity: float, drag: float, t: float) -> Vector3:
	var settle := Vector3(0.0, -gravity / drag, 0.0)
	return at + settle * t + (velocity - settle) * (1.0 - exp(-drag * t)) / drag


## A random direction in the upper half.
func _dome() -> Vector3:
	var angle := _rng.randf() * TAU
	var height := _rng.randf_range(0.05, 1.0)
	var flat := sqrt(1.0 - height * height)
	return Vector3(cos(angle) * flat, height, sin(angle) * flat)
