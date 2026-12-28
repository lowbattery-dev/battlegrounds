extends "res://ui/match/match_widget.gd"
## Top left: the ground round you, turning as you turn. Team mates show as arrows; enemies show for a
## moment when they fire.

const SHADER := preload("res://ui/match/minimap.gdshader")
const RADIUS := 88.0
## Metres from the middle to the rim.
const REACH := 26.0
const HEARD_SECONDS := 2.0
const CORNERS := 48

var _ground := Control.new()
var _marks := Control.new()


func _ready() -> void:
	var material_ := ShaderMaterial.new()
	material_.shader = SHADER
	_ground.material = material_
	_ground.texture_filter = CanvasItem.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
	for part: Control in [_ground, _marks]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(part)
	_ground.draw.connect(_draw_ground)
	_marks.draw.connect(_draw_marks)


func _process(_delta: float) -> void:
	_ground.visible = not game.streaks.jammed(own_team())
	_ground.queue_redraw()
	_marks.queue_redraw()


func _centre() -> Vector2:
	return Vector2.ONE * (HudStyle.MARGIN + RADIUS)


## Which way the player faces, and to their right, on the ground (x, z).
func _facing() -> Array[Vector2]:
	var turn := deg_to_rad(_eye().yaw)
	return [Vector2(-sin(turn), -cos(turn)), Vector2(cos(turn), -sin(turn))]


func _draw_ground() -> void:
	var map := game.map
	var centre := _centre()
	var way := _facing()
	var here := Vector2(_eye().global_position.x, _eye().global_position.z)
	var points := PackedVector2Array()
	var places := PackedVector2Array()
	for i in CORNERS:
		var out := Vector2.from_angle(TAU * i / CORNERS)
		points.append(centre + out * RADIUS)
		var world := here + (way[1] * out.x - way[0] * out.y) * REACH
		places.append((world - map.plan_rect.position) / map.plan_rect.size)
	if map.plan:
		_ground.draw_polygon(points, PackedColorArray([Color.WHITE]), places, map.plan)


## Where something in the world sits on the map, held at the rim when it is further off.
func _spot(world: Vector3) -> Vector2:
	var way := _facing()
	var off := Vector2(world.x - _eye().global_position.x, world.z - _eye().global_position.z)
	var at := Vector2(off.dot(way[1]), -off.dot(way[0])) * RADIUS / REACH
	return _centre() + at.limit_length(RADIUS - 5.0)


func _draw_marks() -> void:
	var centre := _centre()
	if game.streaks.jammed(own_team()):
		_draw_snow()
		return
	_marks.draw_arc(centre, RADIUS + 1.0, 0.0, TAU, 64, Color(HudStyle.INK, 0.6), 3.0, true)
	_marks.draw_arc(centre, RADIUS, 0.0, TAU, 64, Color(HudStyle.WHITE, 0.4), 1.2, true)
	var north := _spot(_eye().global_position + Vector3(0.0, 0.0, -1000.0))
	HudStyle.text(_marks, north + Vector2(0.0, 4.0), "N", 11, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
	for entry in game.cards:
		var who := entry.fighter
		if who == _eye() or who.down:
			continue
		if who.team == own_team():
			_arrow(_spot(who.global_position), deg_to_rad(_eye().yaw - who.yaw), Teams.OWN_COLOR, 6.0)
		elif game.streaks.sees_facing(own_team()) and Gear.shows_to_machines(who):
			# The High Sweep: where they are now, and which way they look.
			_arrow(_spot(who.global_position), deg_to_rad(_eye().yaw - who.yaw), Teams.ENEMY_COLOR, 6.5)
		else:
			var alpha := clampf((HEARD_SECONDS - (game.play_time - entry.heard_at)) / 0.6, 0.0, 1.0)
			if alpha > 0.0:
				var at := _spot(entry.heard_from)
				_marks.draw_circle(at, 5.2, Color(HudStyle.INK, 0.7 * alpha))
				_marks.draw_circle(at, 3.8, Color(Teams.ENEMY_COLOR, alpha))
	_draw_places()
	_arrow(centre, 0.0, HudStyle.GOLD, 8.0)


## Whose eyes the map turns with: yours, or the team mate you watch.
func _eye() -> Fighter:
	return (game as ObjectiveMatch).viewed() if game is ObjectiveMatch else game.player


## The sites, the zone and the charge, held at the rim when far.
func _draw_places() -> void:
	if not game is ObjectiveMatch:
		return
	for mark in (game as ObjectiveMatch).marks():
		var at := _spot(mark.at)
		var tint := HudStyle.RED if mark.alarm else mark.tint
		_marks.draw_circle(at, 8.5, Color(HudStyle.INK, 0.7 * tint.a))
		_marks.draw_arc(at, 8.0, 0.0, TAU, 20, tint, 1.4, true)
		if mark.progress >= 0.0:
			_marks.draw_arc(at, 11.0, -PI * 0.5, TAU * mark.progress - PI * 0.5, 24, HudStyle.WHITE, 2.0, true)
		HudStyle.text(_marks, at + Vector2(0.0, 4.0), mark.letter, 11, tint, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())


## Jammed: the map is nothing but snow, and a band that rolls through it.
func _draw_snow() -> void:
	var centre := _centre()
	var roll := fmod(game.play_time * 70.0, RADIUS * 2.0) - RADIUS
	for y in range(-int(RADIUS), int(RADIUS), 4):
		var half := sqrt(maxf(RADIUS * RADIUS - y * y, 0.0))
		var lift := 0.2 if absf(y - roll) < 9.0 else 0.0
		var x := -half
		while x < half:
			var wide := minf(randf_range(3.0, 9.0), half - x)
			var shade := randf_range(0.04, 0.55) + lift
			_marks.draw_rect(Rect2(centre + Vector2(x, y), Vector2(wide, 4.0)), Color(shade, shade, shade * 1.05, 0.92))
			x += wide
	_marks.draw_arc(centre, RADIUS + 1.0, 0.0, TAU, 64, Color(HudStyle.INK, 0.8), 3.0, true)


func _arrow(at: Vector2, turn: float, tint: Color, reach: float) -> void:
	var shape := PackedVector2Array([Vector2(0.0, -reach), Vector2(reach * 0.72, reach * 0.75), Vector2(0.0, reach * 0.35), Vector2(-reach * 0.72, reach * 0.75)])
	var turned := Transform2D(turn, at) * shape
	var rim := turned.duplicate()
	rim.append(turned[0])
	_marks.draw_polyline(rim, Color(HudStyle.INK, 0.8), 2.4, true)
	_marks.draw_colored_polygon(turned, tint)
