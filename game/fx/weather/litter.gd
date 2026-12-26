extends MultiMeshInstance3D
## Dry leaves and scraps on the ground round the player. They lie still until a gust, a blast
## or a passing rocket lifts them, tumble, and settle again. The height picture is their
## ground and their walls, so none needs a ray.

const COUNT := 140
const REACH := 14.0
const STRIDE := 16
const TINTS: Array[Color] = [Color("6e5c44"), Color("7d6e55"), Color("594636"), Color("8a7f68"), Color("5c5844"), Color("8f8c83")]

var height: SkyHeight
var wind := Vector3(2.0, 0.0, 0.8)
## 0 calm, about 1 in a strong gust.
var gust := 0.0
var cost: int = 0

var _position := PackedVector3Array()
var _velocity := PackedVector3Array()
var _turn := PackedFloat32Array()
var _lean := PackedFloat32Array()
var _size := PackedFloat32Array()
var _moving := PackedByteArray()
var _buffer := PackedFloat32Array()
var _random := RandomNumberGenerator.new()
var _clock := 0.0
var _scatter := true
var _dirty := true
var _check := 0


func _ready() -> void:
	add_to_group(&"blown")
	_random.seed = 91
	_position.resize(COUNT)
	_velocity.resize(COUNT)
	_turn.resize(COUNT)
	_lean.resize(COUNT)
	_size.resize(COUNT)
	_moving.resize(COUNT)
	_buffer.resize(COUNT * STRIDE)
	var card := PlaneMesh.new()
	card.size = Vector2(0.65, 1.0)
	var material := ShaderMaterial.new()
	material.shader = preload("res://fx/weather/leaf.gdshader")
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = card
	multimesh.instance_count = COUNT
	multimesh.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	for i in COUNT:
		_size[i] = _random.randf_range(0.06, 0.13)
		_turn[i] = _random.randf() * TAU
		var tint := TINTS[_random.randi() % TINTS.size()].srgb_to_linear()
		var n := i * STRIDE
		_buffer[n + 12] = tint.r
		_buffer[n + 13] = tint.g
		_buffer[n + 14] = tint.b


## An explosion nearby (the "blown" group).
func blast(at: Vector3, radius: float) -> void:
	push(at, radius * 2.2, 9.0)


## A blast or something rushing by: push everything near.
func push(at: Vector3, radius: float, power: float) -> void:
	for i in COUNT:
		var away := _position[i] - at
		var near := 1.0 - away.length() / radius
		if near <= 0.0:
			continue
		away.y = 0.0
		_velocity[i] += (away.normalized() + Vector3.UP * _random.randf_range(0.3, 1.2)) * power * near * _random.randf_range(0.5, 1.2)
		_moving[i] = 1


func _ground(x: float, z: float) -> float:
	var h := height.at(x, z)
	return h if h < 0.6 else 0.0


## Lay one down somewhere round the middle, on open low ground.
func _lay(i: int, middle: Vector3) -> void:
	var at := Vector3.ZERO
	for attempt in 6:
		at = middle + Vector3(_random.randf_range(-REACH, REACH), 0.0, _random.randf_range(-REACH, REACH))
		var h := height.at(at.x, at.z)
		if h > -0.5 and h < 0.4:
			at.y = h + 0.012
			# Most drift to the foot of something: try again in the open.
			if attempt > 3 or _random.randf() < 0.15 or _sheltered_side(at):
				break
		at.y = -50.0
	_position[i] = at
	_velocity[i] = Vector3.ZERO
	_moving[i] = 0
	_dirty = true
	_write(i)


func _sheltered_side(at: Vector3) -> bool:
	for way: Vector2 in [Vector2(0.7, 0.0), Vector2(-0.7, 0.0), Vector2(0.0, 0.7), Vector2(0.0, -0.7)]:
		if height.at(at.x + way.x, at.z + way.y) > at.y + 0.5:
			return true
	return false


func _write(i: int) -> void:
	var tumble := _lean[i] if _moving[i] == 1 else 0.06
	var basis := Basis(Vector3.UP, _turn[i]) * Basis(Vector3.RIGHT, tumble)
	basis = basis.scaled_local(Vector3.ONE * _size[i])
	var at := _position[i]
	var n := i * STRIDE
	_buffer[n] = basis.x.x
	_buffer[n + 1] = basis.y.x
	_buffer[n + 2] = basis.z.x
	_buffer[n + 3] = at.x
	_buffer[n + 4] = basis.x.y
	_buffer[n + 5] = basis.y.y
	_buffer[n + 6] = basis.z.y
	_buffer[n + 7] = at.y
	_buffer[n + 8] = basis.x.z
	_buffer[n + 9] = basis.y.z
	_buffer[n + 10] = basis.z.z
	_buffer[n + 11] = at.z


func _process(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null or height == null or not height.ready_ or not visible:
		cost = 0
		return
	var began := Time.get_ticks_usec()
	delta = minf(delta, 0.05)
	_clock += delta
	var middle := Vector3(camera.global_position.x, 0.0, camera.global_position.z)
	if _scatter:
		_scatter = false
		for i in COUNT:
			_lay(i, middle)
	# A few each frame: whatever has been left far behind comes round again.
	for k in 6:
		_check = (_check + 1) % COUNT
		var far := _position[_check] - middle
		if absf(far.x) > REACH * 1.2 or absf(far.z) > REACH * 1.2:
			_lay(_check, middle - Vector3(signf(far.x), 0.0, signf(far.z)) * REACH * 0.3)
	var strength := wind.length()
	for i in COUNT:
		var at := _position[i]
		if _moving[i] == 0:
			# A gust picks up the looser ones now and then.
			if gust > 0.45 and _random.randf() < (gust - 0.45) * strength * delta * 0.09:
				_velocity[i] = wind * _random.randf_range(0.4, 1.0) + Vector3.UP * _random.randf_range(0.6, 1.8)
				_moving[i] = 1
			continue
		var velocity := _velocity[i]
		var flutter := Vector3(sin(_clock * 7.0 + i), sin(_clock * 9.0 + i * 2.0) * 1.4, cos(_clock * 6.0 + i * 3.0))
		velocity += ((wind * (0.35 + gust) - velocity * Vector3(1.0, 0.0, 1.0)) * 1.4 + flutter * (0.5 + gust)) * delta
		velocity.y = velocity.y * (1.0 - 1.8 * delta) - 2.6 * delta
		var next := at + velocity * delta
		var under := height.at(next.x, next.z)
		if under > next.y + 0.3 and under > at.y + 0.3:
			# A wall, or the edge of a roof: fall back from it. Under a roof it may stay.
			if _ground(at.x, at.z) == height.at(at.x, at.z):
				velocity.x *= -0.3
				velocity.z *= -0.3
				next = at + Vector3(0.0, velocity.y * delta, 0.0)
		var floor_y := _ground(next.x, next.z) + 0.012
		_turn[i] += delta * (3.0 + (i % 5)) * velocity.length() * 0.4
		_lean[i] += delta * (4.0 + (i % 7)) * velocity.length() * 0.5
		if next.y <= floor_y:
			next.y = floor_y
			velocity = Vector3(velocity.x * 0.5, 0.0, velocity.z * 0.5)
			if velocity.length_squared() < 0.25 + gust:
				velocity = Vector3.ZERO
				_moving[i] = 0
		_position[i] = next
		_velocity[i] = velocity
		_dirty = true
		_write(i)
	if _dirty:
		_dirty = false
		multimesh.buffer = _buffer
	cost = Time.get_ticks_usec() - began
