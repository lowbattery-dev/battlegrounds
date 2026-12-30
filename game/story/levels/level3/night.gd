extends RefCounted
## Turns the ridge from blue dusk into night and storm for level 3, without baking it again: the sky,
## the sun, the fill light in the baked surfaces, the baked lamps, the glowing bulbs and the snowfall.
## It also darkens chosen boxes of the baked light (under the trench lids).

## sun, ambient, sky, fill (share of the dusk's fill), lamps (share), around, fog, fog colour, snow, wind.
const STAGES := {
	&"dusk": [1.6, 1.3, 1.0, 1.0, 1.0, 1.7, 0.0042, Color("7282a4"), 0.6, Vector3(1.6, 0.0, 1.1)],
	&"blue": [0.55, 1.05, 0.55, 0.72, 1.0, 1.35, 0.006, Color("4d5c80"), 0.6, Vector3(1.4, 0.0, 0.9)],
	&"night": [0.16, 0.75, 0.2, 0.46, 1.0, 1.05, 0.009, Color("1e2942"), 0.7, Vector3(2.6, 0.0, 1.6)],
	&"dark": [0.14, 0.72, 0.16, 0.36, 0.0, 0.8, 0.01, Color("18223a"), 0.75, Vector3(3.2, 0.0, 2.0)],
	&"storm": [0.12, 0.8, 0.16, 0.45, 0.0, 0.85, 0.026, Color("26304a"), 1.0, Vector3(8.0, 0.0, 4.5)],
}

var _map: Node3D
var _air: Environment
var _sun: DirectionalLight3D
var _weather: Weather
## Every material that reads the baked light: material to [fill_open, fill_in, lamp_power] as at dusk.
var _lit := {}
var _glow: Array = []
var _dim_glow: Material
## The chimney smoke takes its colour once, from the dusk it was made in.
var _smoke: Array = []
var _prop_shader: Shader
var _now := {}
var _from := {}
var _to := {}
var _age: float = 0.0
var _over: float = 0.0


func _init(map: Node3D) -> void:
	_map = map
	for node in map.find_children("*", "WorldEnvironment", true, false):
		_air = (node as WorldEnvironment).environment
	for node in map.find_children("*", "DirectionalLight3D", true, false):
		_sun = node
	for node in map.find_children("*", "Node3D", true, false):
		if node is Weather:
			_weather = node
	for node in map.find_children("*", "MultiMeshInstance3D", true, false):
		var many := (node as MultiMeshInstance3D).multimesh
		if many and many.mesh and not node is Steam:
			for i in many.mesh.get_surface_count():
				add_material(many.mesh.surface_get_material(i))
			add_material((node as MultiMeshInstance3D).material_override)
		if node is Steam:
			_smoke.append(node)
	var glow := MapMaterials.of(MapKit.Kind.GLOW)
	# The scanned things take their light through a shader with its strength built in: each of them
	# gets a copy of its material, this level's own, that can be turned down.
	for node in map.find_children("*", "MultiMeshInstance3D", true, false):
		_make_dimmable(node as MultiMeshInstance3D)
	_dim_glow = glow.duplicate()
	if _dim_glow is BaseMaterial3D:
		(_dim_glow as BaseMaterial3D).albedo_color = Color(0.05, 0.05, 0.05)
	elif _dim_glow is ShaderMaterial:
		(_dim_glow as ShaderMaterial).set_shader_parameter(&"energy", 0.05)
	for node in map.find_children("*", "MeshInstance3D", true, false):
		var view := node as MeshInstance3D
		if view.mesh == null:
			continue
		for i in view.mesh.get_surface_count():
			var material := view.get_active_material(i)
			if material == glow:
				_glow.append([view, i])
			else:
				add_material(material)


## Give this thing a copy of its material whose light can be turned down.
func _make_dimmable(view: MultiMeshInstance3D) -> void:
	var many := view.multimesh
	if many == null or many.mesh == null or many.mesh.get_surface_count() != 1:
		return
	var shared := many.mesh.surface_get_material(0) as ShaderMaterial
	if shared == null or not shared.shader.resource_path.ends_with("drydock_prop.gdshader"):
		return
	if _prop_shader == null:
		_prop_shader = Shader.new()
		_prop_shader.code = shared.shader.code.replace("uniform vec3 light_span;",
				"uniform vec3 light_span;\nuniform vec3 fill_open = vec3(1.0);\nuniform float lamp_power = 1.0;").replace(
				"2.0 * 3.9 + fill * 0.75", "2.0 * 3.9 * lamp_power + fill * 0.75 * fill_open")
	var own := shared.duplicate() as ShaderMaterial
	own.shader = _prop_shader
	for name: StringName in [&"albedo_tex", &"normal_tex", &"arm_tex", &"light_volume", &"light_from", &"light_span"]:
		own.set_shader_parameter(name, shared.get_shader_parameter(name))
	view.material_override = own
	add_material(own)


## A uniform's starting value, read from the shader's own text (a window-less run cannot be asked).
static func _default(shader: Shader, name: String) -> Variant:
	var found := RegEx.create_from_string("uniform\\s+\\w+\\s+" + name + "\\b[^=;]*=\\s*([^;]+);").search(shader.code)
	if found == null:
		return null
	var words := found.get_string(1).strip_edges()
	if not words.begins_with("vec3"):
		return words.to_float()
	var parts := words.get_slice("(", 1).trim_suffix(")").split_floats(",")
	return Vector3(parts[0], parts[1], parts[2]) if parts.size() == 3 else Vector3.ONE * parts[0]


## A material made after the map (a level's own things) that should follow the night too.
func add_material(material: Material) -> void:
	var shaded := material as ShaderMaterial
	if shaded == null or shaded.shader == null or _lit.has(shaded):
		return
	var open: Variant = shaded.get_shader_parameter(&"fill_open")
	if open == null:
		open = _default(shaded.shader, "fill_open")
	if open == null:
		return
	var inside: Variant = shaded.get_shader_parameter(&"fill_in")
	if inside == null:
		inside = _default(shaded.shader, "fill_in")
	var power: Variant = shaded.get_shader_parameter(&"lamp_power")
	if power == null:
		power = _default(shaded.shader, "lamp_power")
	_lit[shaded] = [open, inside, power]
	if not _now.is_empty():
		_fill(shaded, _now.fill, _now.lamps)


## The walls' material, for a level's own built things.
func walls() -> ShaderMaterial:
	for material: ShaderMaterial in _lit:
		if material.shader.resource_path.ends_with("relay.gdshader"):
			return material
	return null


func set_stage(stage: StringName, over: float = 0.0) -> void:
	var row: Array = STAGES[stage]
	_to = {"sun": row[0], "ambient": row[1], "sky": row[2], "fill": row[3], "lamps": row[4],
			"around": row[5], "fog": row[6], "haze": row[7]}
	_from = _now if not _now.is_empty() else _to
	_from = _from.duplicate()
	_age = 0.0
	_over = over
	if _weather:
		_weather.snow = row[8]
		_weather.wind = row[9]
	if over <= 0.0:
		_apply(_to)


func tick(delta: float) -> void:
	if _age >= _over:
		return
	_age += delta
	var t := clampf(_age / _over, 0.0, 1.0)
	var mixed := {}
	for key: String in _to:
		mixed[key] = lerp(_from[key], _to[key], t)
	_apply(mixed)


## Dark enough for a torch to show its beam.
func dim() -> bool:
	return not _to.is_empty() and float(_to.lamps) < 0.5


## Lamps off at a stroke: the lights are cut.
func cut_lamps(off: bool) -> void:
	for entry: Array in _glow:
		if is_instance_valid(entry[0]):
			(entry[0] as MeshInstance3D).set_surface_override_material(entry[1], _dim_glow if off else null)


func _apply(now: Dictionary) -> void:
	_now = now
	if _sun:
		_sun.light_energy = now.sun
		_sun.light_color = Color(1.0, 0.55, 0.3) if now.sun > 1.0 else Color(0.55, 0.66, 1.0)
		_sun.shadow_enabled = Settings.on(&"shadows") and now.sun > 0.3
	if _air:
		_air.ambient_light_energy = now.ambient
		_air.fog_density = now.fog
		_air.fog_light_color = now.haze
		var sky := _air.sky.sky_material as ShaderMaterial
		if sky:
			sky.set_shader_parameter(&"energy", now.sky)
	RenderingServer.global_shader_parameter_set(&"surroundings_strength", now.around)
	if now.sun < 1.0:
		for smoke: Steam in _smoke:
			var paint := smoke.material_override as ShaderMaterial
			if paint:
				paint.set_shader_parameter(&"light", Vector3(0.09, 0.11, 0.17) * float(now.ambient))
	for material: ShaderMaterial in _lit:
		_fill(material, now.fill, now.lamps)
	cut_lamps(now.lamps < 0.5)


func _fill(material: ShaderMaterial, fill: float, lamps: float) -> void:
	var base: Array = _lit[material]
	# Things without an indoor light of their own lose less, as rooms do.
	material.set_shader_parameter(&"fill_open", (base[0] as Vector3) * (fill if base[1] != null else lerpf(1.0, fill, 0.6)))
	if base[1] != null:
		# Indoors keeps a little more: a room without lamps is still not black.
		material.set_shader_parameter(&"fill_in", (base[1] as Vector3) * (fill * 0.55 if lamps < 0.5 else lerpf(1.0, fill, 0.3)))
	if base[2] != null:
		material.set_shader_parameter(&"lamp_power", float(base[2]) * maxf(lamps, 0.04))


## Take the sky (and, with "lamps" under 1, the lamp light) out of a box of the baked light.
func shade(box: AABB, sky: float, lamps: float = 1.0) -> void:
	var light := _map.get_meta(&"light") as MapLight
	if light == null:
		return
	var data := light.data
	var low := Vector3i(((box.position - light.from) / MapLight.CELL).floor()).clamp(Vector3i.ZERO, light.size - Vector3i.ONE)
	var high := Vector3i(((box.end - light.from) / MapLight.CELL).floor()).clamp(Vector3i.ZERO, light.size - Vector3i.ONE)
	for z in range(low.z, high.z + 1):
		for y in range(low.y, high.y + 1):
			for x in range(low.x, high.x + 1):
				var index := ((z * light.size.y + y) * light.size.x + x) * 4
				for k in 3:
					data[index + k] = int(data[index + k] * lamps)
				data[index + 3] = int(data[index + 3] * sky)
	var layer := light.size.x * light.size.y * 4
	var slices: Array[Image] = []
	for z in light.size.z:
		slices.append(Image.create_from_data(light.size.x, light.size.y, false, Image.FORMAT_RGBA8, data.slice(z * layer, (z + 1) * layer)))
	var volume := ImageTexture3D.new()
	volume.create(Image.FORMAT_RGBA8, light.size.x, light.size.y, light.size.z, false, slices)
	for material: ShaderMaterial in _lit:
		light.hand_to(material, volume)
