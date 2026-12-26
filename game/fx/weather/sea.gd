extends MeshInstance3D
## The moving sea: a mesh fine near the land and coarse far out, the light of the map handed
## to its shader, a clock shared with the spray, and the plain shader when reflections are off.

const MIRRORED := preload("res://maps/common/sea.gdshader")
const PLAIN := preload("res://fx/weather/sea_plain.gdshader")
## As in fx/reflect_sea.gdshaderinc: the way it runs, its length, its height.
const WAVES: Array[Vector4] = [Vector4(0.9, 0.436, 17.0, 0.14), Vector4(0.5, 0.866, 9.3, 0.08),
		Vector4(0.995, -0.1, 6.1, 0.05), Vector4(0.2, 0.98, 3.9, 0.028)]
## Fine cells this far out from the land, then ever wider ones to the horizon.
const NEAR := 40.0
const CELL := 3.0
const EDGE := 450.0

var material := ShaderMaterial.new()
var clock := 0.0

var _sun: DirectionalLight3D
var _environment: Environment


## land is the island: x and z of its north west corner and its size.
func build(land: Rect2, noise: Texture2D, deep: Color, far_water: Color) -> void:
	_pick_shader()
	material.render_priority = -2
	material.set_shader_parameter(&"ripples", noise)
	material.set_shader_parameter(&"detail_normals", Puddles._ripples())
	material.set_shader_parameter(&"deep", deep)
	material.set_shader_parameter(&"far_water", far_water)
	material.set_shader_parameter(&"shore", Vector4(land.position.x, land.position.y, land.end.x, land.end.y))
	mesh = _grid(land)
	material_override = material
	cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	Settings.changed.connect(_on_setting)


## Take the sun and the sky's light from the map.
func light(sun: DirectionalLight3D, environment: Environment) -> void:
	_sun = sun
	_environment = environment
	if sun != null:
		var colour := sun.light_color.srgb_to_linear() * sun.light_energy
		material.set_shader_parameter(&"sun_light", Vector3(colour.r, colour.g, colour.b))
		material.set_shader_parameter(&"to_sun", sun.global_basis.z.normalized())
	if environment != null:
		var sky := environment.ambient_light_color.srgb_to_linear() * environment.ambient_light_energy * 0.75
		material.set_shader_parameter(&"sky_light", Vector3(sky.r, sky.g, sky.b))


## Take the light again, after the weather has changed it.
func relight() -> void:
	light(_sun, _environment)


## Sea stacks standing off the shore (x, z, half width), for the reflections to find.
func set_stacks(stacks: PackedVector3Array) -> void:
	material.set_shader_parameter(&"stacks", stacks)


## Height of the water above its resting level at this spot, now.
func height(at: Vector3) -> float:
	var h := 0.0
	for i in WAVES.size():
		var w := WAVES[i]
		var k := TAU / w.z
		h += sin(k * (w.x * at.x + w.y * at.z) - sqrt(9.8 * k) * clock + i * 1.7) * w.w
	return h


func _process(delta: float) -> void:
	clock = fmod(clock + delta, 3600.0)
	material.set_shader_parameter(&"clock", clock)


func _on_setting(key: StringName) -> void:
	if key == &"reflections" or key == &"sea_reflections":
		_pick_shader()


func _pick_shader() -> void:
	# The sea is the dear surface: it has a switch of its own, for a quality level to set.
	var mirrored: bool = Settings.values.get(&"reflections", true) and Settings.values.get(&"sea_reflections", true)
	material.shader = MIRRORED if mirrored else PLAIN


## One flat sheet: the lines of the grid are close together round the land and spread out
## further off. What lies under the island is left out.
func _grid(land: Rect2) -> ArrayMesh:
	var centre := land.get_center()
	var xs := _lines(land.position.x, land.end.x, centre.x)
	var zs := _lines(land.position.y, land.end.y, centre.y)
	var points := PackedVector3Array()
	for x in xs:
		for z in zs:
			points.append(Vector3(x, 0.0, z) - Vector3(position.x, 0.0, position.z))
	var indices := PackedInt32Array()
	var inner := land.grow(-6.0)
	var deep := zs.size()
	for i in xs.size() - 1:
		for k in deep - 1:
			if inner.has_point(Vector2(xs[i], zs[k])) and inner.has_point(Vector2(xs[i + 1], zs[k + 1])):
				continue
			var a := i * deep + k
			indices.append_array(PackedInt32Array([a, a + deep, a + deep + 1, a, a + deep + 1, a + 1]))
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = points
	arrays[Mesh.ARRAY_INDEX] = indices
	var out := ArrayMesh.new()
	out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return out


func _lines(from: float, to: float, centre: float) -> PackedFloat32Array:
	var lines := PackedFloat32Array()
	var at := from - NEAR
	while at < to + NEAR:
		lines.append(at)
		at += CELL
	lines.append(to + NEAR)
	var step := CELL
	var out := to + NEAR
	while out < centre + EDGE:
		step *= 1.45
		out += step
		lines.append(out)
	step = CELL
	out = from - NEAR
	while out > centre - EDGE:
		step *= 1.45
		out -= step
		lines.insert(0, out)
	return lines
