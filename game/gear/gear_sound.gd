class_name GearSound
extends Object
## The sounds of thrown things and gadgets (gear/sounds, made by art/gear/sounds.js), from a few players
## that are made once.

const FOLDER := "res://gear/sounds/%s.wav"
const VOICES := 10

static var _spatial: Array[AudioStreamPlayer3D] = []
static var _near: Array[AudioStreamPlayer] = []
static var _streams := {}
static var _next: int = 0


static func at(sound: StringName, where: Vector3, volume_db: float = 0.0, reach: float = 6.0) -> void:
	_make()
	var voice := _spatial[_next % VOICES]
	_next += 1
	if not voice.is_inside_tree():
		return
	voice.stream = _stream(sound)
	voice.global_position = where
	voice.volume_db = volume_db
	voice.unit_size = reach
	voice.play()


## In the player's own ears.
static func play(sound: StringName, volume_db: float = 0.0) -> void:
	_make()
	var voice := _near[_next % VOICES]
	_next += 1
	if not voice.is_inside_tree():
		return
	voice.stream = _stream(sound)
	voice.volume_db = volume_db
	voice.play()


static func _stream(sound: StringName) -> AudioStream:
	if not _streams.has(sound):
		_streams[sound] = load(FOLDER % sound)
	return _streams[sound]


static func _make() -> void:
	if not _spatial.is_empty() and is_instance_valid(_spatial[0]):
		return
	_spatial.clear()
	_near.clear()
	var root := (Engine.get_main_loop() as SceneTree).root
	for i in VOICES:
		var far := AudioStreamPlayer3D.new()
		far.bus = &"World"
		far.max_distance = 90.0
		var close := AudioStreamPlayer.new()
		# The ringing of a flash must not be muffled along with the world.
		close.bus = &"UI"
		_spatial.append(far)
		_near.append(close)
		root.add_child.call_deferred(far)
		root.add_child.call_deferred(close)
