extends Control
## The plain facts about the picked gun and its five bars, each showing how it differs
## from the gun carried now in the same slot.

const NAME_ROW := 56.0
const FACT_ROW := 20.0
const BAR_ROW := 22.0
const LABEL_WIDTH := 150.0
const GAIN := Color("#7fd06a")
const HEIGHT := NAME_ROW + FACT_ROW * 3.0 + 12.0 + BAR_ROW * 5.0

var _gun: WeaponData
var _carried: WeaponData


func _init() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	custom_minimum_size.y = HEIGHT


func show_gun(gun: WeaponData, carried: WeaponData) -> void:
	_gun = gun
	_carried = carried
	queue_redraw()


func _draw() -> void:
	if _gun == null:
		return
	HudStyle.text(self, Vector2(0.0, 30.0), _gun.display_name.to_upper(), 32, HudStyle.WHITE)
	HudStyle.text(self, Vector2(1.0, 49.0), _gun.blurb, 13, HudStyle.DIM)
	_draw_facts(NAME_ROW + 14.0)
	_draw_bars(NAME_ROW + FACT_ROW * 3.0 + 12.0)


## Two columns of three.
func _draw_facts(top: float) -> void:
	var facts := [
		["FIRES", GunStats.how_it_fires(_gun)], ["ROUNDS", GunStats.rounds(_gun)], ["A MINUTE", GunStats.rate(_gun)],
		["RELOAD", GunStats.reload_words(_gun)], ["AIMING", GunStats.aiming(_gun)],
	]
	var half := size.x * 0.5
	for i in facts.size():
		var at := Vector2(0.0 if i < 3 else half + 16.0, top + (i % 3) * FACT_ROW)
		HudStyle.text(self, at, facts[i][0], 11, HudStyle.DIM)
		HudStyle.text(self, at + Vector2(74.0, 0.0), facts[i][1], 14, HudStyle.WHITE)


func _draw_bars(top: float) -> void:
	var now := GunStats.bars(_gun)
	var held := GunStats.bars(_carried) if _carried else now
	var wide := size.x - LABEL_WIDTH - 44.0
	for i in now.size():
		var y := top + i * BAR_ROW
		HudStyle.text(self, Vector2(0.0, y + 11.0), GunStats.BAR_NAMES[i].to_upper(), 11, HudStyle.DIM)
		var rect := Rect2(LABEL_WIDTH, y + 3.0, wide, 8.0)
		draw_rect(rect, Color(HudStyle.WHITE, 0.12))
		var value := roundi(now[i] * 100.0)
		var change := value - roundi(held[i] * 100.0)
		# The part shared with the carried gun is white; a gain is green, what is lost is red.
		draw_rect(Rect2(rect.position, Vector2(wide * minf(now[i], held[i]), rect.size.y)), HudStyle.WHITE)
		if change != 0:
			var from := wide * minf(now[i], held[i])
			var to := wide * maxf(now[i], held[i])
			draw_rect(Rect2(rect.position + Vector2(from, 0.0), Vector2(to - from, rect.size.y)), GAIN if change > 0 else HudStyle.RED)
		for tick in range(1, 10):
			draw_rect(Rect2(rect.position + Vector2(roundf(wide * tick / 10.0), 0.0), Vector2(1.0, rect.size.y)), Color(HudStyle.INK, 0.55))
		if change != 0:
			HudStyle.text(self, Vector2(size.x, y + 11.0), "%+d" % change, 13, GAIN if change > 0 else HudStyle.RED, HORIZONTAL_ALIGNMENT_RIGHT)
