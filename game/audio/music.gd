class_name Music
extends Node
## The music (audio/music, cut by art/audio/music.js): the menu's track, which the player picks or
## turns off, a countdown that lands on the start of a match, a low pulse in its last minute, a short
## piece when it is won or lost, and two beds for the story. Never during a normal fight.
## One node under the root makes itself the first time it is asked for anything.

const FOLDER := "res://audio/music/%s.ogg"
const BUS := &"Music"
## The setting menu_music: 0 is off.
const MENU: Array[StringName] = [&"", &"menu_1", &"menu_2", &"menu_3"]
const LOOPS: Array[StringName] = [&"menu_1", &"menu_2", &"menu_3", &"last_minute", &"story_dark", &"story_tense"]
## Level of each piece on top of the loudness it is cut at, in dB.
const LEVELS := {&"menu_1": -3.0, &"menu_2": -3.0, &"menu_3": -3.0, &"last_minute": -9.0, &"story_dark": -2.0,
	&"story_tense": -4.0, &"countdown": 0.0, &"won": -1.0, &"lost": -1.0}
## The clock's last minute begins here, and the pulse takes this long to come all the way in.
const LAST_SECONDS := 60.0
const CREEP := 12.0
## The music makes way for a voice: by this much, this quickly.
const DUCK := -9.0
const DUCK_RATE := 4.0

static var _one: Music

var _players: Array[AudioStreamPlayer] = []
## Each player's share of full level, and where it is heading, per second.
var _share := [0.0, 0.0]
var _aim := [0.0, 0.0]
var _rate := [1.0, 1.0]
var _level := [0.0, 0.0]
var _front := 0
var _playing: StringName = &""
var _game: Match
var _in_menu := false
## Seconds a story moment has left; 0 means it stays.
var _lasts := 0.0
var _duck := 0.0


## The menu's track, carrying on if it already plays.
static func menu() -> void:
	var music := _node()
	music._game = null
	music._in_menu = true
	music._to(MENU[_choice()], 1.5)


## Fade whatever plays.
static func stop(fade: float = 1.0) -> void:
	var music := _node()
	music._game = null
	music._in_menu = false
	music._to(&"", fade)


## A short piece, once, from its start.
static func cue(sound: StringName) -> void:
	var music := _node()
	# Again from the top, even if it is the piece that played last.
	music._playing = &""
	music._aim[music._front] = 0.0
	music._to(sound, 0.05)


## A story moment: &"dark" or &"tense" comes in slowly and stays until stop(), or for so many seconds.
static func story(mood: StringName, seconds: float = 0.0) -> void:
	var music := _node()
	music._in_menu = false
	music._to(StringName("story_" + mood), 4.0)
	music._lasts = seconds


## Follow a match: its countdown, last minute and end.
static func watch(game: Match) -> void:
	var music := _node()
	music._in_menu = false
	music._to(&"", 0.6)
	music._game = game
	game.phase_changed.connect(music._on_phase)


## What is playing now, for tests.
static func now() -> StringName:
	return _node()._playing


static func _choice() -> int:
	return clampi(roundi(Settings.num(&"menu_music")), 0, MENU.size() - 1)


static func _node() -> Music:
	if not is_instance_valid(_one):
		_one = Music.new()
		_one.name = "Music"
		(Engine.get_main_loop() as SceneTree).root.add_child.call_deferred(_one)
		_one._make()
	return _one


func _make() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	for i in 2:
		var player := AudioStreamPlayer.new()
		player.bus = BUS
		add_child(player)
		_players.append(player)
	Settings.changed.connect(_on_setting)


func _ready() -> void:
	# Asked for before the node was in the tree.
	for player in _players:
		if player.stream and not player.playing:
			player.play()


func _exit_tree() -> void:
	for player in _players:
		player.stop()
		player.stream = null


## Fade what plays out over so many seconds, and the new piece in.
func _to(sound: StringName, fade: float) -> void:
	if sound == _playing:
		return
	_playing = sound
	_lasts = 0.0
	_aim[_front] = 0.0
	_rate[_front] = 1.0 / maxf(fade, 0.01)
	if sound == &"":
		return
	_front = 1 - _front
	var stream := load(FOLDER % sound) as AudioStreamOggVorbis
	stream.loop = sound in LOOPS
	var player := _players[_front]
	player.stream = stream
	_level[_front] = LEVELS[sound]
	# A short piece starts at once; a loop comes in.
	_share[_front] = 0.0 if sound in LOOPS else 1.0
	_aim[_front] = 1.0
	_rate[_front] = 1.0 / (CREEP if sound == &"last_minute" else maxf(fade, 0.01))
	player.volume_db = _level[_front] + linear_to_db(maxf(_share[_front], 0.0001))
	if player.is_inside_tree():
		player.play()


func _process(delta: float) -> void:
	var real := delta / maxf(Engine.time_scale, 0.01)
	if is_instance_valid(_game):
		_watch_clock()
	if _lasts > 0.0 and not get_tree().paused:
		_lasts -= real
		if _lasts <= 0.0:
			_to(&"", 6.0)
	_duck = move_toward(_duck, DUCK if _speaking() else 0.0, real * absf(DUCK) * DUCK_RATE)
	# A short piece that has run out is no longer what plays.
	var front := _players[_front]
	if _playing != &"" and not _playing in LOOPS and not front.playing and not front.stream_paused:
		_playing = &""
	for i in 2:
		var player := _players[i]
		if not player.playing and not player.stream_paused:
			continue
		# A match's own music waits with the match.
		player.stream_paused = get_tree().paused and not _in_menu
		_share[i] = move_toward(_share[i], _aim[i], real * _rate[i])
		if _share[i] <= 0.0 and _aim[i] <= 0.0:
			player.stop()
			continue
		player.volume_db = _level[i] + _duck + linear_to_db(maxf(_share[i], 0.0001))


func _speaking() -> bool:
	var bus := AudioServer.get_bus_index(&"Voices")
	return bus >= 0 and AudioServer.get_bus_peak_volume_left_db(bus, 0) > -45.0


## The pulse of the last minute. Rounds of Bomb are short, so their ends are left to the fuse.
func _watch_clock() -> void:
	if _game.phase != Match.Phase.PLAYING or _game is BombMode:
		return
	var left := _game.time_left()
	if left > 0.0 and left <= LAST_SECONDS:
		_to(&"last_minute", 1.0)


func _on_phase(phase: Match.Phase) -> void:
	match phase:
		Match.Phase.COUNTDOWN:
			cue(&"countdown")
		Match.Phase.ENDING:
			cue(&"won" if _game.winner == _game.player.team else &"lost")


func _on_setting(key: StringName) -> void:
	if key == &"menu_music" and _in_menu:
		_to(MENU[_choice()], 0.6)
