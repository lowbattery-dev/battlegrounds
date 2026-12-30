extends TestDriver
## Takes the views of the maps that the story page shows until a mission has a picture of its own.
## Run with a window: --resolution 1280x720 ... -- --test=story_cards --out=<folder>
## Each picture is "<mission>_<n>.png"; the best go, at 960x540, to art/story/cards/levelN_view.jpg.

## Mission, map, fog, fog colour, ambient light, sun strength, then each view's eye and where it looks.
const SHOTS: Array = [
	[1, 0, 0.012, Color(0.55, 0.62, 0.72), 0.8, 0.6, [[Vector3(-25, 3.2, 8), Vector3(0, 3, -12)], [Vector3(26, 7, 16), Vector3(-6, 1, -6)], [Vector3(-30, 2.2, 3), Vector3(-10, 3, -16)]]],
	[2, 1, -1.0, Color.BLACK, -1.0, -1.0, []],
	[3, 2, -1.0, Color.BLACK, -1.0, -1.0, []],
	[4, 1, 0.09, Color(0.3, 0.3, 0.32), 0.35, 0.05, []],
	[5, 0, 0.035, Color(0.04, 0.06, 0.1), 0.18, 0.06, [[Vector3(-30, 6, -18), Vector3(8, 1, 0)], [Vector3(20, 2, -21), Vector3(-10, 4, 0)]]],
]


func _run() -> void:
	main.leave()
	var eye := Camera3D.new()
	eye.fov = 52.0
	eye.far = 600.0
	add_child(eye)
	for shot: Array in SHOTS:
		var map := MatchMaps.load_map(shot[1])
		add_child(map)
		eye.current = true
		await ticks(6)
		_weather(map, shot)
		var views: Array = shot[6]
		if views.is_empty():
			views = _from_spawns(map)
		for i in views.size():
			eye.global_position = views[i][0]
			eye.look_at(views[i][1])
			await ticks(8)
			await snap("%d_%d" % [shot[0], i])
		remove_child(map)
		map.queue_free()
		await ticks(2)


## Eye height at three places people start, and one look from above the corner.
func _from_spawns(map: BattleMap) -> Array:
	var out: Array = []
	var middle := Vector3(map.plan_rect.get_center().x, 1.5, map.plan_rect.get_center().y)
	for i in [0, map.spawns.size() / 2]:
		var at: Vector3 = map.spawns[i].at.origin + Vector3.UP * 1.7
		out.append([at, at.lerp(middle, 0.7) + Vector3.UP * 0.4])
	var corner := Vector3(map.plan_rect.position.x * 0.8, 9.0, map.plan_rect.end.y * 0.8)
	out.append([corner, middle])
	return out


func _weather(map: BattleMap, shot: Array) -> void:
	for node in map.find_children("*", "WorldEnvironment", true, false):
		var air := (node as WorldEnvironment).environment.duplicate() as Environment
		if shot[2] >= 0.0:
			air.fog_enabled = true
			air.fog_density = shot[2]
			air.fog_light_color = shot[3]
			air.ambient_light_energy = shot[4]
			air.background_energy_multiplier = clampf(shot[4] + 0.1, 0.15, 1.0)
		(node as WorldEnvironment).environment = air
	if shot[5] >= 0.0:
		for node in map.find_children("*", "DirectionalLight3D", true, false):
			(node as DirectionalLight3D).light_energy *= shot[5]
