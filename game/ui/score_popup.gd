extends HudWidget
## Points just above the crosshair. They appear a tenth of a second after the kill, large, shrink to their
## own size at once, stay, and fade. Quick kills add up into one number.

const DELAY := 0.1
## Seconds after they appear: held large, at normal size, starting to fade, gone.
const BIG_FOR := 0.08
const SMALL_BY := 0.2
const FADE_FROM := 1.2
const LIFE := 1.7
const JOIN := 1.2
const SIZE := 27
const LARGE := 1.36
## From the centre of the screen to the baseline of the number.
const ABOVE := 46.0

var _total := 0
var _reason := ""
## Seconds since the number appeared; below zero it is still on its way.
var _age := 99.0


func _ready() -> void:
	Events.score_popup.connect(_on_points)


func _on_points(points: int, reason: String) -> void:
	var still_up := _age < JOIN
	_total = _total + points if still_up else points
	_reason = reason
	# One already on the screen jumps again at once.
	_age = 0.0 if still_up and _age >= 0.0 else -DELAY
	queue_redraw()


func rehearse(_step: int) -> void:
	_on_points(100, "Headshot")
	_age = 0.0


func end_rehearsal() -> void:
	_age = 99.0
	queue_redraw()


func _process(delta: float) -> void:
	if _age > LIFE:
		return
	_age += delta
	queue_redraw()


func _draw() -> void:
	if _age < 0.0 or _age > LIFE:
		return
	var alpha := 1.0 - clampf((_age - FADE_FROM) / (LIFE - FADE_FROM), 0.0, 1.0)
	var grown := lerpf(LARGE, 1.0, smoothstep(BIG_FOR, SMALL_BY, _age))
	# A large number grows about its own middle, so it does not jump when it shrinks.
	var at := Vector2(size.x * 0.5, size.y * 0.5 - ABOVE + (grown - 1.0) * SIZE * 0.35)
	HudStyle.text(self, at, "%+d" % _total, roundi(SIZE * grown), Color(HudStyle.GOLD, alpha),
		HORIZONTAL_ALIGNMENT_CENTER, Type.number())
	if not _reason.is_empty():
		HudStyle.text(self, Vector2(size.x * 0.5, size.y * 0.5 - ABOVE - SIZE * grown * 0.82), _reason.to_upper(), 13,
			Color(HudStyle.WHITE, alpha * 0.9), HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
