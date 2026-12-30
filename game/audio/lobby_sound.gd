class_name LobbySound
extends Node
## The boathouse behind the menus, heard: rain on the roof and on the water outside, water slapping under
## the boards, the stove and the steam off it on the right, a boat that creaks, drips, and far off the
## lighthouse point's horn. It goes away with the menus, and the menu's music plays softly over it.
##
## Levels are what is heard: the loudest tenth of a second in dB.

const Levels := preload("res://audio/ambience/levels.gd")
const FOLDER := "res://audio/ambience/sounds/%s.ogg"
## Seconds to come in.
const ARRIVE := 2.0
## Our own buses, to place things left and right: name and where.
const SIDES := {&"LobbyLeft": -0.75, &"LobbyRight": 0.75}
## Loop, level, bus. The same rain twice, out of step, sounds wide.
const BEDS := [
	[&"rain_medium", -37.0, &"LobbyLeft"], [&"rain_light", -39.0, &"LobbyRight"], [&"roof_tin", -39.0, &"World"],
	[&"harbour_lap", -37.0, &"LobbyLeft"], [&"quay_water", -40.0, &"World"],
	[&"stove", -34.0, &"LobbyRight"], [&"steam", -46.0, &"LobbyRight"], [&"wind_soft", -44.0, &"World"],
]
## Single sound, variations, level, bus, seconds between (from, to).
const SINGLES := [
	[&"creak_hull", 3, -39.0, &"LobbyLeft", Vector2(7.0, 17.0)], [&"drip", 4, -40.0, &"World", Vector2(2.5, 7.0)],
	[&"tin_sheet", 3, -46.0, &"LobbyRight", Vector2(16.0, 35.0)], [&"horn", 2, -40.0, &"World", Vector2(35.0, 70.0)],
]

var _beds: Array[AudioStreamPlayer] = []
var _singles: Array[AudioStreamPlayer] = []
var _waits := PackedFloat32Array()
var _in := 0.0
var _random := RandomNumberGenerator.new()


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_random.randomize()
	_make_buses()
	for bed: Array in BEDS:
		var player := _player(String(bed[0]), bed[2])
		(player.stream as AudioStreamOggVorbis).loop = true
		player.volume_db = -60.0
		player.play(_random.randf() * player.stream.get_length())
		_beds.append(player)
	for single: Array in SINGLES:
		var player := _player("%s_1" % single[0], single[3])
		player.volume_db = float(single[2]) - float(Levels.SOUNDS[single[0]][0])
		_singles.append(player)
		_waits.append(_random.randf_range(1.0, (single[4] as Vector2).y))


func _exit_tree() -> void:
	for player in _beds + _singles:
		player.stop()
		player.stream = null
	for side: StringName in SIDES:
		var bus := AudioServer.get_bus_index(side)
		if bus >= 0:
			AudioServer.remove_bus(bus)


func _process(delta: float) -> void:
	_in = move_toward(_in, 1.0, delta / ARRIVE)
	for i in _beds.size():
		var gain := float(BEDS[i][1]) - float(Levels.SOUNDS[BEDS[i][0]][0])
		_beds[i].volume_db = gain + linear_to_db(maxf(_in, 0.001))
	for i in _singles.size():
		_waits[i] -= delta
		if _waits[i] > 0.0:
			continue
		var single: Array = SINGLES[i]
		_waits[i] = _random.randf_range((single[4] as Vector2).x, (single[4] as Vector2).y)
		_singles[i].stream = load(FOLDER % ("%s_%d" % [single[0], _random.randi_range(1, int(single[1]))]))
		_singles[i].pitch_scale = _random.randf_range(0.93, 1.07)
		_singles[i].play()


func _player(file: String, bus: StringName) -> AudioStreamPlayer:
	var player := AudioStreamPlayer.new()
	player.stream = load(FOLDER % file)
	player.bus = bus
	add_child(player)
	return player


func _make_buses() -> void:
	for side: StringName in SIDES:
		if AudioServer.get_bus_index(side) >= 0:
			continue
		AudioServer.add_bus()
		var bus := AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, side)
		AudioServer.set_bus_send(bus, &"World")
		var panner := AudioEffectPanner.new()
		panner.pan = SIDES[side]
		AudioServer.add_bus_effect(bus, panner)
