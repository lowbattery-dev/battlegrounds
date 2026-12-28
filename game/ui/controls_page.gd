extends Control
## The full list of keys, opened from the pause menu.

signal closed

const SECTIONS := [
	["MOVING", [["W A S D", "Move"], ["Shift", "Sprint"], ["Space", "Jump or climb"], ["C  Ctrl", "Crouch or slide"], ["Z", "Lie down or dive"]]],
	["FIGHTING", [["Left mouse", "Fire"], ["Right mouse", "Aim"], ["R", "Reload"], ["V  Wheel click", "Knife"], ["G", "Grenade: hold to cook"], ["4  5  6", "Call a killstreak"],
		["1  2  3  Wheel", "Swap weapon"], ["E", "Under the barrel"], ["Shift", "Hold breath in a scope"]]],
	["GAME", [["B", "Change kit"], ["F", "Hold to use things"], ["Tab", "Scoreboard"], ["T", "Reset the range"], ["Esc", "Pause"], ["F1", "Settings"], ["F3", "Frame rate"]]],
]
const COLUMN := 250.0
const ROW := 34.0

var _back: Button
var _page := Control.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_page.draw.connect(_draw_page)
	_page.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_page)
	_back = Button.new()
	_back.text = "BACK  (Esc)"
	_back.set_anchors_and_offsets_preset(Control.PRESET_BOTTOM_LEFT)
	_back.offset_left = 68.0
	_back.offset_right = 200.0
	_back.offset_top = -84.0
	_back.offset_bottom = -48.0
	_back.mouse_entered.connect(Sfx.play.bind(&"ui_move"))
	_back.pressed.connect(func() -> void:
		Sfx.play(&"ui_select")
		closed.emit())
	add_child(_back)


func grab() -> void:
	_back.grab_focus()


func _draw_page() -> void:
	var at := Vector2(80.0, roundf((size.y - 460.0) * 0.5) + 44.0)
	HudStyle.text(_page, at, "CONTROLS", 58, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_LEFT, Type.sign())
	var wide := minf((size.x - 160.0) / 3.0, COLUMN + 60.0)
	for column in SECTIONS.size():
		var from := at + Vector2(column * wide, 62.0)
		HudStyle.text(_page, from, SECTIONS[column][0], 14, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
		_page.draw_rect(Rect2(from + Vector2(0.0, 10.0), Vector2(wide - 34.0, 1.0)), Color(HudStyle.WHITE, 0.16))
		var rows: Array = SECTIONS[column][1]
		for i in rows.size():
			var base := from.y + 42.0 + i * ROW
			HudStyle.key_cap(_page, Vector2(from.x, base), rows[i][0], 12)
			HudStyle.text(_page, Vector2(from.x + 98.0, base), rows[i][1], 15, Color(HudStyle.WHITE, 0.92))
