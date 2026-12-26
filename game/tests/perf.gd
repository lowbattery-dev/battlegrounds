extends TestDriver
## Measures the frame rate the way the game is really played: full screen, 3D drawn at
## 720p, sun shadows and smooth edges on, moving, turning and firing the whole time.
## Run: godot --path game -- --test=perf [--seconds=40]

const TARGET_FPS := 60.0
const FLOOR_FPS := 30.0

var _times := PackedFloat32Array()
var _last: int = 0
var _recording := false
var _most_draws := 0
var _most_triangles := 0
var _place := ""
var _phase := ""
var _hitches: Array[String] = []
var _since_arrival := 0.0


func _run() -> void:
	var seconds := 40.0
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--seconds="):
			seconds = argument.trim_prefix("--seconds=").to_float()
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	DisplayServer.window_set_mode(DisplayServer.WINDOW_MODE_FULLSCREEN)
	player.weapon.infinite_reserve = true
	await ticks(120)

	var spots := get_tree().get_nodes_in_group(&"perf_view")
	if spots.is_empty():
		spots = [main.map.get_node("PlayerSpawn")]
	_recording = true
	_last = Time.get_ticks_usec()
	for spot: Node3D in spots:
		await _visit(spot, seconds / spots.size())
	_recording = false
	_report()


## Look around, walk and fire from one place.
func _visit(spot: Node3D, seconds: float) -> void:
	player.teleport(spot.global_transform)
	_place = spot.name
	_since_arrival = 0.0
	var elapsed := 0.0
	while elapsed < seconds:
		var phase := fmod(elapsed, 5.0)
		if phase < 2.0:
			_phase = "firing"
			hold([&"fire"], Vector2(0.4, 0.6))
		elif phase < 3.2:
			_phase = "aiming"
			hold([&"aim", &"fire"])
		elif phase < 3.4:
			_phase = "reloading"
			hold([&"reload"])
		else:
			_phase = "sprinting"
			hold([&"sprint"], Vector2(0.0, 1.0))
		player.look(Vector2(sin(elapsed * 1.3) * 1.6, cos(elapsed * 0.9) * 0.25))
		await get_tree().physics_frame
		elapsed += 1.0 / Engine.physics_ticks_per_second
		_since_arrival = elapsed


func _process(_delta: float) -> void:
	if not _recording:
		return
	var now := Time.get_ticks_usec()
	_times.append((now - _last) / 1000.0)
	_last = now
	if _times[-1] > 33.4:
		_hitches.append("%.0f ms at %s, %.1f s in, %s" % [_times[-1], _place, _since_arrival, _phase])
	_most_draws = maxi(_most_draws, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME))
	_most_triangles = maxi(_most_triangles, RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME))


func _report() -> void:
	var sorted := _times.duplicate()
	sorted.sort()
	var total := 0.0
	for time in sorted:
		total += time
	var slow_count := maxi(sorted.size() / 100, 1)
	var slow := 0.0
	for i in slow_count:
		slow += sorted[sorted.size() - 1 - i]
	var average := 1000.0 * sorted.size() / total
	var low := 1000.0 * slow_count / slow
	var over_33 := 0
	for time in sorted:
		over_33 += int(time > 33.4)
	print("frames            %d in %.1f s" % [sorted.size(), total / 1000.0])
	print("average           %.1f fps  (%s, target %d)" % [average, "ok" if average >= TARGET_FPS else "TOO SLOW", TARGET_FPS])
	print("slowest 1%%        %.1f fps  (%s, floor %d)" % [low, "ok" if low >= FLOOR_FPS else "TOO SLOW", FLOOR_FPS])
	print("worst frame       %.1f ms" % sorted[-1])
	print("frames under 30   %d" % over_33)
	for hitch in _hitches:
		print("    ", hitch)
	print("most draw calls   %d" % _most_draws)
	print("most triangles    %d" % _most_triangles)
