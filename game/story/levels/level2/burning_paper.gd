extends MeshInstance3D
## The van's rolls of chart paper thrown up by the blast: long ribbons that unwind as they fly, alight at
## the head, browning along their length, falling slowly and burning away.

const RIBBONS := 26
const POINTS := 34
## Seconds between the places a ribbon remembers.
const STEP := 0.055
const LIFE := 9.0

var from := Vector3.ZERO

var _heads: Array[Vector3] = []
var _speeds: Array[Vector3] = []
var _trails: Array[PackedVector3Array] = []
var _wide: Array[float] = []
var _phase: Array[float] = []
var _age := 0.0
var _since := 0.0
var _ribbons := ImmediateMesh.new()


func _ready() -> void:
	mesh = _ribbons
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	var paint := StandardMaterial3D.new()
	paint.vertex_color_use_as_albedo = true
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material_override = paint
	var rng := RandomNumberGenerator.new()
	rng.seed = 12
	for i in RIBBONS:
		var way := Vector3(rng.randf_range(-1.0, 1.0), 0.0, rng.randf_range(-0.4, 1.3))
		_heads.append(from + Vector3(rng.randf_range(-5.0, 5.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)))
		_speeds.append(way * rng.randf_range(2.0, 7.5) + Vector3.UP * rng.randf_range(7.0, 17.0))
		_trails.append(PackedVector3Array([_heads[i]]))
		_wide.append(rng.randf_range(0.09, 0.2))
		_phase.append(rng.randf_range(0.0, TAU))


func _process(delta: float) -> void:
	_age += delta
	if _age > LIFE:
		queue_free()
		return
	for i in RIBBONS:
		# Paper has much drag and little weight: it climbs fast, then drifts.
		_speeds[i] += Vector3(sin(_age * 2.1 + _phase[i]) * 2.6, -3.4, cos(_age * 1.7 + _phase[i]) * 2.0) * delta
		_speeds[i] *= 1.0 - delta * 0.85
		_heads[i] += _speeds[i] * delta
		_heads[i].y = maxf(_heads[i].y, 0.04)
	_since += delta
	if _since >= STEP:
		_since = 0.0
		for i in RIBBONS:
			_trails[i].append(_heads[i])
			if _trails[i].size() > POINTS:
				_trails[i].remove_at(0)
	_draw_them()


func _draw_them() -> void:
	_ribbons.clear_surfaces()
	var gone := clampf((_age - 5.0) / (LIFE - 5.0), 0.0, 1.0)
	for i in RIBBONS:
		var trail := _trails[i]
		if trail.size() < 3:
			continue
		_ribbons.surface_begin(Mesh.PRIMITIVE_TRIANGLE_STRIP)
		var count := trail.size()
		# The tail burns away first.
		for k in range(int(gone * (count - 2)), count):
			var along := float(k) / (count - 1)
			var point := trail[k] if k < count - 1 else _heads[i]
			var ahead := trail[mini(k + 1, count - 1)] - trail[maxi(k - 1, 0)]
			# A slow twist along the ribbon, so that it catches the eye flat and then edge on.
			var twist := _phase[i] + k * 0.33 + _age * 3.0
			var side := ahead.normalized().cross(Vector3(cos(twist), sin(twist) * 0.7, sin(twist * 0.6))).normalized() * _wide[i] * 0.5
			var paper := Color(0.82, 0.78, 0.66).lerp(Color(0.3, 0.2, 0.1), smoothstep(0.45, 0.85, along))
			# Fire at the head, with a ragged, flickering edge.
			var alight := smoothstep(0.82, 1.0, along + sin(_age * 23.0 + k + _phase[i]) * 0.04) * (1.0 - gone)
			paper = paper.lerp(Color(1.0, 0.52, 0.1), alight)
			var edge := paper.lerp(Color(0.9, 0.3, 0.03), alight)
			_ribbons.surface_set_color(paper * (0.85 + 0.15 * sin(twist)))
			_ribbons.surface_add_vertex(point + side)
			_ribbons.surface_set_color(edge * (0.85 + 0.15 * cos(twist)))
			_ribbons.surface_add_vertex(point - side)
		_ribbons.surface_end()
