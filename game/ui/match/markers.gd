extends "res://ui/match/match_widget.gd"
## The places of the mode, marked in the world: a diamond with a letter, what to do there, how far it is,
## and a ring that fills while somebody is at work. Off the screen they wait at its edge.

const SIZE := 13.0
const EDGE := Vector2(90.0, 76.0)
## Close to the middle of the view a mark fades, so it never hides a man.
const CLEAR_RADIUS := 110.0
const BEAT := 7.0

var _clock := 0.0


func _process(delta: float) -> void:
	_clock += delta
	queue_redraw()


func _draw() -> void:
	var camera := get_viewport().get_camera_3d()
	var objective := game as ObjectiveMatch
	# While your hands are on the charge nothing is drawn over them.
	if camera == null or objective == null or game.player.using != null:
		return
	for mark in objective.marks():
		if not mark.map_only:
			_one(camera, mark)


func _one(camera: Camera3D, mark: ObjectiveMatch.Mark) -> void:
	var middle := size * 0.5
	var behind := camera.is_position_behind(mark.at)
	var at := camera.unproject_position(mark.at)
	if behind:
		at = middle + (middle - at).normalized() * size.x
	var held := Vector2(clampf(at.x, EDGE.x, size.x - EDGE.x), clampf(at.y, EDGE.y + 30.0, size.y - EDGE.y - 40.0))
	var off := behind or held.distance_to(at) > 1.0
	if off:
		var out := (at - middle).normalized()
		var reach := minf((middle.x - EDGE.x) / maxf(absf(out.x), 0.01), (middle.y - EDGE.y - 40.0) / maxf(absf(out.y), 0.01))
		held = middle + out * reach
	var alpha := clampf(0.35 + held.distance_to(middle) / CLEAR_RADIUS * 0.65, 0.35, 1.0)
	var tint := HudStyle.RED if mark.alarm else mark.tint
	tint.a *= alpha
	# Smaller the further off, as a thing in the world would be, but never too small to read.
	var near := clampf(1.2 - camera.global_position.distance_to(mark.at) / 70.0, 0.75, 1.15)
	var grow := near * (1.0 + (0.14 * absf(sin(_clock * BEAT)) if mark.alarm else 0.0))
	var reach_out := SIZE * grow
	var shape := PackedVector2Array([held + Vector2(0, -reach_out), held + Vector2(reach_out, 0), held + Vector2(0, reach_out), held + Vector2(-reach_out, 0)])
	draw_colored_polygon(shape, Color(HudStyle.INK, 0.5 * alpha))
	shape.append(shape[0])
	draw_polyline(shape, tint, 1.6, true)
	HudStyle.text(self, held + Vector2(0.0, 5.0), mark.letter, 15, Color(HudStyle.WHITE, alpha), HORIZONTAL_ALIGNMENT_CENTER, Type.sign())
	if mark.progress >= 0.0:
		draw_arc(held, SIZE + 7.0, 0.0, TAU, 40, Color(HudStyle.INK, 0.5 * alpha), 4.5, true)
		draw_arc(held, SIZE + 7.0, -PI * 0.5, TAU * mark.progress - PI * 0.5, 40, Color(HudStyle.WHITE, alpha), 2.6, true)
	HudStyle.text(self, held + Vector2(0.0, SIZE + 18.0), mark.verb.to_upper(), 11, tint, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
	var far := camera.global_position.distance_to(mark.at)
	HudStyle.text(self, held + Vector2(0.0, SIZE + 31.0), "%d m" % roundi(far), 11, Color(HudStyle.DIM, 0.8 * alpha), HORIZONTAL_ALIGNMENT_CENTER, Type.number())
	if off:
		var out := (at - middle).normalized()
		var tip := held + out * (SIZE + 12.0)
		var side := out.orthogonal() * 4.5
		draw_colored_polygon(PackedVector2Array([tip + out * 7.0, tip + side, tip - side]), tint)
