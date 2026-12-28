extends TestDriver
## The proof of any map, by its number in MatchMaps.LIST. Loads it in place of the range and does what
## is asked after --do=: shots (the map's places at eye height, a top view and an overview), look (the
## spots given with --at=x,y,z,facing,pitch;...), cost (triangles, draw calls and time from those
## places), ways (spawns reach each other, sight lines, route times), roam (wild runs looking for ways
## out and traps) and menu (the pictures the lobby shows, saved beside the map). --only=03,07 takes
## only those places. Run:
##   godot --fixed-fps 60 --position 4000,4000 --path game -- --test=map --map=1 --do=shots --out=folder
## A map may offer test_places() [name, feet, facing, pitch], test_views() [file, from, to],
## test_routes() [name, point], test_starts() and test_ceiling().

const RUNS := 24
const TICKS := 1500
const RUN_SPEED := 5.4

var map: BattleMap
var _what := "shots"
var _number := 1
var _only: PackedStringArray = []
var _at := ""


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--do="):
			_what = argument.trim_prefix("--do=")
		elif argument.begins_with("--map="):
			_number = int(argument.trim_prefix("--map="))
		elif argument.begins_with("--only="):
			_only = argument.trim_prefix("--only=").split(",")
		elif argument.begins_with("--at="):
			_at = argument.trim_prefix("--at=")
	await _enter()
	for part: String in ["shots", "look", "cost", "ways", "menu", "roam"]:
		if _what.contains(part):
			await call("_" + part)


## Take the range away and put the map there.
func _enter() -> void:
	var started := Time.get_ticks_msec()
	main.map.queue_free()
	await get_tree().process_frame
	map = MatchMaps.load_map(_number)
	main.add_child(map)
	main.map = map
	print("load_ms %d" % (Time.get_ticks_msec() - started))
	player.set_collision_mask_value(5, true)
	Events.player_spawned.emit(player)
	Settings.put(&"render_scale", 1.0)
	await ticks(20)


func _places() -> Array:
	if map.has_method(&"test_places"):
		return map.call(&"test_places")
	var places: Array = []
	for i in map.spawns.size():
		var at := map.spawns[i].at
		places.append(["spawn_%02d" % i, at.origin, rad_to_deg(at.basis.get_euler().y), 0.0])
	return places


func _picture(name: String) -> void:
	await RenderingServer.frame_post_draw
	var path := out.path_join(name + ".jpg")
	get_viewport().get_texture().get_image().save_jpg(path, 0.9)
	print("saved ", path)


func _shots() -> void:
	for place: Array in _places():
		if not _only.is_empty() and not _only.has(String(place[0]).get_slice("_", 0)):
			continue
		await place_at(place[1], place[2], place[3])
		await _picture(place[0])
	if not _only.is_empty() and not _only.has("top"):
		return
	var rect := map.plan_rect
	var above := Camera3D.new()
	above.projection = Camera3D.PROJECTION_ORTHOGONAL
	above.size = maxf(rect.size.y, rect.size.x * 9.0 / 16.0) + 2.0
	above.position = Vector3(rect.get_center().x, 60, rect.get_center().y)
	above.rotation_degrees = Vector3(-90, 0, 0)
	main.add_child(above)
	above.make_current()
	await ticks(3)
	await _picture("top")
	above.projection = Camera3D.PROJECTION_PERSPECTIVE
	above.position = Vector3(-rect.size.x * 0.55, rect.size.x * 0.42, rect.size.y * 0.62)
	above.fov = 62.0
	above.look_at(Vector3(2, -2, -3))
	await ticks(3)
	await _picture("above")
	above.queue_free()


func _look() -> void:
	var i := 0
	for spot: String in _at.split(";", false):
		var n := spot.split_floats(",")
		await place_at(Vector3(n[0], n[1], n[2]), n[3] if n.size() > 3 else 0.0, n[4] if n.size() > 4 else 0.0)
		await _picture("look_%02d" % i)
		i += 1


## Clean pictures of the map for the lobby, saved beside it.
func _menu() -> void:
	for layer: Node in main.get_children():
		if layer is CanvasLayer:
			(layer as CanvasLayer).visible = false
	var camera := Camera3D.new()
	camera.fov = 58.0
	main.add_child(camera)
	camera.make_current()
	var folder := ProjectSettings.globalize_path(map.scene_file_path.get_base_dir())
	var views: Array = map.call(&"test_views")
	for i in views.size():
		camera.position = views[i][0]
		camera.look_at(views[i][1])
		await ticks(10)
		await RenderingServer.frame_post_draw
		var path := folder.path_join("overview_%d.png" % (i + 1))
		get_viewport().get_texture().get_image().save_png(path)
		print("saved ", path)
	camera.queue_free()


func _cost() -> void:
	var viewport := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var worst := [0, 0, 0.0]
	for place: Array in _places():
		if not _only.is_empty() and not _only.has(String(place[0]).get_slice("_", 0)):
			continue
		await place_at(place[1], place[2], place[3])
		# What the frame costs without the map is the gun, the sky and the screen display.
		map.visible = false
		var bare := await _frame_info(viewport)
		map.visible = true
		var full := await _frame_info(viewport)
		var triangles: int = full[0] - bare[0]
		var draws: int = full[1] - bare[1]
		print("cost %s: %d triangles, %d draws, %.1f ms of %.1f" % [place[0], triangles, draws, full[2] - bare[2], full[2]])
		worst = [maxi(worst[0], triangles), maxi(worst[1], draws), maxf(worst[2], full[2] - bare[2])]
	print("worst, the map alone with shadows: %d triangles, %d draws, %.1f ms" % worst)
	print("textures %d MB, buffers %d MB" % [Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
			Performance.get_monitor(Performance.RENDER_BUFFER_MEM_USED) / 1048576.0])


## Triangles, draw calls (shadows included) and milliseconds of a settled frame.
func _frame_info(viewport: RID) -> Array:
	for k in 4:
		await get_tree().process_frame
	var started := Time.get_ticks_usec()
	for k in 30:
		await get_tree().process_frame
	var total := [0, 0, (Time.get_ticks_usec() - started) / 30000.0]
	for kind: RenderingServer.ViewportRenderInfoType in [RenderingServer.VIEWPORT_RENDER_INFO_TYPE_VISIBLE, RenderingServer.VIEWPORT_RENDER_INFO_TYPE_SHADOW]:
		total[0] += RenderingServer.viewport_get_render_info(viewport, kind, RenderingServer.VIEWPORT_RENDER_INFO_PRIMITIVES_IN_FRAME)
		total[1] += RenderingServer.viewport_get_render_info(viewport, kind, RenderingServer.VIEWPORT_RENDER_INFO_DRAW_CALLS_IN_FRAME)
	return total


func _ways() -> void:
	var nav := map.region.get_navigation_map()
	await ticks(20)
	var unreachable := 0
	for a in map.spawns.size():
		for b in map.spawns.size():
			if a == b:
				continue
			var goal := map.spawns[b].at.origin
			var path := NavigationServer3D.map_get_path(nav, map.spawns[a].at.origin, goal, true)
			if path.is_empty() or path[-1].distance_to(goal) > 1.0:
				unreachable += 1
				if unreachable < 8:
					print("no way from %s to %s" % [map.spawns[a].at.origin, goal])
	print("spawn pairs without a way: %d" % unreachable)
	for area: BattleMap.Area in map.sites + map.zones:
		var near := NavigationServer3D.map_get_closest_point(nav, area.at)
		if near.distance_to(area.at) > 1.5:
			print("area %s is off the walkable ground: nearest %s" % [area.title, near])
		for spawn in map.spawns:
			if area.title.length() > 1 and spawn.side != Teams.NONE and spawn.at.origin.distance_to(area.at) < 14.0:
				print("zone %s is %.0f m from a start" % [area.title, spawn.at.origin.distance_to(area.at)])
				break
	var space := map.get_world_3d().direct_space_state
	_sight(space)
	_openings(space)
	for route: Array in (map.call(&"test_routes") if map.has_method(&"test_routes") else []):
		for side: int in [Teams.LANTERN, Teams.CORVANE]:
			for spawn in map.spawns:
				if spawn.side != side:
					continue
				var path := NavigationServer3D.map_get_path(nav, spawn.at.origin, route[1], true)
				var length := 0.0
				for i in path.size() - 1:
					length += path[i].distance_to(path[i + 1])
				print("route %s from side %d: %.0f m, %.1f s at a run%s" % [route[0], side, length, length / RUN_SPEED,
						"" if not path.is_empty() and path[-1].distance_to(route[1]) < 1.0 else " (does not arrive)"])
				break


## No start looks at a wall at arm's length, and no one in the other half can watch a team's start.
func _openings(space: PhysicsDirectSpaceState3D) -> void:
	var nav := map.region.get_navigation_map()
	var middle := map.plan_rect.get_center().x
	var points: Array[Vector3] = []
	for i in 3000:
		points.append(NavigationServer3D.map_get_random_point(nav, 1, true) + Vector3.UP * 1.6)
	var blank := 0
	var watched := 0
	for i in map.spawns.size():
		var spawn := map.spawns[i]
		var eye := spawn.at.origin + Vector3.UP * 1.62
		var ahead := PhysicsRayQueryParameters3D.create(eye, eye - spawn.at.basis.z * 60.0, 0b10001)
		var hit := space.intersect_ray(ahead)
		var depth: float = 60.0 if hit.is_empty() else eye.distance_to(hit.position)
		if depth < 7.0:
			blank += 1
			print("spawn %d %s looks at something %.1f m off" % [i, spawn.at.origin, depth])
		if spawn.side == Teams.NONE:
			continue
		var seen := 0
		for from in points:
			if (from.x - middle) * (eye.x - middle) < 0.0 and from.distance_to(eye) > 25.0 and space.intersect_ray(PhysicsRayQueryParameters3D.create(from, eye + Vector3.DOWN * 0.3, 1)).is_empty():
				seen += 1
		watched += seen
		if seen > 15:
			print("spawn %d %s is watched from %d far spots" % [i, spawn.at.origin, seen])
	print("spawns facing a wall: %d; spots in the other half that see a team start: %d" % [blank, watched])


## Which starting places can see one another, and how long the views across the map are.
func _sight(space: PhysicsDirectSpaceState3D) -> void:
	var across := 0
	var within := 0
	for a in map.spawns.size():
		for b in range(a + 1, map.spawns.size()):
			var from := map.spawns[a].at.origin + Vector3.UP * 1.62
			var seen := false
			for height: float in [1.6, 1.0]:
				var to := map.spawns[b].at.origin + Vector3.UP * height
				seen = seen or space.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()
			if not seen:
				continue
			var one := map.spawns[a].side
			var other := map.spawns[b].side
			if one != other and one != Teams.NONE and other != Teams.NONE:
				across += 1
				print("spawns in sight across sides: %s and %s" % [from, map.spawns[b].at.origin])
			else:
				within += 1
	print("spawn pairs in sight: %d across sides, %d within a side" % [across, within])
	var random := RandomNumberGenerator.new()
	random.seed = 5
	var lengths: Array[float] = []
	var nav := map.region.get_navigation_map()
	var rect := map.plan_rect.grow(-0.5)
	var longest := [0.0, Vector3.ZERO, 0.0]
	for i in 3000:
		var at := NavigationServer3D.map_get_random_point(nav, 1, true) + Vector3.UP * 1.5
		var angle := random.randf() * TAU
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at, at + Vector3(cos(angle), 0, sin(angle)) * 90.0, 1))
		# Views end at the edge of the ground.
		var edge := 90.0
		if cos(angle) != 0.0:
			edge = minf(edge, maxf((rect.position.x - at.x) / cos(angle), (rect.end.x - at.x) / cos(angle)))
		if sin(angle) != 0.0:
			edge = minf(edge, maxf((rect.position.y - at.z) / sin(angle), (rect.end.y - at.z) / sin(angle)))
		var length := edge if hit.is_empty() else minf(edge, at.distance_to(hit.position))
		lengths.append(length)
		if length > longest[0]:
			longest = [length, at, rad_to_deg(angle)]
	lengths.sort()
	print("sight lines: median %.1f m, 75th %.1f, 95th %.1f, longest %.1f (from %s at %.0f)" % [lengths[1500], lengths[2250], lengths[2850],
			lengths[-1], (longest[1] as Vector3).snappedf(0.1), longest[2]])


func _roam() -> void:
	var rng := RandomNumberGenerator.new()
	var escapes := 0
	var stuck := 0
	var starts: Array[Vector3] = []
	for spawn in map.spawns:
		starts.append(spawn.at.origin)
	if map.has_method(&"test_starts"):
		starts.append_array(map.call(&"test_starts"))
	var rect := map.plan_rect.grow(-0.2)
	var ceiling: float = map.call(&"test_ceiling") if map.has_method(&"test_ceiling") else 6.0
	for run in RUNS:
		rng.seed = run + 1
		await place_at(starts[run * 7 % starts.size()], rng.randf_range(-180.0, 180.0))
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
				if p.y < map.floor_limit + 2.0 or not rect.has_point(Vector2(p.x, p.z)) or (p.y > ceiling and player.on_ground):
					out_of_it = true
					break
				last = p
			if out_of_it:
				escapes += 1
				print("run %d: out of the map near %s" % [run, last.snappedf(0.1)])
				break
			tick += length
			still = still + 1 if player.global_position.distance_to(from) < 0.05 else 0
			if still >= 8:
				stuck += 1
				print("run %d: stuck at %s" % [run, last.snappedf(0.1)])
				break
	print("%d runs, %d escapes, %d times stuck" % [RUNS, escapes, stuck])
