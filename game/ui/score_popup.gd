extends HudWidget
## Yellow points just above and right of the centre. Quick kills add up into one number.

const LIFE := 1.3
const JOIN := 1.0
const FADE_FROM := 0.95
const OFFSET := Vector2(34.0, -34.0)
const RISE := 16.0

var _total := 0
var _reason := ""
var _age := 99.0


func _ready() -> void:
	Events.score_popup.connect(_on_points)


func _on_points(points: int, reason: String) -> void:
	_total = _total + points if _age < JOIN else points
	_reason = reason
	_age = 0.0
	queue_redraw()


func rehearse(_step: int) -> void:
	_on_points(100, "Headshot")


func end_rehearsal() -> void:
	_age = 99.0
	queue_redraw()


func _process(delta: float) -> void:
	if _age > LIFE:
		return
	_age += delta
	queue_redraw()


func _draw() -> void:
	if _age > LIFE:
		return
	var alpha := 1.0 - clampf((_age - FADE_FROM) / (LIFE - FADE_FROM), 0.0, 1.0)
	var pop := 1.0 + 0.3 * clampf(1.0 - _age / 0.1, 0.0, 1.0)
	var at := (size * 0.5 + OFFSET - Vector2(0.0, RISE * ease(_age / LIFE, 0.4))).round()
	var number := "%+d" % _total
	HudStyle.text(self, at, number, roundi(30 * pop), Color(HudStyle.YELLOW, alpha))
	if not _reason.is_empty():
		HudStyle.text(self, at + Vector2(2.0, 20.0), _reason.to_upper(), 14, Color(HudStyle.WHITE, alpha))
