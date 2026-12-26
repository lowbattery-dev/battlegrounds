extends HudWidget
## Top left while on the range: a slim read-out of your shooting, with no box round it.
## Reads the node in the "range_stats" group. The minimap takes this corner in real matches.

const COLUMN := 136.0
const ROW := 19.0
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
	var rows := [["Shots", str(shots)],
		["Accuracy", "%d%%" % roundi(100.0 * _stats.hits / shots) if shots > 0 else "\u2013"],
		["Headshots", str(_stats.headshots)]]
	var kill_time: float = _stats.last_kill_time
	if kill_time > 0.0:
		rows.append(["Time to kill", "%.2f s" % kill_time])
	var course: float = _stats.course_time
	if course > 0.0 or _stats.course_running:
		rows.append(["Course", "%.1f s" % course])
	# Quieter until there is something to read.
	var alpha := 1.0 if shots > 0 or _stats.course_running else 0.7
	HudStyle.shade(self, at + Vector2(60.0, 40.0), Vector2(150.0, 90.0), 0.28 * alpha)
	HudStyle.text(self, at + Vector2(0.0, 8.0), "FIRING RANGE", 14, Color(HudStyle.WHITE, alpha), HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
	_draw_rule(at + Vector2(0.0, 15.0), alpha)
	for i in rows.size():
		var base := at.y + 34.0 + i * ROW
		var running: bool = rows[i][0] == "Course" and _stats.course_running
		HudStyle.text(self, Vector2(at.x, base), rows[i][0], 13, Color(HudStyle.DIM, alpha))
		HudStyle.text(self, Vector2(at.x + COLUMN, base), rows[i][1], 15,
			Color(HudStyle.AMBER if running else HudStyle.WHITE, alpha), HORIZONTAL_ALIGNMENT_RIGHT, Type.number())


## A hairline that fades out to the right.
func _draw_rule(from: Vector2, alpha: float) -> void:
	draw_polyline_colors(PackedVector2Array([from, from + Vector2(COLUMN * 0.5, 0.0), from + Vector2(COLUMN, 0.0)]),
		PackedColorArray([Color(HudStyle.WHITE, 0.6 * alpha), Color(HudStyle.WHITE, 0.35 * alpha), Color(HudStyle.WHITE, 0.0)]), 1.0)
