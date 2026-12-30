class_name LoadingCover
extends CanvasLayer
## Covers the screen while the game starts, with the title, a thin progress line and one tip,
## and plays one of every effect behind itself. The graphics driver prepares each thing the
## first time it is drawn. Left alone, that freezes the game on the first shot, so it is done
## here where nobody can see it.

const FADE := 0.35
## One frame to draw each thing and one for the driver to catch up.
const FRAMES := 2
## How many times rehearse() waits, to fill the line evenly.
const STEPS := 9.0
const BACKDROP := preload("res://ui/backdrop.gdshader")
const WORN := preload("res://ui/worn.gdshader")
const TIPS: Array[String] = [
	"Aim before you fire. It is far more accurate.",
	"Reload behind cover, not in the open.",
	"Shots go through thin wood. Cover is not always safe.",
	"Hold Shift through a scope to steady your aim.",
	"A grenade can be held a moment before you throw it.",
	"Short bursts climb less than a long spray.",
	"Crouch or lie down to shoot steadier and hide better.",
	"A pistol is quicker to draw than a rifle is to reload.",
	"Every gun can be tried on the firing range.",
]

## Once per launch is enough on the range: restarting it skips this. A match is rehearsed every time.
static var _rehearsed := false

## Where we are going, in capitals.
var place: String = "FIRING RANGE"

var _shade := Control.new()
var _back := ShaderMaterial.new()
var _title := Control.new()
var _words := Control.new()
var _progress := 0.08
var _tip: String


func _ready() -> void:
	layer = 100
	process_mode = Node.PROCESS_MODE_ALWAYS
	_tip = TIPS[randi() % TIPS.size()]
	_shade.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	add_child(_shade)
	var wall := ColorRect.new()
	_back.shader = BACKDROP
	_back.set_shader_parameter(&"spot", Vector2(0.5, 0.4))
	_back.set_shader_parameter(&"floor_at", 1.2)
	wall.material = _back
	wall.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_shade.add_child(wall)
	var worn := ShaderMaterial.new()
	worn.shader = WORN
	_title.material = worn
	_title.draw.connect(_draw_title)
	_words.draw.connect(_draw_words)
	for part: Control in [_title, _words]:
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		_shade.add_child(part)
	_shade.resized.connect(_on_resized)
	_on_resized()


func _on_resized() -> void:
	_back.set_shader_parameter(&"aspect", _shade.size.x / maxf(_shade.size.y, 1.0))


func _draw_title() -> void:
	var middle := (_title.size * Vector2(0.5, 0.45)).round()
	var font := _spread(Type.sign(), 9)
	# Letter spacing trails the last letter too, so shift by half of it.
	var wide := font.get_string_size("BATTLEGROUNDS", HORIZONTAL_ALIGNMENT_LEFT, -1, 108).x - 9.0
	var from := middle + Vector2(-wide * 0.5, 30.0)
	_title.draw_string(font, from + Vector2(0.0, 4.0), "BATTLEGROUNDS", HORIZONTAL_ALIGNMENT_LEFT, -1, 108, Color(0.0, 0.0, 0.0, 0.55))
	_title.draw_string(font, from, "BATTLEGROUNDS", HORIZONTAL_ALIGNMENT_LEFT, -1, 108, Color(0.88, 0.88, 0.84))


func _draw_words() -> void:
	var middle := (_words.size * Vector2(0.5, 0.45)).round()
	var above := middle + Vector2(0.0, -76.0)
	HudStyle.text(_words, above, place, 15, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_CENTER, _spread(Type.caps(), 6))
	for side: float in [-1.0, 1.0]:
		var near := above + Vector2(side * (HudStyle.width(place, 15, _spread(Type.caps(), 6)) * 0.5 + 34.0), -5.0)
		_words.draw_polyline_colors(PackedVector2Array([near, near + Vector2(side * 130.0, 0.0)]),
			PackedColorArray([Color(HudStyle.WHITE, 0.4), Color(HudStyle.WHITE, 0.0)]), 1.0)
	var left := middle.x - 180.0
	var y := middle.y + 72.0
	_words.draw_rect(Rect2(left, y, 360.0, 2.0), Color(HudStyle.WHITE, 0.14))
	_words.draw_rect(Rect2(left, y, 360.0 * _progress, 2.0), Color(HudStyle.WHITE, 0.85))
	HudStyle.text(_words, Vector2(middle.x, y + 24.0), "Loading", 13, Color(HudStyle.DIM, 0.75), HORIZONTAL_ALIGNMENT_CENTER)
	var foot := _words.size.y - 56.0
	HudStyle.text(_words, Vector2(middle.x, foot), _tip, 17, Color(HudStyle.DIM, 0.95), HORIZONTAL_ALIGNMENT_CENTER)


func _spread(base: Font, spacing: int) -> Font:
	var cut := FontVariation.new()
	cut.base_font = base
	cut.spacing_glyph = spacing
	return cut


## Look in every direction and set everything off at once, silently.
func rehearse(player: Player, hud: Node, game: Match = null) -> void:
	if _rehearsed and game == null:
		return
	_rehearsed = true
	var master := AudioServer.get_bus_index(&"Master")
	var was_mute := AudioServer.is_bus_mute(master)
	AudioServer.set_bus_mute(master, true)
	player.frozen = true
	var facing := player.yaw
	await _frames()
	Fx.rehearse(player.camera, false)
	# The scrape of a slide is made in code, 40 to 60 ms a ground: make it now, not at the first slide.
	for ground: StringName in SlideSound.GROUNDS:
		SlideSound.stream(ground)
	Gear.warm()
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
	if game:
		var others := MatchRehearsal.new(game)
		game.add_child(others)
		await others.run(player.camera)
		others.queue_free()
		Fx.clear()
	hud.end_rehearsal()
	player.frozen = false
	AudioServer.set_bus_mute(master, was_mute)


func _frames() -> void:
	for i in FRAMES:
		await RenderingServer.frame_post_draw
	_progress = minf(_progress + (1.0 - 0.08) / STEPS, 1.0)
	_words.queue_redraw()


## Fade away and go.
func lift() -> void:
	var tween := create_tween()
	tween.tween_property(_shade, ^"modulate:a", 0.0, FADE)
	tween.tween_callback(queue_free)
