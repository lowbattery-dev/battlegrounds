extends CanvasLayer
## Everything the player sees over the game: the read-outs, the tuning panel, the armoury and the
## pause menu.
##
## Screen layout, in 1280x720 units, always HudStyle.MARGIN in from the edges:
##   top left      range figures now; the minimap later (keep 200x200)
##   top right     FPS counter
##   bottom left   empty, kept for the clock and score (keep 280x96)
##   above that    empty, kept for the kill feed (keep 360x130)
##   bottom right  ammo, then grenades and knife under it; gun name above; stance figure to the left
##   bottom middle key reminders, only in the first moments
##   centre        crosshair, hit marker, points, damage arcs, reload words, lock-on brackets
## A telescopic sight is drawn first, under everything else. The armoury is part of the menu.

const Menu := preload("res://ui/menu.gd")
const Crosshair := preload("res://ui/crosshair.gd")
const RangePanel := preload("res://ui/range_panel.gd")
const ControlsHint := preload("res://ui/controls_hint.gd")
const Scope := preload("res://ui/scope.gd")
const HealthEdges := preload("res://ui/health_edges.gd")
## Drawn in this order, so later parts sit on top.
const PARTS: Array[GDScript] = [
	Scope,
	HealthEdges,
	preload("res://ui/damage_direction.gd"),
	preload("res://ui/grenade_warning.gd"),
	Crosshair,
	preload("res://ui/lock_marker.gd"),
	preload("res://ui/hit_marker.gd"),
	preload("res://ui/score_popup.gd"),
	preload("res://ui/ammo_prompt.gd"),
	preload("res://ui/use_prompt.gd"),
	preload("res://ui/ammo_counter.gd"),
	preload("res://ui/equipment.gd"),
	RangePanel,
	preload("res://ui/fps_counter.gd"),
	ControlsHint,
]

var player: Player
var menu: Menu
## Holds the in-game parts. It stops when the game is paused.
var _play := Control.new()
var _parts: Array[HudWidget] = []


func _ready() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	_play.process_mode = Node.PROCESS_MODE_PAUSABLE
	_play.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_play.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_play)
	for script in PARTS:
		var part: HudWidget = script.new()
		_parts.append(part)
		_play.add_child(part)
	menu = Menu.new()
	add_child(menu)
	menu.opened.connect(_on_menu_changed)
	Events.player_spawned.connect(_on_player_spawned)


func _on_player_spawned(new_player: Player) -> void:
	player = new_player
	menu.player = new_player
	for part in _parts:
		part.bind(new_player)


func rehearse(step: int) -> void:
	for part in _parts:
		part.rehearse(step)
	menu.rehearse(step)


func end_rehearsal() -> void:
	for part in _parts:
		part.end_rehearsal()
	menu.end_rehearsal()


## The range figures and key card would sit under the panel, so they step aside.
func _on_menu_changed(view: Menu.View) -> void:
	if view == Menu.View.ARMOURY or view == Menu.View.PAUSE_ARMOURY:
		ControlsHint.mark(&"armoury")
	elif view == Menu.View.PAUSE:
		ControlsHint.mark(&"menu")
	# The armoury fills the screen, so nothing of the game's display shows through it.
	_play.visible = view != Menu.View.ARMOURY and view != Menu.View.PAUSE_ARMOURY
	var paused := view == Menu.View.PAUSE or view == Menu.View.PAUSE_SETTINGS or view == Menu.View.PAUSE_CONTROLS
	for part in _parts:
		if part is RangePanel or part is ControlsHint:
			part.modulate.a = 1.0 if view == Menu.View.CLOSED else 0.0
		elif not (part is Scope or part is HealthEdges):
			# The pause screens have their own words; the game's display stays out of them.
			part.modulate.a = 0.0 if paused else 1.0


func _exit_tree() -> void:
	HudStyle.release()
	preload("res://ui/gun_thumbs.gd").release()
	preload("res://ui/gun_studio.gd").release()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_echo():
		return
	if event.is_action_pressed(&"pause"):
		menu.press_escape()
	elif event.is_action_pressed(&"tuning"):
		menu.press_tuning()
	elif event.is_action_pressed(&"armoury"):
		menu.press_armoury()
	elif event.is_action_pressed(&"toggle_fps"):
		Settings.put(&"show_fps", not Settings.on(&"show_fps"))
	else:
		return
	get_viewport().set_input_as_handled()


func _notification(what: int) -> void:
	# Test runs have no focus to lose, and must not stop for it.
	if what == NOTIFICATION_APPLICATION_FOCUS_OUT and not Settings.read_only and menu:
		menu.pause()
