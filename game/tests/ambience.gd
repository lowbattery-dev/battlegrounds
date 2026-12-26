extends TestDriver
## Walks the listener through Drydock and the firing range and checks what is heard where: the bed
## and the room, the echo, the muffling, rain, the hush after a shot, how loud it all is beside
## steps and gunfire, that nothing jumps (no clicks) and that everything goes when the map goes.

var _failed := 0
var _passed := 0
var _ears := Camera3D.new()
var _amb: Ambience


func _run() -> void:
	await ticks(5)
	var buses := AudioServer.bus_count
	var effects := _effects()
	_levels()
	await _drydock()
	await _weather()
	_leave()
	_check("the buses go with the map", AudioServer.bus_count == buses, "%d" % AudioServer.bus_count)
	_check("the echoes go with the map", _effects() == effects, "%d" % _effects())
	await _range()
	_leave()
	_check("nothing left after the range", AudioServer.bus_count == buses and _effects() == effects)
	print("ambience: %d passed, %d failed" % [_passed, _failed])
	get_tree().quit(1 if _failed > 0 else 0)


func _check(what: String, good: bool, detail: String = "") -> void:
	if good:
		_passed += 1
	else:
		_failed += 1
	print("%s %s %s" % ["ok  " if good else "FAIL", what, detail])


func _effects() -> int:
	var count := 0
	for name_: StringName in [&"World", &"Weapons"]:
		count += AudioServer.get_bus_effect_count(AudioServer.get_bus_index(name_))
	return count


## The loudest tenth of a second of one of the game's own sounds, in dB.
func _loudness(file: String) -> float:
	var bytes := FileAccess.get_file_as_bytes("res://audio/sounds/%s.wav" % file)
	var from := 12
	var channels := 1
	var rate := 44100
	while from < bytes.size() - 8:
		var id := bytes.slice(from, from + 4).get_string_from_ascii()
		var size := bytes.decode_u32(from + 4)
		if id == "fmt ":
			channels = bytes.decode_u16(from + 10)
			rate = bytes.decode_u32(from + 12)
		if id == "data":
			var count := size / (2 * channels)
			var window := rate / 10
			var best := 0.0
			for start in range(0, count, window / 2):
				var total := 0.0
				for i in range(start, mini(start + window, count)):
					var v := bytes.decode_s16(from + 8 + i * 2 * channels) / 32768.0
					total += v * v
				best = maxf(best, total / window)
			return linear_to_db(sqrt(best))
		from += 8 + size + (size & 1)
	return 0.0


## The loudest the ambience can be against a gunshot and against steps, at the level of the files.
func _levels() -> void:
	var shot := _loudness("shot_m4a1_1") + float(Sfx.GUNS[&"m4a1"][1])
	# A walking step, as Sfx.footstep plays it.
	var step := 0.0
	for surface: StringName in [&"step_concrete", &"step_metal", &"step_wood"]:
		step += _loudness(String(surface) + "_1") + float(Sfx.SOUNDS[surface][1]) + linear_to_db(0.7) * 0.7 + 2.0
	step /= 3.0
	var loudest := -100.0
	var which := ""
	for map_name: StringName in [&"drydock", &"range"]:
		var made := Ambience.for_map(map_name)
		var found := {}
		for name_: StringName in made.beds:
			found[name_] = (made.beds[name_] as Ambience.Bed).gain + float(Ambience.Levels.SOUNDS[name_][0])
		for thing in made.loops:
			found[thing.sound] = maxf(found.get(thing.sound, -100.0), thing.gain + float(Ambience.Levels.SOUNDS[thing.sound][0]))
		for thing in made.singles:
			found[thing.sound] = maxf(found.get(thing.sound, -100.0), thing.gain + float(Ambience.Levels.SOUNDS[thing.sound][0]))
		for name_: StringName in found:
			if found[name_] > loudest:
				loudest = found[name_]
				which = name_
		for bed: Ambience.Bed in made.beds.values():
			bed.voice.free()
		made.free()
	for level: float in Ambience.RAIN_LEVELS:
		loudest = maxf(loudest, level)
	print("shot %.1f dB, step %.1f dB, loudest ambient sound %.1f dB (%s)" % [shot, step, loudest, which])
	_check("14 dB under a gunshot", loudest <= shot - 14.0)
	_check("6 dB under footsteps close by", loudest <= step - 6.0)


func _make(map_name: StringName) -> void:
	var host := Node3D.new()
	add_child(host)
	_amb = Ambience.for_map(map_name)
	host.add_child(_amb)
	host.add_child(_ears)
	_ears.current = true


func _leave() -> void:
	var host := _amb.get_parent()
	host.remove_child(_ears)
	remove_child(host)
	host.free()


## Stand at a spot for some seconds of the ambience's own time.
func _stand(at: Vector3, seconds: float = 1.5) -> void:
	_ears.global_position = at
	for i in int(seconds / Ambience.TICK):
		_amb.tick(Ambience.TICK)


func _heard(name_: StringName) -> float:
	return (_amb.beds[name_] as Ambience.Bed).now if _amb.beds.has(name_) else 0.0


func _echoing() -> bool:
	var bus := AudioServer.get_bus_index(&"World")
	return AudioServer.is_bus_effect_enabled(bus, AudioServer.get_bus_effect_count(bus) - 1)


func _playing() -> int:
	var count := 0
	for thing in _amb.loops:
		count += int(thing.voice.playing)
	return count


func _drydock() -> void:
	_make(&"drydock")
	await ticks(3)
	_stand(Vector3(0, 1.6, -15))
	_check("quay: the harbour bed", _heard(&"harbour_dawn") > 0.99 and _amb.here == null)
	_check("quay: no echo", not _echoing())
	_check("quay: the bed is playing", (_amb.beds[&"harbour_dawn"] as Ambience.Bed).voice.playing)
	for spot: Array in [["paint shed", Vector3(-11, 1.6, 15), &"room_shed"], ["office", Vector3(3, 1.6, 15), &"room_office"],
			["upper office", Vector3(3, 4.6, 15), &"room_office"], ["tool store", Vector3(15, 1.6, 15), &"room_shed"],
			["ship's hull", Vector3(0, 0.4, -1), &"room_hull"], ["fuel hut", Vector3(24, 1.6, -19.5), &"room_shed"]]:
		_stand(spot[1])
		var muffle := _amb._lowpass.cutoff_hz
		_check("%s: its room tone" % spot[0], _amb.here != null and _heard(spot[2]) > 0.99)
		_check("%s: outside muffled and quieter" % spot[0], muffle < 6000.0 and _heard(&"harbour_dawn") < 0.7, "%.0f Hz %.2f" % [muffle, _heard(&"harbour_dawn")])
		_check("%s: echo" % spot[0], _echoing())
	_stand(Vector3(0, 1.6, -15))
	_check("back outside: clear again", _amb._lowpass.cutoff_hz > 15000.0 and not _echoing() and _heard(&"room_shed") == 0.0)
	# Loops only play when near enough to be heard.
	_stand(Vector3(-28, 1.6, -20))
	var far := _playing()
	_check("loops: few at once", far < _amb.loops.size() and far <= 10, "%d of %d" % [far, _amb.loops.size()])
	_walk()
	_singles()


## Walk in and out of the buildings and watch every volume, tick by tick.
func _walk() -> void:
	var worst := 0.0
	var last := {}
	var path := [Vector3(0, 1.6, -15), Vector3(-11, 1.6, 8), Vector3(-11, 1.6, 16), Vector3(3, 1.6, 16), Vector3(16, 1.6, 16), Vector3(0, 0.4, -1), Vector3(27, 1.6, -15)]
	for leg in path.size() - 1:
		for step in 60:
			_ears.global_position = (path[leg] as Vector3).lerp(path[leg + 1], step / 59.0)
			_amb.tick(Ambience.TICK)
			var voices: Array = []
			for bed: Ambience.Bed in _amb.beds.values():
				voices.append(bed.voice)
			for thing in _amb.loops:
				voices.append(thing.voice)
			for voice: Node in voices:
				var now := db_to_linear(voice.volume_db) if voice.playing else 0.0
				# As a share of full scale, what the sound itself would jump by.
				worst = maxf(worst, absf(now - float(last.get(voice, now))))
				last[voice] = now
	_check("no clicks: volumes only glide", worst < 0.02, "largest step %.3f" % worst)


func _singles() -> void:
	# Whatever the walk started would otherwise hold the voices: no time passes in this test.
	for voice in _amb.voices:
		voice.stop()
	_stand(Vector3(0, 1.6, -10), 0.5)
	var said: Array = []
	var note := func(sound: StringName, variation: int, where: Vector3) -> void: said.append([sound, variation, where])
	_amb.spoke.connect(note)
	for i in 12000:
		_amb.tick(Ambience.TICK)
		for voice in _amb.voices:
			voice.stop()
	_amb.spoke.disconnect(note)
	var repeats := 0
	var last := {}
	for one: Array in said:
		if last.get(one[0], -1) == one[1]:
			repeats += 1
		last[one[0]] = one[1]
	var kinds := {}
	for one: Array in said:
		kinds[one[0]] = true
	_check("single sounds come", said.size() > 60 and kinds.size() >= 8, "%d in 10 min, %d kinds" % [said.size(), kinds.size()])
	_check("never the same twice in a row", repeats == 0, "%d" % repeats)
	var bed := (_amb.beds[&"harbour_dawn"] as Ambience.Bed).voice
	var before_db := bed.volume_db
	Events.shot_fired.emit(null, Vector3.ZERO, 1.0)
	_amb.tick(Ambience.TICK)
	_check("after a shot it sinks", bed.volume_db < before_db - 2.0, "%.1f dB" % (bed.volume_db - before_db))
	var held := _amb.spoken
	for i in 40:
		_amb.tick(Ambience.TICK)
	_check("after a shot nothing new starts", _amb.spoken == held)


func _weather() -> void:
	var weather := Node.new()
	weather.add_user_signal("ambience", [{"name": "rain", "type": TYPE_FLOAT}, {"name": "snow", "type": TYPE_FLOAT}, {"name": "sheltered", "type": TYPE_BOOL}])
	_amb.follow(weather)
	for row: Array in [[0.33, &"rain_light"], [0.66, &"rain_medium"], [1.0, &"rain_heavy"]]:
		weather.emit_signal(&"ambience", row[0], 0.0, false)
		_stand(Vector3(0, 1.6, -15), 2.0)
		_check("rain %.2f: %s outdoors" % [row[0], row[1]], _heard(row[1]) > 0.9 and _heard(&"roof_tin") == 0.0)
	_stand(Vector3(-11, 1.6, 15), 2.0)
	_check("rain in a shed: on the tin roof", _heard(&"roof_tin") > 0.9 and _heard(&"rain_heavy") < 0.7)
	weather.emit_signal(&"ambience", 0.0, 1.0, false)
	_stand(Vector3(0, 1.6, -15), 2.0)
	_check("snow: the snow wind", _heard(&"wind_snow") > 0.9 and _heard(&"rain_heavy") == 0.0 and _heard(&"roof_tin") == 0.0)
	weather.emit_signal(&"ambience", 0.0, 0.0, false)
	weather.free()


func _range() -> void:
	_make(&"range")
	await ticks(3)
	_stand(Vector3(-15, 1.6, -30))
	_check("range: wind and sea", _heard(&"wind_soft") > 0.99 and _heard(&"sea_open") > 0.99 and not _echoing())
	_stand(Vector3(23, 1.6, 8))
	_check("range: under the yard roof", _amb.here != null and _heard(&"room_shed") > 0.99 and _heard(&"sea_open") < 0.8 and _echoing())
	_stand(Vector3(0, 1.6, 1))
	_check("range: the firing line stays open", _heard(&"sea_open") > 0.85 and _amb._lowpass.cutoff_hz > 10000.0, "%.0f Hz" % _amb._lowpass.cutoff_hz)
	# What a tick costs: the best of several batches, as other programs run beside this one.
	var each := INF
	for batch in 10:
		var began := Time.get_ticks_usec()
		for i in 100:
			_amb.tick(Ambience.TICK)
		each = minf(each, (Time.get_ticks_usec() - began) / 100.0)
	_check("a tick costs little", each < 400.0, "%.0f us, 20 a second" % each)
