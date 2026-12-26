extends HudWidget
## Health is shown by the screen edges instead of a bar: red specks and darkening that grow as
## health falls, a heartbeat when very low, clearing smoothly while you heal.

const SHADER := preload("res://ui/health_edges.gdshader")
const SPECKS := Vector2i(960, 540)
const SPECK_COUNT := 260
const BEAT_BELOW := 0.35
const BEAT_SECONDS := 0.85

var _material := ShaderMaterial.new()
var _hurt := 0.0
var _clock := 0.0


func _ready() -> void:
	_material.shader = SHADER
	_material.set_shader_parameter(&"specks", _make_specks())
	material = _material
	visible = false


func bind(new_player: Player) -> void:
	super(new_player)
	_hurt = 0.0


func rehearse(_step: int) -> void:
	_hurt = 0.8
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


## Spatter painted once at start: ragged drops with tails flung outward, thickest at the edges.
func _make_specks() -> ImageTexture:
	var pixels := PackedByteArray()
	pixels.resize(SPECKS.x * SPECKS.y * 2)
	# Green starts at "never", so filtering cannot draw rings around the drops.
	for i in SPECKS.x * SPECKS.y:
		pixels[i * 2 + 1] = 255
	var rng := RandomNumberGenerator.new()
	rng.seed = 41
	var half := Vector2(SPECKS) * 0.5
	var placed := 0
	while placed < SPECK_COUNT:
		var at := Vector2(rng.randf() * SPECKS.x, rng.randf() * SPECKS.y)
		var from_centre := (at - half) / half
		var out := from_centre.length()
		if out < 0.75 or rng.randf() > out - 0.6:
			continue
		placed += 1
		var appear := clampf(1.3 - out + rng.randf_range(-0.12, 0.25), 0.08, 0.85)
		_splash(pixels, rng, at, from_centre.angle(), 0.9 + pow(rng.randf(), 3.0) * 4.8, appear)
	return ImageTexture.create_from_image(Image.create_from_data(SPECKS.x, SPECKS.y, false, Image.FORMAT_RG8, pixels))


## One drop: an uneven blob, a thinning tail pointing away from the centre and a few flecks.
func _splash(pixels: PackedByteArray, rng: RandomNumberGenerator, at: Vector2, angle: float, radius: float, appear: float) -> void:
	var strength := rng.randf_range(0.5, 1.0)
	for i in 5:
		var jitter := Vector2.from_angle(rng.randf() * TAU) * radius * rng.randf_range(0.2, 0.9)
		_dab(pixels, at + jitter, radius * rng.randf_range(0.4, 0.85), appear, strength)
	var away := Vector2.from_angle(angle + rng.randf_range(-0.35, 0.35))
	var length := radius * rng.randf_range(1.0, 5.0)
	for i in 8:
		var along := (i + 1) / 8.0
		_dab(pixels, at + away * length * along, radius * 0.6 * (1.0 - along) + 0.45, appear, strength)
	for i in rng.randi_range(1, 5):
		var fling := away.rotated(rng.randf_range(-0.9, 0.9)) * (length + radius * rng.randf_range(0.5, 4.0))
		_dab(pixels, at + fling, rng.randf_range(0.45, 1.6), appear, strength)


func _dab(pixels: PackedByteArray, at: Vector2, radius: float, appear: float, strength: float) -> void:
	var when := int(appear * 255.0)
	for y in range(maxi(int(at.y - radius - 2.0), 0), mini(int(at.y + radius + 3.0), SPECKS.y)):
		for x in range(maxi(int(at.x - radius - 2.0), 0), mini(int(at.x + radius + 3.0), SPECKS.x)):
			var cover := clampf(radius + 0.5 - Vector2(x, y).distance_to(at), 0.0, 1.0)
			var index := (y * SPECKS.x + x) * 2
			pixels[index] = maxi(pixels[index], int(cover * strength * 255.0))
			pixels[index + 1] = mini(pixels[index + 1], when)
