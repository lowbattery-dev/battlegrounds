extends "res://ui/match/match_widget.gd"
## A small mark over each team mate, and their name when you look at them.

const LOOK_DEGREES := 5.0
const FAR := 45.0


func _process(_delta: float) -> void:
	queue_redraw()


func _draw() -> void:
	var camera := game.player.camera
	if not camera.current or game.player.down:
		return
	var eye := camera.global_position
	var ahead := -camera.global_basis.z
	for who in game.fighters:
		if who == game.player or who.down or who.team != own_team():
			continue
		var head := who.eyes() + Vector3.UP * 0.42
		var to := head - eye
		if camera.is_position_behind(head) or to.length() > FAR:
			continue
		var at := camera.unproject_position(head)
		var looked := rad_to_deg(ahead.angle_to(who.eyes() + Vector3.DOWN * 0.4 - eye)) < maxf(LOOK_DEGREES, rad_to_deg(atan(0.8 / to.length())))
		if looked and _sees(eye, who.eyes()):
			HudStyle.text(self, at + Vector2(0.0, -6.0), who.display_name, 14, Teams.OWN_COLOR, HORIZONTAL_ALIGNMENT_CENTER)
		var mark := PackedVector2Array([at + Vector2(-4.5, -3.0), at + Vector2(4.5, -3.0), at + Vector2(0.0, 2.5)])
		draw_primitive(mark, PackedColorArray([Color(Teams.OWN_COLOR, 0.85 if looked else 0.6)]), PackedVector2Array())


func _sees(from: Vector3, to: Vector3) -> bool:
	return game.map.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()
