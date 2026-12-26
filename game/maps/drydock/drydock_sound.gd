class_name DrydockSound
extends Node
## The yard is never silent: water at the quay, wind overhead, welding, lamps humming indoors, and
## now and then a gull, the crane, far hammering or a halyard. The sounds are made by
## art/drydock/sounds.mjs.

const FOLDER := "res://maps/drydock/sound/"
## Sound, where it comes from, level in dB, how far it is heard at full (m), how far at all.
const LOOPS := [
	["water", Vector3(-18, -1.5, -23), -9.0, 6.0, 40.0], ["water", Vector3(6, -1.5, -23), -9.0, 6.0, 40.0],
	["water", Vector3(26, -1.5, -23), -10.0, 6.0, 40.0], ["weld", Vector3(-1.75, 1.0, 9.3), -13.0, 3.0, 24.0],
	["hum", Vector3(-17, 2.8, 16), -27.0, 2.0, 9.0], ["hum", Vector3(-3, 2.7, 13), -27.0, 2.0, 9.0],
	["hum", Vector3(13, 2.8, 12.6), -27.0, 2.0, 9.0], ["hum", Vector3(18, 2.8, 17), -27.0, 2.0, 9.0],
]
## Sounds that come now and then: variations, level, the places they may come from, and the
## shortest and longest wait between them (seconds).
const NOW_AND_THEN := [
	[["gull_1", "gull_2", "gull_3"], -10.0, [Vector3(-20, 14, -34), Vector3(12, 18, -28), Vector3(34, 15, 8)], 5.0, 16.0],
	[["creak_1", "creak_2"], -8.0, [Vector3(1, 9, -15.4), Vector3(-3, 14, -8)], 9.0, 24.0],
	[["hammer_1", "hammer_2", "hammer_3"], -7.0, [Vector3(-40, 4, -60), Vector3(30, 4, -66)], 6.0, 19.0],
	[["halyard"], -15.0, [Vector3(7, 6, -1), Vector3(-8.6, 6.5, -1)], 3.0, 11.0],
]

var _random := RandomNumberGenerator.new()
## One player and the seconds until it next sounds, for each of NOW_AND_THEN.
var _voices: Array[AudioStreamPlayer3D] = []
var _waits: Array[float] = []


static func build(map: Drydock) -> void:
	map.add_child(DrydockSound.new())


func _ready() -> void:
	_random.seed = 12
	# Wind is everywhere at once.
	var wind := AudioStreamPlayer.new()
	wind.stream = _looped("wind")
	wind.volume_db = -21.0
	wind.bus = &"World"
	add_child(wind)
	wind.play()
	for row: Array in LOOPS:
		var voice := _voice(row[2], row[3], row[4])
		voice.stream = _looped(row[0])
		voice.position = row[1]
		# Not all starting together.
		voice.play(_random.randf() * voice.stream.get_length())
	for row: Array in NOW_AND_THEN:
		_voices.append(_voice(row[1], 14.0, 120.0))
		_waits.append(_random.randf_range(1.0, row[4]))


func _process(delta: float) -> void:
	for i in _voices.size():
		_waits[i] -= delta
		if _waits[i] > 0.0:
			continue
		var row: Array = NOW_AND_THEN[i]
		var names: Array = row[0]
		var places: Array = row[2]
		_waits[i] = _random.randf_range(row[3], row[4])
		var voice := _voices[i]
		voice.stream = load(FOLDER + names[_random.randi() % names.size()] + ".wav")
		voice.position = places[_random.randi() % places.size()]
		voice.pitch_scale = _random.randf_range(0.92, 1.08)
		voice.play()


func _voice(level: float, full: float, far: float) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.volume_db = level
	voice.unit_size = full
	voice.max_distance = far
	voice.bus = &"World"
	add_child(voice)
	return voice


func _looped(sound: String) -> AudioStreamWAV:
	var stream := (load(FOLDER + sound + ".wav") as AudioStreamWAV).duplicate() as AudioStreamWAV
	stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
	stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	return stream
