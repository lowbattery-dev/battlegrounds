class_name MapPicker
extends CanvasLayer
## The tablet's screen: the map from above, a crosshair moved with the mouse, and a mark for each click.
## Mortar Run takes three spots; Firewall takes one and then the way the strip runs.

signal picked(spots: PackedVector3Array, way: Vector3)
signal dropped

const TALL := 560.0
const SPOTS := 3
const STRIP := Vector2(25.0, 6.0)
const SPREAD := 8.0
const GREEN := Color(0.55, 0.95, 0.6)
const RED := Color(1.0, 0.33, 0.22)

var keeper: Streaks
var kind: StringName = &"mortar"
## Cursor on the ground, x and z.
var spot := Vector2.ZERO
var marks: PackedVector3Array = []

var _face := Control.new()


func _init(of: Streaks) -> void:
	keeper = of
	layer = 3
	visible = false
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	_face.draw.connect(_draw_face)
	add_child(_face)


func open(what: StringName) -> void:
	kind = what
	marks.clear()
	var at := keeper.game.player.global_position
	spot = Vector2(at.x, at.z)
	visible = true
	StreakSound.play(&"tablet_tap")


func shut() -> void:
	visible = false


## A click at the cursor.
func mark() -> void:
	var rect := keeper.game.map.plan_rect
	spot = spot.clamp(rect.position, rect.end)
	StreakSound.play(&"tablet_tap")
	if kind == &"firewall" and marks.size() == 1:
		var way := Vector3(spot.x - marks[0].x, 0.0, spot.y - marks[0].z)
		if way.length() < 0.5:
			way = -keeper.game.player.view().basis.z
			way.y = 0.0
		picked.emit(marks, way.normalized())
		return
	marks.append(Vector3(spot.x, 0.0, spot.y))
	if kind == &"mortar" and marks.size() == SPOTS:
		picked.emit(marks, Vector3.ZERO)


func _input(event: InputEvent) -> void:
	if not visible:
		return
	var motion := event as InputEventMouseMotion
	if motion:
		spot += motion.screen_relative * 0.06 * clampf(Settings.num(&"mouse_sensitivity"), 0.3, 3.0)
		var rect := keeper.game.map.plan_rect
		spot = spot.clamp(rect.position, rect.end)
		return
	if event.is_action_pressed(&"fire"):
		mark()
	elif event.is_action_pressed(&"aim"):
		dropped.emit()
	else:
		return
	get_viewport().set_input_as_handled()


func _process(_delta: float) -> void:
	if visible:
		# The pause screen lets the mouse go: put the tablet away.
		if Input.mouse_mode == Input.MOUSE_MODE_VISIBLE and not Settings.read_only:
			dropped.emit()
		_face.queue_redraw()


## Where a place on the ground sits on the screen.
func _on_screen(rect: Rect2, x: float, z: float) -> Vector2:
	var plan := keeper.game.map.plan_rect
	return rect.position + (Vector2(x, z) - plan.position) / plan.size * rect.size


func _draw_face() -> void:
	var map := keeper.game.map
	var screen := _face.size
	var size := Vector2(TALL * map.plan_rect.size.x / map.plan_rect.size.y, TALL)
	size *= minf(1.0, (screen.x - 200.0) / size.x)
	var rect := Rect2((screen - size) * 0.5, size)
	var scale := size.x / map.plan_rect.size.x
	_face.draw_rect(Rect2(Vector2.ZERO, screen), Color(0.0, 0.0, 0.0, 0.45))
	# The tablet's case: rubber round a dark bezel.
	var case := StyleBoxFlat.new()
	case.bg_color = Color(0.085, 0.092, 0.075)
	case.set_corner_radius_all(26)
	case.set_border_width_all(3)
	case.border_color = Color(0.03, 0.032, 0.028)
	case.shadow_size = 24
	case.shadow_color = Color(0.0, 0.0, 0.0, 0.5)
	_face.draw_style_box(case, rect.grow(34.0))
	for corner: Vector2 in [rect.position, Vector2(rect.end.x, rect.position.y), rect.end, Vector2(rect.position.x, rect.end.y)]:
		var out := (corner - rect.get_center()).sign() * 22.0
		_face.draw_circle(corner + out, 3.6, Color(0.2, 0.21, 0.2))
	_face.draw_rect(rect.grow(5.0), Color(0.01, 0.015, 0.012))
	if map.plan:
		_face.draw_texture_rect(map.plan, rect, false, Color(0.62, 0.78, 0.66))
	# Scan lines and a grid of ten metres.
	for i in int(size.y / 3.0):
		_face.draw_rect(Rect2(rect.position.x, rect.position.y + i * 3.0, size.x, 1.0), Color(0.0, 0.0, 0.0, 0.16))
	var step := 10.0 * scale
	for i in range(1, int(size.x / step) + 1):
		_face.draw_rect(Rect2(rect.position.x + i * step, rect.position.y, 1.0, size.y), Color(GREEN, 0.13))
	for i in range(1, int(size.y / step) + 1):
		_face.draw_rect(Rect2(rect.position.x, rect.position.y + i * step, size.x, 1.0), Color(GREEN, 0.13))
	_draw_people(rect)
	var cursor := _on_screen(rect, spot.x, spot.y)
	if kind == &"mortar":
		for i in marks.size():
			_ring(_on_screen(rect, marks[i].x, marks[i].z), SPREAD * scale, str(i + 1))
		_face.draw_arc(cursor, SPREAD * scale, 0.0, TAU, 48, Color(GREEN, 0.7), 1.5, true)
	elif marks.size() == 1:
		var from := _on_screen(rect, marks[0].x, marks[0].z)
		var way := (cursor - from).normalized() if cursor.distance_to(from) > 4.0 else Vector2.UP
		var along := way * STRIP.x * scale * 0.5
		var across := way.orthogonal() * STRIP.y * scale * 0.5
		var box := PackedVector2Array([from - along - across, from + along - across, from + along + across, from - along + across])
		_face.draw_colored_polygon(box, Color(RED, 0.22))
		box.append(box[0])
		_face.draw_polyline(box, RED, 1.6, true)
		_face.draw_colored_polygon(PackedVector2Array([from + along + way * 14.0, from + along + across * 1.4, from + along - across * 1.4]), RED)
	# The crosshair.
	_face.draw_line(Vector2(rect.position.x, cursor.y), Vector2(rect.end.x, cursor.y), Color(GREEN, 0.35), 1.0)
	_face.draw_line(Vector2(cursor.x, rect.position.y), Vector2(cursor.x, rect.end.y), Color(GREEN, 0.35), 1.0)
	_face.draw_arc(cursor, 9.0, 0.0, TAU, 24, GREEN, 1.8, true)
	var title := StreakList.title(kind).to_upper()
	var ask := "SPOT %d OF %d" % [marks.size() + 1, SPOTS] if kind == &"mortar" else ("PICK THE SPOT" if marks.is_empty() else "WHICH WAY")
	HudStyle.text(_face, Vector2(rect.position.x, rect.position.y - 14.0), "%s   %s" % [title, ask], 15, GREEN, HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
	HudStyle.text(_face, Vector2(screen.x * 0.5, rect.end.y + 62.0), "Left click  mark        Right click  put away", 14, HudStyle.DIM, HORIZONTAL_ALIGNMENT_CENTER)


func _draw_people(rect: Rect2) -> void:
	var game := keeper.game
	for who in game.fighters:
		if who.down:
			continue
		var at := _on_screen(rect, who.global_position.x, who.global_position.z)
		if who == game.player:
			_face.draw_circle(at, 4.6, HudStyle.GOLD)
		elif who.team == game.player.team:
			_face.draw_circle(at, 3.6, Teams.OWN_COLOR)
		else:
			var card := game.card(who)
			if game.play_time - card.heard_at < 3.0:
				_face.draw_circle(_on_screen(rect, card.heard_from.x, card.heard_from.z), 4.0, Teams.ENEMY_COLOR)


func _ring(at: Vector2, wide: float, label: String) -> void:
	_face.draw_circle(at, wide, Color(RED, 0.16))
	_face.draw_arc(at, wide, 0.0, TAU, 48, RED, 1.6, true)
	for turn: float in [PI * 0.25, -PI * 0.25]:
		var arm := Vector2.from_angle(turn) * 7.0
		_face.draw_line(at - arm, at + arm, RED, 2.4, true)
	HudStyle.text(_face, at + Vector2(10.0, -8.0), label, 14, RED, HORIZONTAL_ALIGNMENT_LEFT, Type.number())
