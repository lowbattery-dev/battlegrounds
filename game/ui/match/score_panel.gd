extends "res://ui/match/match_widget.gd"
## Bottom left: the clock, both teams' points as numbers and bars, and whether you are ahead.

const WIDE := 190.0
const ROW := 23.0

var _drawn := []


func _process(_delta: float) -> void:
	var now := [ceili(game.time_left()), game.scores.duplicate()]
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _draw() -> void:
	var left := HudStyle.MARGIN
	var bottom := size.y - HudStyle.MARGIN
	var mine: int = game.scores[own_team()]
	var theirs: int = game.scores[Teams.other(own_team())]
	HudStyle.shade(self, Vector2(left + 110.0, bottom - 40.0), Vector2(230.0, 90.0), 0.34)
	var seconds := ceili(game.time_left())
	var clock := "%d:%02d" % [seconds / 60, seconds % 60]
	HudStyle.text(self, Vector2(left, bottom - 62.0), clock, 30, HudStyle.RED if seconds <= 30 else HudStyle.WHITE, HORIZONTAL_ALIGNMENT_LEFT, Type.number())
	var word := "TIED" if mine == theirs else ("WINNING" if mine > theirs else "LOSING")
	var tint := HudStyle.DIM if mine == theirs else (HudStyle.GAIN if mine > theirs else HudStyle.RED)
	HudStyle.text(self, Vector2(left + HudStyle.width(clock, 30, Type.number()) + 14.0, bottom - 64.0), word, 15, tint, HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
	_row(left, bottom - 36.0, mine, Teams.OWN_COLOR)
	_row(left, bottom - 36.0 + ROW, theirs, Teams.ENEMY_COLOR)
	HudStyle.text(self, Vector2(left, bottom + 12.0), "%s  \u00b7  %s" % [game.title().to_upper(), game.aim_words().to_upper()], 11, Color(HudStyle.DIM, 0.85), HORIZONTAL_ALIGNMENT_LEFT, Type.caps())


func _row(left: float, base: float, points: int, tint: Color) -> void:
	HudStyle.text(self, Vector2(left + 52.0, base), str(points), 21, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, Type.number())
	var bar := Rect2(left + 62.0, base - 11.0, WIDE, 7.0)
	draw_rect(bar.grow(1.0), Color(HudStyle.INK, 0.45))
	draw_rect(bar, Color(tint, 0.2))
	var share := clampf(float(points) / game.setup.score_limit(), 0.0, 1.0)
	draw_rect(Rect2(bar.position, Vector2(WIDE * share, bar.size.y)), tint)
