extends HudWidget
## Looking through a telescopic sight: the dark tube all round, one round glass with the rifle's
## own reticle, and a thin breath line for holding it steady.

const SHADER := preload("res://ui/scope.gdshader")
## Which reticle each rifle has; see the shader.
const RETICLES := {&"dragunov": 0, &"wa2000": 1, &"l96a1": 2, &"psg1": 3, &"intervention": 1, &"barrett": 2}
## The glass comes in once the eye is this far into aiming.
const AT := 0.85
const FADE := 0.08
const METER := Vector2(150.0, 2.0)
## How far the eyepiece shadow trails a swing, and how fast it settles back.
const TRAIL := 0.012
const SETTLE := 7.0
const Hints := preload("res://ui/controls_hint.gd")

var _glass := ColorRect.new()
var _meter := Control.new()
var _material := ShaderMaterial.new()
var _shown := 0.0
var _looking := false
var _winded := false
var _drawn := []
var _eye := Vector2.ZERO
var _last_look := Vector2.ZERO


func _ready() -> void:
	# After the player, so the gun it shows again every frame stays hidden behind the glass.
	process_priority = 100
	_material.shader = SHADER
	for part: Control in [_glass, _meter]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(part)
	_glass.material = _material
	_glass.visible = false
	_meter.draw.connect(_draw_meter)


func _process(delta: float) -> void:
	var looking := has_player() and player.weapon.data.scoped and player.aim > AT
	if looking != _looking:
		_looking = looking
		if looking:
			_last_look = Vector2(player.yaw, player.pitch)
			_material.set_shader_parameter(&"reticle", RETICLES.get(player.weapon.data.id, 0))
		Sfx.play(&"scope_in" if looking else &"scope_out")
	_shown = move_toward(_shown, 1.0 if looking else 0.0, delta / FADE)
	_glass.visible = _shown > 0.0
	_glass.modulate.a = _shown
	if looking and _shown >= 1.0:
		player.viewmodel.visible = false
	if looking:
		var look := Vector2(player.yaw, player.pitch)
		_eye = (_eye + (look - _last_look) * TRAIL).limit_length(0.12).lerp(Vector2.ZERO, 1.0 - exp(-SETTLE * delta))
		_last_look = look
		_material.set_shader_parameter(&"eye", _eye)
		if player.holding_breath:
			Hints.mark(&"breath")
	var now := []
	if looking:
		var share := clampf(player.breath / Player.BREATH_SECONDS, 0.0, 1.0)
		# Out of breath until half is back, as the player counts it.
		_winded = share <= 0.0 or (_winded and share <= 0.5)
		now = [snappedf(share, 0.005), player.holding_breath, _winded, not Hints.is_done(&"breath")]
	if now != _drawn:
		_drawn = now
		_meter.queue_redraw()


func rehearse(step: int) -> void:
	_material.set_shader_parameter(&"reticle", step % 4)
	_glass.visible = true
	_glass.modulate.a = 1.0


func end_rehearsal() -> void:
	_glass.visible = false


## A hairline under the glass that shortens as the breath runs out, only while it matters.
func _draw_meter() -> void:
	if _drawn.is_empty():
		return
	var share: float = _drawn[0]
	var holding: bool = _drawn[1]
	var winded: bool = _drawn[2]
	var at := Vector2(roundf((size.x - METER.x) * 0.5), roundf(size.y * 0.885))
	var hint: bool = _drawn[3] and not holding and not winded
	if holding or winded or share < 1.0:
		var colour := HudStyle.RED if winded else HudStyle.WHITE
		HudStyle.bar(_meter, Rect2(at, METER), Color(HudStyle.WHITE, 0.2))
		_meter.draw_rect(Rect2(at + Vector2(METER.x * (1.0 - share) * 0.5, 0.0), Vector2(METER.x * share, METER.y)), colour)
		if winded:
			HudStyle.text(_meter, at + Vector2(METER.x * 0.5, 20.0), "Out of breath", 13, colour, HORIZONTAL_ALIGNMENT_CENTER)
	if hint:
		var wide := HudStyle.key_width("Shift", 11) + 7.0 + HudStyle.width("Hold breath", 14)
		var x := roundf((size.x - wide) * 0.5)
		x += HudStyle.key_cap(_meter, Vector2(x, at.y + 24.0), "Shift", 11) + 7.0
		HudStyle.text(_meter, Vector2(x, at.y + 24.0), "Hold breath", 14, HudStyle.WHITE)
