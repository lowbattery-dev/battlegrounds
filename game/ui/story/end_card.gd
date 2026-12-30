extends CanvasLayer
## After a mission is won: its name, the time, rounds fired and pages found, then back to the page "Story".

signal closed

var number: int = 1
## {seconds, shots, pages, of}.
var result := {}

var _face := Control.new()
var _button := Button.new()
var _age: float = 0.0


func _ready() -> void:
	layer = 20
	process_mode = Node.PROCESS_MODE_ALWAYS
	Input.mouse_mode = Input.MOUSE_MODE_VISIBLE
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.theme = preload("res://ui/menu_theme.gd").build()
	add_child(_face)
	_face.draw.connect(_draw_face)
	_button.text = "CONTINUE  (Enter)"
	_button.theme_type_variation = &"Take"
	_button.set_anchors_and_offsets_preset(Control.PRESET_CENTER_BOTTOM)
	_button.custom_minimum_size = Vector2(300.0, 54.0)
	_button.position = Vector2(-150.0, -130.0)
	_button.disabled = true
	_button.pressed.connect(closed.emit)
	_face.add_child(_button)


func _process(delta: float) -> void:
	# A moment to read it, so a held fire key does not skip it.
	_age += delta
	if _button.disabled and _age > 1.0:
		_button.disabled = false
		_button.grab_focus()
	_face.modulate.a = clampf(_age / 0.6, 0.0, 1.0)
	_face.queue_redraw()


func _draw_face() -> void:
	var size := _face.size
	_face.draw_rect(Rect2(Vector2.ZERO, size), Color(0.012, 0.015, 0.02))
	var middle := size.x * 0.5
	HudStyle.text(_face, Vector2(middle, 170.0), "MISSION %d COMPLETE" % number, 16, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
	HudStyle.text(_face, Vector2(middle, 232.0), str(Campaign.LEVELS[number - 1].title).to_upper(), 58, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.sign())
	_face.draw_rect(Rect2(middle - 160.0, 252.0, 320.0, 2.0), Color(HudStyle.AMBER, 0.8))
	var rows := [["TIME", "%d:%02d" % [int(result.get("seconds", 0)) / 60, int(result.get("seconds", 0)) % 60]],
			["SHOTS FIRED", str(result.get("shots", 0))],
			["PAGES FOUND", "%d of %d" % [result.get("pages", 0), result.get("of", 0)]]]
	for i in rows.size():
		var y := 320.0 + i * 46.0
		HudStyle.text(_face, Vector2(middle - 16.0, y), rows[i][0], 14, HudStyle.DIM, HORIZONTAL_ALIGNMENT_RIGHT, Type.caps())
		HudStyle.text(_face, Vector2(middle + 16.0, y + 3.0), rows[i][1], 30, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_LEFT, Type.number())
