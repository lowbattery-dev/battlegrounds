class_name Grade
extends CanvasLayer
## A light full-screen colour grade between the 3D picture and the screen display. Each map
## hands it its own values; aiming softens the near part of the frame.
## Add it as a child of the map: it finds the player through Events.

## Shader values by name, for this map. Anything not given keeps the shader's default.
var values := {}

var _rect := ColorRect.new()
var _material := ShaderMaterial.new()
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
	Events.player_spawned.connect(func(player: Player) -> void: _player = player)
	Settings.changed.connect(func(key: StringName) -> void:
		if key == &"grade":
			_show())
	_show()


func _show() -> void:
	# The switch may not exist yet in Settings.
	visible = Settings.values.get(&"grade", true) and DisplayServer.get_name() != "headless"


func _process(_delta: float) -> void:
	if is_instance_valid(_player):
		_material.set_shader_parameter(&"aim", _player.aim)
