extends Node
## The safety net for smooth play: when the graphics chip cannot draw a frame in time for half a second,
## the 3D picture is quietly drawn a little smaller, and it is brought back step by step once there has
## been room for some seconds. It never goes below SMALLEST or above the player's own setting.
## Switched by "Steady speed" in the settings (on by default).

## Chip time a frame, in milliseconds, that still fits inside a sixtieth of a second.
const TOO_SLOW := 16.0
## Under this there is room to draw larger again: a step larger costs about a tenth more.
const ROOMY := 12.5
const SMALLEST := 0.55
const STEP := 0.05
## Seconds of frames judged at a time, and how many roomy spells in a row before growing (six seconds).
const SPELL := 0.5
const PATIENCE := 12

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
	if key == &"render_scale" or key == &"steady_picture":
		get_viewport().scaling_3d_scale = Settings.num(&"render_scale")
		_times.clear()
		_clock = 0.0
		_good = 0


func _process(delta: float) -> void:
	if not Settings.on(&"steady_picture"):
		return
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
		view.scaling_3d_scale = maxf(view.scaling_3d_scale - STEP, minf(SMALLEST, wanted))
	elif _good >= PATIENCE:
		_good = 0
		view.scaling_3d_scale = minf(view.scaling_3d_scale + STEP, wanted)
