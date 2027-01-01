extends HudWidget
## Warns of a live grenade close enough to hurt: its picture on a ring round the centre, with an arrow the
## way it lies. It reddens as it comes nearer and beats faster as its time runs out.

const RING := 104.0
const TALL := 26.0
## Noticed this much further out than it can hurt.
const MORE := 2.0
## One's own is shown only once it has had time to leave.
const OWN_AFTER := 0.7

var _rehearsing := false


func _process(_delta: float) -> void:
	queue_redraw()


func rehearse(_step: int) -> void:
	_rehearsing = true
	queue_redraw()


func end_rehearsal() -> void:
	_rehearsing = false
	queue_redraw()


func _draw() -> void:
	if _rehearsing:
		_draw_one(0.0, 1.0, 1.0)
		return
	if not has_player() or player.down:
		return
	for thing: Node3D in get_tree().get_nodes_in_group(&"projectiles"):
		var grenade := thing as Thrown
		if grenade == null or grenade.id not in [&"frag", &"sticky"] or not _dangerous(grenade):
			continue
		var reach: float = grenade.data.blast_radius
		var far := grenade.global_position.distance_to(player.global_position)
		if far > reach + MORE:
			continue
		var local := Basis(Vector3.UP, deg_to_rad(player.yaw)).inverse() * (grenade.global_position - player.global_position)
		_draw_one(atan2(local.x, -local.z), 1.0 - clampf((far - 1.5) / reach, 0.0, 1.0), grenade.fuse)


## A friend's cannot hurt. One's own can.
func _dangerous(grenade: Thrown) -> bool:
	if grenade.shooter == player:
		return grenade.flying_for() > OWN_AFTER
	# Whoever threw it may be gone by now (a story companion that left, or a body taken away).
	if not is_instance_valid(grenade.shooter):
		return true
	return not Teams.friends(grenade.shooter as Fighter, player)


## angle: 0 ahead, growing to the right. near: 0 to 1. left: seconds until it goes off.
func _draw_one(angle: float, near: float, left: float) -> void:
	var way := Vector2.UP.rotated(angle)
	var spot := size * 0.5 + way * RING
	var beat := 0.5 + 0.5 * sin(Time.get_ticks_msec() * 0.001 * TAU * lerpf(6.0, 2.0, clampf(left / 3.0, 0.0, 1.0)))
	var colour := HudStyle.WHITE.lerp(HudStyle.RED, near)
	HudStyle.icon(self, Gear.icon(&"frag"), spot, TALL * (1.0 + 0.1 * beat), colour)
	var tip := spot + way * (TALL * 0.95 + 3.0 * beat)
	var side := way.orthogonal() * 7.0
	var arrow := PackedVector2Array([tip + way * 8.0, tip + side, tip + way * 2.5, tip - side])
	draw_colored_polygon(Transform2D(0.0, Vector2(0.7, 1.3)) * arrow, Color(HudStyle.INK, 0.5))
	draw_colored_polygon(arrow, colour)
