extends HudWidget
## "Hold F to plant the bomb", and the line filling while it is being done.

const BELOW := 132.0
const LINE_WIDTH := 190.0

var _words := ""
var _progress := -1.0


func _process(_delta: float) -> void:
	var words := ""
	var progress := -1.0
	if has_player() and not player.down:
		if player.using:
			words = player.using.doing if player.using.doing != "" else player.using.words
			progress = player.using.progress
		elif player.usable:
			words = player.usable.words
	if words != _words or progress != _progress:
		_words = words
		_progress = progress
		queue_redraw()


func rehearse(step: int) -> void:
	_words = "use this"
	_progress = 0.5 if step == 1 else -1.0
	queue_redraw()


func end_rehearsal() -> void:
	_words = ""
	_progress = -1.0
	queue_redraw()


func _draw() -> void:
	if _words == "":
		return
	var at := (size * 0.5 + Vector2(0.0, BELOW)).round()
	if _progress >= 0.0:
		HudStyle.text(self, at, _words.substr(0, 1).to_upper() + _words.substr(1), 17, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
		var left := at.x - LINE_WIDTH * 0.5
		HudStyle.bar(self, Rect2(left, at.y + 10.0, LINE_WIDTH, 4.0), Color(HudStyle.WHITE, 0.22))
		draw_rect(Rect2(left, at.y + 10.0, LINE_WIDTH * _progress, 4.0), HudStyle.AMBER)
		return
	var key := InputSetup.key_name(&"interact")
	var key_wide := HudStyle.key_width(key, 13)
	var hold := HudStyle.width("Hold", 17)
	var rest := "to " + _words
	var left := roundf(at.x - (hold + key_wide + 16.0 + HudStyle.width(rest, 17)) * 0.5)
	HudStyle.text(self, Vector2(left, at.y), "Hold", 17, HudStyle.WHITE)
	HudStyle.key_cap(self, Vector2(left + hold + 8.0, at.y - 1.0), key, 13, 1.0)
	HudStyle.text(self, Vector2(left + hold + key_wide + 16.0, at.y), rest, 17, HudStyle.WHITE)
