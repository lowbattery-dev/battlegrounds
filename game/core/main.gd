extends Node
## Starts the game and moves between its places: the start screen, the firing range and a match.

const PLAYER := preload("res://player/player.tscn")
const HUD := preload("res://ui/hud.tscn")
const StartScreen := preload("res://ui/match/start_screen.gd")
const MatchHud := preload("res://ui/match/match_hud.gd")
const PauseDress := preload("res://ui/match/pause_dress.gd")
const EndCard := preload("res://ui/story/end_card.gd")
## A story moment's music stays this many seconds.
const MOMENT := 45.0
## On the range nobody stays dead for long.
const BACK_AFTER := 2.2
const FramePacer := preload("res://core/frame_pacer.gd")

## The range restarts itself by loading this scene again, so where we were is remembered.
static var _on_range := false

var map: Node3D
var player: Player
var game: Match
var start_screen: StartScreen
var match_hud: MatchHud
## The story mission being played, and the save it writes to.
var mission: Mission
var campaign: Campaign

var _hud: CanvasLayer
var _test := ""


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--test="):
			_test = argument.trim_prefix("--test=")
	if _test in ["match", "cost", "streaks"]:
		var setup := MatchSetup.new()
		setup.team_size = 6
		setup.length = 0
		setup.side = Teams.LANTERN
		for argument in OS.get_cmdline_user_args():
			if argument.begins_with("--mode="):
				setup.mode = int(argument.trim_prefix("--mode="))
			if argument.begins_with("--map="):
				setup.map = int(argument.trim_prefix("--map="))
		await start_match(setup)
	elif _test == "human":
		# It plays from the start screen, as a person would.
		open_start_screen()
	elif _test != "" or _on_range:
		await start_range()
	else:
		open_start_screen()
	# Tests time and picture the game as set; only the one that plays like a person plays it as shipped.
	if _test == "" or _test == "human":
		add_child(FramePacer.new())
	if _test != "":
		_run_test()


func _run_test() -> void:
	get_window().unfocusable = true
	# Test runs live in res://tests and drive the player themselves.
	var test: Node = (load("res://tests/%s.gd" % _test) as GDScript).new()
	test.set(&"main", self)
	add_child(test)


# ---------------------------------------------------------------- the three places

func open_start_screen() -> void:
	leave()
	_on_range = false
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	start_screen = StartScreen.new()
	add_child(start_screen)
	start_screen.range_wanted.connect(start_range, CONNECT_DEFERRED)
	start_screen.play.connect(start_match, CONNECT_DEFERRED)
	start_screen.story_wanted.connect(start_story, CONNECT_DEFERRED)
	Music.menu()


## The main menu with the page "Story" already open.
func open_story_page() -> void:
	open_start_screen()
	start_screen.open_story()


## A story mission, behind the loading card until it is built.
func start_story(number: int, resume: bool) -> void:
	leave()
	var cover := await _cover(str(Campaign.LEVELS[number - 1].title).to_upper())
	campaign = Campaign.new("user://story_test.cfg" if Settings.read_only else "user://story.cfg")
	mission = campaign.start(number, resume)
	mission.curtain = _raise_curtain.bind(cover, number)
	mission.finished.connect(_mission_won.bind(number), CONNECT_DEFERRED)
	# A low bed as the mission opens, and a harder one when the alarm is raised.
	mission.alarm.connect(func(_at: Vector3) -> void: Music.story(&"tense", MOMENT), CONNECT_ONE_SHOT)
	add_child(mission)


func _raise_curtain(cover: LoadingCover, number: int) -> void:
	player = mission.player
	map = mission.map
	map.add_child(Ambience.for_map(StringName(MatchMaps.LIST[mission.map_index()].title.to_lower())))
	var menu: Node = mission.hud.menu
	var heading := str(Campaign.LEVELS[number - 1].title).to_upper()
	PauseDress.dress(menu, heading, ["CHANGE KIT", "RESTART RANGE"], "Restart from checkpoint", func() -> void:
		menu.close()
		mission.restart())
	PauseDress.dress(menu, heading, [], "Leave mission", func() -> void:
		menu.close()
		open_story_page.call_deferred())
	_hud = mission.hud
	if _seen():
		await cover.rehearse(player, _hud, null)
	cover.lift()
	Music.story(&"dark", MOMENT)
	_take_mouse()


## The last words are heard, the picture goes dark, and the card says how it went.
func _mission_won(number: int) -> void:
	var won := mission
	await get_tree().create_timer(2.5, false).timeout
	if won != mission or not is_instance_valid(won):
		return
	won.stage.fade(1.0, 2.0)
	Music.cue(&"won")
	await get_tree().create_timer(2.4, false).timeout
	if won != mission or not is_instance_valid(won):
		return
	var card := EndCard.new()
	card.number = number
	card.result = won.result()
	leave()
	add_child(card)
	card.closed.connect(func() -> void:
		card.queue_free()
		open_story_page(), CONNECT_DEFERRED)


func start_range() -> void:
	leave()
	_on_range = true
	var cover := await _cover("FIRING RANGE")
	_add_hud()
	map = (load("res://maps/range/range.tscn") as PackedScene).instantiate()
	add_child(map)
	player = PLAYER.instantiate()
	add_child(player)
	player.teleport((map.get_node("PlayerSpawn") as Node3D).global_transform)
	player.fell.connect(_on_player_fell)
	player.equip(Loadout.kit())
	map.add_child(Ambience.for_map(&"range"))
	# The range never runs out.
	for gun in player.weapons:
		gun.infinite_reserve = true
	player.infinite_grenades = true
	PauseDress.dress(_hud.menu, "FIRING RANGE", [], "Main menu", func() -> void:
		_hud.menu.close()
		open_start_screen.call_deferred())
	await _show(cover)
	player.weapon.raise()
	_take_mouse()


func start_match(setup: MatchSetup) -> void:
	leave()
	var cover := await _cover(MatchMaps.LIST[setup.map].title.to_upper())
	_add_hud()
	game = _mode(setup)
	add_child(game)
	map = game.map
	map.add_child(Ambience.for_map(StringName(MatchMaps.LIST[setup.map].title.to_lower())))
	player = game.player
	match_hud = MatchHud.new(game, _hud)
	add_child(match_hud)
	# The pause screens belong over the match's display.
	move_child(_hud, -1)
	match_hud.again.connect(start_match.bind(setup), CONNECT_DEFERRED)
	match_hud.leave.connect(open_start_screen, CONNECT_DEFERRED)
	Music.watch(game)
	await _show(cover)
	_take_mouse()
	game.begin()


func _mode(setup: MatchSetup) -> Match:
	match setup.mode:
		MatchSetup.Mode.BOMB:
			return BombMode.new(setup)
		MatchSetup.Mode.ZONE:
			return ZoneMode.new(setup)
	return TeamDeathmatch.new(setup)


## Take down whatever is up.
func leave() -> void:
	Music.stop()
	get_tree().paused = false
	Engine.time_scale = 1.0
	# A mission owns its display, player and map.
	var own: Array = [mission] if mission else [_hud, player if game == null else null, map if game == null else null]
	for node: Node in [start_screen, match_hud, game] + own:
		if is_instance_valid(node):
			remove_child(node)
			node.queue_free()
	mission = null
	start_screen = null
	match_hud = null
	_hud = null
	game = null
	player = null
	map = null
	Fx.clear()


# ---------------------------------------------------------------- shared

func _cover(place: String) -> LoadingCover:
	var cover := LoadingCover.new()
	cover.set(&"place", place)
	add_child(cover)
	if _seen():
		# Let the cover reach the screen before the slow part starts.
		await RenderingServer.frame_post_draw
		await RenderingServer.frame_post_draw
	return cover


func _add_hud() -> void:
	_hud = HUD.instantiate()
	add_child(_hud)


func _show(cover: LoadingCover) -> void:
	if _seen():
		await cover.rehearse(player, _hud, game)
	cover.lift()


func _seen() -> bool:
	return DisplayServer.get_name() != "headless"


## Test runs never grab the real mouse.
func _take_mouse() -> void:
	if _test == "":
		Input.mouse_mode = Input.MOUSE_MODE_CAPTURED


func _on_player_fell(_hit: HitInfo) -> void:
	var fallen := player
	await get_tree().create_timer(BACK_AFTER, false).timeout
	if is_instance_valid(fallen) and fallen == player and fallen.down:
		fallen.revive((map.get_node("PlayerSpawn") as Node3D).global_transform)
