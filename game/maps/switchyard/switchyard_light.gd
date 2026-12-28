class_name SwitchyardLight
extends Object
## Sun, sky, haze and grade: a clear winter noon, the sun low in the south west and pale warm, long
## hard shadows, a cold blue sky filling the shade. The sky is a photograph (sky.gdshader).

## Degrees up, and round the compass as a light is turned: the south west.
const SUN_HEIGHT := 30.0
const SUN_TURN := -45.0


static func noon(map: Node3D) -> void:
	var air := MapAtmosphere.new()
	air.sky_picture = "res://art/switchyard/sky_light.hdr"
	air.sun_height = SUN_HEIGHT
	air.sun_turn = SUN_TURN
	air.sun_color = Color(1.0, 0.88, 0.72)
	air.sun_energy = 2.1
	air.ambient_energy = 1.7
	air.fog_color = Color("b9c4cf")
	air.fog_density = 0.0022
	air.hands_light = 1.5
	map.add_child(air)
	var photo := air.photo()
	photo.shader = preload("res://maps/switchyard/sky.gdshader")
	photo.set_shader_parameter(&"whole", load("res://art/switchyard/sky_light.hdr"))
	photo.set_shader_parameter(&"band", load("res://art/switchyard/sky_band.jpg"))
	var toward := air.sun_way()
	photo.set_shader_parameter(&"bearing", atan2(toward.x, -toward.z))
	for child in air.get_children():
		if child is WorldEnvironment:
			var environment := (child as WorldEnvironment).environment
			environment.ambient_light_color = Color("9eadc2")
			environment.fog_aerial_perspective = 0.6
			environment.fog_sun_scatter = 0.06
			environment.glow_enabled = Settings.values.get(&"glow", true)
			environment.glow_intensity = 0.45
			environment.glow_strength = 0.85
			environment.glow_hdr_threshold = 1.0
			environment.glow_blend_mode = Environment.GLOW_BLEND_MODE_SCREEN
		elif child is DirectionalLight3D:
			(child as DirectionalLight3D).directional_shadow_max_distance = 34.0
	map.add_child(Grade.new({&"contrast": 1.04, &"saturation": 0.86, &"lift": 0.028,
			&"shadow_tint": Vector3(0.96, 1.0, 1.05), &"light_tint": Vector3(1.02, 1.005, 0.975)}))


## Towards the sun.
static func sun_way() -> Vector3:
	return Basis.from_euler(Vector3(deg_to_rad(-SUN_HEIGHT), deg_to_rad(SUN_TURN), 0.0)).z


static func scenery(map: Node3D) -> void:
	SwitchyardTrees.build(map)
	SwitchyardShed.live(map, sun_way())
