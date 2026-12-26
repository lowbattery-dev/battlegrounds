extends HudWidget
## Words below the crosshair: reload reminders, empty warnings and the reload progress line.
## One-at-a-time loading shows a place for every round, filling one by one.

enum Show { NOTHING, RELOADING, LOADING, LOW, LAST, EMPTY, OUT }

const BELOW := 96.0
## Under a telescopic sight the words drop to this share of the way down the screen.
const BELOW_SCOPE := 0.72
const LINE_WIDTH := 130.0
const PLACE_WIDTH := 22.0

var _show := Show.NOTHING
var _progress := 0.0
var _clock := 0.0
var _scoped := false


func _process(delta: float) -> void:
	_clock += delta
	var show := _wanted()
	var progress := 0.0
	if show == Show.RELOADING:
		progress = clampf(player.weapon.reload_elapsed / maxf(player.weapon.reload_length, 0.01), 0.0, 1.0)
	elif show == Show.LOADING:
		# Whole rounds in, plus how far along the next one is.
		var weapon := player.weapon
		var part := clampf(weapon.phase_elapsed / maxf(weapon.phase_length, 0.01), 0.0, 0.99)
		progress = weapon.ammo + (0.0 if weapon.phase == Weapon.Phase.FINISH else part)
	var scoped := has_player() and player.weapon.data.scoped and player.aim > 0.85
	# An empty gun pulses, so it must keep drawing.
	if show != _show or progress != _progress or scoped != _scoped or show == Show.EMPTY:
		_show = show
		_progress = progress
		_scoped = scoped
		queue_redraw()


func _wanted() -> Show:
	if not has_player():
		return Show.NOTHING
	var weapon := player.weapon
	if weapon.state == Weapon.State.RELOADING:
		return Show.LOADING if weapon.data.reload_style == WeaponData.Reload.ROUNDS else Show.RELOADING
	var has_reserve := weapon.infinite_reserve or weapon.reserve > 0
	if weapon.ammo == 0:
		return Show.EMPTY if has_reserve else Show.OUT
	if not preload("res://ui/ammo_counter.gd").is_low(weapon):
		return Show.NOTHING
	return Show.LOW if has_reserve else Show.LAST


func _draw() -> void:
	if _show == Show.NOTHING:
		return
	var at := (size * 0.5 + Vector2(0.0, BELOW)).round()
	if _scoped:
		at.y = roundf(size.y * BELOW_SCOPE)
	match _show:
		Show.RELOADING:
			HudStyle.text(self, at, "RELOADING", 14, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
			var left := at.x - LINE_WIDTH * 0.5
			HudStyle.bar(self, Rect2(left, at.y + 9.0, LINE_WIDTH, 3.0), Color(HudStyle.WHITE, 0.25))
			draw_rect(Rect2(left, at.y + 9.0, LINE_WIDTH * _progress, 3.0), HudStyle.WHITE)
		Show.LOADING:
			_draw_places(at)
		Show.LOW:
			_draw_reload_key(at, 15, HudStyle.WHITE)
		Show.EMPTY:
			var pulse := 0.75 + 0.25 * cos(_clock * TAU * 2.0)
			_draw_reload_key(at, 24, Color(HudStyle.RED, pulse))
		Show.LAST:
			var words := "LAST ROUND" if player.weapon.ammo == 1 else "LAST ROUNDS"
			HudStyle.text(self, at, words, 17, HudStyle.YELLOW, HORIZONTAL_ALIGNMENT_CENTER)
		Show.OUT:
			HudStyle.text(self, at, "NO AMMO", 24, HudStyle.RED, HORIZONTAL_ALIGNMENT_CENTER)


## A short bar for each place in the gun: full ones white, the one going in filling up.
func _draw_places(at: Vector2) -> void:
	var places := player.weapon.data.magazine
	HudStyle.text(self, at, "LOADING  %d / %d" % [player.weapon.ammo, places], 14, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var wide := minf(PLACE_WIDTH, LINE_WIDTH * 1.4 / places)
	var left := roundf(at.x - places * (wide + 3.0) * 0.5 + 1.5)
	for i in places:
		var rect := Rect2(left + i * (wide + 3.0), at.y + 9.0, wide, 4.0)
		HudStyle.bar(self, rect, Color(HudStyle.WHITE, 0.25))
		var full := clampf(_progress - i, 0.0, 1.0)
		if full > 0.0:
			draw_rect(Rect2(rect.position, Vector2(wide * full, rect.size.y)), HudStyle.WHITE)


## The key to press followed by the word, centred as one.
func _draw_reload_key(at: Vector2, font_size: int, colour: Color) -> void:
	var key_size := font_size - 2
	var key_wide := HudStyle.key_width("R", key_size)
	var left := roundf(at.x - (key_wide + 8.0 + HudStyle.width("RELOAD", font_size)) * 0.5)
	HudStyle.key_cap(self, Vector2(left, at.y - 1.0), "R", key_size, colour.a)
	HudStyle.text(self, Vector2(left + key_wide + 8.0, at.y), "RELOAD", font_size, colour)
