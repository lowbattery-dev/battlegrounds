extends TestDriver
## Plays the game's typical sounds one scene at a time, records what leaves the master bus and
## prints how loud each is (K-weighted, the loudest 400 ms), its peak and the peak before the
## limiter, against limits. Needs real time: run without --fixed-fps.
## With --out=<folder> each scene is also saved there as a WAV to look at. --part=fight, places or
## menus runs one third of it, so that no run is long. --part=match plays fifty seconds of a match
## among bots and prints it five seconds at a time: how loud, and how hard the limiter had to work.

## Scene: lowest and highest loudness allowed, in LUFS.
const LIMITS := {
	"own rifle": [-17.0, -8.0], "own pistol": [-22.0, -11.0], "own sniper": [-15.0, -6.0],
	"enemy rifle 10 m": [-24.0, -12.0], "enemy rifle 60 m": [-36.0, -18.0],
	"blast 4 m": [-12.0, -4.0], "blast 60 m": [-34.0, -16.0],
	"hit ticks": [-28.0, -14.0], "kill": [-22.0, -10.0], "own steps": [-42.0, -24.0], "steps 8 m": [-46.0, -26.0],
	"voice on radio": [-24.0, -12.0], "range air": [-48.0, -28.0],
	"bullet past the ear": [-28.0, -14.0], "ricochet": [-30.0, -16.0], "heartbeat": [-34.0, -18.0],
	"gear and steps at a run": [-38.0, -22.0],
	"drydock air": [-48.0, -28.0], "switchyard air": [-48.0, -28.0], "relay air": [-48.0, -26.0],
	"lobby with music": [-30.0, -18.0], "countdown": [-20.0, -10.0], "last minute": [-34.0, -24.0], "won": [-22.0, -10.0],
}

var _failed := 0
var _passed := 0
var _before := AudioEffectRecord.new()
var _after := AudioEffectRecord.new()


func _run() -> void:
	Engine.max_fps = 60
	await ticks(10)
	var master := AudioServer.get_bus_index(&"Master")
	AudioServer.add_bus_effect(master, _before, 0)
	AudioServer.add_bus_effect(master, _after)
	for gun: StringName in [&"ak47", &"m1911", &"l96a1"]:
		Sfx.prepare(gun)
	await _wait(1.5)
	var part := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--part="):
			part = argument.trim_prefix("--part=")
	print("scene                 loudness   peak  before limiter")
	if part in ["", "fight"]:
		await _fight()
	if part in ["", "places"]:
		await _places()
	if part in ["", "menus"]:
		await _menus()
	if part == "match":
		await _match()
	print("mix: %d passed, %d failed" % [_passed, _failed])
	finish(1 if _failed > 0 else 0)


func _fight() -> void:
	var camera := get_viewport().get_camera_3d()
	var ear := camera.global_position
	var ahead := -camera.global_basis.z
	await _scene("range air", 4.0)
	var own := await _scene("own rifle", 2.0, func() -> void: _burst(&"ak47", ear, true, 5, 0.1))
	await _scene("own pistol", 2.0, func() -> void: _burst(&"m1911", ear, true, 3, 0.25))
	await _scene("own sniper", 2.5, func() -> void: _burst(&"l96a1", ear, true, 1, 0.1))
	var theirs := await _scene("enemy rifle 10 m", 2.0, func() -> void: _burst(&"ak47", ear + ahead * 10.0, false, 5, 0.1))
	_check("his rifle is under your own", theirs < own - 2.0, "%.1f against %.1f" % [theirs, own])
	await _scene("enemy rifle 60 m", 2.5, func() -> void: _burst(&"ak47", ear + ahead * 60.0, false, 5, 0.1))
	var ears: BlastEars = Sfx.find_children("*", "BlastEars", false, false)[0]
	var near := await _scene("blast 4 m", 3.5, func() -> void: Sfx.play_at(&"explosion", ear + ahead * 4.0))
	_check("a blast at hand is the loudest thing there is", near > own + 1.0, "%.1f against the rifle's %.1f" % [near, own])
	Sfx.play_at(&"explosion", ear + ahead * 4.0)
	await _wait(0.2)
	var dull := ears.dullness()
	await _wait(2.5)
	_check("it dulls the ears and they clear again", dull > 0.5 and ears.dullness() == 0.0, "%.2f" % dull)
	var far := await _scene("blast 60 m", 3.5, func() -> void: Sfx.play_at(&"explosion", ear + ahead * 60.0))
	_check("far off it is much quieter", far < near - 8.0, "%.1f against %.1f" % [far, near])
	await _scene("hit ticks", 1.5, func() -> void: _repeat(func() -> void: Sfx.play(&"hit"), 3, 0.2))
	await _scene("kill", 1.5, func() -> void: Sfx.play(&"kill"))
	await _scene("own steps", 3.0, func() -> void:
		_repeat(func() -> void: Sfx.footstep(&"concrete", ear, 0.7, true), 5, 0.45))
	await _scene("steps 8 m", 3.0, func() -> void:
		_repeat(func() -> void: Sfx.footstep(&"concrete", ear + ahead * 8.0, 0.7, false), 5, 0.45))
	await _scene("bullet past the ear", 1.0, func() -> void: Sfx.play_at(&"near_miss", ear + camera.global_basis.x * 0.6))
	await _scene("ricochet", 1.0, func() -> void: Sfx.play_at(&"ricochet", ear + ahead * 6.0))
	await _scene("heartbeat", 2.0, func() -> void: _repeat(func() -> void: Sfx.play(&"heartbeat"), 2, 0.8))
	await _scene("gear and steps at a run", 2.0, func() -> void:
		_repeat(func() -> void:
			Sfx.footstep(&"concrete", ear, 1.0, true)
			Sfx.play(&"gear"), 5, 0.3))
	var voice := AudioStreamPlayer.new()
	voice.stream = load("res://audio/voices/%s.ogg" % _a_voice())
	voice.bus = &"Voices"
	add_child(voice)
	await _scene("voice on radio", 3.0, voice.play)


func _places() -> void:
	# The maps' air on its own, with the ear out in the open and no map built.
	var old := main.map.find_child("Ambience", false, false) as Node
	old.queue_free()
	var ears := Camera3D.new()
	add_child(ears)
	ears.global_position = Vector3(0.0, 1.7, -10.0)
	ears.current = true
	for place: StringName in [&"drydock", &"switchyard", &"relay"]:
		var air := Ambience.for_map(place)
		add_child(air)
		await _wait(1.2)
		await _scene("%s air" % place, 5.0)
		air.queue_free()
		await ticks(3)


func _menus() -> void:
	main.open_start_screen()
	await _wait(3.0)
	await _scene("lobby with music", 8.0)
	_check("the menu's track is playing", Music.now() == &"menu_1", String(Music.now()))
	Settings.put(&"menu_music", 0.0)
	await _wait(1.0)
	_check("menu music can be turned off", Music.now() == &"", String(Music.now()))
	main.leave()
	Music.cue(&"countdown")
	await _scene("countdown", 6.0)
	Music.cue(&"last_minute")
	await _wait(13.0)
	await _scene("last minute", 4.0)
	Music.cue(&"won")
	await _scene("won", 7.0)
	Music.stop(0.2)


## Bots fight round the player, who waits: what a match sounds like over time.
func _match() -> void:
	var setup := MatchSetup.new()
	setup.team_size = 6
	await main.start_match(setup)
	main.player.scripted = true
	var worst := -100.0
	var loudest := -100.0
	for i in 10:
		_before.set_recording_active(true)
		_after.set_recording_active(true)
		await _wait(5.0)
		var heard := _after.get_recording()
		var raw := _before.get_recording()
		_before.set_recording_active(false)
		_after.set_recording_active(false)
		if heard == null or raw == null:
			continue
		var loud := _loudness(heard)
		var over := _peak(raw)
		worst = maxf(worst, over)
		loudest = maxf(loudest, loud)
		print("%3d s  %6.1f LUFS  peak %6.1f  before limiter %6.1f  %s" % [i * 5, loud, _peak(heard), over, Music.now()])
	_check("nothing comes near full scale by more than the limiter can take quietly", worst < 4.0, "%.1f dB" % worst)
	_check("the fight is heard", loudest > -24.0, "%.1f LUFS" % loudest)


## Record so many seconds, starting what is to be heard, and judge it. Returns the loudness.
func _scene(title: String, seconds: float, start: Callable = Callable()) -> float:
	# Let what came before die away.
	await _wait(1.3)
	_before.set_recording_active(true)
	_after.set_recording_active(true)
	if start.is_valid():
		start.call()
	await _wait(seconds)
	var heard := _after.get_recording()
	var raw := _before.get_recording()
	_before.set_recording_active(false)
	_after.set_recording_active(false)
	if heard == null or raw == null:
		_check("%s was recorded" % title, false)
		return -100.0
	if not out.is_empty():
		heard.save_to_wav(out.path_join(title.replace(" ", "_") + ".wav"))
	var loud := _loudness(heard)
	var limit: Array = LIMITS[title]
	var good := loud >= float(limit[0]) and loud <= float(limit[1])
	_check("%-18s %6.1f LUFS  %6.1f  %6.1f" % [title, loud, _peak(heard), _peak(raw)], good,
		"" if good else "wanted %.0f to %.0f" % [limit[0], limit[1]])
	return loud


func _wait(seconds: float) -> void:
	await get_tree().create_timer(seconds, true, false, true).timeout


func _burst(gun: StringName, at: Vector3, local: bool, shots: int, every: float) -> void:
	_repeat(func() -> void: Sfx.shot(gun, at, local), shots, every)


func _repeat(what: Callable, times: int, every: float) -> void:
	for i in times:
		what.call()
		await _wait(every)


## Any line of the sergeant's, long enough to measure.
func _a_voice() -> String:
	for file in ResourceLoader.list_directory("res://audio/voices/"):
		if file.begins_with("mL_start") and file.ends_with(".ogg"):
			return file.get_basename()
	return "c_010"


func _check(what: String, good: bool, detail: String = "") -> void:
	if good:
		_passed += 1
	else:
		_failed += 1
	print("%s %s %s" % ["ok  " if good else "FAIL", what, detail])


func _peak(wav: AudioStreamWAV) -> float:
	var data := wav.data
	var best := 1
	for i in range(0, data.size() - 1, 2):
		best = maxi(best, absi(data.decode_s16(i)))
	return linear_to_db(best / 32768.0)


## The loudness meter of broadcasters (ITU-R BS.1770): a lift above 1.7 kHz and a cut below 40 Hz,
## then the loudest 400 ms of the two ears together.
func _loudness(wav: AudioStreamWAV) -> float:
	var data := wav.data
	var rate := float(wav.mix_rate)
	var sides := 2 if wav.stereo else 1
	var frames := data.size() / (2 * sides)
	var block := int(rate * 0.1)
	var tenths := PackedFloat64Array()
	tenths.resize(frames / block + 1)
	var k := tan(PI * 1681.974450955533 / rate)
	var q := 0.7071752369554196
	var vh := pow(10.0, 3.999843853973347 / 20.0)
	var vb := pow(vh, 0.4996667741545416)
	var a0 := 1.0 + k / q + k * k
	var shelf := [(vh + vb * k / q + k * k) / a0, 2.0 * (k * k - vh) / a0, (vh - vb * k / q + k * k) / a0,
		2.0 * (k * k - 1.0) / a0, (1.0 - k / q + k * k) / a0]
	k = tan(PI * 38.13547087602444 / rate)
	q = 0.5003270373238773
	a0 = 1.0 + k / q + k * k
	var cut := [1.0, -2.0, 1.0, 2.0 * (k * k - 1.0) / a0, (1.0 - k / q + k * k) / a0]
	for side in sides:
		var x1 := 0.0
		var x2 := 0.0
		var y1 := 0.0
		var y2 := 0.0
		var z1 := 0.0
		var z2 := 0.0
		for i in frames:
			var x := data.decode_s16((i * sides + side) * 2) / 32768.0
			var y: float = shelf[0] * x + shelf[1] * x1 + shelf[2] * x2 - shelf[3] * y1 - shelf[4] * y2
			var z: float = cut[0] * y + cut[1] * y1 + cut[2] * y2 - cut[3] * z1 - cut[4] * z2
			x2 = x1
			x1 = x
			y2 = y1
			y1 = y
			z2 = z1
			z1 = z
			tenths[i / block] += z * z
	var best := 0.0
	for start in maxi(1, frames / block - 3):
		var sum := 0.0
		for i in 4:
			sum += tenths[start + i] if start + i < tenths.size() else 0.0
		best = maxf(best, sum / (block * 4))
	return -0.691 + 10.0 * log(maxf(best, 1e-12)) / log(10.0)
