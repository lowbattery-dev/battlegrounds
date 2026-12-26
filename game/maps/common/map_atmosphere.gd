class_name MapAtmosphere
extends Node3D
## Sky, fog, ambient light and the one sun of a map. The sky is a photograph, turned so
## that its sun stands where the sun light comes from; it also lights the shade and is what
## wet and metal things reflect. Set the values before adding it.

## The photograph, and where its own sun is in it (degrees).
var sky_picture: String = "res://art/world/sky.hdr"
var picture_sun_height: float = 38.0
var picture_sun_turn: float = -35.9
## Degrees round the compass (0 puts the sun behind a player facing -z).
var sun_turn: float = 38.0
var sun_color := Color("ffe3c4")
var sun_energy: float = 1.3
var sky_energy: float = 0.85
var ambient_energy: float = 2.1
var fog_color := Color("aab7c2")
var fog_density: float = 0.0022
## Light on the hands and gun from all round. Raise it if they look darker than the map.
var hands_light: float = 2.4

var _sun := DirectionalLight3D.new()


func _ready() -> void:
	var sky_material := PanoramaSkyMaterial.new()
	sky_material.panorama = load(sky_picture)
	sky_material.energy_multiplier = sky_energy
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_64
	sky.process_mode = Sky.PROCESS_MODE_QUALITY

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.sky_rotation = Vector3(0.0, deg_to_rad(sun_turn - picture_sun_turn), 0.0)
	RenderingServer.global_shader_parameter_set(&"surroundings_turn", environment.sky_rotation.y)
	RenderingServer.global_shader_parameter_set(&"surroundings_strength", hands_light)
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	environment.ambient_light_color = Color("b2b6bc")
	# Mostly the sky itself, with a little steady fill so that shade stays readable.
	environment.ambient_light_sky_contribution = 0.35
	environment.ambient_light_energy = ambient_energy
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	environment.fog_enabled = true
	environment.fog_light_color = fog_color
	environment.fog_density = fog_density
	environment.fog_aerial_perspective = 0.55
	environment.fog_sun_scatter = 0.12
	environment.fog_sky_affect = 0.0
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.15
	environment.tonemap_white = 2.2
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	_sun.rotation_degrees = Vector3(-picture_sun_height, sun_turn, 0.0)
	_sun.light_color = sun_color
	_sun.light_energy = sun_energy
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 60.0
	_sun.directional_shadow_split_1 = 0.18
	_sun.directional_shadow_blend_splits = false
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
