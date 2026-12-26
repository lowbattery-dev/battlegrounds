class_name LoadingCover
extends CanvasLayer
## Covers the screen while the game starts, and plays one of every effect behind itself.
## The graphics driver prepares each thing the first time it is drawn. Left alone, that
## freezes the game on the first shot, so it is done here where nobody can see it.

const FADE := 0.35
## One frame to draw each thing and one for the driver to catch up.
const FRAMES := 2

## Once per launch is enough: restarting the range skips it.
static var _rehearsed := false

var _shade := ColorRect.new()


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_shade.color = Color("0d1013")
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	var words := VBoxContainer.new()
	words.set_anchors_and_offsets_preset(Control.PRESET_CENTER)
	words.grow_horizontal = Control.GROW_DIRECTION_BOTH
	words.grow_vertical = Control.GROW_DIRECTION_BOTH
	words.add_theme_constant_override(&"separation", 10)
	_shade.add_child(words)
	words.add_child(_line("BATTLEGROUNDS", 44, HudStyle.WHITE))
	words.add_child(_line("Loading", 16, HudStyle.DIM))


func _line(text: String, size: int, colour: Color) -> Label:
	var label := Label.new()
	label.text = text
	label.horizontal_alignment = HORIZONTAL_ALIGNMENT_CENTER
	label.add_theme_font_override(&"font", HudStyle.font())
	label.add_theme_font_size_override(&"font_size", size)
	label.add_theme_color_override(&"font_color", colour)
	return label


## Look in every direction and set everything off at once, silently.
func rehearse(player: Player, hud: Node) -> void:
	if _rehearsed:
		return
	_rehearsed = true
	var master := AudioServer.get_bus_index(&"Master")
	var was_mute := AudioServer.is_bus_mute(master)
	AudioServer.set_bus_mute(master, true)
	player.frozen = true
	var facing := player.yaw
	await _frames()
	Fx.rehearse(player.camera, false)
	for step in 4:
		player.yaw = facing + 90.0 * step
		await _frames()
		player.viewmodel.rehearse()
		Fx.rehearse(player.camera, true)
		hud.rehearse(step)
		await _frames()
		# Lights out again before the next direction, to see that in plain light first.
		Fx.clear()
	player.yaw = facing
	hud.end_rehearsal()
	player.frozen = false
	AudioServer.set_bus_mute(master, was_mute)


func _frames() -> void:
	for i in FRAMES:
		await RenderingServer.frame_post_draw


## Fade away and go.
func lift() -> void:
	var tween := create_tween()
	tween.tween_property(_shade, ^"modulate:a", 0.0, FADE)
	tween.tween_callback(queue_free)
