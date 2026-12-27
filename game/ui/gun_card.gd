extends Control
## The picked gun's name, a line about it, five fine bars compared with the gun carried now in
## the same slot, and the plain facts.

const BAR_ROW := 27.0
const FACT_ROW := 23.0
const NAME_SIZE := 46

var _gun: WeaponData
var _carried: WeaponData


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE


func show_gun(gun: WeaponData, carried: WeaponData) -> void:
	_gun = gun
	_carried = carried
	queue_redraw()


func _draw() -> void:
	if _gun == null:
		return
	var named := _gun.display_name.to_upper()
	var letters := NAME_SIZE
	while letters > 24 and HudStyle.width(named, letters, Type.sign()) > size.x:
		letters -= 2
	HudStyle.text(self, Vector2(0.0, 40.0), named, letters, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_LEFT, Type.sign())
	HudStyle.text(self, Vector2(1.0, 62.0), WeaponData.GROUP_NAMES[_gun.group].to_upper(), 13, HudStyle.AMBER,
		HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
	draw_multiline_string(Type.label(), Vector2(1.0, 86.0), _gun.blurb, HORIZONTAL_ALIGNMENT_LEFT, size.x, 15, 2,
		Color(HudStyle.DIM, 0.95))
	var y := _draw_bars(130.0)
	_draw_facts(y + 12.0)


func _draw_bars(top: float) -> float:
	var now := GunStats.bars(_gun)
	var held := GunStats.bars(_carried) if _carried else now
	var left := 92.0
	var wide := size.x - left - 34.0
	for i in now.size():
		var y := top + i * BAR_ROW
		HudStyle.text(self, Vector2(0.0, y + 9.0), GunStats.BAR_NAMES[i].to_upper(), 13, Color(HudStyle.DIM, 0.9),
			HORIZONTAL_ALIGNMENT_LEFT, Type.caps())
		var rect := Rect2(left, y + 3.0, wide, 4.0)
		draw_rect(rect, Color(HudStyle.WHITE, 0.11))
		var value := roundi(now[i] * 100.0)
		var change := value - roundi(held[i] * 100.0)
		var shared := wide * minf(now[i], held[i])
		# What both have is white; what this one adds is green, what it loses is red.
		draw_rect(Rect2(rect.position, Vector2(shared, rect.size.y)), Color(HudStyle.WHITE, 0.92))
		if change != 0:
			var more := wide * absf(now[i] - held[i])
			draw_rect(Rect2(rect.position + Vector2(shared, 0.0), Vector2(more, rect.size.y)),
				HudStyle.GAIN if change > 0 else HudStyle.RED)
			# A tick stands where the carried gun reaches.
			draw_rect(Rect2(left + wide * held[i] - 0.75, y, 1.5, 10.0), Color(HudStyle.WHITE, 0.85))
			HudStyle.text(self, Vector2(size.x, y + 10.0), "%+d" % change, 14,
				HudStyle.GAIN if change > 0 else HudStyle.RED, HORIZONTAL_ALIGNMENT_RIGHT, Type.number())
		for tick in range(1, 4):
			draw_rect(Rect2(left + roundf(wide * tick / 4.0), rect.position.y, 1.0, rect.size.y), Color(HudStyle.INK, 0.6))
	return top + now.size() * BAR_ROW


func _draw_facts(top: float) -> void:
	var facts := [["Fires", GunStats.how_it_fires(_gun)], ["Magazine and spare", GunStats.rounds(_gun)],
		["Rounds a minute", GunStats.rate(_gun)], ["Reload", GunStats.reload_words(_gun)], ["Time to aim", GunStats.aiming(_gun)]]
	for i in facts.size():
		var y := top + i * FACT_ROW
		draw_rect(Rect2(0.0, y, size.x, 1.0), Color(HudStyle.WHITE, 0.09))
		HudStyle.text(self, Vector2(0.0, y + 16.0), facts[i][0], 13, Color(HudStyle.DIM, 0.8))
		HudStyle.text(self, Vector2(size.x, y + 16.0), facts[i][1], 15, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_RIGHT, Type.number())
	if _carried and _carried.key != _gun.key:
		HudStyle.text(self, Vector2(0.0, top + facts.size() * FACT_ROW + 22.0), "Bars compare with %s" % ("the bare gun" if _carried.id == _gun.id else "your " + _carried.display_name),
			13, Color(HudStyle.DIM, 0.6))
