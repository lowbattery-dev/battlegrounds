extends CanvasLayer
## Everything a story level writes on the screen: the briefing card, the objective with its marker and
## source, key lessons, the radio dial, the hand compass, a page to read, the countdown and the fades.

var mission: Mission
## Dark for a death or failure, and by script.
var fade: float = 0.0
var blackout: float = 0.0
var white: float = 0.0
var fail_words: String = ""
var compass: bool = false
## Bearings taken, in degrees.
var bearings: Array[float] = []

var _face := Face.new()
var _card: PackedStringArray = []
var _card_time: float = 0.0
var _page_title: String = ""
var _page_body: String = ""
var _page_time: float = 0.0


class Face extends Control:
	var screen: CanvasLayer

	func _init() -> void:
		mouse_filter = Control.MOUSE_FILTER_IGNORE
		# Draws on through a pause, so that it can get out of the menu's way.
		process_mode = Node.PROCESS_MODE_ALWAYS
		set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)

	func _process(_delta: float) -> void:
		queue_redraw()

	func _draw() -> void:
		screen.paint(self)


func _ready() -> void:
	layer = 4
	_face.screen = self
	add_child(_face)


func reset() -> void:
	compass = false
	bearings.clear()
	fail_words = ""
	white = 0.0
	blackout = 0.0
	_page_title = ""


## Show the briefing until the use or fire key, or a few seconds.
func brief(lines: PackedStringArray) -> void:
	if lines.is_empty():
		return
	_card = lines
	_card_time = 0.0
	mission.player.frozen = true
	while _card_time < 6.0 and not (_card_time > 0.6 and (mission.player.scripted or Input.is_action_pressed(&"interact") or Input.is_action_pressed(&"fire"))):
		await get_tree().physics_frame
		if get_tree().paused:
			continue
		_card_time += 1.0 / Engine.physics_ticks_per_second
		if mission.player.scripted and _card_time > 1.5:
			break
	_card = PackedStringArray()
	mission.player.frozen = false


func briefing_up() -> bool:
	return not _card.is_empty()


func open_page(heading: String, body: String) -> void:
	_page_title = heading
	_page_body = body
	_page_time = 0.0


func reading() -> bool:
	return _page_title != ""


func _physics_process(delta: float) -> void:
	if _page_title == "":
		return
	_page_time += delta
	if _page_time > 0.5 and mission.player.just_pressed(&"interact"):
		_page_title = ""


## Compass bearing from the player to a spot: 0 is north.
func heading_to(where: Vector3) -> float:
	var off := where - mission.player.global_position
	return fposmod(rad_to_deg(atan2(off.x, -off.z)), 360.0)


func paint(on: Control) -> void:
	if not is_instance_valid(mission.player) or get_tree().paused:
		return
	var size := on.size
	if white > 0.0:
		on.draw_rect(Rect2(Vector2.ZERO, size), Color(1.0, 0.98, 0.95, white))
	var dark := maxf(fade, blackout)
	if dark > 0.0:
		on.draw_rect(Rect2(Vector2.ZERO, size), Color(0.0, 0.0, 0.0, dark))
		if fail_words != "":
			HudStyle.text(on, size * 0.5, fail_words, 24, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.sign())
	if briefing_up():
		_paint_card(on)
		return
	_paint_objective(on)
	if mission.key_prompt != "":
		HudStyle.text(on, Vector2(size.x * 0.5, size.y * 0.66), mission.key_prompt, 19, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	if mission.stage.time_left() >= 0.0:
		var left := int(ceil(mission.stage.time_left()))
		var words := ("%s  %d:%02d" % [mission.stage.clock_label(), left / 60, left % 60]).strip_edges()
		HudStyle.text(on, Vector2(size.x * 0.5, 70.0), words, 34, HudStyle.RED if left <= 15 else HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.number())
	if mission.radio_channel > 0:
		_paint_radio(on, Vector2(size.x * 0.5, size.y * 0.5 + 74.0))
	if compass:
		_paint_compass(on, Vector2(size.x - 130.0, size.y - 230.0))
	if _page_title != "":
		_paint_page(on)


func _paint_card(on: Control) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color(0.015, 0.018, 0.022))
	var at := Vector2(110.0, on.size.y * 0.5 - _card.size() * 22.0)
	# Typed out, a letter at a time.
	var letters := int(_card_time * 45.0)
	for i in _card.size():
		var line := _card[i].left(maxi(letters, 0))
		letters -= _card[i].length()
		HudStyle.text(on, at + Vector2(0.0, i * 44.0), line, 30 if i == 0 else 22, HudStyle.AMBER if i == 0 else HudStyle.WHITE,
				HORIZONTAL_ALIGNMENT_LEFT, Type.sign() if i == 0 else Type.caps())


func _paint_objective(on: Control) -> void:
	if mission.objective_text == "":
		return
	HudStyle.text(on, Vector2(HudStyle.MARGIN, HudStyle.MARGIN + 18.0), mission.objective_text, 20, HudStyle.WHITE)
	var spot: Variant = mission.objective_at
	if spot == null:
		return
	if spot is Object:
		if not is_instance_valid(spot):
			return
		spot = (spot as Node3D).global_position
	var camera := on.get_viewport().get_camera_3d()
	if camera == null:
		return
	var world: Vector3 = spot + Vector3.UP * 1.2
	var scale_to := on.size / on.get_viewport().get_visible_rect().size
	var at := camera.unproject_position(world) * scale_to
	if camera.is_position_behind(world):
		at = Vector2(on.size.x - at.x, on.size.y)
	at = at.clamp(Vector2(60.0, 80.0), on.size - Vector2(60.0, 180.0))
	var diamond := PackedVector2Array([at + Vector2(0, -7), at + Vector2(7, 0), at + Vector2(0, 7), at + Vector2(-7, 0)])
	on.draw_colored_polygon(diamond, HudStyle.AMBER)
	var far := int(mission.player.global_position.distance_to(spot))
	HudStyle.text(on, at + Vector2(0.0, 24.0), "%d m" % far, 14, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.number())
	HudStyle.text(on, at + Vector2(0.0, 37.0), mission.source, 9, HudStyle.DIM, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())


func _paint_radio(on: Control, at: Vector2) -> void:
	on.draw_rect(Rect2(at - Vector2(80, 24), Vector2(160, 42)), Color(HudStyle.INK, 0.75))
	HudStyle.text(on, at + Vector2(-64, 5), "CHANNEL", 13, HudStyle.DIM, HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
	HudStyle.text(on, at + Vector2(60, 9), str(mission.radio_channel), 30, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_RIGHT, Type.number())


func _paint_compass(on: Control, centre: Vector2) -> void:
	var facing := fposmod(-mission.player.yaw, 360.0)
	on.draw_circle(centre, 62.0, Color(HudStyle.INK, 0.7))
	on.draw_arc(centre, 62.0, 0.0, TAU, 48, Color("b08d57"), 3.0, true)
	for i in 36:
		var angle := deg_to_rad(i * 10.0 - facing) - PI * 0.5
		var way := Vector2(cos(angle), sin(angle))
		on.draw_line(centre + way * (50.0 if i % 9 == 0 else 55.0), centre + way * 59.0, HudStyle.DIM, 1.0, true)
		if i % 9 == 0:
			HudStyle.text(on, centre + way * 39.0 + Vector2(0, 5), ["N", "E", "S", "W"][i / 9], 14, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	for taken in bearings:
		var angle := deg_to_rad(taken - facing) - PI * 0.5
		on.draw_line(centre, centre + Vector2(cos(angle), sin(angle)) * 58.0, HudStyle.AMBER, 1.5, true)
	on.draw_line(centre + Vector2(0, -74), centre + Vector2(0, -64), HudStyle.RED, 3.0)
	HudStyle.text(on, centre + Vector2(0, 90), "%03d" % (int(roundf(facing)) % 360), 20, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.number())


func _paint_page(on: Control) -> void:
	var sheet := Rect2(on.size.x * 0.5 - 270.0, 60.0, 540.0, on.size.y - 260.0)
	on.draw_rect(Rect2(Vector2.ZERO, on.size), Color(0, 0, 0, 0.55))
	on.draw_rect(sheet, Color("e4ddc8"))
	var ink := Color("26231c")
	on.draw_string(Type.caps(), sheet.position + Vector2(36, 50), _page_title, HORIZONTAL_ALIGNMENT_LEFT, sheet.size.x - 72, 19, ink)
	on.draw_multiline_string(Type.label(), sheet.position + Vector2(36, 100), _page_body, HORIZONTAL_ALIGNMENT_LEFT, sheet.size.x - 72, 19, 16, ink)
	HudStyle.text(on, Vector2(on.size.x * 0.5, sheet.end.y + 24.0), "%s  Put it down" % InputSetup.key_name(&"interact"), 15, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
