extends TestDriver
## Checks that each side's announcer has all its lines and speaks up at the right moments of a match.
## Run: godot --headless --fixed-fps 60 --path game -- --test=announcer
## Speech always plays at its real speed, so this check holds the game at sixty steps a second, however it is started.

const EVENTS: Array[StringName] = [&"start", &"lead", &"lead_lost", &"tied", &"last_minute", &"nearly", &"nearly_lost", &"won", &"lost", &"draw"]

var _failed := 0
var _passed := 0
var _heard := PackedStringArray()
var _last := ""


func _run() -> void:
	for side: int in [Teams.LANTERN, Teams.CORVANE]:
		var setup := MatchSetup.new()
		setup.side = side
		setup.team_size = 1
		setup.length = 0
		await main.start_match(setup)
		await _listen_to(side, setup)
	print("\n%d passed, %d failed" % [_passed, _failed])


func finish(_code: int = 0) -> void:
	super(1 if _failed > 0 else 0)


func check(label: String, right: bool) -> void:
	_passed += int(right)
	_failed += int(not right)
	print("%s  %s" % ["ok  " if right else "FAIL", label])


func _listen_to(side: int, setup: MatchSetup) -> void:
	var game: Match = main.game
	var voice: Announcer
	for node in main.match_hud.get_children():
		if node is Announcer:
			voice = node
	var who := "Marrow" if side == Teams.LANTERN else "Vesk"
	for event in EVENTS:
		check("%s has something to say about '%s'" % [who, event], voice._lines.has(event))
	_heard.clear()
	_last = ""
	await _hear(voice, 6.5)
	check("%s opens the match" % who, _said("start"))
	var other := Teams.other(side)
	game.scores[side] = 500
	await _hear(voice, 7.0)
	check("%s says when we lead" % who, _said("lead_1") or _said("lead_2"))
	await _hear(voice, 9.0)
	game.scores[other] = 700
	await _hear(voice, 7.0)
	check("%s says when they lead" % who, _said("lead_lost"))
	game.scores[side] = roundi(setup.score_limit() * 0.95)
	await _hear(voice, 8.0)
	check("%s says when we are nearly there" % who, _said("nearly_1") or _said("nearly_2"))
	game.finish(side)
	await _hear(voice, 2.4)
	check("%s closes a won match" % who, _said("won"))


## Lets time pass and notes every new line.
func _hear(voice: Announcer, seconds: float) -> void:
	var started := Time.get_ticks_usec()
	for i in roundi(seconds * 60.0):
		await get_tree().process_frame
		var early := started + roundi((i + 1) * 1.0e6 / 60.0) - Time.get_ticks_usec()
		if early > 0:
			OS.delay_usec(early)
		if not is_instance_valid(voice) or voice.stream == null:
			continue
		var name := voice.stream.resource_path.get_file().get_basename()
		if name != _last:
			_last = name
			_heard.append(name)


func _said(part: String) -> bool:
	return "_".join(_heard).contains(part)
