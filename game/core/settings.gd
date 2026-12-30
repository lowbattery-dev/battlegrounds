extends Node
## Player settings, saved to disk when changed.
## Read numbers with Settings.num(&"fov") and switches with Settings.on(&"shadows").

signal changed(key: StringName)

const PATH := "user://settings.cfg"
## Wait this long after the last change before writing, so dragging a slider saves once.
const SAVE_DELAY := 0.6

## Name, default, lowest, highest. The settings panel builds its sliders from this.
const RANGES := {
	&"mouse_sensitivity": [2.5, 0.2, 10.0],
	&"aim_sensitivity": [0.85, 0.2, 2.0],
	&"fov": [80.0, 65.0, 110.0],
	&"recoil": [1.0, 0.0, 2.0],
	&"view_bob": [1.0, 0.0, 1.5],
	&"volume_master": [0.8, 0.0, 1.0],
	&"volume_weapons": [1.0, 0.0, 1.0],
	&"volume_world": [1.0, 0.0, 1.0],
	&"volume_ui": [1.0, 0.0, 1.0],
	&"volume_voices": [1.0, 0.0, 1.0],
	&"volume_music": [0.7, 0.0, 1.0],
	# Which of the three menu tracks plays; 0 is none.
	&"menu_music": [1.0, 0.0, 3.0],
	&"render_scale": [0.67, 0.4, 1.0],
}
const SWITCHES := {
	&"invert_y": false,
	&"hold_to_aim": true,
	&"hold_to_crouch": true,
	&"fullscreen": true,
	&"shadows": true,
	# Jagged edges blended over in the last pass (cheap), or drawn twice by the chip (dear).
	&"smooth_edges": true,
	&"fine_edges": false,
	# When the chip falls behind, the 3D picture is drawn a little smaller until it catches up.
	&"steady_picture": true,
	&"grade": true,
	&"clouds": true,
	&"sun_beams": true,
	&"lens": true,
	# Near parts of the gun go soft while aiming (depth of field).
	&"aim_blur": true,
	&"reflections": true,
	# One sees into the harbour water at its edges (reads the screen once more).
	&"water_refraction": true,
	# Bright things glow (maps that ask for it).
	&"glow": true,
	# The open sea mirroring what is on screen costs too much on a small graphics chip.
	&"sea_reflections": false,
	&"weather_detail": true,
	# Off: a hit throws only dust, and nobody bleeds.
	&"blood": true,
	&"vsync": true,
	&"show_fps": false,
}

var values := {}
## Set by test runs so they never touch the player's saved settings.
var read_only := false
var _save_in := 0.0


func _enter_tree() -> void:
	process_mode = Node.PROCESS_MODE_ALWAYS
	InputSetup.apply()
	for key: StringName in RANGES:
		values[key] = RANGES[key][0]
	for key: StringName in SWITCHES:
		values[key] = SWITCHES[key]
	read_only = OS.get_cmdline_user_args().size() > 0 or DisplayServer.get_name() == "headless"
	if not read_only:
		_load()


func _ready() -> void:
	set_process(false)
	for key: StringName in values:
		_apply(key)


func _process(delta: float) -> void:
	_save_in -= delta
	if _save_in <= 0.0:
		set_process(false)
		_save()


func _exit_tree() -> void:
	if is_processing():
		_save()


func num(key: StringName) -> float:
	return values[key]


func on(key: StringName) -> bool:
	return values[key]


func put(key: StringName, value: Variant) -> void:
	if not values.has(key) or values[key] == value:
		return
	if RANGES.has(key):
		value = clampf(value, RANGES[key][1], RANGES[key][2])
	values[key] = value
	_apply(key)
	changed.emit(key)
	if not read_only:
		_save_in = SAVE_DELAY
		set_process(true)


func reset() -> void:
	for key: StringName in RANGES:
		put(key, RANGES[key][0])
	for key: StringName in SWITCHES:
		put(key, SWITCHES[key])


func _apply(key: StringName) -> void:
	var root := get_tree().root
	match key:
		&"volume_master": _bus(&"Master", values[key])
		&"volume_weapons":
			_bus(&"Weapons", values[key])
			_bus(&"Blast", values[key])
		&"volume_world": _bus(&"World", values[key])
		&"volume_ui": _bus(&"UI", values[key])
		&"volume_voices": _bus(&"Voices", values[key])
		&"volume_music": _bus(&"Music", values[key])
		&"render_scale": root.scaling_3d_scale = values[key]
		&"vsync":
			var sync := DisplayServer.VSYNC_ENABLED if values[key] else DisplayServer.VSYNC_DISABLED
			DisplayServer.window_set_vsync_mode(sync)
		&"fine_edges": root.msaa_3d = Viewport.MSAA_2X if values[key] else Viewport.MSAA_DISABLED
		&"fullscreen":
			if not read_only:
				var mode := DisplayServer.WINDOW_MODE_FULLSCREEN if values[key] else DisplayServer.WINDOW_MODE_WINDOWED
				DisplayServer.window_set_mode(mode)


func _bus(bus: StringName, amount: float) -> void:
	var index := AudioServer.get_bus_index(bus)
	if index >= 0:
		AudioServer.set_bus_volume_db(index, linear_to_db(maxf(amount, 0.0001)))
		AudioServer.set_bus_mute(index, amount <= 0.001)


func _load() -> void:
	var file := ConfigFile.new()
	if file.load(PATH) != OK:
		return
	for key: StringName in values:
		var saved: Variant = file.get_value("settings", key, values[key])
		if typeof(saved) == typeof(values[key]):
			values[key] = clampf(saved, RANGES[key][1], RANGES[key][2]) if RANGES.has(key) else saved


func _save() -> void:
	var file := ConfigFile.new()
	for key: StringName in values:
		file.set_value("settings", key, values[key])
	file.save(PATH)
