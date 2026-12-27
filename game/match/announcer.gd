class_name Announcer
extends AudioStreamPlayer
## The voice on your team's radio during a match: Sergeant Marrow for Lantern, Vesk for Corvane. It tells you how
## things stand when they change, says each thing in one of several ways, and otherwise keeps quiet.
## The lines are in art/voices/lines/match_*.json; a mode with news of its own calls say() with the event's name.

const TABLE := "res://story/lines.json"
const FOLDER := "res://audio/voices/"
const MARKS := {Teams.LANTERN: "mL_", Teams.CORVANE: "mC_"}
## Least time between two lines, in seconds. News that is older than this by its turn is not worth telling.
const BREATH := 5.0
const STALE := 4.0
## Who leads is not worth a word before this many points, nor again so soon.
const EARLY := 400
const LEAD_AGAIN := 14.0
## This close to the points needed, the end is near.
const NEARLY := 0.9

var game: Match

## Event: the names of its lines.
var _lines: Dictionary[StringName, PackedStringArray] = {}
var _last_said: Dictionary[StringName, String] = {}
var _waiting: StringName = &""
var _waited := 0.0
var _quiet := 0.0
var _leader: int = Teams.NONE
var _lead_told := -99.0
var _clock := 0.0
var _told_once := {}
var _streams := {}


func _init(of: Match) -> void:
	game = of
	bus = &"Voices"
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _ready() -> void:
	var mark: String = MARKS[game.player.team]
	if FileAccess.file_exists(TABLE):
		var table: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(TABLE))
		for id: String in table:
			if id.begins_with(mark) and ResourceLoader.exists(FOLDER + id + ".ogg"):
				var event := StringName(id.trim_prefix(mark).rstrip("0123456789").trim_suffix("_"))
				# Read now, so that speaking never waits for the disk.
				_streams[id] = load(FOLDER + id + ".ogg")
				var known: PackedStringArray = _lines.get(event, PackedStringArray())
				known.append(id)
				_lines[event] = known
	game.phase_changed.connect(_on_phase)


## Tell the team something. Urgent news goes before whatever is waiting.
func say(event: StringName, urgent: bool = false) -> void:
	if not _lines.has(event) or (_waiting != &"" and not urgent):
		return
	_waiting = event
	_waited = 0.0
	if urgent:
		_quiet = minf(_quiet, 0.6)


## The same, but only the first time in a match.
func say_once(event: StringName, urgent: bool = false) -> void:
	if not _told_once.has(event):
		_told_once[event] = true
		say(event, urgent)


func _on_phase(phase: Match.Phase) -> void:
	match phase:
		Match.Phase.COUNTDOWN:
			_quiet = 1.4
			say(&"start", true)
		Match.Phase.ENDING:
			_quiet = 0.9
			if game.winner == Teams.NONE:
				say(&"draw", true)
			else:
				say(&"won" if game.winner == game.player.team else &"lost", true)
		Match.Phase.FINAL_CAM, Match.Phase.RESULT:
			_waiting = &""


func _process(delta: float) -> void:
	# Real seconds: the end of a match runs in slow motion, the voice does not.
	var real := delta / maxf(Engine.time_scale, 0.01)
	_clock += real
	if game.phase == Match.Phase.PLAYING:
		_watch_score()
	if playing:
		return
	_quiet -= real
	if _waiting == &"":
		return
	_waited += real
	if _waited > STALE + BREATH:
		_waiting = &""
	elif _quiet <= 0.0:
		_speak(_waiting)
		_waiting = &""


func _watch_score() -> void:
	var mine := game.scores[game.player.team]
	var theirs := game.scores[Teams.other(game.player.team)]
	var limit := game.setup.score_limit()
	if mine >= limit * NEARLY:
		say_once(&"nearly")
	elif theirs >= limit * NEARLY:
		say_once(&"nearly_lost")
	if game.time_left() < 60.0 and game.time_left() > 0.0:
		say_once(&"last_minute", true)
	if maxi(mine, theirs) < EARLY:
		return
	var leader := Teams.NONE if mine == theirs else (game.player.team if mine > theirs else Teams.other(game.player.team))
	if leader == _leader:
		return
	_leader = leader
	if _clock - _lead_told < LEAD_AGAIN:
		return
	_lead_told = _clock
	say(&"tied" if leader == Teams.NONE else (&"lead" if leader == game.player.team else &"lead_lost"))


## One of the ways to say it, but not the one used last.
func _speak(event: StringName) -> void:
	var choices: PackedStringArray = _lines[event].duplicate()
	if choices.size() > 1 and _last_said.has(event):
		choices.remove_at(choices.find(_last_said[event]))
	var id := choices[randi() % choices.size()]
	_last_said[event] = id
	stream = _streams[id]
	play()
	_quiet = BREATH
