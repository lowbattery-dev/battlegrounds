extends "res://ui/match/match_widget.gd"
## The match's opening card and countdown, short notes, and the dark at the end.

const NOTE_SECONDS := 2.6
const GO_SECONDS := 1.0

var _note := ""
var _note_age: float = 99.0
var _go_age: float = 99.0


func watch(of: Match) -> void:
	super(of)
	game.told.connect(func(words: String) -> void:
		_note = words
		_note_age = 0.0)
	game.phase_changed.connect(func(phase: Match.Phase) -> void:
		if phase == Match.Phase.PLAYING:
			_go_age = 0.0)


func _process(delta: float) -> void:
	_note_age += delta
	_go_age += delta
	queue_redraw()


func _draw() -> void:
	var middle := size.x * 0.5
	# Bomb's later rounds open with their own card (round_card.gd).
	if game.phase == Match.Phase.COUNTDOWN and not (game is BombMode and (game as BombMode).round_number > 1):
		_intro(middle)
	if _go_age < GO_SECONDS and game.phase == Match.Phase.PLAYING:
		HudStyle.text(self, Vector2(middle, size.y * 0.3), "Go", 44, Color(HudStyle.WHITE, 1.0 - _go_age / GO_SECONDS), HORIZONTAL_ALIGNMENT_CENTER, Type.sign())
	if _note_age < NOTE_SECONDS:
		HudStyle.text(self, Vector2(middle, size.y * 0.24), _note, 18, Color(HudStyle.WHITE, clampf((NOTE_SECONDS - _note_age) * 2.0, 0.0, 1.0)), HORIZONTAL_ALIGNMENT_CENTER)
	if game.end_fade > 0.0:
		draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, game.end_fade))
	if game.phase == Match.Phase.ENDING:
		_verdict(middle)


func _intro(middle: float) -> void:
	# Under the big clock of the modes that have one.
	var top := 124.0 if game is ObjectiveMatch else 92.0
	HudStyle.shade(self, Vector2(middle, top + 40.0), Vector2(380.0, 130.0), 0.55)
	HudStyle.text(self, Vector2(middle, top), game.title().to_upper(), 16, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
	HudStyle.text(self, Vector2(middle, top + 54.0), game.map.title.to_upper(), 56, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.sign())
	var side: String = Teams.NAMES[own_team()]
	HudStyle.text(self, Vector2(middle, top + 86.0), "You fight for %s  \u00b7  %s" % [side, game.aim_words()], 17, HudStyle.DIM, HORIZONTAL_ALIGNMENT_CENTER)
	if game is ObjectiveMatch:
		HudStyle.text(self, Vector2(middle, top + 116.0), (game as ObjectiveMatch).job_words(), 20, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var left := ceili(game.countdown)
	var beat := 1.0 + 0.25 * clampf((game.countdown - left + 1.0 - 0.85) / 0.15, 0.0, 1.0)
	HudStyle.text(self, Vector2(middle, size.y - 196.0), "MATCH BEGINS IN", 14, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
	HudStyle.text(self, Vector2(middle, size.y - 132.0), str(left), roundi(60 * beat), HudStyle.GOLD, HORIZONTAL_ALIGNMENT_CENTER, Type.number())
	_kit_offer(middle, size.y - 92.0)


## The key to change kit, before the match begins.
func _kit_offer(middle: float, y: float) -> void:
	var key := InputSetup.key_name(&"armoury")
	var words := "Change kit  (%s)" % Loadout.current().title
	var x := middle - (HudStyle.key_width(key, 14) + 10.0 + HudStyle.width(words, 15)) * 0.5
	x += HudStyle.key_cap(self, Vector2(x, y), key, 14) + 10.0
	HudStyle.text(self, Vector2(x, y), words, 15, HudStyle.WHITE)


## Over the slowing world: how it came out.
func _verdict(middle: float) -> void:
	var words := "DRAW" if game.winner == Teams.NONE else ("VICTORY" if game.winner == own_team() else "DEFEAT")
	var tint := HudStyle.WHITE if game.winner == Teams.NONE else (HudStyle.GOLD if game.winner == own_team() else HudStyle.RED)
	HudStyle.shade(self, Vector2(middle, size.y * 0.4 - 24.0), Vector2(340.0, 100.0), 0.6)
	HudStyle.text(self, Vector2(middle, size.y * 0.4), words, 76, tint, HORIZONTAL_ALIGNMENT_CENTER, Type.sign())
