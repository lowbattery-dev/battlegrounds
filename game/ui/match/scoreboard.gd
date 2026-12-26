extends "res://ui/match/match_widget.gd"
## The table, while Tab is held.

const Board := preload("res://ui/match/board.gd")

## Set by test runs, which hold no keys.
var forced: bool = false
var up: bool = false


func _process(_delta: float) -> void:
	var held := Input.is_action_pressed(&"scoreboard") if InputMap.has_action(&"scoreboard") else Input.is_physical_key_pressed(KEY_TAB)
	var now := (held or forced) and (game.phase == Match.Phase.PLAYING or game.phase == Match.Phase.COUNTDOWN)
	if now or up:
		queue_redraw()
	up = now


func _draw() -> void:
	if not up:
		return
	draw_rect(Rect2(Vector2.ZERO, size), Color(0.02, 0.025, 0.03, 0.66))
	var tall := Board.height(game)
	var at := Vector2((size.x - Board.WIDE) * 0.5, maxf((size.y - tall) * 0.5, 66.0)).round()
	HudStyle.text(self, at + Vector2(0.0, -14.0), "%s  \u00b7  %s" % [game.title(), game.map.title], 15, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
	Board.draw(self, game, at)
