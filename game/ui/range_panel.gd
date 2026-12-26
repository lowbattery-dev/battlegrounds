extends HudWidget
## Top left while on the range: your shooting figures and the keys you need.
## Reads the node in the "range_stats" group. The minimap takes this corner in real matches.

const WIDTH := 258.0
const KEYS_HEIGHT := 52.0
const ROW := 20.0
const LOOK_AGAIN := 0.5
const TICK := 0.1

var _stats: Node
var _wait := 0.0


func _process(delta: float) -> void:
	_wait -= delta
	if _wait > 0.0:
		return
	if is_instance_valid(_stats):
		_wait = TICK
		# The course clock runs without announcing each change.
		if _stats.course_running:
			queue_redraw()
		return
	_wait = LOOK_AGAIN
	var found := get_tree().get_first_node_in_group(&"range_stats")
	if found != _stats or (found == null and _stats != null):
		_stats = found
		if _stats:
			_stats.changed.connect(queue_redraw)
		queue_redraw()


func _draw() -> void:
	if not is_instance_valid(_stats):
		return
	var at := Vector2.ONE * HudStyle.MARGIN
	var shots: int = _stats.shots
	var accuracy := "%d%%" % roundi(100.0 * _stats.hits / shots) if shots > 0 else "--"
	var kill_time: float = _stats.last_kill_time
	var course: float = _stats.course_time
	var rows := [
		["SHOTS", str(shots)],
		["ACCURACY", accuracy],
		["HEADSHOTS", str(_stats.headshots)],
		["TIME TO KILL", "%.2f s" % kill_time if kill_time > 0.0 else "--"],
		["COURSE", "%.1f s" % course if course > 0.0 or _stats.course_running else "--"],
	]
	var height := 36.0 + rows.size() * ROW + KEYS_HEIGHT
	draw_rect(Rect2(at, Vector2(WIDTH, height)), Color(HudStyle.PANEL, 0.82))
	draw_rect(Rect2(at, Vector2(3.0, height)), HudStyle.ORANGE)
	HudStyle.text(self, at + Vector2(14.0, 20.0), "FIRING RANGE", 14, HudStyle.WHITE)
	draw_rect(Rect2(at + Vector2(14.0, 27.0), Vector2(WIDTH - 26.0, 1.0)), Color(HudStyle.WHITE, 0.25))
	for i in rows.size():
		var line := at.y + 45.0 + i * ROW
		var running: bool = i == rows.size() - 1 and _stats.course_running
		HudStyle.text(self, Vector2(at.x + 14.0, line), rows[i][0], 12, HudStyle.DIM)
		HudStyle.text(self, Vector2(at.x + WIDTH - 12.0, line), rows[i][1], 15,
			HudStyle.YELLOW if running else HudStyle.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	_draw_keys(Vector2(at.x + 14.0, at.y + height - 33.0), [["B", "armoury"], ["T", "reset"]])
	_draw_keys(Vector2(at.x + 14.0, at.y + height - 11.0), [["F1", "tuning"], ["Esc", "menu"]])


func _draw_keys(from: Vector2, pairs: Array) -> void:
	var x := from.x
	for pair: Array in pairs:
		x += HudStyle.key_cap(self, Vector2(x, from.y), pair[0], 11) + 6.0
		HudStyle.text(self, Vector2(x, from.y), pair[1], 12, HudStyle.WHITE)
		x += HudStyle.width(pair[1], 12) + 14.0
