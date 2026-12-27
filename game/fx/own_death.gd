extends CanvasLayer
## The player's own death: while the view goes down, the sound goes dull and the colour drains out. It ends
## when they are back on their feet, or as soon as the kill replay takes the picture.

const DRAIN_SECONDS := 0.6
## The highest note still heard, alive and dead, in hertz.
const OPEN := 14000.0
const DULL := 650.0
const SHADER := "
shader_type canvas_item;
uniform sampler2D screen : hint_screen_texture, filter_linear;
uniform float amount;
void fragment() {
	vec3 seen = texture(screen, SCREEN_UV).rgb;
	float grey = dot(seen, vec3(0.299, 0.587, 0.114));
	float edge = smoothstep(0.25, 0.8, distance(SCREEN_UV, vec2(0.5)));
	COLOR = vec4(mix(seen, vec3(grey) * (0.9 - 0.45 * edge), amount * 0.9), 1.0);
}
"

var _dead: Player
var _amount := 0.0
var _veil := ColorRect.new()
var _material := ShaderMaterial.new()
var _muffle := AudioEffectLowPassFilter.new()
var _slot := -1


func _init() -> void:
	name = "OwnDeath"
	# Over the world, under everything written on the screen.
	layer = 0
	var shader := Shader.new()
	shader.code = SHADER
	_material.shader = shader
	_veil.material = _material
	_veil.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_veil.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_veil.visible = false
	add_child(_veil)


func _ready() -> void:
	set_process(false)
	Events.fighter_died.connect(_on_died)


func _exit_tree() -> void:
	_end()


func _on_died(victim: Fighter, _hit: HitInfo) -> void:
	if not victim is Player:
		return
	_dead = victim
	_amount = 0.0
	if _slot < 0:
		_slot = AudioServer.get_bus_effect_count(0)
		AudioServer.add_bus_effect(0, _muffle)
	AudioServer.set_bus_effect_enabled(0, _slot, true)
	_veil.visible = true
	set_process(true)


func _process(delta: float) -> void:
	if not is_instance_valid(_dead) or not _dead.down or get_viewport().get_camera_3d() != _dead.camera:
		_end()
		return
	_amount = minf(_amount + delta / DRAIN_SECONDS, 1.0)
	_material.set_shader_parameter(&"amount", _amount)
	_muffle.cutoff_hz = OPEN * pow(DULL / OPEN, _amount)


func _end() -> void:
	if _slot >= 0:
		AudioServer.set_bus_effect_enabled(0, _slot, false)
	_veil.visible = false
	_dead = null
	set_process(false)
