extends HudWidget
## Health is shown by the screen edges instead of a bar: soft red drops and darkened corners that
## close in as health falls, beating with the heart when very low and clearing as you heal.

const SHADER := preload("res://ui/health_edges.gdshader")
const DROPS := preload("res://fx/tex/hurt_edges.png")
const BEAT_BELOW := 0.35
const BEAT_SECONDS := 0.85

var _material := ShaderMaterial.new()
var _hurt := 0.0
var _clock := 0.0


func _ready() -> void:
	_material.shader = SHADER
	_material.set_shader_parameter(&"drops", DROPS)
	material = _material
	visible = false


func bind(new_player: Player) -> void:
	super(new_player)
	_hurt = 0.0


func rehearse(_step: int) -> void:
	_hurt = 0.8
	_material.set_shader_parameter(&"hurt", _hurt)
	visible = true


func end_rehearsal() -> void:
	_hurt = 0.0
	visible = false


func _process(delta: float) -> void:
	var target := 0.0
	if has_player():
		target = 1.0 - clampf(player.health.current / player.health.maximum, 0.0, 1.0)
	# Damage lands at once; healing fades away gently.
	_hurt = lerpf(_hurt, target, 1.0 - exp(-(30.0 if target > _hurt else 5.0) * delta))
	visible = _hurt > 0.005
	if not visible:
		return
	var beat := 0.0
	if 1.0 - target <= BEAT_BELOW:
		_clock = fmod(_clock + delta, BEAT_SECONDS)
		beat = _thump(_clock - 0.06) + 0.6 * _thump(_clock - 0.3)
	_material.set_shader_parameter(&"hurt", _hurt)
	_material.set_shader_parameter(&"beat", beat)


func _thump(from_peak: float) -> float:
	return exp(-pow(from_peak / 0.07, 2.0))


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), Color.WHITE)
