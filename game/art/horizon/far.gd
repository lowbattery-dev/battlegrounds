class_name DrydockFar
extends Object
## The far view of Drydock: one picture ring of a real harbour (art/horizon/horizon.py) standing
## far out round the map, hills, houses, boats and masts with the sky cut away. Its sun is the
## map's sun, so the lit sides agree.

const PICTURES := "res://art/horizon/far%d.png"
const RADIUS := 170.0
## The eye the picture is measured from, and how far under the water it reaches.
const EYE := 1.6
const FOOT := 0.4
## The strip: its height in panorama rows, the row of the eye's horizon, rows in half a turn.
const ROWS := 619.0
const HORIZON := 537.0
const HALF_TURN := 4096.0
## Where in the panorama its sun is, as a share of the whole turn.
const SUN_AT := 0.647
const RINGS := [0.0, 100.0, 200.0, 280.0, 350.0, 420.0, 480.0, 537.0, 560.0, 590.0, 619.0]
const STEPS := 24


## sun_bearing: degrees round the compass, from -z towards +x. water: the height of the sea.
static func build(map: Node3D, sun_bearing: float, water: float) -> void:
	for quarter in 4:
		var material := ShaderMaterial.new()
		material.shader = preload("res://art/horizon/far.gdshader")
		material.set_shader_parameter(&"picture", load(PICTURES % quarter))
		material.set_shader_parameter(&"quarter", float(quarter))
		material.set_shader_parameter(&"clouds", MapAtmosphere.noise())
		# Before the sea, which is drawn over whatever stands behind it.
		material.render_priority = -2
		var view := MeshInstance3D.new()
		view.mesh = _quarter(quarter, deg_to_rad(sun_bearing), water)
		view.mesh.surface_set_material(0, material)
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		view.layers |= DrydockHarbour.MIRRORED_LAYER
		view.name = "FarRing%d" % quarter
		map.add_child(view)


static func _quarter(quarter: int, sun_bearing: float, water: float) -> ArrayMesh:
	var points := PackedVector3Array()
	var uvs := PackedVector2Array()
	var order := PackedInt32Array()
	for i in STEPS + 1:
		var u := (quarter + float(i) / STEPS) * 0.25
		var bearing := sun_bearing + (u - SUN_AT) * TAU
		var out := Vector3(sin(bearing), 0.0, -cos(bearing)) * RADIUS
		for row: float in RINGS:
			var height := 0.0
			if row <= HORIZON:
				height = EYE + RADIUS * tan((HORIZON - row) * PI / HALF_TURN)
			else:
				# Below the eye the picture is pressed down to meet the water.
				height = lerpf(EYE, water - FOOT, (row - HORIZON) / (ROWS - HORIZON))
			points.append(out + Vector3.UP * height)
			uvs.append(Vector2(float(i) / STEPS, row / ROWS))
	var tall := RINGS.size()
	for i in STEPS:
		for r in tall - 1:
			var a := i * tall + r
			var b := a + tall
			order.append_array([a, b, a + 1, b, b + 1, a + 1])
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_INDEX] = order
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
