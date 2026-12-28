class_name DrydockWeld
extends Node3D
## A welder at work on the ship's side: every few seconds a short run of the arc, its blue-white
## flicker on the plates and a shower of sparks that bounce on the dock floor.

const Bits := preload("res://fx/weather/bits.gd")
## Beyond this nobody would see it, so nothing is thrown.
const SEEN_TO := 35.0

var _bits := Bits.new()
var _light := OmniLight3D.new()
var _arc := MeshInstance3D.new()
var _random := RandomNumberGenerator.new()
var _wait := 2.0
var _run := 0.0


func _ready() -> void:
	_random.seed = 9
	add_child(_bits)
	_light.light_color = Color(0.62, 0.74, 1.0)
	_light.omni_range = 3.2
	_light.position = Vector3(0, 0, -0.25)
	_light.visible = false
	add_child(_light)
	var spot := SphereMesh.new()
	spot.radius = 0.022
	spot.height = 0.044
	spot.radial_segments = 6
	spot.rings = 3
	var white := StandardMaterial3D.new()
	white.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	white.albedo_color = Color(6.0, 7.5, 9.0)
	_arc.mesh = spot
	_arc.material_override = white
	_arc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_arc.visible = false
	add_child(_arc)


func _process(delta: float) -> void:
	if _run <= 0.0:
		_wait -= delta
		if _wait > 0.0:
			return
		var eye := get_viewport().get_camera_3d()
		_wait = _random.randf_range(2.5, 9.0)
		if eye == null or eye.global_position.distance_to(global_position) > SEEN_TO:
			return
		_run = _random.randf_range(0.5, 1.8)
	_run -= delta
	var on := _run > 0.0
	_arc.visible = on
	_light.visible = on
	if not on:
		return
	_light.light_energy = _random.randf_range(0.6, 3.2)
	_arc.scale = Vector3.ONE * _random.randf_range(0.6, 1.5)
	# Sparks leave mostly outward and down, a few up.
	for i in 2:
		var way := Vector3(_random.randf_range(-1.0, 1.0), _random.randf_range(-0.4, 1.0), -_random.randf_range(0.3, 1.2))
		_bits.emit(Bits.Kind.SPARK, global_position + Vector3(0, 0, -0.03), way * _random.randf_range(0.8, 2.8),
				_random.randf_range(0.25, 1.1), 0.012)
