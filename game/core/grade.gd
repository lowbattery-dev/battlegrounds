class_name Grade
extends CanvasLayer
## The one full-screen pass between the 3D picture and the screen display: smooth edges, the colour
## grade, the blur while aiming, and (worked out by its helper, core/lens.gd) sunbeams, the lens
## streaks and the film bars. Each map hands it its own values.
## Add it as a child of the map: it finds the player through Events.

## Shader values by name, for this map. Anything not given keeps the shader's default.
var values := {}

var _rect := ColorRect.new()
var _material := ShaderMaterial.new()
var _lens: Lens
var _player: Player


func _init(map_values: Dictionary = {}) -> void:
	values = map_values
	# Under the HUD, which sits on layer 1.
	layer = 0


func _ready() -> void:
	_material.shader = preload("res://core/grade.gdshader")
	for key: StringName in values:
		_material.set_shader_parameter(key, values[key])
	_rect.material = _material
	_rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_rect.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_rect)
	_lens = Lens.new(_material)
	add_child(_lens)
	Events.player_spawned.connect(func(player: Player) -> void:
		_player = player
		_lens.player = player)
	Settings.changed.connect(func(key: StringName) -> void:
		if key in [&"grade", &"lens", &"sun_beams", &"smooth_edges", &"fine_edges"]:
			_show())
	_show()


func _show() -> void:
	# A switch may not exist yet in Settings.
	var graded: bool = Settings.values.get(&"grade", true)
	_material.set_shader_parameter(&"graded", graded)
	_material.set_shader_parameter(&"vignette", values.get(&"vignette", 0.17) if graded else 0.0)
	_material.set_shader_parameter(&"grain", values.get(&"grain", 0.018) if graded else 0.0)
	# With the chip smoothing the edges itself (fine edges), there is nothing to do for them here.
	var soften: bool = Settings.values.get(&"smooth_edges", true) and not Settings.values.get(&"fine_edges", false)
	_material.set_shader_parameter(&"smooth_edges", soften)
	var needed: bool = soften or graded or Settings.values.get(&"lens", true) or Settings.values.get(&"sun_beams", true)
	visible = needed and DisplayServer.get_name() != "headless"


func _process(_delta: float) -> void:
	# The frame pacer changes the size of the 3D picture as it goes.
	_material.set_shader_parameter(&"stretch", 1.0 / get_viewport().scaling_3d_scale)
	if is_instance_valid(_player):
		# The gun has its own softness now; only without it does the whole edge of the picture go soft.
		_material.set_shader_parameter(&"aim", 0.0 if Settings.on(&"aim_blur") else _player.aim)
