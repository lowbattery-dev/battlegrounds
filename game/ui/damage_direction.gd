extends HudWidget
## A soft red crescent round the centre that points at whoever hurt you, and follows as you turn.

const LIFE := 1.3
const RADIUS := 146.0
const HALF_ANGLE := 0.55
const STEPS := 24
const SAME_SOURCE := 2.0
## Across the crescent: distance from the middle of the arc, and how solid it is there.
const BANDS: Array[Vector2] = [Vector2(-11.0, 0.0), Vector2(-1.0, 0.92), Vector2(8.0, 0.66), Vector2(32.0, 0.0)]
const COLOUR := Color(0.82, 0.09, 0.04)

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
	for mark in _marks:
		var alpha := 1.0 - smoothstep(0.4, 1.0, mark.age / LIFE)
		var kick := 16.0 * clampf(1.0 - mark.age / 0.12, 0.0, 1.0)
		_draw_crescent(size * 0.5, _bearing(mark.from) - PI * 0.5, RADIUS + kick, alpha)


## Solid in the middle, fading to nothing at both ends and across, sent as one mesh.
func _draw_crescent(centre: Vector2, angle: float, radius: float, alpha: float) -> void:
	var points := PackedVector2Array()
	var colours := PackedColorArray()
	var indices := PackedInt32Array()
	var bands := BANDS.size()
	for i in STEPS + 1:
		var across := float(i) / STEPS * 2.0 - 1.0
		var swell := maxf(1.0 - across * across, 0.0)
		var direction := Vector2.from_angle(angle + across * HALF_ANGLE)
		for band in BANDS:
			points.append(centre + direction * (radius + band.x * (0.35 + 0.65 * swell)))
			colours.append(Color(COLOUR, alpha * band.y * pow(swell, 0.8)))
		if i < STEPS:
			for j in bands - 1:
				var at := i * bands + j
				indices.append_array([at, at + bands, at + bands + 1, at, at + bands + 1, at + 1])
	RenderingServer.canvas_item_add_triangle_array(get_canvas_item(), indices, points, colours)
