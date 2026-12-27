extends TestDriver
## What each part of the picture costs: a match stands still with soldiers in view, then one part at a
## time is switched off and the frame is timed again. One table: milliseconds with and without, so
## every part can be judged alone. Run it on a quiet PC, in a window (it asks for 1920x1080 itself):
##   godot --resolution 1920x1080 --position 4000,4000 --path game -- --test=cost --out=C:/folder
##   [--frames=45] [--only=sea,shadows] [--shots]

## Where to stand and which way to look (feet, degrees round, degrees up): the quay towards the far
## end, the middle of the dock with the hull, and the sheds.
const VIEWS := [
	["quay", Vector3(-24.0, 0.05, -15.0), -90.0, 0.0],
	["yard", Vector3(-22.0, 0.05, -2.5), -90.0, -4.0],
	["sheds", Vector3(20.0, 0.05, 8.5), 90.0, 0.0],
]
## Soldiers put in front of the camera: metres ahead and to the side.
const CROWD := [[7.0, -2.0], [9.0, 2.5], [13.0, -0.5], [17.0, 3.5], [22.0, -3.0], [28.0, 1.0], [11.0, -4.0], [34.0, -1.0]]
## Frames let pass after a change before timing.
const SETTLE := 12

var _frames := 45
var _game: Match
var _lines: PackedStringArray = []


func _ready() -> void:
	player = main.player
	_game = main.game
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
			DirAccess.make_dir_recursive_absolute(out)
	await _run()
	finish()


func _run() -> void:
	var only := PackedStringArray()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--frames="):
			_frames = int(argument.trim_prefix("--frames="))
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=").split(",")
	Settings.put(&"vsync", false)
	var view := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(view, true)
	await _stand_still()
	var parts := _parts()
	if not only.is_empty():
		parts = parts.filter(func(part: Array) -> bool: return part[0] in only)
	_say("window %s, 3D at %.2f, %s" % [get_window().size, get_viewport().scaling_3d_scale, RenderingServer.get_video_adapter_name()])
	_say("Each line: the part switched off, then the same three views timed again. \"saves\" is what the part costs.")
	_say("%-34s %8s %8s %8s %8s %8s %9s" % ["switched off", "frame ms", "saves ms", "chip ms", "cpu ms", "calls", "triangles"])
	var base := await _measure()
	_row("nothing (all on)", base, base)
	for part: Array in parts:
		var back: Callable = part[1].call()
		var now := await _measure()
		if back.is_valid():
			back.call()
		# Timed again with all on: the PC's speed drifts, so each part is judged against its neighbours.
		var after := await _measure()
		_row(part[0], now, _between(base, after))
		base = after
	if OS.get_cmdline_user_args().has("--shots"):
		for i in VIEWS.size():
			_look(VIEWS[i])
			for f in SETTLE:
				await get_tree().process_frame
			await snap(VIEWS[i][0])
	if not out.is_empty():
		FileAccess.open(out.path_join("cost.txt"), FileAccess.WRITE).store_string("\n".join(_lines) + "\n")


func _between(a: Dictionary, b: Dictionary) -> Dictionary:
	var out := {}
	for key: String in a:
		out[key] = (a[key] + b[key]) * 0.5
	return out


func _say(words: String) -> void:
	_lines.append(words)
	print(words)


func _row(part: String, now: Dictionary, base: Dictionary) -> void:
	_say("%-34s %8.1f %8.1f %8.1f %8.1f %8d %9d" % [part, now.frame, base.frame - now.frame, now.chip, now.cpu, now.calls, now.triangles])


## The match under way, nobody moving, a crowd in front of each view.
func _stand_still() -> void:
	while _game.phase == Match.Phase.WAITING:
		await get_tree().process_frame
	_game.countdown = 0.0
	while _game.phase != Match.Phase.PLAYING:
		await get_tree().physics_frame
	await ticks(60)
	for who in _game.fighters:
		who.frozen = true
	_game.process_mode = Node.PROCESS_MODE_INHERIT


func _look(view: Array) -> void:
	player.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(view[2])), view[1]))
	player.pitch = view[3]
	var ahead := -Basis(Vector3.UP, deg_to_rad(view[2])).z
	var side := ahead.cross(Vector3.UP)
	var next := 0
	for who in _game.fighters:
		if who == player or next >= CROWD.size():
			continue
		var spot: Vector3 = view[1] + ahead * CROWD[next][0] + side * CROWD[next][1]
		who.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(view[2] + 160.0)), spot))
		next += 1


## Average frame over the views, in milliseconds, with the chip's and processor's share.
func _measure() -> Dictionary:
	var total := {"frame": 0.0, "chip": 0.0, "cpu": 0.0, "calls": 0.0, "triangles": 0.0}
	var rid := get_viewport().get_viewport_rid()
	for view: Array in VIEWS:
		_look(view)
		for i in SETTLE:
			await get_tree().process_frame
		await RenderingServer.frame_post_draw
		var last := Time.get_ticks_usec()
		var times: Array[float] = []
		var chip := 0.0
		var cpu := 0.0
		for i in _frames:
			await RenderingServer.frame_post_draw
			var now := Time.get_ticks_usec()
			times.append((now - last) / 1000.0)
			last = now
			chip += RenderingServer.viewport_get_measured_render_time_gpu(rid)
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(rid) + RenderingServer.get_frame_setup_time_cpu()
		# The middle frame, so that one hiccup from the rest of the PC does not count.
		times.sort()
		total.frame += times[times.size() / 2]
		total.chip += chip / _frames
		total.cpu += cpu / _frames
		total.calls += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
		total.triangles += RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
	for key: String in total:
		total[key] /= VIEWS.size()
	return total


# ---------------------------------------------------------------- the parts
# Each returns a Callable that puts things back (or an empty one).

func _parts() -> Array:
	return [
		["sky (flat colour instead)", _no_sky],
		["cloud drawing", _no_clouds_drawn],
		["sea", _hide.bind(_of_script("res://fx/weather/sea.gd"))],
		["mirrors (reflections setting)", _setting.bind(&"reflections", false)],
		["shadows", _setting.bind(&"shadows", false)],
		["shadow edges hard (not soft)", _shadow_edges.bind(RenderingServer.SHADOW_QUALITY_HARD)],
		["shadow picture 1024 (not 2048)", _shadow_size.bind(1024)],
		["sharp slanted textures (off)", _anisotropy.bind(Viewport.ANISOTROPY_DISABLED)],
		["fog", _environment.bind(&"fog_enabled", false)],
		["glow", _environment.bind(&"glow_enabled", false)],
		["soldiers", _hide.bind(_of_class("SoldierBody"))],
		["the yard itself", _hide.bind([_game.map])],
		["particles in the map and effects", _hide.bind(_particles())],
		["gun and hands", _hide.bind([player.viewmodel])],
		["grade, lens and aim blur", _hide.bind(_of_class("Grade"))],
		["screen display", _hide.bind([main.match_hud, main.get(&"_hud")])],
		["smooth edges (MSAA)", _setting.bind(&"smooth_edges", false)],
		["3D drawn at 1.0 (adds)", _scale.bind(1.0)],
		["3D drawn at 0.5", _scale.bind(0.5)],
		["vsync on (adds)", _setting.bind(&"vsync", true)],
	]


func _of_class(named: String) -> Array:
	return main.find_children("*", "", true, false).filter(func(node: Node) -> bool:
		var script: Script = node.get_script()
		return script != null and script.get_global_name() == named)


func _of_script(path: String) -> Array:
	return main.find_children("*", "", true, false).filter(func(node: Node) -> bool:
		var script: Script = node.get_script()
		return script != null and script.resource_path == path)


func _particles() -> Array:
	var found := main.find_children("*", "GPUParticles3D", true, false) + main.find_children("*", "CPUParticles3D", true, false)
	found.append_array(Fx.get_children())
	return found


func _hide(nodes: Array) -> Callable:
	var shown: Array = []
	for node: Node in nodes:
		if is_instance_valid(node) and &"visible" in node and node.get(&"visible"):
			node.set(&"visible", false)
			shown.append(node)
	if shown.is_empty():
		return Callable()
	return func() -> void:
		for node: Node in shown:
			node.set(&"visible", true)


func _setting(key: StringName, value: Variant) -> Callable:
	var was: Variant = Settings.values[key]
	Settings.put(key, value)
	return func() -> void: Settings.put(key, was)


func _shadow_edges(quality: int) -> Callable:
	RenderingServer.directional_soft_shadow_filter_set_quality(quality)
	var was: int = ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/soft_shadow_filter_quality")
	return func() -> void: RenderingServer.directional_soft_shadow_filter_set_quality(was)


func _shadow_size(size: int) -> Callable:
	RenderingServer.directional_shadow_atlas_set_size(size, true)
	var was: int = ProjectSettings.get_setting("rendering/lights_and_shadows/directional_shadow/size")
	return func() -> void: RenderingServer.directional_shadow_atlas_set_size(was, true)


func _anisotropy(level: int) -> Callable:
	var was := get_viewport().anisotropic_filtering_level
	get_viewport().anisotropic_filtering_level = level as Viewport.AnisotropicFiltering
	return func() -> void: get_viewport().anisotropic_filtering_level = was


func _scale(value: float) -> Callable:
	return _setting(&"render_scale", value)


func _world() -> Environment:
	var found := main.find_children("*", "WorldEnvironment", true, false)
	return (found[0] as WorldEnvironment).environment if not found.is_empty() else null


func _environment(key: StringName, value: Variant) -> Callable:
	var environment := _world()
	if environment == null:
		return Callable()
	var was: Variant = environment.get(key)
	environment.set(key, value)
	return func() -> void: environment.set(key, was)


func _no_sky() -> Callable:
	return _environment(&"background_mode", Environment.BG_COLOR)


func _no_clouds_drawn() -> Callable:
	var domes := _of_class("SkyDome")
	for dome: Node in domes:
		dome.process_mode = Node.PROCESS_MODE_DISABLED
	return func() -> void:
		for dome: Node in domes:
			dome.process_mode = Node.PROCESS_MODE_INHERIT
