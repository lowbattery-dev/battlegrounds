extends Node
## How much of the sky reaches the player, so that the gun and hands darken under a roof.
## One short ray a tick, a different way each time; the shaders read the smoothed result.

const FAR := 30.0
## The least that is left deep indoors.
const INDOORS := 0.75
## Ways to look for the sky: straight up first, then all round at a slant.
const WAYS: Array[Vector3] = [
	Vector3(0.0, 1.0, 0.0), Vector3(0.7, 0.7, 0.0), Vector3(-0.35, 0.7, 0.6), Vector3(-0.35, 0.7, -0.6),
	Vector3(0.0, 1.0, 0.1), Vector3(0.35, 0.7, 0.6), Vector3(-0.7, 0.7, 0.0), Vector3(0.35, 0.7, -0.6),
]

var player: Player

var _open := PackedFloat32Array([1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0, 1.0])
var _next: int = 0
var _shown: float = 1.0


func _physics_process(_delta: float) -> void:
	if player == null or player.camera == null:
		return
	var from := player.camera.global_position
	var query := PhysicsRayQueryParameters3D.create(from, from + WAYS[_next] * FAR, 1)
	query.exclude = [player.get_rid()]
	_open[_next] = 0.0 if player.get_world_3d().direct_space_state.intersect_ray(query) else 1.0
	_next = (_next + 1) % WAYS.size()


func _process(delta: float) -> void:
	var share := 0.0
	for one in _open:
		share += one / WAYS.size()
	_shown = lerpf(_shown, lerpf(INDOORS, 1.0, share), 1.0 - exp(-delta * 5.0))
	RenderingServer.global_shader_parameter_set(&"surroundings_level", _shown)
