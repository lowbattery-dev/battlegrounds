extends CanvasLayer
## Everything on screen that belongs to a match, drawn over the game's usual display, which it quietens
## while you are dead or watching a replay.

signal again
signal leave

const Widget := preload("res://ui/match/match_widget.gd")
const GunMarks := preload("res://ui/match/gun_marks.gd")
const Grey := preload("res://ui/match/grey.gd")
const NameTags := preload("res://ui/match/name_tags.gd")
const Minimap := preload("res://ui/match/minimap.gd")
const ScorePanel := preload("res://ui/match/score_panel.gd")
const KillFeed := preload("res://ui/match/kill_feed.gd")
const DeathCard := preload("res://ui/match/death_card.gd")
const Banners := preload("res://ui/match/banners.gd")
const Scoreboard := preload("res://ui/match/scoreboard.gd")
const EndScreen := preload("res://ui/match/end_screen.gd")
const PauseDress := preload("res://ui/match/pause_dress.gd")
const Markers := preload("res://ui/match/markers.gd")
const ModePanel := preload("res://ui/match/mode_panel.gd")
const RoundCard := preload("res://ui/match/round_card.gd")
const Menu := preload("res://ui/menu.gd")
const StreakColumn := preload("res://ui/match/streak_column.gd")
const Crosshair := preload("res://ui/crosshair.gd")

var game: Match
## The game's usual display (ui/hud.gd).
var core: CanvasLayer
var scoreboard := Scoreboard.new()
var end_screen := EndScreen.new()

var _root := Control.new()
var _marks := GunMarks.new()
var _tags := NameTags.new()
var _map := Minimap.new()
var _score := ScorePanel.new()
var _feed := KillFeed.new()
var _card := DeathCard.new()
## Only in the modes with a place to fight over.
var _places := Markers.new()
var _panel := ModePanel.new()
var _menu_view: Menu.View = Menu.View.CLOSED


func _init(of: Match, core_hud: CanvasLayer) -> void:
	game = of
	core = core_hud
	layer = 1


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE
	_root.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_root.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_root)
	var grey := Grey.new()
	grey.game = game
	_root.add_child(grey)
	_root.add_child(_marks)
	_feed.marks = _marks
	_card.marks = _marks
	for part: Widget in [_places, _tags, _map, _score, _panel, _feed, _card, Banners.new(), StreakColumn.new(), scoreboard]:
		part.watch(game)
		_root.add_child(part)
	if game is BombMode:
		var rounds := RoundCard.new()
		rounds.watch(game)
		_root.add_child(rounds)
	end_screen.game = game
	end_screen.again.connect(again.emit)
	end_screen.leave.connect(leave.emit)
	add_child(end_screen)
	var announcer := Announcer.new(game)
	add_child(announcer)
	game.streaks.announce.connect(announcer.say.bind(true))
	if game is ObjectiveMatch:
		(game as ObjectiveMatch).news.connect(announcer.say)
	if game is BombMode:
		# The score here is rounds and the clock a round's: the lines about points and the last minute do not fit.
		for words: StringName in [&"last_minute", &"nearly", &"nearly_lost"]:
			announcer._told_once[words] = true
	var guns: Array[WeaponData] = []
	for who in game.fighters:
		for gun in who.weapons:
			if gun.data and not guns.has(gun.data):
				guns.append(gun.data)
	_marks.want(guns)
	PauseDress.dress(core.menu, game.title().to_upper(), ["RESTART RANGE", "QUIT GAME"], "Leave match", func() -> void:
		core.menu.close()
		leave.emit())
	core.menu.opened.connect(_on_menu)
	core.menu.take_kit = _take_kit
	# The whole kit from the first life on, not only from the second.
	game.player.equip(Loadout.kit())
	game.phase_changed.connect(_on_phase)


func _on_menu(view: Menu.View) -> void:
	var was := _menu_view
	_menu_view = view
	var armoury := [Menu.View.ARMOURY, Menu.View.PAUSE_ARMOURY]
	if view in armoury and was not in armoury:
		game.armoury_opened()
	elif was in armoury and view not in armoury:
		game.armoury_closed()
	if view in armoury:
		core.menu.kit_note("The match has not begun: your kit is ready at once." if game.phase == Match.Phase.COUNTDOWN
				else "Your new kit comes with your next life.")
	_root.visible = view == Menu.View.CLOSED or view == Menu.View.TUNING


## A kit changed in a match: at once before it has begun, else at the next spawn.
func _take_kit() -> void:
	if game.phase == Match.Phase.COUNTDOWN:
		game.player.equip(Loadout.kit())
	else:
		game.told.emit("New kit when you next spawn")


func _on_phase(phase: Match.Phase) -> void:
	if phase != Match.Phase.RESULT:
		return
	core.menu.close()
	core.visible = false
	core.set_process_unhandled_input(false)
	_root.visible = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	end_screen.open()


func _process(_delta: float) -> void:
	var replaying := game.replay.playing
	var away := replaying or game.phase == Match.Phase.FINAL_CAM
	var busy := away or scoreboard.up or game.phase >= Match.Phase.ENDING
	_map.visible = not busy and not game.streaks.away()
	_score.visible = not away and game.phase != Match.Phase.ENDING
	_feed.visible = not away and not scoreboard.up and game.phase != Match.Phase.ENDING
	_tags.visible = not busy
	_places.visible = not busy
	_panel.visible = not away and not scoreboard.up
	if game is BombMode:
		_score.visible = false
		var watched := (game as BombMode).cinematic()
		if watched:
			for part: Control in [_map, _feed, _places, _panel, _tags]:
				part.visible = false
			core._play.modulate.a = 0.0
		_card.visible = not watched
	# The crosshair, ammunition and hurt edges belong to someone alive and looking.
	core._play.modulate.a = 0.0 if busy or game.player.down or game.streaks.away() or (game is BombMode and (game as BombMode).cinematic()) else 1.0
	# Nothing to aim at until the match has begun.
	for part: HudWidget in core._parts:
		if part is Crosshair:
			part.visible = game.phase != Match.Phase.COUNTDOWN
