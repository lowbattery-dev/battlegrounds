extends "res://ui/match/match_widget.gd"
## Top middle: in Zone, when the zone moves; in Bomb, the big clock or fuse, the rounds won, who is still
## alive on each side as small figures, and your part in the round.

const TOP := 46.0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game is ZoneMode:
		_zone(game as ZoneMode)


func _zone(mode: ZoneMode) -> void:
	if mode.phase != Match.Phase.PLAYING:
		return
	var middle := size.x * 0.5
	var soon := mode.coming >= 0
	var words := "ZONE MOVES IN" if soon else "ZONE %s" % mode.zone().title.to_upper()
	HudStyle.text(self, Vector2(middle, TOP - 16.0), words, 11, HudStyle.AMBER if soon else HudStyle.DIM, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
	HudStyle.text(self, Vector2(middle, TOP + 6.0), "0:%02d" % clampi(ceili(mode.moves_in), 0, 59), 20,
			HudStyle.AMBER if soon else HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.number())


