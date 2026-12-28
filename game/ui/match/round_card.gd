extends "res://ui/match/match_widget.gd"
## Bomb's cards: how a round came out, why, the score as pips and who did most; then the next round's
## countdown with your job in one line. And, when you are out, whose eyes you borrow and what the keys do.

## How long into the next countdown the last round's card stays.
const CARD_SECONDS := 3.0

var _age := 0.0


func _process(delta: float) -> void:
	var mode := game as BombMode
	_age = _age + delta / maxf(Engine.time_scale, 0.01) if mode.phase == Match.Phase.PLAYING and mode.round_state == BombMode.Round.OVER else 0.0
	queue_redraw()


func _draw() -> void:
	var mode := game as BombMode
	var middle := size.x * 0.5
	if mode.fast:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.03, 0.035, 0.045, 0.6))
		HudStyle.text(self, Vector2(middle, size.y * 0.5), "PLAYING OUT THE ROUND", 26, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.sign())
	elif mode.phase == Match.Phase.PLAYING and mode.round_state == BombMode.Round.OVER and not mode.cinematic() and not mode.match_decided:
		_card(mode, middle, clampf(_age * 5.0, 0.0, 1.0))
	elif mode.phase == Match.Phase.COUNTDOWN and mode.round_number > 1:
		if mode.countdown > BombMode.FREEZE - CARD_SECONDS:
			_card(mode, middle, 1.0)
		else:
			_next(mode, middle)
	elif mode.phase == Match.Phase.PLAYING and mode.viewed() != mode.player:
		_watching(mode, middle)


func _card(mode: BombMode, middle: float, alpha: float) -> void:
	var won := mode.last_winner == own_team()
	var top := 176.0
	HudStyle.shade(self, Vector2(middle, top + 70.0), Vector2(430.0, 180.0), 0.8 * alpha)
	var head := "ROUND WON" if won else "ROUND LOST"
	HudStyle.text(self, Vector2(middle, top), head, 58, Color(HudStyle.GOLD if won else HudStyle.RED, alpha), HORIZONTAL_ALIGNMENT_CENTER, Type.sign())
	HudStyle.text(self, Vector2(middle, top + 34.0), mode.last_why, 22, Color(HudStyle.WHITE, alpha), HORIZONTAL_ALIGNMENT_CENTER)
	var limit := mode.setup.score_limit()
	for row in 2:
		var team := own_team() if row == 0 else Teams.other(own_team())
		var tint := Teams.OWN_COLOR if row == 0 else Teams.ENEMY_COLOR
		var y := top + 70.0 + row * 28.0
		var left := middle - limit * 14.0
		HudStyle.text(self, Vector2(left - 14.0, y + 6.0), Teams.NAMES[team].to_upper(), 17, Color(tint, alpha), HORIZONTAL_ALIGNMENT_RIGHT, Type.caps())
		for i in limit:
			var at := Vector2(left + i * 28.0 + 14.0, y)
			draw_circle(at, 10.5, Color(HudStyle.INK, 0.65 * alpha))
			if i < mode.scores[team]:
				draw_circle(at, 8.5, Color(tint, alpha))
			else:
				draw_arc(at, 8.5, 0.0, TAU, 24, Color(tint, 0.6 * alpha), 1.6, true)
		HudStyle.text(self, Vector2(middle + limit * 14.0 + 14.0, y + 8.0), str(mode.scores[team]), 24, Color(tint, alpha), HORIZONTAL_ALIGNMENT_LEFT, Type.number())
	if mode.best_fighter and mode.best_points > 0:
		var kills := "%d kill%s" % [mode.best_kills, "" if mode.best_kills == 1 else "s"]
		HudStyle.text(self, Vector2(middle, top + 142.0), "BEST THIS ROUND", 13, Color(HudStyle.AMBER, alpha), HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
		HudStyle.text(self, Vector2(middle, top + 166.0), "%s  \u00b7  %d points, %s" % [mode.best_fighter.display_name, mode.best_points, kills], 20,
				Color(name_colour(mode.best_fighter), alpha), HORIZONTAL_ALIGNMENT_CENTER)


func _next(mode: BombMode, middle: float) -> void:
	HudStyle.shade(self, Vector2(middle, 190.0), Vector2(340.0, 90.0), 0.55)
	HudStyle.text(self, Vector2(middle, 164.0), "ROUND %d" % mode.round_number, 16, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
	HudStyle.text(self, Vector2(middle, 210.0), mode.job_words(), 30, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.sign())
	HudStyle.text(self, Vector2(middle, size.y - 132.0), str(ceili(mode.countdown)), 54, HudStyle.GOLD, HORIZONTAL_ALIGNMENT_CENTER, Type.number())


func _watching(mode: BombMode, middle: float) -> void:
	var who := mode.viewed()
	HudStyle.text(self, Vector2(middle, size.y - 124.0), "You return next round", 16, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	HudStyle.text(self, Vector2(middle, size.y - 96.0), "WATCHING", 11, HudStyle.DIM, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
	HudStyle.text(self, Vector2(middle, size.y - 72.0), who.display_name, 24, Teams.OWN_COLOR, HORIZONTAL_ALIGNMENT_CENTER, Type.sign())
	var keys := [[InputSetup.key_name(&"fire"), "Next"], [InputSetup.key_name(&"interact"), "Skip to the end of the round"]]
	var wide := -24.0
	for pair: Array in keys:
		wide += HudStyle.key_width(pair[0], 13) + 8.0 + HudStyle.width(pair[1], 14) + 24.0
	var x := middle - wide * 0.5
	for pair: Array in keys:
		x += HudStyle.key_cap(self, Vector2(x, size.y - 40.0), pair[0], 13) + 8.0
		HudStyle.text(self, Vector2(x, size.y - 40.0), pair[1], 14, HudStyle.WHITE)
		x += HudStyle.width(pair[1], 14) + 24.0
