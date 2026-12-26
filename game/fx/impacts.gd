extends RefCounted
## What each kind of hit looks like. Colours, speeds and sizes all live here.

const T := preload("res://fx/textures.gd")
## Drop given to chips when there is no floor to land on.
const NO_FLOOR := 100.0
## One gun lands a hit every 86 ms. When hits come much faster than that, as in a big
## firefight, each burst gets fewer pieces, which nobody can tell apart by then.
const BUSY_GAP := 0.04
const BUSY_SHARE := 0.55

var _fx: Node
var _rng := RandomNumberGenerator.new()
var _ray := PhysicsRayQueryParameters3D.new()
## Set for each effect: things far away are made a little bigger so they still read.
var _scale: float = 1.0
var _drop: float = NO_FLOOR
var _share: float = 1.0
## Smoothed time between hits.
var _gap: float = 1.0
var _last_hit: float = 0.0


func _init(fx: Node) -> void:
	_fx = fx
	_rng.seed = 1234
	_ray.collision_mask = 1


func hit(at: Vector3, normal: Vector3, surface: StringName, direction: Vector3, collider: Object) -> void:
	_gap = lerpf(_gap, minf(_fx.now - _last_hit, 0.5), 0.3)
	_last_hit = _fx.now
	_share = BUSY_SHARE if _gap < BUSY_GAP else 1.0
	# A burst behind the player's back is never seen, so only its mark is made.
	var camera: Camera3D = _fx.get_viewport().get_camera_3d()
	if camera != null and camera.is_position_behind(at) and camera.global_position.distance_to(at) > 3.0:
		_share = 0.0
	_scale = _far_scale(camera, at)
	# Chips from a floor land where they started. From a wall they fall out of sight.
	_drop = 0.01 if normal.y > 0.7 else clampf(at.y, 0.3, 2.0)
	var bounce := direction.bounce(normal)
	match surface:
		&"metal":
			_metal(at, normal, bounce)
			_mark(at, normal, T.HOLE_METAL + _rng.randi() % 2, _rng.randf_range(0.085, 0.11), 1.0, collider)
		&"wood":
			_wood(at, normal, bounce)
			_wood_mark(at, normal, collider)
		&"dirt":
			_dirt(at, normal, bounce)
			_mark(at, normal, T.SCUFF_DIRT, _rng.randf_range(0.2, 0.3), 0.0, collider)
		&"flesh":
			_flesh(at, normal, direction)
		_:
			_concrete(at, normal, bounce)
			_mark(at, normal, T.HOLE_CONCRETE + _rng.randi() % 2, _rng.randf_range(0.11, 0.15), 0.0, collider)


func smoke(at: Vector3, direction: Vector3, size: float, colour: Color) -> void:
	_scale = 1.0
	_share = 1.0
	for i in 3:
		var push := direction * _rng.randf_range(0.5, 1.2) + _jitter(0.15) + Vector3.UP * 0.12
		_sprite(at + direction * 0.03 * i, push, _rng.randf_range(0.5, 0.9), -0.15, 3.0,
				size * 0.25, size * _rng.randf_range(0.7, 1.0), colour, T.PUFF_A + i % 2, _rng.randf_range(-1.0, 1.0))


func explosion(at: Vector3, radius: float) -> void:
	_scale = 1.0
	_share = 1.0
	var r := radius
	_drop = 0.05
	var up := at + Vector3.UP * r * 0.08
	# The flash.
	_sprite(up, Vector3.ZERO, 0.09, 0.0, 0.0, r * 0.9, r * 1.3, Color(1.0, 0.9, 0.6, 1.0), T.GLOW, 0.0, 0.0, 1.0)
	_sprite(up, Vector3.ZERO, 0.11, 0.0, 0.0, r * 0.8, r * 1.1, Color(1.0, 0.85, 0.5, 1.0), T.STAR, 0.0, 0.0, 1.0)
	# The fireball.
	for i in 14:
		var out := _dome()
		_sprite(up + out * r * 0.08, out * r * _rng.randf_range(0.7, 1.6), _rng.randf_range(0.2, 0.45), -1.0, 5.0,
				r * 0.14, r * _rng.randf_range(0.28, 0.45), Color(1.0, _rng.randf_range(0.42, 0.66), 0.14, 0.95),
				T.FIRE, _rng.randf_range(-2.0, 2.0), 0.0, 0.35)
	# Its white-hot heart.
	for i in 5:
		_sprite(up + _dome() * r * 0.12, _dome() * r * 0.8, _rng.randf_range(0.14, 0.26), 0.0, 5.0, r * 0.18, r * 0.34,
				Color(1.0, 0.93, 0.62, 0.95), T.FIRE, _rng.randf_range(-2.0, 2.0), 0.0, 0.5)
	# Dark smoke that follows it and climbs.
	for i in 16:
		var out := _dome()
		var grey := _rng.randf_range(0.11, 0.24)
		_sprite(up + out * r * 0.12, out * r * _rng.randf_range(0.3, 0.8) + Vector3.UP * _rng.randf_range(0.8, 3.2),
				_rng.randf_range(1.8, 3.4), -0.9, 1.6, r * 0.2, r * _rng.randf_range(0.42, 0.65),
				Color(grey, grey * 0.96, grey * 0.9, 0.88), T.PUFF_A + i % 2, _rng.randf_range(-0.5, 0.5),
				_rng.randf_range(0.1, 0.35))
	# Dust racing out along the ground.
	for i in 14:
		var angle := TAU * (i + _rng.randf()) / 14.0
		var out := Vector3(cos(angle), 0.0, sin(angle))
		_sprite(at + out * r * 0.15 + Vector3.UP * 0.15, out * r * _rng.randf_range(1.8, 3.0) + Vector3.UP * 0.4,
				_rng.randf_range(0.8, 1.5), 0.0, 3.5, r * 0.12, r * 0.38, Color(0.5, 0.44, 0.36, 0.6), T.PUFF_B, 0.3)
	# Sparks and lumps thrown high.
	for i in 30:
		_sprite(up, _dome() * _rng.randf_range(6.0, 17.0), _rng.randf_range(0.25, 0.8), 9.8, 1.2, 0.035, 0.02,
				Color(1.0, 0.75, 0.3, 1.0), T.STREAK, 0.0, 0.0, 1.0, 0.035)
	for i in 36:
		var shade := _rng.randf_range(0.1, 0.28)
		_chip(up, _dome() * _rng.randf_range(3.0, 11.0), _rng.randf_range(1.0, 2.2), _rng.randf_range(0.04, 0.12),
				Color(shade, shade * 0.9, shade * 0.75), 1.0)
	_scorch(at, r)


# ---------------------------------------------------------------- surfaces

func _concrete(at: Vector3, normal: Vector3, bounce: Vector3) -> void:
	var out := (normal * 0.75 + bounce * 0.25).normalized()
	_sprite(at, Vector3.ZERO, 0.06, 0.0, 0.0, 0.1, 0.2, Color(1.0, 0.85, 0.6, 0.8), T.GLOW, 0.0, 0.0, 0.3)
	# A fast spurt of pale dust.
	for i in _some(7):
		var grey := _rng.randf_range(0.6, 0.74)
		_sprite(at + normal * 0.02, out * _rng.randf_range(1.5, 8.0) + _jitter(0.9), _rng.randf_range(0.28, 0.5), 1.2, 9.0,
				0.12, _rng.randf_range(0.3, 0.52), Color(grey, grey * 0.99, grey * 0.95, 0.95), T.PUFF_A + i % 2,
				_rng.randf_range(-2.0, 2.0))
	# Thin jets that give the burst its direction.
	for i in _some(4):
		_sprite(at, (out + _jitter(0.45)).normalized() * _rng.randf_range(4.0, 8.0), _rng.randf_range(0.12, 0.22), 3.0, 7.0,
				0.05, 0.11, Color(0.76, 0.75, 0.71, 0.95), T.PUFF_A, 0.0, 0.0, 0.0, 0.055)
	# The part that hangs about.
	for i in _some(2):
		_sprite(at + normal * 0.06, normal * _rng.randf_range(0.3, 0.7) + _jitter(0.2), _rng.randf_range(0.65, 0.9), -0.12, 2.5,
				0.2, _rng.randf_range(0.55, 0.75), Color(0.64, 0.64, 0.62, 0.7), T.PUFF_B, _rng.randf_range(-0.6, 0.6))
	_sprite(at, out * 2.5, 0.22, 3.0, 5.0, 0.12, 0.5, Color(0.4, 0.4, 0.39, 0.9), T.SPECKS, 1.0)
	for i in _some(9):
		var shade := _rng.randf_range(0.36, 0.62)
		_chip(at, (out + _jitter(0.8)).normalized() * _rng.randf_range(1.5, 4.5), _rng.randf_range(0.5, 1.0),
				_rng.randf_range(0.022, 0.055), Color(shade, shade, shade * 0.97), 1.0)


func _metal(at: Vector3, normal: Vector3, bounce: Vector3) -> void:
	_sprite(at + normal * 0.02, Vector3.ZERO, 0.07, 0.0, 0.0, 0.34, 0.24, Color(1.0, 0.9, 0.6, 1.0), T.STAR, 0.0, 0.0, 1.0)
	_sprite(at + normal * 0.02, Vector3.ZERO, 0.14, 0.0, 0.0, 0.2, 0.1, Color(1.0, 0.65, 0.25, 0.9), T.GLOW, 0.0, 0.0, 0.8)
	# A fan of sparks off the way the bullet bounced.
	var way := (bounce * 0.65 + normal * 0.35).normalized()
	for i in _some(18):
		var speed := _rng.randf_range(3.0, 13.0)
		_sprite(at + normal * 0.01, (way + _jitter(0.55)).normalized() * speed, _rng.randf_range(0.12, 0.42), 9.8, 2.5,
				_rng.randf_range(0.017, 0.03), 0.008, Color(1.0, _rng.randf_range(0.82, 0.98), 0.45, 1.0),
				T.STREAK, 0.0, 0.0, 1.0, 0.03)
	# A few slow ones that drop.
	for i in _some(4):
		_sprite(at + normal * 0.02, (normal + _jitter(0.9)) * _rng.randf_range(0.6, 2.0), _rng.randf_range(0.4, 0.75), 9.8, 1.0,
				0.014, 0.008, Color(1.0, 0.6, 0.2, 1.0), T.STREAK, 0.0, 0.0, 0.8, 0.02)
	_sprite(at + normal * 0.04, normal * 0.6, 0.45, -0.2, 3.0, 0.05, 0.24, Color(0.45, 0.46, 0.48, 0.35), T.PUFF_A, 0.8)


func _wood(at: Vector3, normal: Vector3, bounce: Vector3) -> void:
	var out := (normal * 0.7 + bounce * 0.3).normalized()
	_sprite(at, Vector3.ZERO, 0.05, 0.0, 0.0, 0.08, 0.15, Color(1.0, 0.8, 0.5, 0.7), T.GLOW, 0.0, 0.0, 0.2)
	for i in _some(5):
		var shade := _rng.randf_range(0.85, 1.1)
		_sprite(at + normal * 0.02, out * _rng.randf_range(0.6, 3.2) + _jitter(0.5), _rng.randf_range(0.3, 0.6), 0.8, 7.0,
				0.07, _rng.randf_range(0.24, 0.4), Color(0.5, 0.36, 0.21, 0.85) * Color(shade, shade, shade, 1.0),
				T.PUFF_A + i % 2, _rng.randf_range(-1.5, 1.5))
	_sprite(at, out * 2.0, 0.25, 4.0, 5.0, 0.1, 0.42, Color(0.55, 0.4, 0.2, 1.0), T.SPECKS, 1.0)
	# Long pale splinters.
	for i in _some(12):
		var pale := _rng.randf()
		_chip(at, (out + _jitter(0.75)).normalized() * _rng.randf_range(1.2, 4.5), _rng.randf_range(0.55, 1.1),
				_rng.randf_range(0.018, 0.03), Color(0.56, 0.39, 0.2).lerp(Color(0.93, 0.76, 0.47), pale),
				_rng.randf_range(4.0, 7.0))


func _dirt(at: Vector3, normal: Vector3, bounce: Vector3) -> void:
	# Earth goes up, whatever way the bullet came.
	var up := (normal + Vector3.UP * 0.8 + bounce * 0.15).normalized()
	for i in _some(6):
		var shade := _rng.randf_range(0.8, 1.15)
		_sprite(at + up * 0.04, (up + _jitter(0.3)).normalized() * _rng.randf_range(1.8, 4.8), _rng.randf_range(0.4, 0.7),
				9.0, 1.5, 0.14, _rng.randf_range(0.36, 0.6), Color(0.3, 0.22, 0.14, 1.0) * Color(shade, shade, shade, 1.0),
				T.SPRAY, _rng.randf_range(-0.8, 0.8))
	# The column that shows where it went in.
	for i in _some(4):
		_sprite(at + normal * 0.05, up * (0.7 + i * 0.9) + _jitter(0.25), _rng.randf_range(0.4, 0.65), 2.0, 4.5,
				0.11, 0.28 + i * 0.04, Color(0.37, 0.29, 0.2, 0.95), T.PUFF_A + i % 2, _rng.randf_range(-1.0, 1.0))
	_sprite(at + normal * 0.08, normal * 0.35 + _jitter(0.15), 0.85, -0.05, 2.0, 0.25, 0.8,
			Color(0.45, 0.37, 0.27, 0.45), T.PUFF_B, 0.3)
	for i in _some(14):
		var shade := _rng.randf_range(0.7, 1.2)
		_chip(at, (up + _jitter(0.6)).normalized() * _rng.randf_range(1.5, 4.8), _rng.randf_range(0.6, 1.0),
				_rng.randf_range(0.018, 0.055), Color(0.25, 0.18, 0.11) * Color(shade, shade, shade), 1.0)


## A short dull red mist, mostly out of the far side of the hit. No gore.
func _flesh(at: Vector3, normal: Vector3, direction: Vector3) -> void:
	for i in _some(4):
		_sprite(at, (normal * 0.8 - direction * 0.2) * _rng.randf_range(0.4, 2.0) + _jitter(0.5), _rng.randf_range(0.2, 0.36),
				1.0, 7.0, 0.06, _rng.randf_range(0.18, 0.3), Color(0.34, 0.075, 0.05, 0.8), T.PUFF_A + i % 2,
				_rng.randf_range(-2.0, 2.0))
	_sprite(at, normal * 1.2, 0.26, 4.0, 5.0, 0.08, 0.26, Color(0.27, 0.03, 0.02, 0.95), T.SPECKS, 1.0)


# ---------------------------------------------------------------- marks

func _mark(at: Vector3, normal: Vector3, tile: int, size: float, shine: float, collider: Object) -> void:
	var across := normal.cross(Vector3.RIGHT if absf(normal.x) < 0.9 else Vector3.UP).normalized()
	_fx.marks.add(at, normal, across.rotated(normal, _rng.randf() * TAU), size, tile, shine, collider)


## Splinters follow the grain, which runs up a wall, give or take a little.
func _wood_mark(at: Vector3, normal: Vector3, collider: Object) -> void:
	var across := Vector3.UP.cross(normal) if absf(normal.y) < 0.9 else Vector3.RIGHT
	var lean := _rng.randf_range(-0.2, 0.2) + (PI if _rng.randf() < 0.5 else 0.0)
	_fx.marks.add(at, normal, across.normalized().rotated(normal, lean), _rng.randf_range(0.13, 0.17),
			T.HOLE_WOOD + _rng.randi() % 2, 0.0, collider)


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
	_fx.marks.add_scorch(found.position, found.normal, across, radius * 0.9, T.SCORCH, found.collider)


# ---------------------------------------------------------------- pieces

## One sprite. glow above zero makes it emissive; stretch draws it out along its flight.
func _sprite(at: Vector3, velocity: Vector3, life: float, gravity: float, drag: float, size_from: float,
		size_to: float, colour: Color, tile: int, spin: float = 0.0, delay: float = 0.0,
		glow: float = 0.0, stretch: float = 0.0) -> void:
	if _share > 0.0:
		_fx.puffs.emit(_fx.now + delay, at, velocity, life, gravity, drag, size_from * _scale, size_to * _scale,
				colour, Color(tile, spin, stretch, glow))


func _chip(at: Vector3, velocity: Vector3, life: float, size: float, colour: Color, length: float) -> void:
	_fx.chips.emit(_fx.now, at, velocity, life, 9.8, 0.8, size * _scale, size * _scale, colour,
			Color(length, _rng.randf_range(-22.0, 22.0), 0.0, _drop))


## How many of n pieces to throw just now.
func _some(n: int) -> int:
	return ceili(n * _share)


func _far_scale(camera: Camera3D, at: Vector3) -> float:
	if camera == null:
		return 1.0
	# Narrow views (aiming) magnify, so judge by how big things look.
	var looks := camera.global_position.distance_to(at) * tan(deg_to_rad(camera.fov) * 0.5) / 0.47
	return 1.0 + clampf((looks - 8.0) / 45.0, 0.0, 0.9)


func _jitter(amount: float) -> Vector3:
	return Vector3(_rng.randf_range(-amount, amount), _rng.randf_range(-amount, amount), _rng.randf_range(-amount, amount))


## A random direction in the upper half.
func _dome() -> Vector3:
	var angle := _rng.randf() * TAU
	var height := _rng.randf_range(0.05, 1.0)
	var flat := sqrt(1.0 - height * height)
	return Vector3(cos(angle) * flat, height, sin(angle) * flat)
