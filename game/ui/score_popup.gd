extends HudWidget
## Points just above and right of the centre. Quick kills add up into one number.

const LIFE := 1.4
const JOIN := 1.0
const FADE_FROM := 1.05
const OFFSET := Vector2(30.0, -30.0)
const RISE := 12.0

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
	var pop := 1.0 + 0.35 * clampf(1.0 - _age / 0.09, 0.0, 1.0)
	var at := size * 0.5 + OFFSET - Vector2(0.0, RISE * ease(_age / LIFE, 0.4))
	HudStyle.text(self, at, "%+d" % _total, roundi(29 * pop), Color(HudStyle.GOLD, alpha),
		HORIZONTAL_ALIGNMENT_LEFT, Type.number())
	if not _reason.is_empty():
		HudStyle.text(self, at + Vector2(1.0, 19.0), _reason.to_upper(), 14, Color(HudStyle.WHITE, alpha * 0.9),
			HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
