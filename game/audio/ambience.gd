class_name Ambience
extends Node3D
## The sound of a place between shots: a bed that goes round, rooms that change the bed, muffle
## the outside and give gunfire and steps an echo, small sounds that come from somewhere, and rain
## and wind from the weather. A map adds one with Ambience.for_map(&"drydock"); what is heard
## where is written in audio/ambience/places.gd. Everything goes out through the World bus, so it
## follows that volume and ducks under the player's own gun.
##
## Levels are what is heard: the loudest tenth of a second in dB, close to the thing.

## A single sound has started.
signal spoke(sound: StringName, variation: int, at: Vector3)

const Levels := preload("res://audio/ambience/levels.gd")
const Places := preload("res://audio/ambience/places.gd")
const FOLDER := "res://audio/ambience/sounds/"
## All the work is done this often.
const TICK := 0.05
## Seconds for a bed or a loop to come or go.
const FADE := 0.8
## Seconds for a room to close round the listener.
const DOOR := 0.5
## A loop is silent this many times its reach away, and is not played beyond that.
const CARRY := 14.0
const SINGLE_VOICES := 3
## After a shot the single sounds hold back, and all of it sinks a little, for this long.
const HUSH_SECONDS := 4.0
## Low-pass in Hz: in the open, shut indoors, and through a wall into another room.
const CLEAR_HZ := 20000.0
const SHUT_HZ := 900.0
const WALL_HZ := 1100.0
## The buses of our own, and those that get a room's echo.
const NEAR := &"Ambience"
const OUTSIDE := &"AmbienceOut"
const WALLED := &"AmbienceWall"
const ECHOED: Array[StringName] = [&"World", &"Weapons"]
## Rain beds: how hard it must rain to be that bed.
const RAIN: Array = [[&"rain_light", 0.01], [&"rain_medium", 0.45], [&"rain_heavy", 0.8]]
const RAIN_LEVELS := [-42.0, -38.0, -35.0]


class Room:
	var box: AABB
	var bed: StringName
	var level: float
	## How much of the outside is kept out, 0 to 1.
	var shut: float
	## How much echo, 0 to 1, and how big it sounds.
	var echo: float
	var size: float
	var tin: bool
	var near: float = 0.0


class Bed:
	var voice: AudioStreamPlayer
	var gain: float
	var want: float = 0.0
	var now: float = 0.0


class Loop:
	var voice: AudioStreamPlayer3D
	var sound: StringName
	var at: Vector3
	var reach: float
	var gain: float
	var now: float = 0.0
	var room: Room


class Single:
	var sound: StringName
	var spots: Array
	var every: Vector2
	var gain: float
	var reach: float
	var wait: float
	var last_spot: int = -1
	var last_sound: int = -1
	var streams: Array[AudioStream] = []


## The rooms and what is heard, for tests to look at.
var rooms: Array[Room] = []
var beds := {}
var loops: Array[Loop] = []
var singles: Array[Single] = []
var voices: Array[AudioStreamPlayer3D] = []
var here: Room
var hush: float = 0.0
var rain := 0.0
var snow := 0.0
var sheltered := false
## What boots sound like off the hard ground here.
var loose_ground: StringName = &"step_dirt"
## How many single sounds there have been.
var spoken := 0

## Buses are shared, and go when the last of these does.
static var _users := 0

var _out: Array = []
var _lowpass: AudioEffectLowPassFilter
var _echoes: Array[AudioEffectReverb] = []
var _weather: Node
var _left := 0.0
var _looked := 0
var _random := RandomNumberGenerator.new()


static func for_map(map_name: StringName) -> Ambience:
	var ambience := Ambience.new()
	ambience.name = "Ambience"
	match map_name:
		&"drydock":
			Places.drydock(ambience)
		&"relay":
			Places.relay(ambience)
			ambience.loose_ground = &"step_snow"
		&"switchyard":
			Places.switchyard(ambience)
			ambience.loose_ground = &"step_gravel"
		&"range":
			Places.firing_range(ambience)
		&"glasshouse":
			Places.glasshouse(ambience)
		&"breakwater":
			Places.breakwater(ambience)
		_:
			push_warning("Ambience: nothing written for '%s'" % map_name)
	return ambience


# ---------------------------------------------------------------- what a map says

## The bed of the open air. A place may have several at once.
func outdoor(sound: StringName, level: float) -> void:
	_bed(sound, level)
	_out.append(sound)


func room(box: AABB, sound: StringName, level: float, shut: float, echo: float, size: float, tin: bool = false) -> void:
	var made := Room.new()
	made.box = box
	made.bed = sound
	made.level = level
	made.shut = shut
	made.echo = echo
	made.size = size
	made.tin = tin
	rooms.append(made)
	_bed(sound, level)


## Something that goes on at a spot. It is at its level within reach metres.
func loop(sound: StringName, at: Vector3, level: float, reach: float = 2.0) -> void:
	var made := Loop.new()
	made.sound = sound
	made.at = at
	made.reach = reach
	made.gain = level - float(Levels.SOUNDS[sound][0])
	loops.append(made)


## Something heard now and then, from one of several spots, every so many seconds (from, to).
func single(sound: StringName, spots: Array, every: Vector2, level: float, reach: float = 4.0) -> void:
	var made := Single.new()
	made.sound = sound
	made.spots = spots
	made.every = every
	made.reach = reach
	made.gain = level - float(Levels.SOUNDS[sound][0])
	singles.append(made)


## Rain and snow come and go with this weather. A map's own is found without asking.
func follow(weather: Node) -> void:
	_weather = weather
	weather.connect(&"ambience", _on_weather)


# ---------------------------------------------------------------- running

func _ready() -> void:
	_random.randomize()
	_users += 1
	Sfx.loose_ground = loose_ground
	_make_buses()
	for entry: Array in RAIN:
		_bed(entry[0], -40.0)
	_bed(&"roof_tin", -36.0)
	_bed(&"wind_snow", -38.0)
	for name_: StringName in beds:
		var bed: Bed = beds[name_]
		bed.voice.bus = OUTSIDE if _is_outside(name_) else NEAR
		add_child(bed.voice)
	for made in loops:
		made.voice = _voice_3d(made.reach)
		made.voice.stream = _stream(String(made.sound), true)
		made.room = room_at(made.at)
	for made in singles:
		for i in int(Levels.SOUNDS[made.sound][1]):
			made.streams.append(_stream("%s_%d" % [made.sound, i + 1], false))
		made.wait = _random.randf_range(made.every.x * 0.3, made.every.y)
	for i in SINGLE_VOICES:
		voices.append(_voice_3d(4.0))
	Events.shot_fired.connect(_on_shot)


func _exit_tree() -> void:
	for bed: Bed in beds.values():
		bed.voice.stop()
		bed.voice.stream = null
	for voice in voices:
		voice.stop()
		voice.stream = null
	for made in loops:
		made.voice.stop()
		made.voice.stream = null
	for i in _echoes.size():
		var bus := AudioServer.get_bus_index(ECHOED[i])
		for k in range(AudioServer.get_bus_effect_count(bus) - 1, -1, -1):
			if AudioServer.get_bus_effect(bus, k) == _echoes[i]:
				AudioServer.remove_bus_effect(bus, k)
	_echoes.clear()
	Sfx.loose_ground = &"step_dirt"
	_users -= 1
	if _users == 0:
		for name_: StringName in [WALLED, OUTSIDE, NEAR]:
			var bus := AudioServer.get_bus_index(name_)
			if bus >= 0:
				AudioServer.remove_bus(bus)


func _process(delta: float) -> void:
	_left -= delta
	if _left > 0.0:
		return
	var step := TICK - _left
	_left = TICK
	tick(minf(step, 0.25))


func room_at(at: Vector3) -> Room:
	for made in rooms:
		if made.box.has_point(at):
			return made
	return null


## Where the player hears from.
func ear() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return camera.global_position if camera else Vector3.ZERO


## One slow step of everything.
func tick(delta: float) -> void:
	if _weather == null and _looked < 40:
		_looked += 1
		var found := get_parent().find_child("Weather", true, false)
		if found != null and found.has_signal(&"ambience"):
			follow(found)
	var at := ear()
	hush = maxf(0.0, hush - delta / HUSH_SECONDS)
	here = room_at(at)
	var inside := 0.0
	var shut := 0.0
	var echo := 0.0
	var size := 0.0
	var tin := 0.0
	for made in rooms:
		made.near = move_toward(made.near, 1.0 if made == here else 0.0, delta / DOOR)
		inside = maxf(inside, made.near)
		shut = maxf(shut, made.near * made.shut)
		echo = maxf(echo, made.near * made.echo)
		size = maxf(size, made.near * made.size)
		if made.tin:
			tin = maxf(tin, made.near)
	var roofed := maxf(shut, 0.35 if sheltered and here == null else 0.0)
	_want_beds(inside, roofed, tin)
	_fade_beds(delta)
	_lowpass.cutoff_hz = CLEAR_HZ * pow(SHUT_HZ / CLEAR_HZ, roofed)
	_echo(echo, size / maxf(inside, 0.001))
	for made in loops:
		_run_loop(made, at, delta)
	for made in singles:
		made.wait -= delta
		if made.wait <= 0.0:
			_say(made, at)


func _want_beds(inside: float, roofed: float, tin: float) -> void:
	for bed: Bed in beds.values():
		bed.want = 0.0
	# What the walls keep out is quieter as well as duller.
	var open := 1.0 - roofed * 0.65
	for name_: StringName in _out:
		(beds[name_] as Bed).want = open
	for made in rooms:
		var bed: Bed = beds[made.bed]
		bed.want = maxf(bed.want, made.near)
	if rain > 0.01:
		var kind := 0
		for i in RAIN.size():
			if rain >= float(RAIN[i][1]):
				kind = i
		var falling: Bed = beds[RAIN[kind][0]]
		falling.gain = float(RAIN_LEVELS[kind]) - float(Levels.SOUNDS[RAIN[kind][0]][0])
		falling.want = open * clampf(rain * 3.0, 0.0, 1.0)
		(beds[&"roof_tin"] as Bed).want = tin * clampf(rain * 1.5, 0.0, 1.0)
	if snow > 0.01:
		(beds[&"wind_snow"] as Bed).want = open * clampf(snow * 2.0, 0.0, 1.0)


func _fade_beds(delta: float) -> void:
	var sink := 1.0 - hush * 0.3
	for bed: Bed in beds.values():
		bed.now = move_toward(bed.now, bed.want, delta / FADE)
		if bed.now <= 0.0:
			if bed.voice.playing:
				bed.voice.stop()
			continue
		bed.voice.volume_db = bed.gain + linear_to_db(maxf(bed.now * sink, 0.001))
		if not bed.voice.playing:
			# Anywhere in the loop, so it never starts the same way.
			bed.voice.play(_random.randf() * bed.voice.stream.get_length())


func _run_loop(made: Loop, at: Vector3, delta: float) -> void:
	var near := at.distance_to(made.at) < made.reach * CARRY
	made.now = move_toward(made.now, 1.0 if near else 0.0, delta / FADE)
	var voice := made.voice
	if made.now <= 0.0:
		if voice.playing:
			voice.stop()
		return
	voice.volume_db = made.gain + linear_to_db(maxf(made.now * (1.0 - hush * 0.3), 0.001))
	voice.max_db = voice.volume_db
	voice.bus = _bus_for(made.room)
	if not voice.playing:
		voice.play(_random.randf() * voice.stream.get_length())


func _say(made: Single, at: Vector3) -> void:
	if hush > 0.35:
		made.wait = _random.randf_range(1.0, 3.0)
		return
	made.wait = _random.randf_range(made.every.x, made.every.y)
	var fitting: Array[int] = []
	for i in made.spots.size():
		if i != made.last_spot and at.distance_to(made.spots[i]) < made.reach * CARRY:
			fitting.append(i)
	# One spot alone may speak again; otherwise never the same twice in a row.
	if fitting.is_empty() and made.spots.size() == 1 and at.distance_to(made.spots[0]) < made.reach * CARRY:
		fitting.append(0)
	if fitting.is_empty():
		return
	for voice in voices:
		if voice.playing:
			continue
		var spot: int = fitting[_random.randi() % fitting.size()]
		var index := _random.randi() % made.streams.size()
		if made.streams.size() > 1 and index == made.last_sound:
			index = (index + 1) % made.streams.size()
		made.last_spot = spot
		made.last_sound = index
		var where: Vector3 = made.spots[spot]
		voice.stream = made.streams[index]
		voice.global_position = where
		voice.unit_size = made.reach
		voice.max_distance = made.reach * CARRY
		voice.volume_db = made.gain - 6.0 * hush
		voice.max_db = voice.volume_db
		voice.pitch_scale = _random.randf_range(0.96, 1.04)
		voice.bus = _bus_for(room_at(where))
		voice.play()
		spoke.emit(made.sound, index, where)
		spoken += 1
		return


## A sound in the listener's own space is clear; outside comes in dull; a room is heard through its wall.
func _bus_for(source: Room) -> StringName:
	if source == here:
		return NEAR
	return OUTSIDE if source == null else WALLED


func _echo(wet: float, size: float) -> void:
	for i in _echoes.size():
		var reverb := _echoes[i]
		var bus := AudioServer.get_bus_index(ECHOED[i])
		for k in AudioServer.get_bus_effect_count(bus):
			if AudioServer.get_bus_effect(bus, k) == reverb:
				AudioServer.set_bus_effect_enabled(bus, k, wet > 0.005)
		if wet > 0.005:
			reverb.room_size = clampf(size, 0.05, 0.95)
			# Gunfire has its own indoor tails already, so it takes half as much.
			reverb.wet = wet * (0.3 if i == 0 else 0.15)


func _on_shot(_shooter: Node, _origin: Vector3, loudness: float) -> void:
	hush = maxf(hush, clampf(loudness * 2.0, 0.3, 1.0))


func _on_weather(rain_now: float, snow_now: float, under: bool) -> void:
	rain = rain_now
	snow = snow_now
	sheltered = under


# ---------------------------------------------------------------- making

func _bed(sound: StringName, level: float) -> void:
	if beds.has(sound):
		return
	var bed := Bed.new()
	bed.gain = level - float(Levels.SOUNDS[sound][0])
	bed.voice = AudioStreamPlayer.new()
	bed.voice.stream = _stream(String(sound), true)
	bed.voice.volume_db = -60.0
	beds[sound] = bed


func _is_outside(sound: StringName) -> bool:
	return sound in _out or sound == &"wind_snow" or String(sound).begins_with("rain_")


func _stream(file: String, looped: bool) -> AudioStream:
	var stream := load(FOLDER + file + ".ogg") as AudioStreamOggVorbis
	if looped:
		stream.loop = true
	return stream


func _voice_3d(reach: float) -> AudioStreamPlayer3D:
	var voice := AudioStreamPlayer3D.new()
	voice.unit_size = reach
	voice.max_distance = reach * CARRY
	voice.bus = NEAR
	add_child(voice)
	return voice


func _make_buses() -> void:
	for entry: Array in [[NEAR, &"World"], [OUTSIDE, NEAR], [WALLED, NEAR]]:
		if AudioServer.get_bus_index(entry[0]) >= 0:
			continue
		AudioServer.add_bus()
		var bus := AudioServer.bus_count - 1
		AudioServer.set_bus_name(bus, entry[0])
		AudioServer.set_bus_send(bus, entry[1])
		var filter := AudioEffectLowPassFilter.new()
		filter.cutoff_hz = CLEAR_HZ if entry[0] == OUTSIDE else WALL_HZ
		if entry[0] != NEAR:
			AudioServer.add_bus_effect(bus, filter)
	_lowpass = AudioServer.get_bus_effect(AudioServer.get_bus_index(OUTSIDE), 0) as AudioEffectLowPassFilter
	for name_ in ECHOED:
		var reverb := AudioEffectReverb.new()
		reverb.dry = 1.0
		reverb.wet = 0.0
		reverb.damping = 0.6
		reverb.predelay_msec = 20.0
		reverb.predelay_feedback = 0.1
		var bus := AudioServer.get_bus_index(name_)
		AudioServer.add_bus_effect(bus, reverb)
		AudioServer.set_bus_effect_enabled(bus, AudioServer.get_bus_effect_count(bus) - 1, false)
		_echoes.append(reverb)
