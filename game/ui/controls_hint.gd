extends HudWidget
## A card of the basic keys at the bottom. It leaves after 8 seconds, or once you have
## both moved and fired.

const SECONDS := 8.0
const FADE := 0.6
const ROWS := [
	[["W A S D", "move"], ["Shift", "sprint"], ["Space", "jump / climb"], ["C", "crouch"], ["Z", "lie down"]],
	[["Left click", "fire"], ["Right click", "aim"], ["R", "reload"], ["V", "knife"], ["G", "grenade"]],
	[["1 2", "or wheel: switch"], ["B", "armoury"], ["F1", "tuning"], ["Esc", "menu"]],
]
const KEY_SIZE := 12
const ROW := 27.0
const GAP := 14.0

var _age := 0.0
var _left := FADE
var _moved := false
var _fired := false


func bind(new_player: Player) -> void:
	super(new_player)
	new_player.fired.connect(func(_shot: int, _end: Vector3) -> void: _fired = true)


func _process(delta: float) -> void:
	if not has_player():
		return
	# Out of the way of a telescopic sight.
	self_modulate.a = 0.0 if player.weapon.data.scoped and player.aim > 0.5 else clampf(_left / FADE, 0.0, 1.0)
	_age += delta
	_moved = _moved or Vector2(player.velocity.x, player.velocity.z).length() > 1.0
	if _age < SECONDS and not (_moved and _fired):
		return
	_left -= delta
	if _left <= 0.0:
		visible = false
		set_process(false)


func _draw() -> void:
	var bottom := size.y - HudStyle.MARGIN - 8.0
	var widest := 0.0
	for row: Array in ROWS:
		widest = maxf(widest, _row_width(row))
	var rows := (ROWS.size() - 1) * ROW
	var card := Rect2(roundf((size.x - widest) * 0.5) - 16.0, bottom - rows - 24.0, widest + 32.0, rows + 34.0)
	draw_rect(card, Color(HudStyle.PANEL, 0.62))
	for i in ROWS.size():
		_draw_row(ROWS[i], bottom - (ROWS.size() - 1 - i) * ROW)


func _row_width(row: Array) -> float:
	var total := -GAP
	for pair: Array in row:
		total += HudStyle.key_width(pair[0], KEY_SIZE) + 6.0 + HudStyle.width(pair[1], 13) + GAP
	return total


func _draw_row(row: Array, line: float) -> void:
	var x := roundf((size.x - _row_width(row)) * 0.5)
	for pair: Array in row:
		x += HudStyle.key_cap(self, Vector2(x, line), pair[0], KEY_SIZE) + 6.0
		HudStyle.text(self, Vector2(x, line), pair[1], 13, HudStyle.WHITE)
		x += HudStyle.width(pair[1], 13) + GAP
