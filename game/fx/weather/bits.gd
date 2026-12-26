extends MultiMeshInstance3D
## Small things that fly. Sparks are really simulated: they bounce off the true ground and
## walls, from a fixed pool drawn in one call. Embers, ash and drops of water need no walls,
## so a second pool works them out in the shader (air.gdshader) at no cost per frame.

enum Kind { SPARK, EMBER, ASH, DROP }

const Particles := preload("res://fx/particles.gd")
const COUNT := 180
const AIR := 256
## Most rays cast in one frame to find what the sparks will hit.
const RAYS := 30
const STRIDE := 16
## How far ahead, in seconds, one ray looks.
const LOOK := 0.14
const NOWHERE := -1000.0

## Script time spent in the last frame, in microseconds.
var cost: int = 0
var air: Particles

var _position := PackedVector3Array()
var _velocity := PackedVector3Array()
var _wall_at := PackedVector3Array()
var _wall_way := PackedVector3Array()
var _age := PackedFloat32Array()
var _life := PackedFloat32Array()
var _size := PackedFloat32Array()
var _seed := PackedFloat32Array()
## The age at which the next ray is wanted.
var _look := PackedFloat32Array()
var _wall := PackedByteArray()
var _buffer := PackedFloat32Array()
var _ray := PhysicsRayQueryParameters3D.new()
var _random := RandomNumberGenerator.new()
var _count := 0
var _over := 0


func _init() -> void:
	_random.seed = 77
	_ray.collision_mask = 1
	_position.resize(COUNT)
	_velocity.resize(COUNT)
	_wall_at.resize(COUNT)
	_wall_way.resize(COUNT)
	_age.resize(COUNT)
	_life.resize(COUNT)
	_size.resize(COUNT)
	_seed.resize(COUNT)
	_look.resize(COUNT)
	_wall.resize(COUNT)
	_buffer.resize(COUNT * STRIDE)


func _ready() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var material := ShaderMaterial.new()
	material.shader = preload("res://fx/weather/bit.gdshader")
	material.render_priority = 2
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.use_custom_data = true
	multimesh.mesh = quad
	multimesh.instance_count = COUNT
	multimesh.visible_instance_count = 0
	multimesh.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	visible = false
	air = Particles.new()
	air.setup(quad, preload("res://fx/weather/air.gdshader"), AIR)
	air.material.render_priority = 2
	add_child(air)
	air.top_level = true


## Throw one. size is its width in metres; delay holds it back a moment; floor_y is the
## lowest an ember, flake or drop can go (sparks find the ground for themselves).
func emit(kind: Kind, at: Vector3, velocity: Vector3, life: float, size: float, delay: float = 0.0,
		floor_y: float = NOWHERE) -> void:
	if kind != Kind.SPARK:
		var gravity := 9.8 if kind == Kind.DROP else (0.25 if kind == Kind.EMBER else 0.7)
		var drag := 0.1 if kind == Kind.DROP else (1.6 if kind == Kind.EMBER else 2.2)
		air.emit(Fx.now + delay, at, velocity, life, gravity, drag, size, size, Color.WHITE,
				Color(kind, floor_y, 0.0, _random.randf()))
		return
	var i := _count
	if _count < COUNT:
		_count += 1
	else:
		_over = (_over + 1) % COUNT
		i = _over
	_position[i] = at
	_velocity[i] = velocity
	_age[i] = -delay
	_life[i] = life
	_size[i] = size
	_seed[i] = _random.randf()
	_look[i] = 0.0
	_wall[i] = 0


## The wind that carries embers and ash.
func blow(wind: Vector3) -> void:
	air.material.set_shader_parameter(&"wind", wind)


func clear() -> void:
	_count = 0
	multimesh.visible_instance_count = 0
	visible = false
	air.clear()


func alive() -> int:
	return _count


func _process(delta: float) -> void:
	air.advance(Fx.now)
	if _count == 0:
		visible = false
		cost = 0
		return
	var began := Time.get_ticks_usec()
	delta = minf(delta, 0.05)
	var world := get_world_3d()
	var space := world.direct_space_state if world != null else null
	var rays := RAYS
	var drag := 1.0 - 1.1 * delta
	var pull := 9.8 * delta
	var i := 0
	var drawn := 0
	while i < _count:
		var age := _age[i] + delta
		if age >= _life[i]:
			_remove(i)
			continue
		_age[i] = age
		if age < 0.0:
			i += 1
			continue
		var at := _position[i]
		var velocity := _velocity[i]
		if velocity != Vector3.ZERO:
			velocity.y -= pull
			velocity *= drag
			var next := at + velocity * delta
			if age >= _look[i] and rays > 0 and space != null:
				rays -= 1
				_ray.from = at
				_ray.to = at + velocity * LOOK + Vector3.DOWN * 0.08
				var found := space.intersect_ray(_ray)
				if found.is_empty():
					_wall[i] = 0
					_look[i] = age + LOOK * 0.9
				else:
					_wall[i] = 1
					_wall_at[i] = found.position
					_wall_way[i] = found.normal
					_look[i] = age + LOOK * 0.6
			if _wall[i] == 1:
				var way := _wall_way[i]
				var above := (next - _wall_at[i]).dot(way)
				if above < 0.005:
					next += way * (0.005 - above)
					var into := velocity.dot(way)
					if into < 0.0:
						velocity = (velocity - way * into) * 0.72 - way * into * _random.randf_range(0.3, 0.55)
					_wall[i] = 0
					_look[i] = 0.0
					# Too slow to leave the ground again: it lies there and cools.
					if way.y > 0.6 and velocity.length_squared() < 0.3:
						velocity = Vector3.ZERO
			at = next
			_position[i] = at
			_velocity[i] = velocity
		var n := drawn * STRIDE
		_buffer[n] = velocity.x
		_buffer[n + 3] = at.x
		_buffer[n + 4] = velocity.y
		_buffer[n + 7] = at.y
		_buffer[n + 8] = velocity.z
		_buffer[n + 11] = at.z
		_buffer[n + 13] = age / _life[i]
		_buffer[n + 14] = _size[i]
		_buffer[n + 15] = _seed[i]
		drawn += 1
		i += 1
	visible = drawn > 0
	if drawn > 0:
		multimesh.buffer = _buffer
		multimesh.visible_instance_count = drawn
	cost = Time.get_ticks_usec() - began


func _remove(i: int) -> void:
	_count -= 1
	if i == _count:
		return
	_position[i] = _position[_count]
	_velocity[i] = _velocity[_count]
	_wall_at[i] = _wall_at[_count]
	_wall_way[i] = _wall_way[_count]
	_age[i] = _age[_count]
	_life[i] = _life[_count]
	_size[i] = _size[_count]
	_seed[i] = _seed[_count]
	_look[i] = _look[_count]
	_wall[i] = _wall[_count]
