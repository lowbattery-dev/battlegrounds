extends MultiMeshInstance3D
## Spent brass: a few dozen cases with their own very small physics. They fall, spin,
## bounce on the floor found by one ray, lie there and go after a few seconds.
## There are three kinds: rifle cases, short pistol cases and red shotgun shells.

## The kind numbers are the ones GunModel.brass uses.
enum Kind { RIFLE, PISTOL, SHELL }

const COUNT := 24
const LIFE := 4.0
const GRAVITY := 9.8
const LENGTH := 0.048
const RADIUS := 0.0058
## Length and radius of each kind.
const SIZES: Array[Vector2] = [Vector2(LENGTH, RADIUS), Vector2(0.023, 0.0056), Vector2(0.062, 0.0102)]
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
var _kind := PackedByteArray()
## One multimesh per kind. This node's own holds the rifle cases.
var _pools: Array[MultiMeshInstance3D] = []
var _turn: Array[Basis] = []
var _ray := PhysicsRayQueryParameters3D.new()
## Where the last floor ray was cast and what it found. A burst reuses it.
var _ray_at := Vector3.INF
var _ray_floor: float = 0.0
var _rng := RandomNumberGenerator.new()


func setup() -> void:
	var brass := _brass_material()
	_pools = [self]
	for i in 2:
		var pool := MultiMeshInstance3D.new()
		add_child(pool)
		_pools.append(pool)
	for kind in _pools.size():
		var pool := _pools[kind]
		pool.multimesh = MultiMesh.new()
		pool.multimesh.transform_format = MultiMesh.TRANSFORM_3D
		pool.multimesh.mesh = _case_mesh(kind, brass)
		pool.multimesh.instance_count = COUNT
		pool.multimesh.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
		pool.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_ray.collision_mask = 1
	_age.resize(COUNT)
	_floor.resize(COUNT)
	_at.resize(COUNT)
	_velocity.resize(COUNT)
	_spin.resize(COUNT)
	_bounces.resize(COUNT)
	_kind.resize(COUNT)
	_turn.resize(COUNT)
	clear()


## from gives the case's place and way round: its long axis is from's Z.
func eject(from: Transform3D, velocity: Vector3, kind: int = Kind.RIFLE) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_to(from.origin) > SEEN_WITHIN:
		return
	var i := _next
	_next = (_next + 1) % COUNT
	if _age[i] >= LIFE:
		_alive += 1
	_age[i] = 0.0
	# The slot may have held another kind.
	_place(i, HIDDEN)
	_kind[i] = clampi(kind, 0, SIZES.size() - 1)
	_at[i] = from.origin
	_velocity[i] = velocity + Vector3(_rng.randf_range(-0.25, 0.25), _rng.randf_range(-0.2, 0.3), _rng.randf_range(-0.25, 0.25))
	_turn[i] = from.basis.orthonormalized()
	_spin[i] = Vector3(_rng.randf_range(-1.0, 1.0), _rng.randf_range(-1.0, 1.0), _rng.randf_range(-0.4, 0.4)).normalized() * _rng.randf_range(12.0, 30.0)
	_bounces[i] = 0
	_floor[i] = _floor_under(from.origin + Vector3(_velocity[i].x, 0.0, _velocity[i].z) * 0.5)
	_place(i, Transform3D(_turn[i], _at[i]))
	visible = true


func _place(i: int, at: Transform3D) -> void:
	_pools[_kind[i]].multimesh.set_instance_transform(i, at)


func advance(delta: float) -> void:
	if _alive == 0:
		return
	for i in COUNT:
		if _age[i] >= LIFE:
			continue
		_age[i] += delta
		if _age[i] >= LIFE:
			_alive -= 1
			_place(i, HIDDEN)
			visible = _alive > 0
			continue
		if _bounces[i] < 3:
			_fall(i, delta)
		var shrink := clampf((LIFE - _age[i]) * 4.0, 0.0, 1.0)
		if _bounces[i] < 3 or shrink < 1.0:
			_place(i, Transform3D(_turn[i] * Basis.from_scale(Vector3.ONE * shrink), _at[i]))


func clear() -> void:
	_alive = 0
	_next = 0
	_ray_at = Vector3.INF
	_age.fill(LIFE)
	for pool in _pools:
		for i in COUNT:
			pool.multimesh.set_instance_transform(i, HIDDEN)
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
	var radius := SIZES[_kind[i]].y
	if at.y < _floor[i] + radius and velocity.y < 0.0:
		at.y = _floor[i] + radius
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
			_place(i, Transform3D(turn, at))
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


## A case along Z: a bottle-necked rifle case, a straight pistol one, or a shotgun shell.
func _case_mesh(kind: int, material: Material) -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var brass := Color(0.8, 0.57, 0.23)
	var red := Color(0.72, 0.16, 0.11)
	# Along the case: (distance from the middle, radius, how bright).
	var rings: Array[Vector3] = [
		Vector3(-0.5, 0.0, 0.5), Vector3(-0.5, 1.0, 0.75), Vector3(-0.43, 1.0, 1.1), Vector3(-0.4, 0.84, 0.55),
		Vector3(-0.35, 0.98, 1.0), Vector3(0.2, 0.94, 1.0), Vector3(0.3, 0.68, 1.15), Vector3(0.5, 0.68, 0.9),
		Vector3(0.5, 0.45, 0.2), Vector3(0.45, 0.0, 0.1)]
	if kind == Kind.PISTOL:
		rings = [Vector3(-0.5, 0.0, 0.5), Vector3(-0.5, 1.0, 0.75), Vector3(-0.38, 1.0, 1.1), Vector3(-0.34, 0.85, 0.55),
			Vector3(-0.28, 0.97, 1.0), Vector3(0.5, 0.95, 1.1), Vector3(0.5, 0.75, 0.2), Vector3(0.3, 0.0, 0.1)]
	elif kind == Kind.SHELL:
		# The first four rings are the brass head, the rest the red tube.
		rings = [Vector3(-0.5, 0.0, 0.5), Vector3(-0.5, 1.05, 0.75), Vector3(-0.44, 1.05, 1.1), Vector3(-0.44, 0.98, 1.0),
			Vector3(-0.26, 0.98, 1.0), Vector3(0.44, 0.96, 1.1), Vector3(0.5, 0.82, 0.7), Vector3(0.48, 0.0, 0.2)]
	var size := SIZES[kind]
	const SIDES := 8
	for r in rings.size() - 1:
		var colour := red if kind == Kind.SHELL and r >= 4 else brass
		for s in SIDES:
			for corner: Vector2i in [Vector2i(0, 0), Vector2i(1, 0), Vector2i(1, 1), Vector2i(0, 0), Vector2i(1, 1), Vector2i(0, 1)]:
				var ring := rings[r + corner.x]
				var angle := TAU * (s + corner.y) / SIDES
				var out := Vector3(cos(angle), sin(angle), 0.0)
				var glint := 1.0 + pow(maxf(out.dot(Vector3(0.5, 0.87, 0.0)), 0.0), 6.0) * 0.7
				tool.set_color(colour * ring.z * glint)
				tool.set_normal(out)
				tool.add_vertex(out * ring.y * size.y + Vector3(0.0, 0.0, ring.x * size.x))
	tool.set_material(material)
	return tool.commit()


func _brass_material() -> StandardMaterial3D:
	var brass := StandardMaterial3D.new()
	brass.vertex_color_use_as_albedo = true
	brass.vertex_color_is_srgb = true
	brass.metallic = 0.45
	brass.roughness = 0.28
	brass.emission_enabled = true
	brass.emission = Color(0.14, 0.095, 0.025)
	brass.cull_mode = BaseMaterial3D.CULL_DISABLED
	return brass
