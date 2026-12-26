extends HudWidget
## Small, top right: frames per second now and the slowest frame of the last second.
## Shown when the show_fps setting is on (F3).

const WINDOW := 1.0
const REFRESH := 0.25

## Frame lengths in seconds, newest last.
var _frames: Array[float] = []
var _total := 0.0
var _wait := 0.0
var _last_usec := 0
var _line := ""


func _ready() -> void:
	Settings.changed.connect(_on_setting)
	_on_setting(&"show_fps")


func _on_setting(key: StringName) -> void:
	if key == &"show_fps":
		visible = Settings.on(&"show_fps")
		set_process(visible)
		_frames.clear()
		_total = 0.0
		_last_usec = 0


func _process(_delta: float) -> void:
	# The real clock, so a slowed or fixed-step game still reports honestly.
	var now := Time.get_ticks_usec()
	if _last_usec > 0:
		_frames.append((now - _last_usec) / 1000000.0)
		_total += _frames[-1]
	_last_usec = now
	while _total > WINDOW and _frames.size() > 1:
		_total -= _frames.pop_front()
	_wait -= 0.0 if _frames.is_empty() else _frames[-1]
	if _wait > 0.0 or _frames.is_empty():
		return
	_wait = REFRESH
	var line := "%d FPS   SLOWEST %.1f ms" % [roundi(_frames.size() / _total), _frames.max() * 1000.0]
	if line != _line:
		_line = line
		queue_redraw()


func _draw() -> void:
	HudStyle.text(self, Vector2(size.x - HudStyle.MARGIN, HudStyle.MARGIN - 8.0), _line, 12, Color(HudStyle.DIM, 0.85), HORIZONTAL_ALIGNMENT_RIGHT, Type.number())
