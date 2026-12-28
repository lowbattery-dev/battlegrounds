extends Control
## After the match: the result, the table, the best player and what you did; then play again or leave.

signal again
signal leave

const Board := preload("res://ui/match/board.gd")
const BACKDROP := preload("res://ui/backdrop.gdshader")

var game: Match
var _wall := ColorRect.new()
var _sheet := Control.new()
var _buttons := HBoxContainer.new()
var _first: Button


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	theme = preload("res://ui/menu_theme.gd").build()
	var back := ShaderMaterial.new()
	back.shader = BACKDROP
	back.set_shader_parameter(&"spot", Vector2(0.5, 0.3))
	back.set_shader_parameter(&"floor_at", 1.3)
	_wall.material = back
	for part: Control in [_wall, _sheet]:
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		add_child(part)
	_sheet.draw.connect(_draw_sheet)
	_buttons.add_theme_constant_override(&"separation", 22)
	_buttons.alignment = BoxContainer.ALIGNMENT_CENTER
	_buttons.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_WIDE)
	_buttons.offset_top = -66.0
	_buttons.offset_bottom = -18.0
	add_child(_buttons)
	_first = _button("PLAY AGAIN", again)
	_button("MAIN MENU", leave)
	resized.connect(func() -> void: back.set_shader_parameter(&"aspect", size.x / maxf(size.y, 1.0)))
	visible = false


func _button(words: String, what: Signal) -> Button:
	var button := Button.new()
	button.text = words
	button.theme_type_variation = &"MenuItem"
	button.alignment = HORIZONTAL_ALIGNMENT_CENTER
	button.custom_minimum_size.x = 220.0
	button.mouse_entered.connect(button.grab_focus)
	button.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		what.emit())
	_buttons.add_child(button)
	return button


func open() -> void:
	visible = true
	modulate.a = 0.0
	create_tween().tween_property(self, ^"modulate:a", 1.0, 0.5)
	_first.grab_focus()
	_sheet.queue_redraw()


func _draw_sheet() -> void:
	var middle := _sheet.size.x * 0.5
	var own := game.player.team
	var words := "DRAW" if game.winner == Teams.NONE else ("VICTORY" if game.winner == own else "DEFEAT")
	var tint := HudStyle.WHITE if game.winner == Teams.NONE else (HudStyle.GOLD if game.winner == own else HudStyle.RED)
	HudStyle.text(_sheet, Vector2(middle, 76.0), words, 66, tint, HORIZONTAL_ALIGNMENT_CENTER, Type.sign())
	HudStyle.text(_sheet, Vector2(middle, 102.0), "%s  \u00b7  %s  \u00b7  %s" % [game.title(), game.map.title, _why()], 15, HudStyle.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	var at := Vector2(middle - Board.WIDE * 0.5, 120.0).round()
	Board.draw(_sheet, game, at)
	var y := minf(at.y + Board.height(game) + 16.0, _sheet.size.y - 80.0)
	var best := game.best_card()
	var mine := game.card(game.player)
	_fact(Vector2(at.x, y), "BEST PLAYER", "%s  \u00b7  %s, %s" % [best.fighter.display_name, _count(best.fighter.kills, "kill"), _count(best.fighter.deaths, "death")])
	_fact(Vector2(at.x + 420.0, y), "YOU", "%s  \u00b7  best streak %d" % [_count(mine.headshots, "headshot"), mine.best_streak])


func _fact(at: Vector2, head: String, body: String) -> void:
	HudStyle.text(_sheet, at, head, 12, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
	HudStyle.text(_sheet, at + Vector2(0.0, 21.0), body, 16, HudStyle.WHITE)


func _why() -> String:
	var top := maxi(game.scores[Teams.LANTERN], game.scores[Teams.CORVANE])
	if game is BombMode:
		return "Rounds %d to %d" % [top, mini(game.scores[Teams.LANTERN], game.scores[Teams.CORVANE])]
	return "Score limit reached" if top >= game.setup.score_limit() else "Time ran out"


func _count(many: int, thing: String) -> String:
	return "%d %s%s" % [many, thing, "" if many == 1 else "s"]
