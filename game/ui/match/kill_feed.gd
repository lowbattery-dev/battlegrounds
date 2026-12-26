extends "res://ui/match/match_widget.gd"
## Above the score: who killed whom and with what, newest at the bottom.

const GunMarks := preload("res://ui/match/gun_marks.gd")
const MOST := 5
const STAY := 6.0
const FADE := 0.8
const ROW := 23.0
const TEXT := 15
## Clear of the score panel.
const LIFT := 128.0

var marks: GunMarks
## Each line is [notice, age].
var _lines: Array = []


func watch(of: Match) -> void:
	super(of)
	game.killed.connect(_on_killed)


func _on_killed(notice: KillNotice) -> void:
	_lines.append([notice, 0.0])
	if _lines.size() > MOST:
		_lines.pop_front()
	queue_redraw()


func _process(delta: float) -> void:
	if _lines.is_empty():
		return
	for line: Array in _lines:
		line[1] += delta
	while not _lines.is_empty() and _lines[0][1] > STAY:
		_lines.pop_front()
	queue_redraw()


func _draw() -> void:
	var y := size.y - HudStyle.MARGIN - LIFT
	for i in range(_lines.size() - 1, -1, -1):
		_line(_lines[i][0], Vector2(HudStyle.MARGIN, y), 1.0 - clampf((_lines[i][1] - STAY + FADE) / FADE, 0.0, 1.0))
		y -= ROW


func _line(notice: KillNotice, at: Vector2, alpha: float) -> void:
	if not is_instance_valid(notice.victim):
		return
	var x := at.x
	var mine := notice.killer == game.player or notice.victim == game.player
	if mine:
		HudStyle.shade(self, Vector2(x + 110.0, at.y - 5.0), Vector2(190.0, 16.0), 0.5 * alpha)
	if is_instance_valid(notice.killer):
		x = _name(notice.killer, Vector2(x, at.y), alpha) + 9.0
	var mark := marks.of(notice)
	if mark:
		var tall := 18.0 if notice.how != &"gun" else 17.0
		var wide := minf(mark.get_width() * tall / mark.get_height(), 56.0)
		tall = wide * mark.get_height() / mark.get_width()
		var rect := Rect2(x, at.y - 5.0 - tall * 0.5, wide, tall)
		draw_texture_rect(mark, Rect2(rect.position + Vector2(0.8, 1.4), rect.size), false, Color(0.0, 0.0, 0.0, 0.6 * alpha))
		draw_texture_rect(mark, rect, false, Color(HudStyle.WHITE, alpha))
		x += wide + 8.0
	else:
		var words := notice.weapon_words()
		HudStyle.text(self, Vector2(x, at.y), words, 12, Color(HudStyle.DIM, alpha))
		x += HudStyle.width(words, 12) + 8.0
	if notice.headshot:
		_head_mark(Vector2(x + 6.0, at.y - 5.0), alpha)
		x += 20.0
	_name(notice.victim, Vector2(x, at.y), alpha)


func _name(who: Fighter, at: Vector2, alpha: float) -> float:
	HudStyle.text(self, at, who.display_name, TEXT, Color(name_colour(who), alpha))
	return at.x + HudStyle.width(who.display_name, TEXT)


## A head in a ring: it was a headshot.
func _head_mark(at: Vector2, alpha: float) -> void:
	var tint := Color(HudStyle.WHITE, alpha)
	draw_circle(at + Vector2(0.0, 1.0), 7.5, Color(HudStyle.INK, 0.45 * alpha))
	draw_arc(at, 7.0, 0.0, TAU, 20, tint, 1.4, true)
	draw_circle(at + Vector2(0.0, -1.0), 2.8, tint)
	draw_rect(Rect2(at.x - 3.6, at.y + 2.6, 7.2, 2.4), tint)
