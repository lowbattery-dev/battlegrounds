class_name StreakSound
extends Object
## The rewards' own sounds (made by art/streaks/sounds.js): one-offs on the player's ears or at a place,
## and loops that ride on a thing and bend in pitch as it comes and goes.

const FOLDER := "res://audio/streaks/%s.wav"
const ALL: Array[StringName] = [&"radio_on", &"radio_off", &"tablet_tap", &"earned", &"rotor", &"turbine",
	&"drone_prop", &"jet_pass", &"mortar_thump", &"whistle", &"fire_burst", &"fire_loop", &"servo", &"sentry_lock",
	&"rc_motor", &"rc_arm", &"chute_open", &"crate_thud", &"smoke_hiss", &"alarm"]
const SPEED_OF_SOUND := 343.0

static var _streams := {}


static func stream(name: StringName) -> AudioStreamWAV:
	if not _streams.has(name):
		_streams[name] = load(FOLDER % name) if ResourceLoader.exists(FOLDER % name) else null
	return _streams[name]


## In the player's ears: the radio, the tablet, a reward earned.
static func play(name: StringName, level: float = -8.0) -> void:
	var sound := stream(name)
	var root := (Engine.get_main_loop() as SceneTree).root
	if sound == null:
		return
	var voice := AudioStreamPlayer.new()
	voice.stream = sound
	voice.volume_db = level
	voice.bus = &"UI"
	voice.finished.connect(voice.queue_free)
	root.add_child(voice)
	voice.play()


## At a place in the world. reach is how far it carries at full strength.
static func at(name: StringName, where: Vector3, level: float = 0.0, reach: float = 12.0, pitch: float = 1.0) -> void:
	var sound := stream(name)
	var keeper := Streaks.current
	if sound == null or keeper == null:
		return
	var voice := _voice(sound, level, reach)
	voice.pitch_scale = pitch
	voice.finished.connect(voice.queue_free)
	keeper.add_child(voice)
	voice.global_position = where
	voice.play()


## A sound that goes round on a moving thing for as long as it is shown.
static func loop(name: StringName, on: Node3D, level: float = 0.0, reach: float = 12.0) -> AudioStreamPlayer3D:
	var sound := stream(name)
	var voice := _voice(sound, level, reach)
	if sound:
		sound.loop_mode = AudioStreamWAV.LOOP_FORWARD
		sound.loop_end = int(sound.get_length() * sound.mix_rate) - 1
	on.add_child(voice)
	return voice


## Keep a loop going while its thing is in sight, and bend it: higher coming, lower going.
static func ride(voice: AudioStreamPlayer3D, velocity: Vector3, pitch: float = 1.0) -> void:
	if voice.stream == null:
		return
	if not voice.playing:
		voice.play(randf() * voice.stream.get_length())
	var camera := voice.get_viewport().get_camera_3d()
	if camera == null:
		return
	var line := (camera.global_position - voice.global_position).normalized()
	voice.pitch_scale = clampf(pitch * SPEED_OF_SOUND / (SPEED_OF_SOUND - velocity.dot(line)), 0.6, 1.6)


static func _voice(sound: AudioStreamWAV, level: float, reach: float) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.stream = sound
	voice.volume_db = level
	voice.unit_size = reach
	voice.max_distance = 600.0
	voice.max_db = 4.0
	voice.bus = &"World"
	return voice
