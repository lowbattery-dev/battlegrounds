class_name RelayLight
extends Object
## Blue dusk on the ridge: the sun just gone low in the south west leaving a band of orange, everything
## else lit by a clear blue sky, warm lamps baked into the walls and snow. Also the things that live:
## the mast lamps that breathe, the search light's beam, falling snow and the chimney's smoke.

## The kit's layer number for plain snow (maps/relay/relay.gdshader).
const SNOW := 38
const SUN_HEIGHT := 5.0
## South west.
const SUN_TURN := -48.0
const AIR := preload("res://maps/relay/relay_air.gd")
const ART := "res://art/relay/"


static func dusk(map: Node3D) -> void:
	var air: MapAtmosphere = AIR.new()
	air.sky_picture = ART + "sky.jpg"
	air.picture_sun_at = 0.598
	air.sun_height = SUN_HEIGHT
	air.sun_turn = SUN_TURN
	air.sun_color = Color(1.0, 0.55, 0.3)
	air.sun_energy = 1.6
	air.sky_energy = 1.0
	air.ambient_energy = 1.3
	air.fog_color = Color("7282a4")
	air.fog_density = 0.0042
	air.hands_light = 1.0
	map.add_child(air)
	air.photo().shader = load("res://maps/relay/relay_sky.gdshader")
	for child in air.get_children():
		if child is WorldEnvironment:
			var environment := (child as WorldEnvironment).environment
			environment.ambient_light_color = Color("7488b8")
			environment.ambient_light_sky_contribution = 0.3
			environment.fog_sun_scatter = 0.1
			environment.fog_aerial_perspective = 0.3
			environment.glow_enabled = Settings.values.get(&"glow", true)
			environment.glow_intensity = 0.6
			environment.glow_strength = 0.95
			environment.glow_bloom = 0.0
			environment.glow_hdr_threshold = 0.92
			environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
			Settings.changed.connect(func(key: StringName) -> void:
				if key == &"glow" and environment:
					environment.glow_enabled = Settings.on(&"glow"))
		elif child is DirectionalLight3D:
			(child as DirectionalLight3D).directional_shadow_max_distance = 34.0
	if ResourceLoader.exists("res://maps/relay/surroundings.res"):
		RenderingServer.global_shader_parameter_set(&"surroundings", load("res://maps/relay/surroundings.res"))
	map.add_child(Grade.new({&"contrast": 1.05, &"saturation": 1.0, &"lift": 0.02,
			&"shadow_tint": Vector3(0.95, 0.99, 1.07), &"light_tint": Vector3(1.05, 1.0, 0.95)}))


static func _snow_textures(material: ShaderMaterial) -> void:
	material.set_shader_parameter(&"snow_diff", load(ART + "snow_diff.jpg"))
	material.set_shader_parameter(&"snow_nor", load(ART + "snow_nor.jpg"))


## The walls' material, lit and then snowed on.
static func dress(walls: ShaderMaterial) -> void:
	walls.shader = load("res://maps/relay/relay.gdshader")
	_snow_textures(walls)
	var doors := PackedVector3Array([Vector3(-10.0, 1.5, 0.0), Vector3(6.0, -3.2, 0.0), Vector3(-2.0, 5.5, 0.0), Vector3(6.0, 0.0, RelayStation.UP),
			Vector3(-27.9, -0.2, 0.0), Vector3(26.7, 0.6, 0.0), Vector3(10.0, 2.4, 0.0), Vector3(13.1, 4.6, 0.0), Vector3(19.5, -20.2, 0.0)])
	walls.set_shader_parameter(&"doors", doors)
	walls.set_shader_parameter(&"door_count", doors.size())
	walls.set_shader_parameter(&"path_count", 0)
	walls.set_shader_parameter(&"wet", 0.0)


## The snow on the ground, given the baked light.
static func snow_material(map: Node3D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = load("res://maps/relay/snow.gdshader")
	_snow_textures(material)
	var path: String = map.scene_file_path.get_base_dir() + "/light.res"
	if map.has_meta(&"light_volume") and ResourceLoader.exists(path):
		(load(path) as MapLight).hand_to(material, map.get_meta(&"light_volume"))
	return material


static func live(map: Node3D) -> void:
	_mast_lamps(map)
	_beam(map)
	var weather := Weather.new()
	weather.snow = 0.45
	weather.wind = Vector3(1.6, 0.0, 1.1)
	weather.change_seconds = 0.1
	map.add_child(weather)
	weather.setup(Rect2(-36.0, -28.0, 72.0, 52.0), -2.0)
	if map.has_meta(&"chimney"):
		Steam.make(map, map.get_meta(&"chimney"), Vector3(0.35, 1.0, 0.25), 3.0, 0.8)


## Red lamps up the mast that swell and fade, slowly.
static func _mast_lamps(map: Node3D) -> void:
	var material := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never;
void vertex() {
	// Always faces the eye and never shrinks below a few pixels, so it reads from far off.
	float far = length((MODELVIEW_MATRIX * vec4(0.0, 0.0, 0.0, 1.0)).xyz);
	MODELVIEW_MATRIX = VIEW_MATRIX * mat4(INV_VIEW_MATRIX[0], INV_VIEW_MATRIX[1], INV_VIEW_MATRIX[2], MODEL_MATRIX[3]);
	VERTEX *= max(1.0, far * 0.04);
}
void fragment() {
	float r = length(UV - 0.5) * 2.0;
	float breathe = 0.18 + 0.82 * pow(0.5 + 0.5 * sin(TIME * 2.1), 2.0);
	float core = 1.0 - smoothstep(0.12, 0.26, r);
	ALBEDO = vec3(1.0, 0.09, 0.04) * (core * 3.0 + exp(-r * 4.0) * 0.7 * (1.0 - smoothstep(0.7, 1.0, r))) * breathe;
}"""
	material.shader = shader
	for at: Vector3 in map.get_meta(&"mast_lamps", []):
		var quad := QuadMesh.new()
		quad.size = Vector2(1.3, 1.3)
		quad.material = material
		var view := MeshInstance3D.new()
		view.mesh = quad
		view.position = at
		view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		map.add_child(view)


## The search light's beam, a soft cone through the falling snow.
static func _beam(map: Node3D) -> void:
	if not map.has_meta(&"beam"):
		return
	var from: Transform3D = map.get_meta(&"beam")
	var shader := Shader.new()
	shader.code = """shader_type spatial;
render_mode unshaded, blend_add, depth_draw_never, cull_disabled, shadows_disabled;
varying vec3 local;
void vertex() {
	local = VERTEX;
}
void fragment() {
	float along = clamp(local.y / 26.0 + 0.5, 0.0, 1.0);
	float facing = abs(dot(normalize(NORMAL), normalize(VIEW)));
	ALBEDO = vec3(0.55, 0.66, 0.85) * pow(facing, 3.0) * pow(1.0 - along, 2.0) * smoothstep(0.0, 0.04, along) * 0.11 * smoothstep(0.5, 3.0, -VERTEX.z);
}"""
	var material := ShaderMaterial.new()
	material.shader = shader
	var cone := CylinderMesh.new()
	cone.bottom_radius = 0.42
	cone.top_radius = 2.6
	cone.height = 26.0
	cone.radial_segments = 24
	cone.rings = 1
	cone.cap_top = false
	cone.cap_bottom = false
	cone.material = material
	var view := MeshInstance3D.new()
	view.mesh = cone
	view.transform = from.translated_local(Vector3(0, 13.0, 0))
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	map.add_child(view)
