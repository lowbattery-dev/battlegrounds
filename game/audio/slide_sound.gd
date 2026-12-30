class_name SlideSound
extends Node3D
## The scrape of a slide: noise shaped to the ground underfoot, made in code the first time it is wanted,
## so it needs no sound files. One for each fighter; its own is heard flat, others' from where they are.

const RATE := 22050
const SECONDS := 1.0
## Surface: how much of the lows and highs is kept (one-pole shares), the grain (how uneven), the ring in
## Hz (for metal and boards) and how much of it, and the level.
const GROUNDS := {
	&"concrete": {"low": 0.36, "high": 0.05, "grain": 0.55, "ring": 0.0, "much": 0.0, "db": -13.0},
	&"dirt": {"low": 0.2, "high": 0.02, "grain": 0.8, "ring": 0.0, "much": 0.0, "db": -11.0},
	&"wood": {"low": 0.24, "high": 0.03, "grain": 0.45, "ring": 190.0, "much": 0.3, "db": -12.0},
	&"metal": {"low": 0.5, "high": 0.08, "grain": 0.35, "ring": 830.0, "much": 0.28, "db": -15.0},
	&"gravel": {"low": 0.42, "high": 0.05, "grain": 0.95, "ring": 0.0, "much": 0.0, "db": -10.0},
	# Snow packs and hisses: more top, less weight.
	&"snow": {"low": 0.6, "high": 0.14, "grain": 0.65, "ring": 0.0, "much": 0.0, "db": -14.0},
}
## Seconds to come up and to die away.
const COMING := 0.05
const GOING := 0.12

static var _streams := {}

var _own: bool
var _flat: AudioStreamPlayer
var _placed: AudioStreamPlayer3D
var _surface: StringName = &""
## 0 silent, 1 full.
var _level: float = 0.0
var _wanted: float = 0.0
var _pace: float = 1.0


func _init(own: bool) -> void:
	_own = own
	if own:
		_flat = AudioStreamPlayer.new()
		_flat.bus = &"World"
		add_child(_flat)
	else:
		_placed = AudioStreamPlayer3D.new()
		_placed.bus = &"World"
		_placed.unit_size = 4.0
		_placed.max_distance = 45.0
		_placed.max_db = 0.0
		add_child(_placed)
	set_process(false)


## Sounding, on this ground, at this share of the slide's full pace.
func run(surface: StringName, pace: float) -> void:
	if surface == &"dirt" and Sfx.loose_ground != &"step_dirt":
		surface = &"snow" if Sfx.loose_ground == &"step_snow" else &"gravel"
	if not GROUNDS.has(surface):
		surface = &"concrete"
	if surface != _surface:
		_surface = surface
		_voice().set("stream", stream(surface))
	if not _voice().get("playing"):
		_voice().call("play", randf() * SECONDS * 0.5)
	_wanted = 1.0
	_pace = clampf(pace, 0.0, 1.0)
	set_process(true)


func stop() -> void:
	_wanted = 0.0


func _voice() -> Node:
	return _flat if _own else _placed


func _process(delta: float) -> void:
	_level = move_toward(_level, _wanted, delta / (COMING if _wanted > 0.0 else GOING))
	var voice := _voice()
	if _level <= 0.0:
		voice.call("stop")
		set_process(false)
		return
	voice.set("volume_db", float(GROUNDS[_surface].db) + linear_to_db(maxf(_level * (0.25 + 0.75 * _pace), 0.01)))
	voice.set("pitch_scale", 0.82 + 0.3 * _pace)


## A second of scraping that joins up with itself.
static func stream(surface: StringName) -> AudioStreamWAV:
	if _streams.has(surface):
		return _streams[surface]
	var ground: Dictionary = GROUNDS[surface]
	var random := RandomNumberGenerator.new()
	random.seed = hash(surface)
	var count := int(RATE * SECONDS)
	var join := RATE / 10
	var values := PackedFloat32Array()
	values.resize(count + join)
	var low := 0.0
	var under := 0.0
	var grain := 1.0
	var next_grain := 1.0
	var ring := 0.0
	var ring_was := 0.0
	var turn: float = 2.0 * cos(TAU * float(ground.ring) / RATE)
	for i in count + join:
		low += (random.randf_range(-1.0, 1.0) - low) * float(ground.low)
		under += (low - under) * float(ground.high)
		var value := low - under
		# Grit: the loudness jumps about some sixty times a second.
		if i % (RATE / 60) == 0:
			next_grain = 1.0 - random.randf() * float(ground.grain)
		grain += (next_grain - grain) * 0.02
		value *= grain
		if float(ground.much) > 0.0:
			# A struck resonance that the grit keeps exciting.
			var swing := turn * ring - ring_was + value * 0.03
			ring_was = ring
			ring = swing * 0.996
			value = value * (1.0 - float(ground.much)) + ring * float(ground.much)
		values[i] = value
	var peak := 0.001
	for i in count:
		if i < join:
			var share := float(i) / join
			values[i] = values[i] * share + values[count + i] * (1.0 - share)
		peak = maxf(peak, absf(values[i]))
	var bytes := PackedByteArray()
	bytes.resize(count * 2)
	for i in count:
		bytes.encode_s16(i * 2, int(values[i] / peak * 28000.0))
	var wav := AudioStreamWAV.new()
	wav.format = AudioStreamWAV.FORMAT_16_BITS
	wav.mix_rate = RATE
	wav.data = bytes
	wav.loop_mode = AudioStreamWAV.LOOP_FORWARD
	wav.loop_end = count
	_streams[surface] = wav
	return wav
