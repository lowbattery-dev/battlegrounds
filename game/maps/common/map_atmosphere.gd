class_name MapAtmosphere
extends Node3D
## Sky, fog, ambient light and the one sun of a map. The sky is a photograph, turned so
## that its sun stands where the sun light comes from; it also lights the shade and is what
## wet and metal things reflect. Set the values before adding it.

## The photograph, and how far round it its sun is (a share of the whole turn).
var sky_picture: String = "res://art/world/sky.hdr"
var picture_sun_at: float = 0.5
## How high the sun stands, and degrees round the compass (0 puts it behind a player facing -z).
var sun_height: float = 31.0
var sun_turn: float = 58.0
var sun_color := Color("ffe9cf")
var sun_energy: float = 1.55
var sky_energy: float = 0.95
var ambient_energy: float = 1.7
var fog_color := Color("b4bfc8")
var fog_density: float = 0.0024
## Light on the hands and gun from all round. Raise it if they look darker than the map.
var hands_light: float = 2.4

var _sun := DirectionalLight3D.new()


func _ready() -> void:
	# Where on the compass the sun light comes from.
	var toward := Basis.from_euler(Vector3(deg_to_rad(-sun_height), deg_to_rad(sun_turn), 0.0)).z
	var bearing := atan2(toward.x, -toward.z)
	var sky_material := ShaderMaterial.new()
	sky_material.shader = load("res://art/world/sky.gdshader")
	sky_material.set_shader_parameter(&"picture", load(sky_picture))
	sky_material.set_shader_parameter(&"turn", TAU * picture_sun_at - bearing)
	sky_material.set_shader_parameter(&"energy", sky_energy)
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	# The picture the gun and hands are lit by has its sun at six tenths of the turn.
	RenderingServer.global_shader_parameter_set(&"surroundings_turn", TAU * 0.6 - bearing)
	RenderingServer.global_shader_parameter_set(&"surroundings_strength", hands_light)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_color = Color("aeb8c6")
	# Mostly the sky itself, with a little steady fill so that shade stays readable.
	environment.ambient_light_sky_contribution = 0.4
	environment.ambient_light_energy = ambient_energy
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.fog_enabled = true
	environment.fog_light_color = fog_color
	environment.fog_density = fog_density
	environment.fog_aerial_perspective = 0.4
	environment.fog_sun_scatter = 0.12
	environment.fog_sky_affect = 0.0
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.1
	environment.tonemap_white = 3.0
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	_sun.rotation_degrees = Vector3(-sun_height, sun_turn, 0.0)
	_sun.light_color = sun_color
	_sun.light_energy = sun_energy
	# One shadow picture, not two: everything near is drawn into it only once.
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
	_sun.directional_shadow_max_distance = 42.0
	_sun.shadow_blur = 1.1
	_sun.shadow_bias = 0.04
	_sun.shadow_normal_bias = 1.2
	_sun.shadow_enabled = Settings.on(&"shadows")
	add_child(_sun)
	Settings.changed.connect(_on_setting)


func _on_setting(key: StringName) -> void:
	if key == &"shadows":
		_sun.shadow_enabled = Settings.on(&"shadows")


## Soft cloud noise for the sea.
static func noise() -> ImageTexture:
	if _noise == null:
		var source := FastNoiseLite.new()
		source.seed = 5
		source.frequency = 0.016
		source.fractal_octaves = 5
		source.fractal_gain = 0.55
		var image := source.get_seamless_image(256, 256)
		image.generate_mipmaps()
		_noise = ImageTexture.create_from_image(image)
	return _noise


static var _noise: ImageTexture
