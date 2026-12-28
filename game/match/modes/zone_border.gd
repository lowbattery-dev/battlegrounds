extends MeshInstance3D
## The zone's edge: a thin line of light along the ground with a little dust standing over it, following
## steps and ramps, broken where walls stand. White while nobody has it, else the holder's colour.

## Metres between points along the edge, and how high the faint glow stands.
const STEP := 0.3
const TALL := 0.42
const SHADER := preload("res://match/modes/zone_border.gdshader")

var _material := ShaderMaterial.new()
var _tint := HudStyle.WHITE


func _init() -> void:
	_material.shader = SHADER
	_material.set_shader_parameter(&"tint", _tint)
	material_override = _material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF


## Lay the line round this area of the map.
func lay(map: BattleMap, area: BattleMap.Area) -> void:
	var half := Vector2(area.size.x, area.size.z) * 0.5
	var corners: Array[Vector2] = [Vector2(-half.x, -half.y), Vector2(half.x, -half.y), Vector2(half.x, half.y), Vector2(-half.x, half.y)]
	var space := map.get_world_3d().direct_space_state
	var builder := SurfaceTool.new()
	builder.begin(Mesh.PRIMITIVE_TRIANGLES)
	var run := 0.0
	for side in 4:
		var from: Vector2 = corners[side]
		var to: Vector2 = corners[(side + 1) % 4]
		var steps := maxi(int(from.distance_to(to) / STEP), 1)
		var before := Vector3.INF
		for i in steps + 1:
			var flat := from.lerp(to, float(i) / steps)
			var here := _ground(space, area.at + Vector3(flat.x, 0.0, flat.y))
			if before != Vector3.INF and here != Vector3.INF and absf(here.y - before.y) < 0.45:
				var next_run := run + before.distance_to(here)
				_quad(builder, before, here, run, next_run)
				run = next_run
			before = here
	mesh = builder.commit()


## The floor at a point of the edge, or INF where a wall or a tall thing stands.
func _ground(space: PhysicsDirectSpaceState3D, at: Vector3) -> Vector3:
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.3, at + Vector3.DOWN * 1.6, 1)
	query.hit_from_inside = true
	var hit := space.intersect_ray(query)
	if hit.is_empty() or (hit.normal as Vector3).y < 0.6 or (hit.position as Vector3).y > at.y + 1.0:
		return Vector3.INF
	return hit.position


## One stretch: a flat glow 14 cm wide on the ground, and an upright veil over it whose foot is the bright
## line: a flat line alone is less than a dot thick when seen from across the yard.
func _quad(builder: SurfaceTool, a: Vector3, b: Vector3, run_a: float, run_b: float) -> void:
	var along := (b - a).normalized()
	var across := along.cross(Vector3.UP).normalized() * 0.07
	var lift := Vector3.UP * 0.015
	_face(builder, [a - across + lift, b - across + lift, b + across + lift, a + across + lift],
			[Vector2(run_a, 0.0), Vector2(run_b, 0.0), Vector2(run_b, 1.0), Vector2(run_a, 1.0)], 0.0)
	_face(builder, [a + lift, b + lift, b + Vector3.UP * TALL, a + Vector3.UP * TALL],
			[Vector2(run_a, 0.0), Vector2(run_b, 0.0), Vector2(run_b, 1.0), Vector2(run_a, 1.0)], 1.0)


func _face(builder: SurfaceTool, at: Array, uv: Array, upright: float) -> void:
	for i: int in [0, 1, 2, 0, 2, 3]:
		builder.set_uv(uv[i])
		builder.set_uv2(Vector2(upright, 0.0))
		builder.add_vertex(at[i])


func show_state(holder: int, contested: bool, own: int) -> void:
	var tint := HudStyle.WHITE
	if contested:
		tint = HudStyle.AMBER
	elif holder != Teams.NONE:
		tint = Teams.OWN_COLOR if holder == own else Teams.ENEMY_COLOR
	if tint != _tint:
		_tint = tint
		_material.set_shader_parameter(&"tint", tint)
