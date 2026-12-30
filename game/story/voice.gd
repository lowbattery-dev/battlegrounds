class_name StoryVoice
extends Node
## Everyone who talks. Each way of speaking (in person, radio, loudspeaker) carries one voice at a time and
## queues the rest; an urgent line cuts in. A line without a sound file is shown for a reading time.
## Lines live in game/story/lines.json: id to who, text, through, seconds.

signal began(line: Line)

## One line being said or waiting to be.
class Line:
	var id: StringName
	var who: StringName
	var text: String
	var through: StringName = &"person"
	var seconds: float = 2.0
	var from: Node3D
	var time: float = 0.0
	## True once it has been heard out, cut off or thrown away.
	var done: bool = false
	var player: Node

const LINES := ["res://story/lines.json", "res://story/script_lines.json"]
const VOICES := "res://audio/voices/%s.ogg"
## How far the world's sounds drop while someone speaks, in decibels.
const DIP := 5.0
const GAP := 0.25

var table := {}
## Seconds each line takes, as a share of its own: tests listen faster.
var hurry: float = 1.0
## Every line that has started, in order: tests read it.
var heard: Array[StringName] = []
var _now := {}
var _queue := {}
var _gap := {}
var _dip: float = 0.0


func _init() -> void:
	# The later file only fills what the first does not have.
	for path: String in LINES:
		if not FileAccess.file_exists(path):
			continue
		var read: Variant = JSON.parse_string(FileAccess.get_file_as_string(path))
		if read is Dictionary:
			table.merge(read)


func _exit_tree() -> void:
	stop_all()
	_dip = 0.0
	_apply_dip()


func make(id: StringName, from: Node3D = null) -> Line:
	var row: Dictionary = table.get(String(id), {})
	var line := Line.new()
	line.id = id
	line.who = StringName(str(row.get("who", "")).to_lower())
	line.text = str(row.get("text", ""))
	var through := str(row.get("through", "")).to_lower()
	if through == "speaker":
		through = "loudspeaker"
	if through == "radio" or through == "loudspeaker":
		line.through = StringName(through)
	var spoken: Variant = row.get("seconds", 0.0)
	line.seconds = float(spoken) if spoken != null and float(spoken) > 0.0 else clampf(line.text.length() * 0.065, 1.6, 8.0)
	line.from = from
	return line


## Say it when its channel is free. "urgent" stops what is being said there and goes now.
func say(id: StringName, from: Node3D = null, urgent: bool = false) -> Line:
	var line := make(id, from)
	var channel := line.through
	if not _queue.has(channel):
		_queue[channel] = []
	if urgent:
		_end(channel)
		_queue[channel].push_front(line)
		_gap[channel] = 0.0
	else:
		_queue[channel].append(line)
	_start(channel)
	return line


## A speaker is shot: what it was saying stops mid word, and what it had still to say is gone.
func silence(through: StringName) -> void:
	for line: Line in _queue.get(through, []):
		line.done = true
	if _queue.has(through):
		_queue[through].clear()
	_end(through)


func busy() -> bool:
	return not _now.is_empty() or _queue.values().any(func(list: Array) -> bool: return not list.is_empty())


func speaking() -> Array:
	return _now.values()


func stop_all() -> void:
	for channel: StringName in _queue:
		for line: Line in _queue[channel]:
			line.done = true
		_queue[channel].clear()
	for channel: StringName in _now.keys():
		_end(channel)
	_gap.clear()


func _start(channel: StringName) -> void:
	if _now.has(channel) or _gap.get(channel, 0.0) > 0.0 or _queue[channel].is_empty():
		return
	var line: Line = _queue[channel].pop_front()
	_now[channel] = line
	heard.append(line.id)
	_sound(line)
	began.emit(line)


func _sound(line: Line) -> void:
	var path := VOICES % line.id
	if not ResourceLoader.exists(path):
		line.seconds *= hurry
		return
	var stream := load(path) as AudioStream
	line.seconds = maxf(stream.get_length(), 0.3) * hurry
	if line.through == &"radio" or not is_instance_valid(line.from):
		var flat := AudioStreamPlayer.new()
		flat.stream = stream
		line.player = flat
	else:
		var placed := AudioStreamPlayer3D.new()
		placed.stream = stream
		# Comes from the head, but is never lost across a yard.
		placed.unit_size = 30.0 if line.through == &"loudspeaker" else 14.0
		placed.max_db = 0.0
		placed.panning_strength = 0.6
		placed.attenuation_filter_cutoff_hz = 20500.0
		line.player = placed
	add_child(line.player)
	_follow(line)
	line.player.call(&"play")


func _follow(line: Line) -> void:
	if line.player is AudioStreamPlayer3D and is_instance_valid(line.from):
		(line.player as AudioStreamPlayer3D).global_position = line.from.global_position + Vector3.UP * 1.6


func _end(channel: StringName) -> void:
	var line: Line = _now.get(channel)
	if line == null:
		return
	line.done = true
	if is_instance_valid(line.player):
		line.player.queue_free()
	_now.erase(channel)


func _physics_process(delta: float) -> void:
	for channel: StringName in _now.keys():
		var line: Line = _now[channel]
		line.time += delta
		_follow(line)
		if line.time >= line.seconds:
			_end(channel)
			_gap[channel] = GAP
	for channel: StringName in _queue:
		_gap[channel] = maxf(_gap.get(channel, 0.0) - delta, 0.0)
		_start(channel)
	var wanted := 0.0 if _now.is_empty() else 1.0
	if _dip != wanted:
		_dip = move_toward(_dip, wanted, delta * 4.0)
		_apply_dip()


func _apply_dip() -> void:
	for pair: Array in [[&"World", &"volume_world"], [&"Weapons", &"volume_weapons"]]:
		var bus := AudioServer.get_bus_index(pair[0])
		if bus >= 0:
			AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(Settings.num(pair[1]), 0.0001)) - DIP * _dip)
