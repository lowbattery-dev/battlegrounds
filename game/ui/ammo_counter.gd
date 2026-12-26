extends HudWidget
## Bottom right: rounds in the magazine (large), rounds in reserve (small) and the gun's name.
## The last few rounds also show as small bullets.
## Keep clear later: grenade icons go in the strip just above this block.

const BIG := 58
const RESERVE_WIDTH := 66.0
const LOW_SHARE := 0.25

var _drawn := []


static func is_low(weapon: Weapon) -> bool:
	return weapon.ammo <= weapon.data.magazine * LOW_SHARE


func _process(_delta: float) -> void:
	var now := []
	if has_player():
		var weapon := player.weapon
		now = [weapon.ammo, weapon.reserve, weapon.infinite_reserve, weapon.data.magazine, weapon.data.display_name, weapon.data.fire_mode]
	if now != _drawn:
		_drawn = now
		queue_redraw()


func _draw() -> void:
	if not has_player():
		return
	var weapon := player.weapon
	var corner := size - Vector2.ONE * HudStyle.MARGIN
	var low := is_low(weapon)
	HudStyle.shade(self, size - Vector2(105.0, 62.0), Vector2(230.0, 120.0), 0.42)

	var name_line := corner.y - 2.0
	var mode := "AUTO" if weapon.data.fire_mode == WeaponData.FireMode.AUTO else "SEMI"
	HudStyle.text(self, Vector2(corner.x, name_line), mode, 13, HudStyle.DIM, HORIZONTAL_ALIGNMENT_RIGHT)
	var mode_wide := HudStyle.width(mode, 13)
	HudStyle.bar(self, Rect2(corner.x - mode_wide - 11.0, name_line - 11.0, 2.0, 12.0), HudStyle.ORANGE)
	HudStyle.text(self, Vector2(corner.x - mode_wide - 18.0, name_line), weapon.data.display_name.to_upper(), 17, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_RIGHT)
	HudStyle.bar(self, Rect2(corner.x - 190.0, name_line - 22.0, 190.0, 1.0), Color(HudStyle.WHITE, 0.45))

	var base := name_line - 30.0
	var split := corner.x - RESERVE_WIDTH
	var colour := HudStyle.RED if low else HudStyle.WHITE
	HudStyle.text(self, Vector2(split - 12.0, base), str(weapon.ammo), BIG, colour, HORIZONTAL_ALIGNMENT_RIGHT)
	draw_line(Vector2(split - 6.0, base), Vector2(split + 5.0, base - 24.0), Color(HudStyle.INK, 0.6), 4.0, true)
	draw_line(Vector2(split - 6.0, base), Vector2(split + 5.0, base - 24.0), HudStyle.DIM, 2.0, true)
	if weapon.infinite_reserve:
		_draw_infinity(Vector2(split + 34.0, base - 9.0))
	else:
		var reserve_colour := HudStyle.RED if weapon.reserve == 0 else HudStyle.DIM
		HudStyle.text(self, Vector2(corner.x, base), str(weapon.reserve), 24, reserve_colour, HORIZONTAL_ALIGNMENT_RIGHT)
	if low:
		_draw_rounds(Vector2(split - 12.0, base - 52.0))


func _draw_infinity(centre: Vector2) -> void:
	var points := PackedVector2Array()
	for i in 49:
		var t := TAU * i / 48.0
		var squash := 1.0 + sin(t) * sin(t)
		points.append(centre + Vector2(cos(t), sin(t) * cos(t)) * 15.0 / squash)
	draw_polyline(points, Color(HudStyle.INK, 0.65), 5.5, true)
	draw_polyline(points, HudStyle.DIM, 2.5, true)


## One small upright bullet per round left, right-aligned at the given point.
func _draw_rounds(right: Vector2) -> void:
	for i in player.weapon.ammo:
		var x := right.x - 5.0 - i * 9.0
		var tip := PackedVector2Array([Vector2(x, right.y - 11.0), Vector2(x + 2.5, right.y - 16.0), Vector2(x + 5.0, right.y - 11.0)])
		HudStyle.bar(self, Rect2(x, right.y - 10.0, 5.0, 10.0), HudStyle.YELLOW)
		draw_colored_polygon(tip, HudStyle.ORANGE)
