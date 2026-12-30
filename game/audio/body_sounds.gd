extends Node
## What the player hears of their own body: the heart and ragged breathing when badly hurt, and
## heavy breathing after a long run.

## Below this share of health the heart is heard.
const HURT := 0.4
## Seconds between beats when just hurt that badly, and at the very end.
const BEATS := Vector2(0.95, 0.55)
const HURT_BREATH := 1.9
## A run this long leaves you winded: so many breaths, so far apart.
const LONG_RUN := 3.0
const BREATHS := 3
const BREATH_EVERY := 1.15

var _beat := 0.0
var _gasp := 0.0
var _ran := 0.0
var _breaths := 0
var _wait := 0.0
var _player: Player


func _ready() -> void:
	Events.player_spawned.connect(func(p: Player) -> void:
		_player = p
		_ran = 0.0
		_breaths = 0)


func _physics_process(delta: float) -> void:
	if not is_instance_valid(_player) or not _player.is_inside_tree() or _player.down:
		_ran = 0.0
		_breaths = 0
		return
	_heart(delta)
	_wind(delta)


func _heart(delta: float) -> void:
	var share := _player.health.current / _player.health.maximum
	if share >= HURT:
		_beat = 0.0
		_gasp = 0.6
		return
	var worse := 1.0 - share / HURT
	_beat -= delta
	if _beat <= 0.0:
		_beat = lerpf(BEATS.x, BEATS.y, worse)
		Sfx.play(&"heartbeat", lerpf(-5.0, 0.0, worse))
	_gasp -= delta
	if _gasp <= 0.0:
		_gasp = HURT_BREATH
		Sfx.play(&"breath_hurt", lerpf(-4.0, 0.0, worse))


func _wind(delta: float) -> void:
	if _player.sprinting:
		_ran += delta
		_breaths = 0
		return
	if _ran >= LONG_RUN:
		_breaths = BREATHS
		_wait = 0.25
	_ran = 0.0
	if _breaths <= 0:
		return
	_wait -= delta
	if _wait <= 0.0:
		# Each one quieter than the last.
		Sfx.play(&"breath_run", (_breaths - BREATHS) * 3.0)
		_breaths -= 1
		_wait = BREATH_EVERY
