extends Node3D
## Pell's signal set on the control desk: a steel case with a round tube that shows the coast, three
## ships where they really are (dim) and where the chain says they are (bright), and the signal figure.

const Make := preload("res://story/levels/level3/make.gd")
const SIZE := Vector2i(384, 288)
const SHIPS := [Vector2(116, 118), Vector2(214, 86), Vector2(262, 176)]
## Where the lie puts each one.
const LIES := [Vector2(34, -20), Vector2(-26, 24), Vector2(30, 30)]
const GREEN := Color(0.42, 1.0, 0.62)
const DIM := Color(0.2, 0.55, 0.36)
const AMBER := Color(1.0, 0.72, 0.25)

## 0 to 100.
var percent: int = 0:
	set(value):
		if value != percent:
			percent = value
			_redraw()
## How wrong each mark is shown: 0 home, 1 fully led astray.
var errors: Array[float] = [1.0, 1.0, 1.0]
## The cable is out: the tube says so.
var lost: bool = false:
	set(value):
		if value != lost:
			lost = value
			_redraw()

var _view := SubViewport.new()
var _face := Face.new()
## Where each mark is heading, and how fast.
var _wanted: Array[float] = [1.0, 1.0, 1.0]
var _rate: float = 0.5


class Face extends Control:
	var tube: Node3D

	func _draw() -> void:
		tube.paint(self)


func build(walls: ShaderMaterial) -> void:
	_view.size = SIZE
	_view.disable_3d = true
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE
	add_child(_view)
	_face.tube = self
	_face.size = SIZE
	_view.add_child(_face)
	# The case, its hood, two knobs and a row of switches.
	var kit := Make.kit(self)
	kit.surf = MapSurf.PAINT_CHIPPED
	var paint := Color(0.2, 0.25, 0.23)
	kit.box(Vector3(0, 0.23, 0.04), Vector3(0.62, 0.46, 0.34), paint, &"", 0.0, 0.025, MapKit.Kind.METAL)
	for side: float in [-1.0, 1.0]:
		kit.box(Vector3(side * 0.215, 0.27, -0.16), Vector3(0.035, 0.31, 0.07), paint.darkened(0.3), &"", 0.0, 0.008, MapKit.Kind.METAL)
	for y: float in [0.115, 0.425]:
		kit.box(Vector3(0, y, -0.16), Vector3(0.47, 0.035, 0.07), paint.darkened(0.3), &"", 0.0, 0.008, MapKit.Kind.METAL)
	kit.surf = MapSurf.STEEL
	for i in 6:
		kit.box(Vector3(-0.2 + i * 0.05, 0.055, -0.14), Vector3(0.014, 0.04, 0.03), Color(0.55, 0.57, 0.58), &"", 0.0, 0.0, MapKit.Kind.METAL)
	for x: float in [0.13, 0.23]:
		kit.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x, 0.058, -0.14)), 0.028, 0.035, Color(0.07, 0.07, 0.07), &"", 14, MapKit.Kind.METAL, 0.022)
	kit.box(Vector3(-0.27, 0.055, -0.135), Vector3(0.02, 0.02, 0.012), Color(1.0, 0.45, 0.1), &"", 0.0, 0.0, MapKit.Kind.GLOW)
	Make.finish(kit, walls)
	var glass := QuadMesh.new()
	glass.size = Vector2(0.4, 0.3)
	var material := StandardMaterial3D.new()
	material.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	material.albedo_texture = _view.get_texture()
	material.albedo_color = Color(1.25, 1.25, 1.25)
	material.disable_fog = true
	glass.material = material
	var screen := MeshInstance3D.new()
	screen.mesh = glass
	screen.position = Vector3(0, 0.27, -0.137)
	screen.rotation.y = PI
	screen.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(screen)
	_redraw()


## Move one mark (or all, with -1) towards home (0) or back into the lie (1) over about "over" seconds.
func drift(which: int, to: float, over: float) -> void:
	for i in 3:
		if which < 0 or which == i:
			_wanted[i] = to
	_rate = 1.0 / maxf(over, 0.1)


func settle(at: float) -> void:
	for i in 3:
		errors[i] = at
		_wanted[i] = at
	_redraw()


func _process(delta: float) -> void:
	var moved := false
	for i in 3:
		if not is_equal_approx(errors[i], _wanted[i]):
			errors[i] = move_toward(errors[i], _wanted[i], delta * _rate)
			moved = true
	if moved:
		_redraw()


func _redraw() -> void:
	_face.queue_redraw()
	_view.render_target_update_mode = SubViewport.UPDATE_ONCE


func paint(on: Control) -> void:
	on.draw_rect(Rect2(Vector2.ZERO, SIZE), Color(0.008, 0.035, 0.024))
	var middle := Vector2(192, 138)
	for ring: float in [40.0, 80.0, 120.0]:
		on.draw_arc(middle, ring, 0.0, TAU, 64, Color(DIM, 0.45), 1.0, true)
	on.draw_line(middle - Vector2(130, 0), middle + Vector2(130, 0), Color(DIM, 0.3), 1.0)
	on.draw_line(middle - Vector2(0, 128), middle + Vector2(0, 128), Color(DIM, 0.3), 1.0)
	# The coast, the breakwater and the reef.
	var coast := PackedVector2Array([Vector2(8, 232), Vector2(52, 214), Vector2(74, 226), Vector2(108, 204), Vector2(132, 222),
			Vector2(170, 214), Vector2(196, 236), Vector2(236, 226), Vector2(262, 244), Vector2(312, 230), Vector2(376, 250)])
	on.draw_polyline(coast, Color(DIM, 0.95), 2.0, true)
	on.draw_line(Vector2(132, 222), Vector2(150, 180), Color(DIM, 0.8), 3.0)
	for i in 14:
		var spot := Vector2(286 + (i * 37) % 70, 108 + (i * 53) % 62)
		on.draw_line(spot - Vector2(3, 3), spot + Vector2(3, 3), Color(AMBER, 0.55), 1.0)
		on.draw_line(spot - Vector2(3, -3), spot + Vector2(3, -3), Color(AMBER, 0.55), 1.0)
	var font := ThemeDB.fallback_font
	for i in 3:
		var real: Vector2 = SHIPS[i]
		var shown: Vector2 = real + (LIES[i] as Vector2) * errors[i]
		var wrong: bool = errors[i] > 0.08
		_mark(on, real, Color(DIM, 0.9), false)
		if wrong:
			on.draw_dashed_line(real, shown, Color(AMBER, 0.75), 1.0, 5.0)
		_mark(on, shown, AMBER if wrong else GREEN, true)
		on.draw_string(font, shown + Vector2(9, -5), "S%d" % (i + 1), HORIZONTAL_ALIGNMENT_LEFT, -1, 13, AMBER if wrong else GREEN)
	on.draw_string(font, Vector2(12, 22), "COAST CHAIN   CH 8", HORIZONTAL_ALIGNMENT_LEFT, -1, 16, GREEN)
	if lost:
		on.draw_rect(Rect2(60, 112, 264, 46), Color(0.02, 0.02, 0.01))
		on.draw_rect(Rect2(60, 112, 264, 46), AMBER, false, 2.0)
		on.draw_string(font, Vector2(84, 144), "NO CARRIER - CABLE", HORIZONTAL_ALIGNMENT_LEFT, -1, 22, AMBER)
	on.draw_string(font, Vector2(12, 276), "SIGNAL %d%%" % percent, HORIZONTAL_ALIGNMENT_LEFT, -1, 24, GREEN)
	on.draw_rect(Rect2(190, 260, 182, 14), DIM, false, 1.0)
	on.draw_rect(Rect2(192, 262, 178.0 * percent / 100.0, 10), GREEN)
	for y in range(0, SIZE.y, 3):
		on.draw_line(Vector2(0, y), Vector2(SIZE.x, y), Color(0, 0, 0, 0.22), 1.0)


func _mark(on: Control, at: Vector2, colour: Color, solid: bool) -> void:
	var points := PackedVector2Array([at + Vector2(0, -8), at + Vector2(6, 6), at + Vector2(-6, 6)])
	if solid:
		on.draw_colored_polygon(points, colour)
	else:
		points.append(points[0])
		on.draw_polyline(points, colour, 1.5, true)
