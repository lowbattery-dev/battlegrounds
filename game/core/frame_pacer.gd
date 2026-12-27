extends Node
## The safety net for smooth play: when the graphics chip cannot draw a frame in time, the 3D picture is
## quietly drawn a little smaller, and brought back when there is room again. It never goes below half
## size or above the player's own setting, and it moves slowly in small steps so that nothing pumps.

## Chip time a frame, in milliseconds, that still fits inside a sixtieth of a second.
const TOO_SLOW := 16.0
## Under this there is room to draw larger again.
const ROOMY := 12.0
const SMALLEST := 0.5
const DOWN := 0.05
const UP := 0.03
## Seconds of frames judged at a time, and how many roomy spells in a row before growing.
const SPELL := 1.5
const PATIENCE := 4

var _times: Array[float] = []
var _clock := 0.0
var _good := 0


func _ready() -> void:
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	Settings.changed.connect(_on_setting)
	set_process(DisplayServer.get_name() != "headless")


func _exit_tree() -> void:
	get_viewport().scaling_3d_scale = Settings.num(&"render_scale")


func _on_setting(key: StringName) -> void:
	if key == &"render_scale":
		_times.clear()
		_clock = 0.0


func _process(delta: float) -> void:
	# Paused, a menu covers the picture: nothing to judge.
	_clock += delta
	_times.append(RenderingServer.viewport_get_measured_render_time_gpu(get_viewport().get_viewport_rid()))
	if _clock < SPELL:
		return
	_times.sort()
	# The middle frame, so that one explosion or one hiccup decides nothing.
	var usual := _times[_times.size() / 2]
	_times.clear()
	_clock = 0.0
	var wanted := Settings.num(&"render_scale")
	var view := get_viewport()
	_good = _good + 1 if usual > 0.0 and usual < ROOMY else 0
	if usual > TOO_SLOW:
		view.scaling_3d_scale = maxf(view.scaling_3d_scale - DOWN, minf(SMALLEST, wanted))
	elif _good >= PATIENCE:
		_good = 0
		view.scaling_3d_scale = minf(view.scaling_3d_scale + UP, wanted)
