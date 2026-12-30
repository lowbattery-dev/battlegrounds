extends Node
## The stopwatch of the human test: every frame's time and what was going on in it, how long a key takes
## to show, and things that jump or stutter between frames. It only watches; tests/human.gd plays.

## A frame later than this is written out on its own with what went on in it (slow.csv); later than the
## second, a hesitation a person feels; later than the third, a freeze.
const LATE := 22.0
const HESITATION := 25.0
const FREEZE := 80.0

var main: Node
var recording := false
## One row a frame: seconds, ms, physics ticks, script ms, physics ms, draw ms, render cpu, render gpu, notes.
var rows: Array = []
var clock := 0.0
var load_ms := 0.0
var from_fire: Array[float] = []
var from_key: Array[float] = []
var jumps: Array[String] = []
var steps_seen := 0
var steps_uneven := 0
var camera_seen := 0
var camera_uneven := 0

var _last := 0
var _notes: PackedStringArray = []
var _ticks := 0
var _process_began := 0
var _script_ms := 0.0
var _tick_began := 0
var _physics_ms := 0.0
var _draw_began := 0
var _draw_ms := 0.0
var _bots_usec := 0
var _pose_usec := 0
var _resources := 0
var _nodes := 0
var _seen_once := {}
var _fire_at := 0
var _key_at := 0
var _key_from := Vector3.ZERO
var _cam := Vector3.ZERO
var _cam_live := false
var _bodies := {}
var _gun := Vector3.INF
var _end: Node
## Every frame later than LATE: what it was made of.
var _late: Array[PackedStringArray] = []
## What was added to the tree this frame and the one before, by script or kind, and how many of each.
var _made := {}
var _made_before := {}


## Runs after everything else in a frame and in a tick, to see the finished picture.
class Tail:
	extends Node
	var log_of: Node

	func _process(delta: float) -> void:
		log_of._frame_done(delta)

	func _physics_process(_delta: float) -> void:
		log_of._tick_done()


func _ready() -> void:
	process_priority = -1000
	process_physics_priority = -1000
	_end = Tail.new()
	_end.log_of = self
	_end.process_priority = 1000
	_end.process_physics_priority = 1000
	add_child(_end)
	RenderingServer.viewport_set_measure_render_time(get_viewport().get_viewport_rid(), true)
	RenderingServer.frame_pre_draw.connect(func() -> void: _draw_began = Time.get_ticks_usec())
	RenderingServer.frame_post_draw.connect(func() -> void: _draw_ms = (Time.get_ticks_usec() - _draw_began) / 1000.0)
	Events.shot_fired.connect(_on_shot)
	Events.fighter_died.connect(_on_died)
	Events.fighter_spawned.connect(func(who: Fighter) -> void:
		_bodies.erase(who)
		note("you came back" if who == main.player else "someone came back"))
	get_tree().node_added.connect(_on_node)


func start() -> void:
	recording = true
	_last = Time.get_ticks_usec()


func note(words: String) -> void:
	if not _notes.has(words):
		_notes.append(words)


## Note this only the first time, as a "first".
func first(words: String) -> void:
	if not _seen_once.has(words):
		_seen_once[words] = true
		note("first " + words)


## The trigger has just been pressed with a loaded gun that is up.
func await_fire() -> void:
	_fire_at = Time.get_ticks_usec()


## A walking key has just been pressed while standing still.
func await_move() -> void:
	_key_at = Time.get_ticks_usec()
	_key_from = main.player.camera.global_position


func _process(_delta: float) -> void:
	_process_began = Time.get_ticks_usec()


func _physics_process(_delta: float) -> void:
	_tick_began = Time.get_ticks_usec()


func _tick_done() -> void:
	_physics_ms += (Time.get_ticks_usec() - _tick_began) / 1000.0
	_ticks += 1


func _frame_done(delta: float) -> void:
	_script_ms = (Time.get_ticks_usec() - _process_began) / 1000.0
	if not recording:
		_physics_ms = 0.0
		_ticks = 0
		return
	var now := Time.get_ticks_usec()
	var ms := (now - _last) / 1000.0
	_last = now
	clock += ms / 1000.0
	_watch_loading()
	_watch_motion(delta)
	var view := get_viewport().get_viewport_rid()
	rows.append([clock, ms, _ticks, _script_ms, _physics_ms, _draw_ms,
		RenderingServer.viewport_get_measured_render_time_cpu(view) + RenderingServer.get_frame_setup_time_cpu(),
		RenderingServer.viewport_get_measured_render_time_gpu(view), ", ".join(_notes),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
		RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
		(Bot.spent_usec - _bots_usec) / 1000.0, (Bot.pose_usec - _pose_usec) / 1000.0])
	if ms > LATE:
		_write_late(rows[-1])
	_made_before = _made
	_made = {}
	_bots_usec = Bot.spent_usec
	_pose_usec = Bot.pose_usec
	_notes = []
	_physics_ms = 0.0
	_ticks = 0


func _on_node(node: Node) -> void:
	if not recording:
		return
	var script: Script = node.get_script()
	var kind := script.resource_path.get_file() if script and script.resource_path else node.get_class()
	_made[kind] = _made.get(kind, 0) + 1


## The effects in the air right now: sprites alive, of them large ones, and crumbs and sparks alive.
func _effects() -> Array[int]:
	var found: Array[int] = [0, 0, 0]
	if Fx.puffs == null:
		return found
	for pool: MultiMeshInstance3D in [Fx.puffs, Fx.chips]:
		if not pool.visible:
			continue
		var held := pool.multimesh
		for i in held.instance_count:
			# The instance is plain storage: see fx/particles.gd.
			var one := held.get_instance_transform(i)
			if one.basis.y.y <= 0.0 or Fx.now >= one.basis.y.x + one.basis.y.y:
				continue
			if pool == Fx.chips:
				found[2] += 1
			else:
				found[0] += 1
				found[1] += int(maxf(one.basis.z.y, one.basis.z.z) > 1.0)
	return found


func _write_late(row: Array) -> void:
	var effects := _effects()
	var made: PackedStringArray = []
	for bag: Dictionary in [_made_before, _made]:
		for kind: String in bag:
			made.append("%s x%d" % [kind, bag[kind]])
	_late.append(PackedStringArray(["%.2f" % row[0], "%.0f" % row[1], "%.1f" % row[7], "%.1f" % row[6], "%.1f" % row[4], str(row[2]),
		"%.1f" % row[3], str(row[9]), "%dk" % (int(row[10]) / 1000), str(effects[0]), str(effects[1]), str(effects[2]), " ".join(made), row[8]]))


## Anything read from disk or built while playing shows up as new resources or nodes.
func _watch_loading() -> void:
	var resources := int(Performance.get_monitor(Performance.OBJECT_RESOURCE_COUNT))
	var nodes := int(Performance.get_monitor(Performance.OBJECT_NODE_COUNT))
	if resources > _resources + 3 and _resources > 0:
		note("%d resources loaded or made" % (resources - _resources))
	if nodes > _nodes + 8 and _nodes > 0:
		note("%d nodes made" % (nodes - _nodes))
	_resources = resources
	_nodes = nodes


func _watch_motion(delta: float) -> void:
	var player: Player = main.player
	if player == null or delta <= 0.0:
		return
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var live := camera == player.camera and not player.down
	var at := camera.global_position
	if live:
		if _key_at > 0 and Vector2(at.x - _key_from.x, at.z - _key_from.z).length() > 0.004:
			from_key.append((Time.get_ticks_usec() - _key_at) / 1000.0)
			_key_at = 0
		var speed := Vector2(player.velocity.x, player.velocity.z).length()
		var moved := Vector2(at.x - _cam.x, at.z - _cam.z).length()
		if _cam_live:
			if moved > speed * delta + 0.35:
				jumps.append("%.1f s: your view jumped %.2f m" % [clock, moved])
			elif speed > 3.0 and player.on_ground and not player.mantling:
				camera_seen += 1
				camera_uneven += int(moved < speed * delta * 0.5 or moved > speed * delta * 1.6 + 0.02)
		var gun: Node3D = player.viewmodel.get(&"_gun")
		if gun:
			var hand := camera.global_transform.affine_inverse() * gun.global_position
			if _cam_live and _gun != Vector3.INF and hand.distance_to(_gun) > 0.16 and player.weapon.is_out():
				jumps.append("%.1f s: the gun jumped %.2f m" % [clock, hand.distance_to(_gun)])
			_gun = hand
	_cam = at
	_cam_live = live
	_watch_others(camera, delta)


func _watch_others(camera: Camera3D, delta: float) -> void:
	for node in get_tree().get_nodes_in_group(&"fighters"):
		var bot := node as Bot
		if bot == null or not bot.body.is_visible_in_tree() or bot.down:
			_bodies.erase(node)
			continue
		var at := bot.body.global_position
		var seen := camera.is_position_in_frustum(at + Vector3.UP) and at.distance_to(camera.global_position) < 40.0
		if seen:
			first("sight of " + bot.display_name)
		if seen and _bodies.has(bot):
			var speed := Vector2(bot.velocity.x, bot.velocity.z).length()
			var moved := Vector2(at.x - _bodies[bot].x, at.z - _bodies[bot].z).length()
			if moved > speed * delta + 0.5:
				jumps.append("%.1f s: %s jumped %.2f m" % [clock, bot.display_name, moved])
			elif speed > 2.0 and bot.on_ground:
				steps_seen += 1
				steps_uneven += int(moved < speed * delta * 0.4 or moved > speed * delta * 1.7 + 0.02)
		_bodies[bot] = at


func _on_shot(shooter: Node, _origin: Vector3, _loudness: float) -> void:
	var who := shooter as Fighter
	if who == null:
		return
	first("shot of %s" % who.weapon.data.key)
	if who == main.player and _fire_at > 0:
		from_fire.append((Time.get_ticks_usec() - _fire_at) / 1000.0)
		_fire_at = 0


func _on_died(victim: Fighter, _hit: HitInfo) -> void:
	first("death")
	note("you died" if victim == main.player else "someone died")
	if victim == main.player:
		first("death of yours")


# ---------------------------------------------------------------- the report

func report(out: String, extra: PackedStringArray) -> void:
	var lines: PackedStringArray = extra.duplicate()
	var times: Array[float] = []
	for row: Array in rows:
		times.append(row[1])
	var sorted := times.duplicate()
	sorted.sort()
	var total := 0.0
	for ms: float in sorted:
		total += ms
	var slow_count := maxi(sorted.size() / 100, 1)
	var slow := 0.0
	for i in slow_count:
		slow += sorted[sorted.size() - 1 - i]
	lines.append("loading           %.1f s" % (load_ms / 1000.0))
	lines.append("frames            %d in %.1f s" % [sorted.size(), total / 1000.0])
	lines.append("average           %.1f fps" % (1000.0 * sorted.size() / total))
	lines.append("slowest 1%%        %.1f fps" % (1000.0 * slow_count / slow))
	lines.append("middle frame      %.1f ms, 9 in 10 under %.1f ms, 99 in 100 under %.1f ms, worst %.0f ms" % [
		sorted[sorted.size() / 2], sorted[sorted.size() * 9 / 10], sorted[sorted.size() * 99 / 100], sorted[-1]])
	for limit: float in [17.5, HESITATION, 33.4, FREEZE]:
		var over := 0
		var spent := 0.0
		for ms: float in sorted:
			if ms > limit:
				over += 1
				spent += ms
		lines.append("over %4.1f ms      %d frames, %.1f%% of the time" % [limit, over, 100.0 * spent / total])
	for column: Array in [["script (frame)", 3], ["rules (ticks)", 4], ["drawing call", 5], ["render cpu", 6], ["render chip", 7], ["draw calls", 9], ["triangles", 10], ["of rules: bots", 11], ["of script: bodies", 12]]:
		var sum := 0.0
		for row: Array in rows:
			sum += row[column[1]]
		lines.append("%-17s %.1f on average" % [column[0], sum / rows.size()])
	lines.append("key to motion     " + _spread(from_key))
	lines.append("trigger to shot   " + _spread(from_fire))
	lines.append("your view         %d of %d running frames moved unevenly" % [camera_uneven, camera_seen])
	lines.append("others            %d of %d steps seen were uneven" % [steps_uneven, steps_seen])
	lines.append("jumps             %d" % jumps.size())
	for jump in jumps.slice(0, 20):
		lines.append("    " + jump)
	lines.append("hesitations (over %.0f ms), with what happened in and just before the frame:" % HESITATION)
	var causes := {}
	var listed := 0
	for i in rows.size():
		if rows[i][1] <= HESITATION:
			continue
		var cause := _cause(i)
		causes[cause.get_slice(";", 0)] = causes.get(cause.get_slice(";", 0), 0) + 1
		if rows[i][1] > 45.0 and listed < 60:
			listed += 1
			lines.append("    %6.1f s  %4.0f ms  %s" % [rows[i][0], rows[i][1], cause])
	for cause: String in causes:
		lines.append("  %4d x %s" % [causes[cause], cause])
	lines.append(_verdict(sorted, total))
	var file := FileAccess.open(out.path_join("report.txt"), FileAccess.WRITE)
	file.store_string("\n".join(lines) + "\n")
	var table := FileAccess.open(out.path_join("frames.csv"), FileAccess.WRITE)
	table.store_line("seconds,ms,ticks,script,rules,draw,render_cpu,render_gpu,notes,calls,triangles,bots,bodies")
	for row: Array in rows:
		table.store_csv_line(PackedStringArray(row.map(func(v: Variant) -> String: return "%.2f" % v if v is float else str(v))))
	var late := FileAccess.open(out.path_join("slow.csv"), FileAccess.WRITE)
	late.store_line("seconds,ms,chip,render_cpu,rules,steps,script,calls,triangles,sprites,large,crumbs,made,notes")
	for row: PackedStringArray in _late:
		late.store_csv_line(row)
	print("\n".join(lines))


func _cause(i: int) -> String:
	var row: Array = rows[i]
	var notes: PackedStringArray = []
	for k in range(maxi(i - 2, 0), i + 1):
		if rows[k][8] != "":
			notes.append(rows[k][8])
	var who := "waiting for the screen or another program"
	if row[7] > 20.0:
		who = "graphics chip"
	elif row[3] + row[4] + row[6] > 20.0:
		who = "processor"
	return "%s; script %.0f, rules %.0f (%d ticks), draw %.0f, chip %.0f; %s" % [who, row[3], row[4], row[2], row[5], row[7], " | ".join(notes)]


func _spread(values: Array[float]) -> String:
	if values.is_empty():
		return "not measured"
	var sorted := values.duplicate()
	sorted.sort()
	return "%.0f ms in the middle, %.0f ms at worst (%d times)" % [sorted[sorted.size() / 2], sorted[-1], sorted.size()]


func _verdict(sorted: Array[float], total: float) -> String:
	var late := 0.0
	var freezes := 0
	for ms in sorted:
		if ms > HESITATION:
			late += ms
		freezes += int(ms > FREEZE)
	var share := 100.0 * late / total
	if share < 0.5 and freezes == 0:
		return "Verdict: smooth. A person would not notice a hesitation."
	if share < 4.0 and freezes <= 2:
		return "Verdict: mostly smooth, with a hitch now and then (%.1f%% of the time late, %d freezes)." % [share, freezes]
	return "Verdict: it stutters (%.1f%% of the time late, %d freezes)." % [share, freezes]
