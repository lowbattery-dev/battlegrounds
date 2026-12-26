class_name MapAtmosphere
extends Node3D
## Sky, fog, ambient light and the one sun of a map. Set the values before adding it.

## Degrees above the horizon, and round the compass (0 puts the sun behind a player facing -z).
var sun_height: float = 27.0
var sun_turn: float = 38.0
var sun_color := Color("ffcf98")
var sun_energy: float = 1.3
var ambient_color := Color("a2b0bd")
var ambient_energy: float = 0.74
var zenith := Color("3d6691")
var horizon := Color("a9bbc6")
var fog_density: float = 0.0015

var _sun := DirectionalLight3D.new()

static var _noise: ImageTexture


func _ready() -> void:
	var sky_material := ShaderMaterial.new()
	sky_material.shader = preload("res://maps/common/sky.gdshader")
	sky_material.set_shader_parameter(&"clouds", noise())
	sky_material.set_shader_parameter(&"zenith", zenith)
	sky_material.set_shader_parameter(&"horizon", horizon)
	sky_material.set_shader_parameter(&"sun_tint", sun_color)
	sky_material.set_shader_parameter(&"cloud_light", Color("e6ddd4"))
	sky_material.set_shader_parameter(&"cloud_shade", Color("7c8da1"))
	var sky := Sky.new()
	sky.sky_material = sky_material
	sky.radiance_size = Sky.RADIANCE_SIZE_32
	sky.process_mode = Sky.PROCESS_MODE_QUALITY

	var environment := Environment.new()
	environment.background_mode = Environment.BG_SKY
	environment.sky = sky
	environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.ambient_light_color = ambient_color
	environment.ambient_light_energy = ambient_energy
	environment.reflected_light_source = Environment.REFLECTION_SOURCE_DISABLED
	environment.fog_enabled = true
	environment.fog_light_color = horizon
	environment.fog_density = fog_density
	environment.fog_sky_affect = 0.0
	environment.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	environment.tonemap_exposure = 1.0
	environment.tonemap_white = 1.6
	var world := WorldEnvironment.new()
	world.environment = environment
	add_child(world)

	_sun.rotation_degrees = Vector3(-sun_height, sun_turn, 0.0)
	_sun.light_color = sun_color
	_sun.light_energy = sun_energy
	_sun.directional_shadow_mode = DirectionalLight3D.SHADOW_PARALLEL_2_SPLITS
	_sun.directional_shadow_max_distance = 50.0
	_sun.directional_shadow_split_1 = 0.22
	_sun.directional_shadow_blend_splits = false
	_sun.shadow_blur = 1.4
	_sun.shadow_bias = 0.05
	_sun.shadow_normal_bias = 1.4
	_sun.shadow_enabled = Settings.on(&"shadows")
	add_child(_sun)
	Settings.changed.connect(_on_setting)


## Soft cloud noise, shared by the sky and the sea.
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


func _on_setting(key: StringName) -> void:
	if key == &"shadows":
		_sun.shadow_enabled = Settings.on(&"shadows")
