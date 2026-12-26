extends MultiMeshInstance3D
## Spent brass: a few dozen cases with their own very small physics. They fall, spin,
## bounce on the floor found by one ray, lie there and go after a few seconds.

const COUNT := 24
const LIFE := 4.0
const GRAVITY := 9.8
const LENGTH := 0.056
const RADIUS := 0.0075
## A case this small cannot be seen further away than this, so none is made.
const SEEN_WITHIN := 18.0
const HIDDEN := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)

var _next: int = 0
var _alive: int = 0
var _age := PackedFloat32Array()
var _floor := PackedFloat32Array()
var _at := PackedVector3Array()
var _velocity := PackedVector3Array()
var _spin := PackedVector3Array()
var _bounces := PackedByteArray()
var _turn: Array[Basis] = []
var _ray := PhysicsRayQueryParameters3D.new()
## Where the last floor ray was cast and what it found. A burst reuses it.
var _ray_at := Vector3.INF
var _ray_floor: float = 0.0
var _rng := RandomNumberGenerator.new()


func setup() -> void:
	multimesh = MultiMesh.new()
	multimesh.transform_format = MultiMesh.TRANSFORM_3D
	multimesh.mesh = _case_mesh()
	multimesh.instance_count = COUNT
	multimesh.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ray.collision_mask = 1
	_age.resize(COUNT)
	_floor.resize(COUNT)
	_at.resize(COUNT)
	_velocity.resize(COUNT)
	_spin.resize(COUNT)
	_bounces.resize(COUNT)
	_turn.resize(COUNT)
	clear()


## from gives the case's place and way round: its long axis is from's Z.
func eject(from: Transform3D, velocity: Vector3) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_to(from.origin) > SEEN_WITHIN:
		return
	var i := _next
	_next = (_next + 1) % COUNT
	if _age[i] >= LIFE:
		_alive += 1
	_age[i] = 0.0
	_at[i] = from.origin
	_velocity[i] = velocity + Vector3(_rng.randf_range(-0.25, 0.25), _rng.randf_range(-0.2, 0.3), _rng.randf_range(-0.25, 0.25))
	_turn[i] = from.basis.orthonormalized()
	_spin[i] = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.4, 0.4)).normalized() * _rng.randf_range(12.0, 30.0)
	_bounces[i] = 0
	_floor[i] = _floor_under(from.origin + Vector3(_velocity[i].x, 0.0, _velocity[i].z) * 0.5)
	multimesh.set_instance_transform(i, Transform3D(_turn[i], _at[i]))
	visible = true


func advance(delta: float) -> void:
	if _alive == 0:
		return
	for i in COUNT:
		if _age[i] >= LIFE:
			continue
		_age[i] += delta
		if _age[i] >= LIFE:
			_alive -= 1
			multimesh.set_instance_transform(i, HIDDEN)
			visible = _alive > 0
			continue
		if _bounces[i] < 3:
			_fall(i, delta)
		var shrink := clampf((LIFE - _age[i]) * 4.0, 0.0, 1.0)
		if _bounces[i] < 3 or shrink < 1.0:
			multimesh.set_instance_transform(i, Transform3D(_turn[i] * Basis.from_scale(Vector3.ONE * shrink), _at[i]))


func clear() -> void:
	_alive = 0
	_next = 0
	_ray_at = Vector3.INF
	_age.fill(LIFE)
	for i in COUNT:
		multimesh.set_instance_transform(i, HIDDEN)
	visible = false


func _fall(i: int, delta: float) -> void:
	var velocity := _velocity[i]
	var at := _at[i] + velocity * delta + Vector3.DOWN * (0.5 * GRAVITY * delta * delta)
	velocity.y -= GRAVITY * delta
	var turn := _turn[i]
	var spin := _spin[i]
	var rate := spin.length()
	if rate > 0.01:
		turn = Basis(spin / rate, rate * delta) * turn
	if at.y < _floor[i] + RADIUS and velocity.y < 0.0:
		at.y = _floor[i] + RADIUS
		if _bounces[i] == 0:
			Sfx.play_at(&"casing", at, -6.0)
		_bounces[i] += 1
		velocity = Vector3(velocity.x * 0.55, -velocity.y * 0.34, velocity.z * 0.55)
		_spin[i] = spin * 0.55
		if _bounces[i] >= 3 or velocity.y < 0.35:
			# Come to rest lying flat.
			_bounces[i] = 3
			var along := Vector3(turn.z.x, 0.0, turn.z.z)
			along = along.normalized() if along.length_squared() > 0.001 else Vector3.RIGHT
			turn = Basis(Vector3.UP.cross(along), Vector3.UP, along)
			multimesh.set_instance_transform(i, Transform3D(turn, at))
	_at[i] = at
	_velocity[i] = velocity
	_turn[i] = turn


func _floor_under(at: Vector3) -> float:
	if at.distance_squared_to(_ray_at) < 0.25:
		return _ray_floor
	var world := get_viewport().find_world_3d()
	if world == null:
		return at.y - 1.5
	_ray.from = at
	_ray.to = at + Vector3.DOWN * 6.0
	var found := world.direct_space_state.intersect_ray(_ray)
	_ray_at = at
	_ray_floor = (found.position as Vector3).y if not found.is_empty() else at.y - 6.0
	return _ray_floor


## A bottle-necked case along Z, brass with a painted highlight down one side.
func _case_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Along the case: (distance from the middle, radius, how bright).
	var rings: Array[Vector3] = [
		Vector3(-0.5, 0.0, 0.5), Vector3(-0.5, 1.0, 0.75), Vector3(-0.43, 1.0, 1.1), Vector3(-0.4, 0.84, 0.55),
		Vector3(-0.35, 0.98, 1.0), Vector3(0.2, 0.94, 1.0), Vector3(0.3, 0.68, 1.15), Vector3(0.5, 0.68, 0.9),
		Vector3(0.5, 0.45, 0.2), Vector3(0.45, 0.0, 0.1)]
	const SIDES := 8
	for r in rings.size() - 1:
		for s in SIDES:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var ring := rings[r + corner.x]
				var angle := TAU * (s + corner.y) / SIDES
				var out := Vector3(cos(angle), sin(angle), 0.0)
				var glint := 1.0 + pow(maxf(out.dot(Vector3(0.5, 0.87, 0.0)), 0.0), 6.0) * 0.7
				tool.set_color(Color(0.8, 0.57, 0.23) * ring.z * glint)
				tool.set_normal(out)
				tool.add_vertex(out * ring.y * RADIUS + Vector3(0.0, 0.0, ring.x * LENGTH))
	var brass := StandardMaterial3D.new()
	brass.vertex_color_use_as_albedo = true
	brass.vertex_color_is_srgb = true
	brass.metallic = 0.45
	brass.roughness = 0.28
	brass.emission_enabled = true
	brass.emission = Color(0.14, 0.095, 0.025)
	brass.cull_mode = BaseMaterial3D.CULL_DISABLED
	tool.set_material(brass)
	return tool.commit()
