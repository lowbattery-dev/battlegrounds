extends HudWidget
## Grenades left, above the ammo, with a ring that fills while one is cooking, and a small
## figure near the bottom left showing whether you stand, crouch or lie.

## Where the grenade sits, in from the bottom right.
const GRENADE_AT := Vector2(14.0, 126.0)
const RING := 17.0
## The ring turns red for this last part of the fuse.
const DANGER := 0.65
## Just right of the space kept for the clock and score.
const STANCE_X := 322.0

## The ring has its own layer, so the rest is not redrawn while it fills.
var _ring := Control.new()
var _drawn := []
var _cooked := -1.0


func _ready() -> void:
	_ring.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_ring.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_ring.draw.connect(_draw_ring)
	add_child(_ring)


func _process(_delta: float) -> void:
	var now := []
	var cooked := -1.0
	if has_player():
		var stance := 0 if player.level < 0.5 else (1 if player.level < 1.5 else 2)
		if player.cook_time >= 0.0:
			cooked = snappedf(clampf(player.cook_time / Player.FRAG.shot_fuse, 0.0, 1.0), 0.01)
		now = [stance, player.grenades, player.infinite_grenades, cooked >= 0.0]
	if now != _drawn:
		_drawn = now
		queue_redraw()
	if cooked != _cooked:
		_cooked = cooked
		_ring.queue_redraw()


func _grenade_spot() -> Vector2:
	return size - Vector2.ONE * HudStyle.MARGIN - GRENADE_AT


func _draw_ring() -> void:
	if _cooked < 0.0:
		return
	var at := _grenade_spot()
	var colour := HudStyle.RED if _cooked > DANGER else HudStyle.YELLOW
	_ring.draw_arc(at, RING, 0.0, TAU, 32, Color(HudStyle.INK, 0.6), 5.0, true)
	_ring.draw_arc(at, RING, -PI * 0.5, -PI * 0.5 + TAU * _cooked, 32, colour, 3.0, true)


func _draw() -> void:
	if _drawn.is_empty():
		return
	_draw_grenades(_grenade_spot())
	_draw_stance(Vector2(STANCE_X, size.y - HudStyle.MARGIN), _drawn[0])


func _draw_grenades(at: Vector2) -> void:
	var left: int = _drawn[1]
	var endless: bool = _drawn[2]
	var none: bool = left <= 0 and not endless and not _drawn[3]
	var colour := Color(HudStyle.WHITE, 0.3 if none else 1.0)
	HudStyle.shade(self, at - Vector2(14.0, 0.0), Vector2(56.0, 30.0), 0.4)
	_draw_frag(at, colour)
	if endless:
		_draw_infinity(at - Vector2(34.0, 0.0))
	else:
		HudStyle.text(self, at + Vector2(-24.0, 6.0), str(left), 18, HudStyle.RED if none else HudStyle.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)


## The grenade itself: a round body, its collar and the lever down one side.
func _draw_frag(at: Vector2, colour: Color) -> void:
	var dark := Color(HudStyle.INK, 0.65 * colour.a)
	draw_circle(at + Vector2(0.0, 2.0), 9.5, dark, true, -1.0, true)
	draw_circle(at + Vector2(0.0, 2.0), 8.0, colour, true, -1.0, true)
	HudStyle.bar(self, Rect2(at.x - 3.5, at.y - 10.0, 7.0, 4.0), colour)
	var lever := PackedVector2Array([at + Vector2(3.0, -10.0), at + Vector2(9.0, -6.0), at + Vector2(10.0, 3.0)])
	draw_polyline(lever, dark, 4.0, true)
	draw_polyline(lever, colour, 2.0, true)


func _draw_infinity(centre: Vector2) -> void:
	var points := PackedVector2Array()
	for i in 33:
		var t := TAU * i / 32.0
		var squash := 1.0 + sin(t) * sin(t)
		points.append(centre + Vector2(cos(t), sin(t) * cos(t)) * 10.0 / squash)
	draw_polyline(points, Color(HudStyle.INK, 0.65), 4.5, true)
	draw_polyline(points, HudStyle.WHITE, 2.0, true)


## A little figure, feet on the line given.
func _draw_stance(foot: Vector2, stance: int) -> void:
	HudStyle.shade(self, foot - Vector2(0.0, 14.0), Vector2(32.0, 30.0), 0.4)
	var head := Vector2(0.0, -30.0)
	var limbs: Array = [[0, -25, 0, -12], [0, -12, -5, 0], [0, -12, 5, 0]]
	if stance == 1:
		head = Vector2(2.0, -22.0)
		limbs = [[1, -17, -4, -8], [-4, -8, 6, -8], [6, -8, 4, 0], [-4, -8, -9, 0]]
	elif stance == 2:
		head = Vector2(13.0, -8.0)
		limbs = [[8, -5, -3, -3], [-3, -3, -15, -2]]
	for pass_at in 2:
		var colour := Color(HudStyle.INK, 0.65) if pass_at == 0 else HudStyle.WHITE
		var grow := 2.5 if pass_at == 0 else 0.0
		draw_circle(foot + head, 4.0 + grow * 0.5, colour, true, -1.0, true)
		for limb: Array in limbs:
			draw_line(foot + Vector2(limb[0], limb[1]), foot + Vector2(limb[2], limb[3]), colour, 3.5 + grow, true)
