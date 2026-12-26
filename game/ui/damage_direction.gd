extends HudWidget
## A red arc around the centre that points at whoever hurt you, and follows as you turn.

const LIFE := 1.2
const RADIUS := 128.0
const THICK := 17.0
const HALF_ANGLE := 0.42
const STEPS := 18
const SAME_SOURCE := 2.0

## Each entry is the attacker's position and the time since the hit.
var _marks: Array[Dictionary] = []


func _ready() -> void:
	Events.player_hurt.connect(_on_hurt)


func bind(new_player: Player) -> void:
	super(new_player)
	_marks.clear()
	queue_redraw()


func _on_hurt(_amount: float, from: Vector3) -> void:
	for mark in _marks:
		if (mark.from as Vector3).distance_to(from) < SAME_SOURCE:
			mark.from = from
			mark.age = 0.0
			return
	_marks.append({"from": from, "age": 0.0})


func rehearse(_step: int) -> void:
	_on_hurt(1.0, player.global_position + Vector3.RIGHT * 5.0)


func end_rehearsal() -> void:
	_marks.clear()
	queue_redraw()


func _process(delta: float) -> void:
	if _marks.is_empty():
		return
	for mark in _marks:
		mark.age += delta
	_marks = _marks.filter(func(mark: Dictionary) -> bool: return mark.age < LIFE)
	queue_redraw()


## Angle on screen: 0 is straight ahead (up), growing to the right.
func _bearing(from: Vector3) -> float:
	var local := Basis(Vector3.UP, deg_to_rad(player.yaw)).inverse() * (from - player.global_position)
	return atan2(local.x, -local.z)


func _draw() -> void:
	if not has_player():
		return
	var centre := size * 0.5
	for mark in _marks:
		var alpha := 1.0 - smoothstep(0.45, 1.0, mark.age / LIFE)
		var kick := 14.0 * clampf(1.0 - mark.age / 0.12, 0.0, 1.0)
		_draw_arc(centre, _bearing(mark.from) - PI * 0.5, RADIUS + kick, alpha)


## A crescent, thick and solid in the middle and fading to points, sent as one mesh.
func _draw_arc(centre: Vector2, angle: float, radius: float, alpha: float) -> void:
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var outer := PackedVector2Array()
	for i in STEPS + 1:
		var across := float(i) / STEPS * 2.0 - 1.0
		var swell := 1.0 - across * across
		var direction := Vector2.from_angle(angle + across * HALF_ANGLE)
		var colour := Color(HudStyle.RED, alpha * sqrt(swell))
		outer.append(centre + direction * (radius + THICK * swell + 0.5))
		points.append_array([outer[i], centre + direction * (radius - 0.5)])
		colours.append_array([colour, colour])
		if i < STEPS:
			var at := i * 2
			indices.append_array([at, at + 2, at + 3, at, at + 3, at + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colours)
	draw_polyline(outer, Color(HudStyle.RED, alpha * 0.8), 1.5, true)
	# A pointer in the middle so the direction reads at a glance.
	var tip := Vector2.from_angle(angle)
	var side := tip.orthogonal() * 8.0
	draw_colored_polygon(PackedVector2Array([centre + tip * (radius + THICK + 11.0),
		centre + tip * (radius + THICK + 3.0) + side, centre + tip * (radius + THICK + 3.0) - side]), Color(HudStyle.RED, alpha))
