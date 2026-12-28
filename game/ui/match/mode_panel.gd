extends "res://ui/match/match_widget.gd"
## Top middle: in Zone, when the zone moves; in Bomb, the big clock or fuse, the rounds won, who is still
## alive on each side as small figures, and your part in the round.

const TOP := 46.0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game is ZoneMode:
		_zone(game as ZoneMode)
	elif game is BombMode:
		_bomb(game as BombMode)


func _zone(mode: ZoneMode) -> void:
	if mode.phase != Match.Phase.PLAYING:
		return
	var middle := size.x * 0.5
	var soon := mode.coming >= 0
	var words := "ZONE MOVES IN" if soon else "ZONE %s" % mode.zone().title.to_upper()
	HudStyle.text(self, Vector2(middle, TOP - 16.0), words, 11, HudStyle.AMBER if soon else HudStyle.DIM, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
	HudStyle.text(self, Vector2(middle, TOP + 6.0), "0:%02d" % clampi(ceili(mode.moves_in), 0, 59), 20,
			HudStyle.AMBER if soon else HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.number())


func _bomb(mode: BombMode) -> void:
	if mode.phase == Match.Phase.ENDING or mode.cinematic():
		return
	var middle := size.x * 0.5
	var seconds := ceili(mode.time_left())
	var urgent := mode.charge.planted or seconds <= 20
	var clock := "%d:%02d" % [seconds / 60, seconds % 60]
	var tint := HudStyle.RED if urgent else HudStyle.WHITE
	if mode.charge.planted:
		tint = HudStyle.RED.lerp(HudStyle.WHITE, mode.charge.lamp * 0.5)
	HudStyle.shade(self, Vector2(middle, TOP), Vector2(190.0, 46.0), 0.4)
	HudStyle.text(self, Vector2(middle, TOP + 10.0), clock, 32, tint, HORIZONTAL_ALIGNMENT_CENTER, Type.number())
	var own := own_team()
	var them := Teams.other(own)
	HudStyle.text(self, Vector2(middle - 62.0, TOP + 8.0), str(mode.scores[own]), 24, Teams.OWN_COLOR, HORIZONTAL_ALIGNMENT_RIGHT, Type.number())
	HudStyle.text(self, Vector2(middle + 62.0, TOP + 8.0), str(mode.scores[them]), 24, Teams.ENEMY_COLOR, HORIZONTAL_ALIGNMENT_LEFT, Type.number())
	_figures(mode, own, middle - 92.0, -1.0, Teams.OWN_COLOR)
	_figures(mode, them, middle + 92.0, 1.0, Teams.ENEMY_COLOR)
	var part := "ATTACK" if mode.attackers == own else "DEFEND"
	var round_words := "ROUND %d  \u00b7  %s  \u00b7  FIRST TO %d" % [mode.round_number, part, mode.setup.score_limit()]
	HudStyle.text(self, Vector2(middle, TOP + 31.0), round_words, 12, HudStyle.DIM, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
	if mode.charge.carrier == mode.player and not mode.player.down and mode.player.using == null:
		HudStyle.text(self, Vector2(middle, size.y - 92.0), "YOU CARRY THE CHARGE", 12, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())


## One small standing figure for each of a side, dim once they are down.
func _figures(mode: BombMode, team: int, from: float, way: float, tint: Color) -> void:
	var i := 0
	for who in mode.fighters:
		if who.team != team:
			continue
		var x := from + way * i * 12.0
		var colour := Color(tint, 0.18) if who.down else tint
		draw_circle(Vector2(x, TOP - 8.0), 3.0, colour)
		draw_colored_polygon(PackedVector2Array([Vector2(x - 4.0, TOP - 4.0), Vector2(x + 4.0, TOP - 4.0),
				Vector2(x + 3.0, TOP + 5.0), Vector2(x + 1.0, TOP + 5.0), Vector2(x, TOP + 1.0), Vector2(x - 1.0, TOP + 5.0), Vector2(x - 3.0, TOP + 5.0)]), colour)
		if who == mode.charge.carrier and team == own_team():
			draw_rect(Rect2(x - 3.0, TOP + 8.0, 6.0, 3.0), HudStyle.AMBER)
		i += 1
