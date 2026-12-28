extends TestDriver
## Drydock's proof. Loads the yard in place of the range, then does what is asked after --do=:
## shots (18 places at eye height and a top view), starts (every spawn), look (the places given
## after --at=), cost (triangles, draw calls and time from 12
## places), ways (every spawn reaches every other, sight lines, route times) and roam (24 wild
## runs looking for ways out and traps). Run:
##   godot --fixed-fps 60 --position 4000,4000 --path game -- --test=drydock --do=shots --out=folder

const RUNS := 24
const TICKS := 1500
const RUN_SPEED := 5.4
## Name, feet, facing (degrees, 0 is north) and pitch.
const PLACES := [
	["01_west_start", Vector3(-28.6, 0.05, -10.0), -90.0, 0.0], ["02_quay_long", Vector3(-25.0, 0.05, -15.8), -90.0, 1.0],
	["03_quay_crane", Vector3(-9.0, 0.05, -15.0), -68.0, 14.0], ["04_crane_under", Vector3(9.0, 0.05, -16.5), 95.0, 6.0],
	["05_dock_from_quay", Vector3(-9.5, 0.05, -8.6), -135.0, -12.0], ["06_hull_north", Vector3(8.0, 0.05, -9.0), 130.0, -6.0],
	["07_dock_floor", Vector3(-14.0, -1.55, -5.6), -90.0, 3.0], ["08_stern", Vector3(-14.5, 0.05, 3.8), -52.0, -10.0],
	["09_inside_hull", Vector3(-8.6, -1.15, -2.6), -96.0, 2.0], ["10_hull_door", Vector3(3.4, -1.55, -7.0), 180.0, 4.0],
	["11_dockside", Vector3(14.0, 0.05, 9.0), 68.0, 2.0], ["12_office_front", Vector3(-4.0, 0.05, 6.6), -158.0, 14.0],
	["13_paint_shed", Vector3(-18.8, 0.05, 11.4), -125.0, 0.0], ["14_office_inside", Vector3(-4.8, 0.05, 11.2), -138.0, 2.0],
	["15_upper_window", Vector3(3.6, 3.05, 13.4), 22.0, -12.0], ["16_tool_store", Vector3(11.4, 0.05, 11.4), -128.0, -2.0],
	["17_east_start", Vector3(28.6, 0.05, -4.0), 90.0, 2.0], ["18_quay_from_east", Vector3(25.0, 0.05, -15.8), 80.0, 5.0],
]

var yard: BattleMap
var _what := "shots"


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--do="):
			_what = argument.trim_prefix("--do=")
	await _enter()
	if _what.contains("shots"):
		await _shots()
	if _what.contains("tris"):
		_weights()
	if _what.contains("starts"):
		await _starts()
	if _what.contains("look"):
		await _look()
	if _what.contains("cost"):
		await _cost()
	if _what.contains("ways"):
		await _ways()
	if _what.contains("menu"):
		await _menu()
	if _what.contains("roam"):
		await _roam()


## Take the range away and put the yard there.
func _enter() -> void:
	var started := Time.get_ticks_msec()
	main.map.queue_free()
	await get_tree().process_frame
	yard = (load("res://maps/drydock/drydock.tscn") as PackedScene).instantiate()
	main.add_child(yard)
	main.map = yard
	print("load_ms %d" % (Time.get_ticks_msec() - started))
	player.set_collision_mask_value(5, true)
	Events.player_spawned.emit(player)
	Settings.put(&"render_scale", 1.0)
	await ticks(20)


func _shots() -> void:
	for place: Array in PLACES:
		await place_at(place[1], place[2], place[3])
		await snap(place[0])
	var above := Camera3D.new()
	above.projection = Camera3D.PROJECTION_ORTHOGONAL
	above.size = 48.0
	above.position = Vector3(0, 60, 0)
	above.rotation_degrees = Vector3(-90, 0, 0)
	main.add_child(above)
	above.make_current()
	await ticks(3)
	await snap("19_top")
	above.position = Vector3(-34, 26, 26)
	above.projection = Camera3D.PROJECTION_PERSPECTIVE
	above.fov = 62.0
	above.look_at(Vector3(2, -2, -4))
	await ticks(3)
	await snap("20_overview")
	above.queue_free()


## What the yard is made of, heaviest first: triangles of every drawn thing, all copies counted.
func _weights() -> void:
	var rows: Array = []
	var total := 0
	for view: Node in yard.find_children("*", "GeometryInstance3D", true, false):
		var mesh: Mesh = null
		var copies := 1
		if view is MeshInstance3D:
			mesh = (view as MeshInstance3D).mesh
		elif view is MultiMeshInstance3D and (view as MultiMeshInstance3D).multimesh:
			var many := (view as MultiMeshInstance3D).multimesh
			mesh = many.mesh
			copies = many.instance_count if many.visible_instance_count < 0 else many.visible_instance_count
		if mesh == null:
			continue
		var triangles := 0
		for i in mesh.get_surface_count():
			var arrays := mesh.surface_get_arrays(i)
			var index: Variant = arrays[Mesh.ARRAY_INDEX]
			triangles += ((index as PackedInt32Array).size() if index != null else (arrays[Mesh.ARRAY_VERTEX] as PackedVector3Array).size()) / 3
		total += triangles * copies
		var geometry := view as GeometryInstance3D
		rows.append([triangles * copies, "%s %s %d x %d, gone %.0f, shadow %d" % [view.get_parent().name, view.get_meta(&"model", view.get_class()), triangles, copies, geometry.visibility_range_end, geometry.cast_shadow]])
	rows.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	print("weight total %d in %d things" % [total, rows.size()])
	for i in mini(45, rows.size()):
		print("weight %d: %s" % [rows[i][0], rows[i][1]])


## The view from every place one can appear at, as it is when one appears.
func _starts() -> void:
	for i in yard.spawns.size():
		var at := yard.spawns[i].at
		await place_at(at.origin, rad_to_deg(at.basis.get_euler().y), 0.0)
		await snap("start_%02d" % i)


## Close looks at anything: --at=x,y,z,facing,pitch;x,y,z,facing,pitch...
func _look() -> void:
	for argument in OS.get_cmdline_user_args():
		if not argument.begins_with("--at="):
			continue
		var views := argument.trim_prefix("--at=").split(";", false)
		for i in views.size():
			var v := views[i].split_floats(",")
			await place_at(Vector3(v[0], v[1], v[2]), v[3], v[4])
			await snap("look_%02d" % i)


## Clean pictures of the yard for menus and loading screens, saved beside the map.
func _menu() -> void:
	for layer: Node in main.get_children():
		if layer is CanvasLayer:
			(layer as CanvasLayer).visible = false
	var camera := Camera3D.new()
	camera.fov = 58.0
	main.add_child(camera)
	camera.make_current()
	var views := [["overview_yard", Vector3(-31, 17, 17), Vector3(2, -1, -6)], ["overview_hull", Vector3(10.5, 2.4, -10.5), Vector3(-3, 1.2, 0)],
			["overview_quay", Vector3(-19.5, 2.6, -16.6), Vector3(0, 4.6, -15.0)]]
	out = ProjectSettings.globalize_path("res://maps/drydock/")
	for view: Array in views:
		camera.position = view[1]
		camera.look_at(view[2])
		await ticks(10)
		await snap(view[0])
	camera.queue_free()


func _cost() -> void:
	var viewport := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var worst := [0, 0, 0.0]
	for i in 12:
		var place: Array = PLACES[[0, 1, 2, 4, 5, 6, 8, 10, 11, 14, 16, 17][i]]
		await place_at(place[1], place[2], place[3])
		# What the frame costs without the yard is the gun, the sky and the screen display.
		yard.visible = false
		var bare := await _frame_info(viewport)
		yard.visible = true
		var full := await _frame_info(viewport)
		var triangles: int = full[0] - bare[0]
		var draws: int = full[1] - bare[1]
		print("cost %s: %d triangles, %d draws, %.1f ms of %.1f" % [place[0], triangles, draws, full[2] - bare[2], full[2]])
		worst = [maxi(worst[0], triangles), maxi(worst[1], draws), maxf(worst[2], full[2] - bare[2])]
	print("worst, the yard alone with shadows: %d triangles, %d draws, %.1f ms" % worst)


## Triangles, draw calls (shadows included) and milliseconds of a settled frame.
func _frame_info(viewport: RID) -> Array:
	for k in 4:
		await get_tree().process_frame
	var started := Time.get_ticks_usec()
	for k in 30:
		await get_tree().process_frame
	var ms := (Time.get_ticks_usec() - started) / 30000.0
	var total := [0, 0, ms]
	for kind: RenderingServer.ViewportRenderInfoType in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		total[0] += RenderingServer.viewport_get_render_info(viewport, kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		total[1] += RenderingServer.viewport_get_render_info(viewport, kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	return total


func _ways() -> void:
	var nav := yard.region.get_navigation_map()
	for i in 20:
		await ticks(1)
	var unreachable := 0
	for a in yard.spawns.size():
		for b in yard.spawns.size():
			if a == b:
				continue
			var goal := yard.spawns[b].at.origin
			var path := NavigationServer3D.map_get_path(nav, yard.spawns[a].at.origin, goal, true)
			if path.is_empty() or path[-1].distance_to(goal) > 1.0:
				unreachable += 1
				if unreachable < 8:
					print("no way from %s to %s" % [yard.spawns[a].at.origin, goal])
	print("spawn pairs without a way: %d" % unreachable)
	for area: BattleMap.Area in yard.sites + yard.zones:
		var near := NavigationServer3D.map_get_closest_point(nav, area.at)
		if near.distance_to(area.at) > 1.5:
			print("area %s is off the walkable ground: nearest %s" % [area.title, near])
	_sight(yard.get_world_3d().direct_space_state)
	_openings(yard.get_world_3d().direct_space_state)
	for route: Array in [["quay", Vector3(0, 0, -16)], ["hull", Vector3(1.5, -1.2, -1)], ["sheds", Vector3(-2, 0, 14)]]:
		for index: int in [1, 9]:
			var path := NavigationServer3D.map_get_path(nav, yard.spawns[index].at.origin, route[1], true)
			var length := 0.0
			for i in path.size() - 1:
				length += path[i].distance_to(path[i + 1])
			print("route %s from spawn %d: %.0f m, %.1f s at a run" % [route[0], index, length, length / RUN_SPEED])


## Every start looks down some depth, and no one far across the yard can watch a start.
func _openings(space: PhysicsDirectSpaceState3D) -> void:
	var nav := yard.region.get_navigation_map()
	var points: Array[Vector3] = []
	for i in 3000:
		points.append(NavigationServer3D.map_get_random_point(nav, 1, true) + Vector3.UP * 1.6)
	var blank := 0
	var watched := 0
	for i in yard.spawns.size():
		var spawn := yard.spawns[i]
		var eye := spawn.at.origin + Vector3.UP * 1.62
		var ahead := PhysicsRayQueryParameters3D.create(eye, eye - spawn.at.basis.z * 60.0, 0b10001)
		var hit := space.intersect_ray(ahead)
		var depth: float = 60.0 if hit.is_empty() else eye.distance_to(hit.position)
		if depth < 8.0:
			blank += 1
			print("spawn %d %s looks at something %.1f m off" % [i, spawn.at.origin, depth])
		if spawn.side == Teams.NONE:
			continue
		var seen := 0
		for from in points:
			# Only places in the other half count: a team may watch its own end.
			if from.x * eye.x < 0.0 and from.distance_to(eye) > 30.0 and space.intersect_ray(PhysicsRayQueryParameters3D.create(from, eye + Vector3.DOWN * 0.3, 1)).is_empty():
				seen += 1
		watched += seen
		if seen > 15:
			print("spawn %d %s is watched from %d far spots" % [i, spawn.at.origin, seen])
	print("spawns facing a wall: %d; spots in the other half that see a team start: %d" % [blank, watched])


## Which starting places can see one another, and how long the views down the yard are.
func _sight(space: PhysicsDirectSpaceState3D) -> void:
	var across := 0
	var within := 0
	for a in yard.spawns.size():
		for b in range(a + 1, yard.spawns.size()):
			var from := yard.spawns[a].at.origin + Vector3.UP * 1.62
			var seen := false
			for height: float in [1.6, 1.0]:
				var to := yard.spawns[b].at.origin + Vector3.UP * height
				seen = seen or space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()
			if seen:
				var one := yard.spawns[a].side
				var other := yard.spawns[b].side
				if one != other and one != Teams.NONE and other != Teams.NONE:
					across += 1
					print("spawns in sight across sides: %d %s and %d %s" % [a, from, b, yard.spawns[b].at.origin])
				else:
					within += 1
	print("spawn pairs in sight: %d across sides, %d within a side" % [across, within])
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var lengths: Array[float] = []
	var nav := yard.region.get_navigation_map()
	for i in 3000:
		var at := NavigationServer3D.map_get_random_point(nav, 1, true) + Vector3.UP * 1.5
		var angle := random.randf() * TAU
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3(cos(angle), 0, sin(angle)) * 80.0, 1))
		# Views end at the fence.
		var edge := 80.0
		if cos(angle) != 0.0:
			edge = minf(edge, (31.0 * signf(cos(angle)) - at.x) / cos(angle))
		if sin(angle) != 0.0:
			edge = minf(edge, (21.6 * signf(sin(angle)) - at.z) / sin(angle))
		lengths.append(edge if hit.is_empty() else minf(edge, at.distance_to(hit.position)))
	lengths.sort()
	print("sight lines: median %.1f m, 75th %.1f, 95th %.1f, longest %.1f" % [lengths[1500], lengths[2250], lengths[2850], lengths[-1]])


func _roam() -> void:
	var rng := RandomNumberGenerator.new()
	var escapes := 0
	var stuck := 0
	var starts: Array[Vector3] = []
	for spawn in yard.spawns:
		starts.append(spawn.at.origin)
	starts.append_array([Vector3(-12.2, 0.45, -1.0), Vector3(2.0, 3.05, 15.0), Vector3(-1.0, -1.15, -2.8), Vector3(14.5, -1.55, -6.5)])
	for run in RUNS:
		rng.seed = run + 1
		await place_at(starts[run % starts.size()], rng.randf_range(-180.0, 180.0))
		var still := 0
		var last := player.global_position
		var tick := 0
		while tick < TICKS:
			var length := rng.randi_range(15, 80)
			var buttons: Array = []
			for pair: Array in [[&"sprint", 0.45], [&"jump", 0.5], [&"crouch", 0.12], [&"prone", 0.06]]:
				if rng.randf() < pair[1]:
					buttons.append(pair[0])
			player.yaw = wrapf(player.yaw + rng.randf_range(-110.0, 110.0), -180.0, 180.0)
			hold(buttons, Vector2(rng.randf_range(-0.4, 0.4), 1.0))
			var from := player.global_position
			var out_of_it := false
			for i in length:
				await get_tree().physics_frame
				var p := player.global_position
				if p.y < -2.0 or absf(p.x) > 31.6 or p.z < -22.6 or p.z > 22.0 or (p.y > 4.6 and player.on_ground):
					out_of_it = true
					break
				last = p
			if out_of_it:
				escapes += 1
				print("run %d: out of the yard near %s" % [run, last.snappedf(0.1)])
				break
			tick += length
			still = still + 1 if player.global_position.distance_to(from) < 0.05 else 0
			if still >= 8:
				stuck += 1
				print("run %d: stuck at %s" % [run, last.snappedf(0.1)])
				break
	print("%d runs, %d escapes, %d times stuck" % [RUNS, escapes, stuck])
