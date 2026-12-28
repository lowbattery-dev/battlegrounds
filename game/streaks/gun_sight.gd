class_name GunSight
extends CanvasLayer
## What the gunner in the door and the driver of the little car see over the picture: grain, a washed
## camera, frame lines, a reticle and the seconds left.

const INK := Color(0.82, 0.92, 0.86, 0.85)

var title := ""
## Seconds left, or below zero to show none.
var left := -1.0
## The car's sight is a small cross only.
var small := false
## Those the camera picks out: [screen place, whether an enemy].
var people := []

var _face := Control.new()


func _init() -> void:
	layer = 0


func _ready() -> void:
	var wash := ColorRect.new()
	wash.mouse_filter = Control.MOUSE_FILTER_IGNORE
	wash.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	var material := ShaderMaterial.new()
	material.shader = preload("res://streaks/sight.gdshader")
	wash.material = material
	add_child(wash)
	_face.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_face.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_face.draw.connect(_draw_face)
	add_child(_face)


func _process(_delta: float) -> void:
	_face.queue_redraw()


func _draw_face() -> void:
	var size := _face.size
	var middle := size * 0.5
	var inset := Vector2(48.0, 40.0)
	for corner: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)]:
		var at := inset + corner * (size - inset * 2.0)
		var toward := Vector2.ONE - corner * 2.0
		HudStyle.line(_face, at, at + Vector2(toward.x * 44.0, 0.0), INK, 2.0)
		HudStyle.line(_face, at, at + Vector2(0.0, toward.y * 44.0), INK, 2.0)
	for entry: Array in people:
		var at: Vector2 = entry[0]
		var colour: Color = Teams.ENEMY_COLOR if entry[1] else Teams.OWN_COLOR
		for corner: Vector2 in [Vector2(-1, -1), Vector2(1, -1), Vector2(1, 1), Vector2(-1, 1)]:
			var tip := at + corner * Vector2(9.0, 14.0)
			HudStyle.line(_face, tip, tip - Vector2(corner.x * 5.0, 0.0), colour, 1.4)
			HudStyle.line(_face, tip, tip - Vector2(0.0, corner.y * 5.0), colour, 1.4)
	var reach := 26.0 if small else 66.0
	for way: Vector2 in [Vector2.RIGHT, Vector2.LEFT, Vector2.UP, Vector2.DOWN]:
		HudStyle.line(_face, middle + way * (6.0 if small else 10.0), middle + way * reach, INK, 1.4)
	if not small:
		_face.draw_arc(middle, 40.0, 0.0, TAU, 48, Color(INK, 0.6), 1.3, true)
		for i in range(1, 4):
			HudStyle.line(_face, middle + Vector2(-7.0, i * 17.0), middle + Vector2(7.0, i * 17.0), Color(INK, 0.6), 1.0)
	HudStyle.text(_face, inset + Vector2(16.0, 30.0), title, 18, INK, HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
	if left >= 0.0:
		HudStyle.text(_face, Vector2(size.x - inset.x - 16.0, inset.y + 30.0), "%d" % ceili(left), 26, INK, HORIZONTAL_ALIGNMENT_RIGHT, Type.number())
