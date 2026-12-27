extends Node3D
## What a hit on a person leaves in the world: the splash of a killing shot, marks on the wall or ground behind,
## a stain that spreads slowly under the fallen, and the dust where they land. Bodies call it through the
## "wounds" group. The "blood" switch in the settings leaves only the dust.

const STAINS := 40
## No second stain closer than this to one already there: a replay shows the same death again.
const SAME_PLACE := 0.25
const REACH := 3.2
const HIDDEN := Transform3D(Basis(Vector3.ZERO, Vector3.ZERO, Vector3.ZERO), Vector3.ZERO)
const DUST := Color(0.3, 0.26, 0.2, 0.28)

## The impact effects, which draw the sprites.
var impacts: RefCounted

var _fx: Node
var _stains := MultiMeshInstance3D.new()
var _material := ShaderMaterial.new()
var _at := PackedVector3Array()
var _next := 0
var _growing_until := 0.0
var _ray := PhysicsRayQueryParameters3D.new()


func _init(fx: Node) -> void:
	_fx = fx
	_ray.collision_mask = 1
	name = "Wounds"
	add_to_group(&"wounds")
	_material.shader = preload("res://fx/stain.gdshader")
	_material.render_priority = -1
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	var many := MultiMesh.new()
	many.transform_format = MultiMesh.TRANSFORM_3D
	many.use_custom_data = true
	many.mesh = quad
	many.instance_count = STAINS
	many.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	_stains.multimesh = many
	_stains.material_override = _material
	_stains.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(_stains)
	add_child(preload("res://fx/own_death.gd").new())
	_at.resize(STAINS)
	clear()


func _process(_delta: float) -> void:
	if _fx.now < _growing_until:
		_material.set_shader_parameter(&"now", _fx.now)
	else:
		_material.set_shader_parameter(&"now", _growing_until)
		set_process(false)


func clear() -> void:
	for i in STAINS:
		_stains.multimesh.set_instance_transform(i, HIDDEN)
	_at.fill(Vector3.INF)
	_next = 0
	_growing_until = 0.0
	_stains.visible = false


static func blood() -> bool:
	return Settings.values.get(&"blood", true)


## The shot that killed, at "at", going "way": a big splash and what it throws on whatever is behind.
func killed(at: Vector3, way: Vector3, zone: StringName, kind: StringName) -> void:
	if at == Vector3.ZERO or kind == &"blast":
		return
	impacts.splash(at, way, zone, kind)
	if blood():
		spatter(at, way, randf_range(0.6, 0.95) if kind != &"pistol" else randf_range(0.35, 0.5), true)


## A shot from somebody else's gun.
func gunfire(at: Vector3, way: Vector3) -> void:
	impacts.gunfire(at, way)


## A hit on a replay's ghost, which no bullet reaches.
func ghost_hit(at: Vector3, way: Vector3, zone: StringName) -> void:
	if at != Vector3.ZERO:
		impacts.wound(at, way.normalized(), zone)


## Marks on the wall behind, or for a killing shot with no wall near, on the ground a step behind.
func spatter(at: Vector3, way: Vector3, size: float, or_ground: bool) -> void:
	if not blood():
		return
	var space := get_viewport().find_world_3d().direct_space_state
	var found := _cast(space, at, at + way * (REACH if or_ground else 1.3) + Vector3.DOWN * 0.3)
	if not found.is_empty() and (found.normal as Vector3).y < 0.7:
		_put(found.position, found.normal, Vector3.UP, size, 0.0)
		return
	if not or_ground:
		return
	var flat := Vector3(way.x, 0.0, way.z)
	if flat.length_squared() < 0.01:
		return
	flat = flat.normalized()
	var spot := at + flat * randf_range(0.7, 1.4)
	found = _cast(space, spot, spot + Vector3.DOWN * 2.6)
	if not found.is_empty() and (found.normal as Vector3).y > 0.7:
		# Thrown along the ground, away from the shot.
		_put(found.position, found.normal, flat, size * 1.1, 0.0)


## The slow stain under a fallen body.
func pool(under: Vector3) -> void:
	if not blood():
		return
	var space := get_viewport().find_world_3d().direct_space_state
	var found := _cast(space, under + Vector3.UP * 0.3, under + Vector3.DOWN * 1.2)
	if found.is_empty() or (found.normal as Vector3).y < 0.85:
		return
	var centre: Vector3 = found.position
	# Across the quad; the stain itself ends about 60 cm wide.
	var size := randf_range(0.6, 0.78)
	# On a step or an edge it stays small, or it would hang in the air.
	for side: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		var edge := centre + side * size * 0.35
		var there := _cast(space, edge + Vector3.UP * 0.2, edge + Vector3.DOWN * 0.2)
		if there.is_empty() or absf((there.position as Vector3).y - centre.y) > 0.04:
			size = 0.34
			break
	_put(centre, found.normal, Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU), size, 11.0)


## The dust a body knocks up where it lands.
func landed(at: Vector3) -> void:
	var space := get_viewport().find_world_3d().direct_space_state
	var found := _cast(space, at + Vector3.UP * 0.3, at + Vector3.DOWN * 1.2)
	if found.is_empty():
		return
	var ground: Vector3 = found.position + Vector3.UP * 0.08
	var turn := randf() * TAU
	for i in 2:
		var out := Vector3.RIGHT.rotated(Vector3.UP, turn + TAU * i / 2.0)
		_fx.puff(ground + out * 0.3, out + Vector3.UP * 0.15, 0.65, DUST)


func _cast(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> Dictionary:
	_ray.from = from
	_ray.to = to
	return space.intersect_ray(_ray)


## grow is the seconds it takes to spread; 0 is a splash that is there at once.
func _put(at: Vector3, normal: Vector3, up: Vector3, size: float, grow: float) -> void:
	for other in _at:
		if other.distance_squared_to(at) < SAME_PLACE * SAME_PLACE:
			return
	var y := up - normal * up.dot(normal)
	y = y.normalized() if y.length_squared() > 0.001 else normal.cross(Vector3.RIGHT).normalized()
	var x := y.cross(normal)
	_stains.multimesh.set_instance_transform(_next, Transform3D(Basis(x * size, y * size, normal), at + normal * 0.006))
	_stains.multimesh.set_instance_custom_data(_next, Color(_fx.now, grow, randf() * 64.0, 0.0))
	_at[_next] = at
	_next = (_next + 1) % STAINS
	_stains.visible = true
	_growing_until = maxf(_growing_until, _fx.now + grow)
	_material.set_shader_parameter(&"now", _fx.now)
	set_process(true)
