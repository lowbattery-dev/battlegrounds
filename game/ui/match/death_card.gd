extends "res://ui/match/match_widget.gd"
## While you are dead or a kill replay runs: who killed you and with what, how to come back or skip,
## and the replay's heading.

const GunMarks := preload("res://ui/match/gun_marks.gd")

var marks: GunMarks


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	if game.phase == Match.Phase.FINAL_CAM:
		_replay_head("LAST KILL OF THE ROUND" if game is BombMode and (game as BombMode).round_replay() else "FINAL KILL")
		_final_names()
		_prompt("Skip", size.y - 56.0, game.can_skip())
		return
	if game.phase != Match.Phase.PLAYING or not game.player.down or game.died_to == null:
		return
	# Watching a team mate, or the round played out: nothing left to say about your own death.
	if game is BombMode and not game.replay.playing and ((game as BombMode).viewed() != game.player or (game as BombMode).round_state == BombMode.Round.OVER):
		return
	if game.replay.playing:
		_replay_head("KILL CAM")
	_killer()
	_kit_offer()
	var wait := game.card(game.player).back_at - game.play_time
	if game.replay.playing:
		_prompt("Skip and respawn", size.y - 56.0, game.can_skip())
	elif wait > 0.0:
		HudStyle.text(self, Vector2(size.x * 0.5, size.y - 56.0), "Respawn in %d" % ceili(wait), 17, HudStyle.DIM, HORIZONTAL_ALIGNMENT_CENTER)


func _replay_head(words: String) -> void:
	for band: Array in [[0.0, 96.0, 1.0], [size.y, -150.0, 1.0]]:
		var near := Color(0.0, 0.0, 0.0, 0.72)
		var far := Color(0.0, 0.0, 0.0, 0.0)
		draw_polygon(PackedVector2Array([Vector2(0.0, band[0]), Vector2(size.x, band[0]), Vector2(size.x, band[0] + band[1]), Vector2(0.0, band[0] + band[1])]),
				PackedColorArray([near, near, far, far]))
	HudStyle.text(self, Vector2(size.x * 0.5, 54.0), words, 34, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.sign())


func _killer() -> void:
	var notice := game.died_to
	var middle := size.x * 0.5
	var y := size.y - 168.0
	if notice.killer == null or not is_instance_valid(notice.killer):
		HudStyle.text(self, Vector2(middle, y + 34.0), "You died", 30, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.sign())
		return
	HudStyle.shade(self, Vector2(middle, y + 24.0), Vector2(260.0, 70.0), 0.5)
	HudStyle.text(self, Vector2(middle, y), "KILLED BY", 13, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
	HudStyle.text(self, Vector2(middle, y + 34.0), notice.killer.display_name, 34, Teams.ENEMY_COLOR, HORIZONTAL_ALIGNMENT_CENTER, Type.sign())
	var words := "%s  \u00b7  %d m%s" % [notice.weapon_words(), roundi(notice.distance), "  \u00b7  headshot" if notice.headshot else ""]
	var mark := marks.of(notice)
	var wide := 0.0
	if mark:
		wide = minf(mark.get_width() * 26.0 / mark.get_height(), 84.0)
	var left := middle - (HudStyle.width(words, 16) + wide + 12.0) * 0.5
	if mark:
		var tall := wide * mark.get_height() / mark.get_width()
		draw_texture_rect(mark, Rect2(left, y + 55.0 - tall * 0.5, wide, tall), false, HudStyle.WHITE)
	HudStyle.text(self, Vector2(left + wide + 12.0, y + 61.0), words, 16, HudStyle.WHITE)


## One key to pick another kit for the next life, small and out of the replay's way.
func _kit_offer() -> void:
	var key := InputSetup.key_name(&"armoury")
	var words := "Change kit"
	var x := size.x - HudStyle.MARGIN - HudStyle.width(words, 15)
	var y := size.y - HudStyle.MARGIN - 8.0
	HudStyle.text(self, Vector2(x, y), words, 15, HudStyle.WHITE)
	HudStyle.key_cap(self, Vector2(x - 10.0 - HudStyle.key_width(key, 14), y), key, 14)


func _final_names() -> void:
	var notice := game.final_kill()
	if notice == null or not is_instance_valid(notice.killer) or not is_instance_valid(notice.victim):
		return
	var y := size.y - 100.0
	var middle := size.x * 0.5
	var joined := "  killed  "
	var killer := notice.killer.display_name
	var whole := HudStyle.width(killer + joined + notice.victim.display_name, 22)
	var x := middle - whole * 0.5
	for piece: Array in [[killer, name_colour(notice.killer)], [joined, HudStyle.DIM], [notice.victim.display_name, name_colour(notice.victim)]]:
		HudStyle.text(self, Vector2(x, y), piece[0], 22, piece[1])
		x += HudStyle.width(piece[0], 22)


func _prompt(words: String, y: float, ready: bool) -> void:
	if not ready:
		return
	var wide := HudStyle.key_width("F", 14) + 10.0 + HudStyle.width(words, 17)
	var x := size.x * 0.5 - wide * 0.5
	x += HudStyle.key_cap(self, Vector2(x, y), "F", 14) + 10.0
	HudStyle.text(self, Vector2(x, y), words, 17, HudStyle.WHITE)
