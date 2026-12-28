extends Node3D
## What the things that break or blow up share: their sounds, their random numbers, what a bot may
## ask them and what a replay may ask of them. Times are Fx.now.

const SOUNDS := "res://fx/sounds/%s.wav"

var rng := RandomNumberGenerator.new()
var _voices: Array[AudioStreamPlayer3D] = []

static var _streams := {}


func _ready() -> void:
	add_to_group(Hazards.GROUP)
	# The same every match and every round: it goes by where the thing stands.
	rng.seed = hash(Vector3i((global_position * 16.0).round()))
	set_physics_process(false)


## Whole again, as at the start.
func reset() -> void:
	pass


func blast(_at: Vector3, _radius: float, _by: Node) -> void:
	pass


func slash(_eye: Vector3, _ahead: Vector3) -> void:
	pass


## Show how it was at time "when"; "step" is how far the replay has just moved.
func show_at(_when: float, _step: float) -> void:
	pass


func show_live() -> void:
	pass


func threat() -> Vector3:
	return Vector3.INF


func tempting() -> Vector3:
	return Vector3.INF


## Play a sound from where "at" is. Returns the player, so that a loop can be stopped.
func sound(name_: String, at: Vector3, volume_db: float = 0.0, looped: bool = false) -> AudioStreamPlayer3D:
	var voice: AudioStreamPlayer3D = null
	for had in _voices:
		if not had.playing:
			voice = had
			break
	if voice == null:
		voice = AudioStreamPlayer3D.new()
		voice.bus = &"World"
		voice.unit_size = 7.0
		voice.max_distance = 70.0
		voice.top_level = true
		add_child(voice)
		_voices.append(voice)
	if not _streams.has(name_):
		var stream := load(SOUNDS % name_) as AudioStreamWAV
		if name_ in ["leak", "jet"]:
			stream = stream.duplicate()
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = stream.data.size() / 2
		_streams[name_] = stream
	voice.stream = _streams[name_]
	voice.volume_db = volume_db
	voice.pitch_scale = 1.0 if looped else rng.randf_range(0.94, 1.06)
	voice.global_position = at
	voice.play()
	return voice


func hush() -> void:
	for voice in _voices:
		voice.stop()


## The first solid thing between two points, or nothing.
func solid(from: Vector3, to: Vector3) -> Dictionary:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1))


## Where a path of poses, taken 30 times a second, has got to after so many seconds.
static func along(path: Array[Transform3D], seconds: float) -> Transform3D:
	var at := clampf(seconds * 30.0, 0.0, path.size() - 1.0)
	var first := int(at)
	if first >= path.size() - 1:
		return path[path.size() - 1]
	return path[first].interpolate_with(path[first + 1], at - first)
