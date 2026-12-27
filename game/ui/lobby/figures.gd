extends Control
## What a part does: its name and line, the five bars with what it adds in green and what it takes in
## red, and the magazine and time to aim.

const ROW := 21.0

var _gun: WeaponData
var _before: WeaponData
var _name := ""
var _line := ""
var _foot := ""


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


## "gun" as it would be, against "before" as it is.
func show_change(gun: WeaponData, before: WeaponData, title: String, line: String, foot: String) -> void:
	_gun = gun
	_before = before
	_name = title
	_line = line
	_foot = foot
	queue_redraw()


func _draw() -> void:
	if _gun == null:
		return
	draw_rect(Rect2(Vector2(-10.0, -6.0), size + Vector2(20.0, 8.0)), Color(0.0, 0.0, 0.0, 0.4))
	var named := _name.to_upper()
	var letters := 26
	while letters > 17 and HudStyle.width(named, letters, Type.sign()) > size.x:
		letters -= 1
	HudStyle.text(self, Vector2(0.0, 22.0), named, letters, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_LEFT, Type.sign())
	draw_multiline_string(Type.label(), Vector2(0.0, 42.0), _line, HORIZONTAL_ALIGNMENT_LEFT, size.x, 14, 2,
			Color(HudStyle.DIM, 0.95))
	var now := GunStats.bars(_gun)
	var was := GunStats.bars(_before)
	var left := 92.0
	var wide := size.x - left - 36.0
	var y := 76.0
	for i in now.size():
		HudStyle.text(self, Vector2(0.0, y + 10.0), GunStats.BAR_NAMES[i].to_upper(), 13, Color(HudStyle.DIM, 0.9),
				HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
		draw_rect(Rect2(left, y + 3.0, wide, 5.0), Color(HudStyle.WHITE, 0.11))
		draw_rect(Rect2(left, y + 3.0, wide * minf(now[i], was[i]), 5.0), Color(HudStyle.WHITE, 0.92))
		var change := roundi(now[i] * 100.0) - roundi(was[i] * 100.0)
		if change != 0:
			var colour := HudStyle.GAIN if change > 0 else HudStyle.RED
			draw_rect(Rect2(left + wide * minf(now[i], was[i]), y + 3.0, wide * absf(now[i] - was[i]), 5.0), colour)
			HudStyle.text(self, Vector2(size.x, y + 11.0), "%+d" % change, 14, colour, HORIZONTAL_ALIGNMENT_RIGHT, Type.number())
		y += ROW
	y += 6.0
	# Fewer rounds or a slower aim is a loss.
	y = _fact(y, "Magazine and spare", GunStats.rounds(_gun), _gun.magazine - _before.magazine)
	var slower := _gun.aim_time - _before.aim_time
	y = _fact(y, "Time to aim", "no aiming" if _gun.aim_time > 100.0 else GunStats.aiming(_gun),
			0 if absf(slower) < 0.001 else (-1 if slower > 0.0 else 1))
	if _foot != "":
		HudStyle.text(self, Vector2(0.0, y + 16.0), _foot, 13, Color(HudStyle.DIM, 0.65))


func _fact(y: float, label: String, value: String, better: int) -> float:
	HudStyle.text(self, Vector2(0.0, y + 14.0), label, 13, Color(HudStyle.DIM, 0.85))
	var colour := HudStyle.WHITE if better == 0 else (HudStyle.GAIN if better > 0 else HudStyle.RED)
	HudStyle.text(self, Vector2(size.x, y + 14.0), value, 15, colour, HORIZONTAL_ALIGNMENT_RIGHT, Type.number())
	return y + 19.0
