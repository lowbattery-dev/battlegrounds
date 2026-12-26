extends TestDriver
## Pictures of the sky, clouds, beams and lens from six places on the range.
## Run: godot --fixed-fps 60 --position 4000,4000 --path game -- --test=sky --out=C:/some/folder
##   [--what=places|beams --at=x,z;x,z|shaft|lens|weather|film|cost --group=... --view=...|probe|scan] [--off]

## name, where, facing (degrees, 0 looks along -z), pitch
const PLACES := [
	["1_line", Vector3(0.0, 0.0, 2.6), 0.0, 4.0],
	["2_right", Vector3(-4.0, 0.0, 9.0), -68.0, 9.0],
	["3_behind", Vector3(0.0, 0.0, 14.0), 225.0, 8.0],
	["4_yard", Vector3(2.0, 0.0, 22.0), -112.0, 14.0],
	["5_sea", Vector3(-26.0, 0.0, 2.0), 90.0, 6.0],
	["6_sky", Vector3(0.0, 0.0, -20.0), -60.0, 28.0],
]


func _run() -> void:
	Settings.put(&"render_scale", 1.0)
	var what := "places"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--what="):
			what = argument.trim_prefix("--what=")
		if argument == "--off":
			for key: StringName in [&"clouds", &"sun_beams", &"lens"]:
				Settings.put(key, false)
	await ticks(90)
	if what == "probe":
		_probe()
		return
	if what == "scan":
		var dome := (get_tree().get_first_node_in_group(&"atmosphere") as MapAtmosphere).dome()
		var keep := dome.weather.start
		for sx in range(0, 9000, 450):
			for sy in range(0, 9000, 450):
				dome.weather.start = Vector2(sx, sy)
				var line := ""
				var lit: Array[float] = []
				for t in range(0, 121, 5):
					dome.weather.start = Vector2(sx, sy) + dome.weather.wind * t
					lit.append(dome.sun_at(Vector3(0, 1.6, 2.6)))
				var early := 0.0
				for i in 6:
					early += lit[i] / 6.0
				if early > 0.97 and lit.slice(8, 16).min() < 0.15 and lit.slice(16).max() > 0.9:
					for v in lit:
						line += str(int(v * 9.0))
					print("probe start %d %d %s" % [sx, sy, line])
		dome.weather.start = keep
		return
	if what == "cost":
		await _cost()
		return
	if what == "shaft":
		await _shaft()
		return
	if what == "lens":
		await _lens()
		return
	if what == "weather":
		await _weather()
		return
	if what == "shade":
		await _shade()
		return
	if what == "drydock":
		await _drydock()
		return
	if what == "film":
		await _film()
		return
	if what == "beams":
		await _beams()
		return
	for place: Array in PLACES:
		# The same piece of sky whether or not the pictures took longer to draw.
		await place_at(place[1], place[2], place[3])
		await ticks(30)
		await snap(place[0])


func _sun_way() -> Vector3:
	return (get_tree().get_first_node_in_group(&"atmosphere") as MapAtmosphere).sun_way()


## Places where something half covers the sun: good ground for beams.
func _probe() -> void:
	var way := _sun_way()
	var right := way.cross(Vector3.UP).normalized()
	var up := right.cross(way)
	var found := {}
	for ix in range(-60, 57):
		for iz in range(-60, 57):
			var at := Vector3(ix * 0.5, 1.62, iz * 0.5)
			var blocked := 0
			var near := 1000.0
			for i in 17:
				var a := i * TAU / 8.0
				var r := 0.0 if i == 16 else (0.07 if i < 8 else 0.14)
				var to := at + (way + (right * cos(a) + up * sin(a)) * r).normalized() * 200.0
				var hit := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at, to, 1))
				if hit:
					blocked += 1
					near = minf(near, at.distance_to(hit.position))
			if blocked >= 9 and blocked <= 13 and near > 3.0:
				var cell := Vector2i(floori(at.x / 6.0), floori(at.z / 6.0))
				if not found.has(cell):
					found[cell] = true
					print("probe %.1f %.1f blocked %d near %.1f" % [at.x, at.z, blocked, near])


## The sun half hidden: each spot with and without the beams.
func _beams() -> void:
	var way := _sun_way()
	var facing := rad_to_deg(atan2(-way.x, -way.z))
	var rise := rad_to_deg(asin(way.y))
	var spots: Array[Vector3] = []
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--at="):
			for pair in argument.trim_prefix("--at=").split(";"):
				var n := pair.split(",")
				spots.append(Vector3(n[0].to_float(), 0.0, n[1].to_float()))
	for i in spots.size():
		await place_at(spots[i], facing + 6.0, rise - 6.0)
		await ticks(40)
		await snap("beam_%d" % i)
		Settings.put(&"sun_beams", false)
		await ticks(20)
		await snap("beam_%d_off" % i)
		Settings.put(&"sun_beams", true)


# ---------------------------------------------------------------- cost

## GPU time of a frame (the screen and the cloud pictures), its wall-clock time, and the
## render thread's CPU time, averaged over some frames.
func _sample(frames: int) -> Vector3:
	var atmosphere := get_tree().get_first_node_in_group(&"atmosphere") as MapAtmosphere
	var rids: Array[RID] = [get_viewport().get_viewport_rid()]
	if atmosphere.dome() != null:
		for view in atmosphere.dome().viewports():
			rids.append(view.get_viewport_rid())
	for rid in rids:
		RenderingServer.viewport_set_measure_render_time(rid, true)
	for i in 12:
		await RenderingServer.frame_post_draw
	var gpu := 0.0
	var cpu := 0.0
	var began := Time.get_ticks_usec()
	for i in frames:
		await RenderingServer.frame_post_draw
		for k in rids.size():
			# A picture not drawn this frame still reports its last time.
			if k > 0 and (atmosphere.dome().viewports()[k - 1] != atmosphere.dome().drawing()):
				continue
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(rids[k])
			cpu += RenderingServer.viewport_get_measured_render_time_cpu(rids[k])
	var wall := (Time.get_ticks_usec() - began) / 1000.0
	return Vector3(gpu / frames, wall / frames, cpu / frames)


func _compare(label: String, set_on: Callable, set_off: Callable) -> void:
	var on: Array[Vector3] = []
	var off: Array[Vector3] = []
	for turn in 9:
		set_on.call()
		on.append(await _sample(60))
		set_off.call()
		off.append(await _sample(60))
	set_on.call()
	var a := _middle(on)
	var b := _middle(off)
	var spread: Array[String] = []
	for i in on.size():
		spread.append("%.2f" % (on[i].x - off[i].x))
	print("cost %s: gpu on %.2f off %.2f diff %.2f ms | frame %.2f/%.2f | render cpu %.2f/%.2f | rounds %s" % [
			label, a.x, b.x, a.x - b.x, a.y, b.y, a.z, b.z, " ".join(spread)])


func _middle(all: Array[Vector3]) -> Vector3:
	var out_of := Vector3.ZERO
	for axis in 3:
		var values: Array[float] = []
		for one in all:
			values.append(one[axis])
		values.sort()
		out_of[axis] = values[values.size() / 2]
	return out_of


func _switch(key: StringName, value: bool) -> Callable:
	return func() -> void: Settings.put(key, value)


func _cost() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	Settings.put(&"render_scale", float(Settings.RANGES[&"render_scale"][0]))
	var atmosphere := get_tree().get_first_node_in_group(&"atmosphere") as MapAtmosphere
	var way := atmosphere.sun_way()
	var facing := rad_to_deg(atan2(-way.x, -way.z))
	var group := "all"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--group="):
			group = argument.trim_prefix("--group=")
	var views := [
		["line", Vector3(0.0, 0.0, 2.6), 0.0, 4.0],
		["sky", Vector3(0.0, 0.0, -20.0), -60.0, 28.0],
		["sun", Vector3(0.0, 0.0, 14.0), facing + 8.0, 14.0],
	]
	if group == "shaft":
		var beam := _add_shaft()
		for view: Array in [["across-room", Vector3(20.6, 0.02, 10.2), -74.0, 4.0], ["inside-beam", Vector3(25.3, 0.02, 4.3), -122.0, 16.0]]:
			await place_at(view[1], view[2], view[3])
			await _compare((view[0] as String) + " light_shaft",
					func() -> void: beam.visible = true,
					func() -> void: beam.visible = false)
		return
	var only := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--view="):
			only = argument.trim_prefix("--view=")
	for view: Array in views:
		if only != "" and only != view[0]:
			continue
		await place_at(view[1], view[2], view[3])
		var name_of: String = view[0]
		var weather := atmosphere.weather
		var shade := weather.shade
		if group == "clouds" or group == "all":
			await _compare(name_of + " clouds", _switch(&"clouds", true), _switch(&"clouds", false))
			atmosphere = get_tree().get_first_node_in_group(&"atmosphere") as MapAtmosphere
		if group == "split":
			var held := atmosphere.dome()
			var env := (atmosphere.get_children().filter(func(n: Node) -> bool: return n is WorldEnvironment)[0] as WorldEnvironment).environment
			var living := env.sky.sky_material
			var photo := atmosphere.get(&"_photo") as ShaderMaterial
			await _compare(name_of + " dome-drawing",
					func() -> void: held.set_process(true),
					func() -> void: held.set_process(false))
			await _compare(name_of + " sky-lookup-vs-photo",
					func() -> void: env.sky.sky_material = living,
					func() -> void: env.sky.sky_material = photo)
		if group == "strip":
			var held := atmosphere.dome()
			for view_of in held.viewports():
				RenderingServer.viewport_set_measure_render_time(view_of.get_viewport_rid(), true)
			for i in 30:
				await RenderingServer.frame_post_draw
			var times: Array[float] = []
			for i in 400:
				var drawn := held.drawing()
				await RenderingServer.frame_post_draw
				times.append(RenderingServer.viewport_get_measured_render_time_gpu(drawn.get_viewport_rid()))
			times.sort()
			print("cost strip: median %.3f mean-of-middle %.3f p90 %.3f ms" % [times[200],
					times.slice(40, 360).reduce(func(a: float, b: float) -> float: return a + b, 0.0) / 320.0, times[360]])
		if group == "together":
			await _compare(name_of + " all-three",
					func() -> void:
						for key: StringName in [&"clouds", &"sun_beams", &"lens"]:
							Settings.put(key, true),
					func() -> void:
						for key: StringName in [&"clouds", &"sun_beams", &"lens"]:
							Settings.put(key, false))
			atmosphere = get_tree().get_first_node_in_group(&"atmosphere") as MapAtmosphere
		if group == "shadows" or group == "all":
			await _compare(name_of + " cloud-shadows",
					func() -> void: weather.shade = shade,
					func() -> void: weather.shade = 0.0)
		if group == "beams" or group == "all":
			await _compare(name_of + " sun_beams", _switch(&"sun_beams", true), _switch(&"sun_beams", false))
		if group == "lens" or group == "all":
			await _compare(name_of + " lens", _switch(&"lens", true), _switch(&"lens", false))
		if group == "script" or group == "all":
			var dome := atmosphere.dome()
			var lens := main.find_children("*", "", true, false).filter(func(n: Node) -> bool: return n is Lens)[0] as Lens
			var began := Time.get_ticks_usec()
			for i in 500:
				dome._process(0.0)
			var dome_ms := (Time.get_ticks_usec() - began) / 500000.0
			began = Time.get_ticks_usec()
			for i in 500:
				lens._process(0.0)
			print("cost %s script: sky_dome %.3f ms, lens %.3f ms" % [name_of, dome_ms, (Time.get_ticks_usec() - began) / 500000.0])


# ---------------------------------------------------------------- the dark room

## A high slit window in the east wall of the yard's roofed room.
func _add_shaft() -> LightShaft:
	var beam := LightShaft.new(Vector2(1.2, 0.55), 6.8, -_sun_way())
	beam.pane = true
	beam.position = Vector3(27.86, 2.45, 5.9)
	beam.rotation.y = -PI * 0.5
	main.map.add_child(beam)
	return beam


func _shaft() -> void:
	var beam := _add_shaft()
	await place_at(Vector3(20.6, 0.02, 10.2), -74.0, 4.0)
	await ticks(40)
	await snap("shaft_room")
	beam.visible = false
	await ticks(5)
	await snap("shaft_room_off")
	beam.visible = true
	await place_at(Vector3(23.8, 0.02, 3.8), -138.0, 3.0)
	await ticks(30)
	await snap("shaft_across")
	await place_at(Vector3(25.3, 0.02, 4.3), -122.0, 16.0)
	await ticks(30)
	await snap("shaft_inside")
	# Where the beam lands, seen from under the window.
	var camera := Camera3D.new()
	camera.fov = 75.0
	add_child(camera)
	camera.look_at_from_position(Vector3(27.4, 2.6, 6.4), Vector3(21.0, 0.2, 2.6))
	camera.make_current()
	await ticks(20)
	await snap("shaft_pool")
	_seek((get_tree().get_first_node_in_group(&"atmosphere") as MapAtmosphere).dome(), false)
	await ticks(180)
	await snap("shaft_pool_cloud")
	camera.queue_free()


# ---------------------------------------------------------------- lens

## Lamps, a shot of our own, a flash, a blast, aiming, and film bars.
func _lens() -> void:
	# Where the bulbs of the range really are.
	for at: Vector3 in [Vector3(-2.4, 2.56, 0.55), Vector3(2.4, 2.56, 0.55), Vector3(23.5, 2.86, 4.5), Vector3(23.5, 2.86, 7.9), Vector3(23.5, 2.86, 11.3)]:
		var bulb := Marker3D.new()
		bulb.position = at
		main.map.add_child(bulb)
		Lens.register_lamp(bulb, Color("ffd9a6"))
	await place_at(Vector3(23.5, 0.02, 11.8), 0.0, 12.0)
	await ticks(30)
	await snap("lamp_room")
	Settings.put(&"lens", false)
	await ticks(5)
	await snap("lamp_room_off")
	Settings.put(&"lens", true)
	await place_at(Vector3(-1.0, 0.0, 3.2), 0.0, 3.0)
	await ticks(30)
	await snap("lamp_line")
	hold([&"fire"])
	for i in 4:
		await ticks(2)
		await snap("fire_%d" % i)
	hold([&"aim"])
	await ticks(45)
	await snap("aim")
	Settings.put(&"lens", false)
	await ticks(5)
	await snap("aim_off")
	Settings.put(&"lens", true)
	hold([])
	await ticks(40)
	Fx.explosion(Vector3(3.0, 0.2, -14.0), 5.0)
	Lens.flash(Vector3(3.0, 0.7, -14.0), 1.0)
	await ticks(2)
	await snap("blast")
	var way := _sun_way()
	await place_at(Vector3(0.0, 0.0, 14.0), rad_to_deg(atan2(-way.x, -way.z)) + 14.0, 14.0)
	await ticks(30)
	await snap("sun_plain")
	Lens.film(true)
	await ticks(14)
	await snap("sun_film_coming")
	await ticks(40)
	await snap("sun_film")
	Lens.film(false)


# ---------------------------------------------------------------- other maps' weather

## Each map's weather tried on the range.
func _weather() -> void:
	var old := get_tree().get_first_node_in_group(&"atmosphere") as MapAtmosphere
	var presets := {"dawn": SkyWeather.dawn(), "snow": SkyWeather.snow(), "storm": SkyWeather.storm()}
	var lights := {"dawn": [11.0, "ff9e5c", 1.5], "snow": [12.0, "c3cbe4", 0.7], "storm": [24.0, "d8dccf", 0.8]}
	for preset: String in presets:
		old.queue_free()
		await ticks(3)
		var atmosphere := MapAtmosphere.new()
		atmosphere.weather = presets[preset]
		atmosphere.sun_height = lights[preset][0]
		atmosphere.sun_color = Color(lights[preset][1] as String)
		atmosphere.sun_energy = lights[preset][2]
		main.map.add_child(atmosphere)
		old = atmosphere
		var way := atmosphere.sun_way()
		await place_at(Vector3(0.0, 0.0, 14.0), rad_to_deg(atan2(-way.x, -way.z)) + 22.0, 13.0)
		await ticks(40)
		await snap(preset + "_sunward")
		await place_at(Vector3(0.0, 0.0, 2.6), 0.0, 6.0)
		await ticks(40)
		await snap(preset + "_line")


# ---------------------------------------------------------------- cloud over the sun

## The same places in sunshine and with a cloud over the sun.
func _shade() -> void:
	var places := [["line", Vector3(0.0, 0.0, 2.6), 0.0, 2.0], ["room", Vector3(23.5, 0.02, 11.8), 0.0, 4.0],
			["yard", Vector3(2.0, 0.0, 22.0), -112.0, 4.0]]
	var atmosphere := get_tree().get_first_node_in_group(&"atmosphere") as MapAtmosphere
	for place: Array in places:
		await place_at(place[1], place[2], place[3])
		for lit: bool in [true, false]:
			_seek(atmosphere.dome(), lit)
			await ticks(180)
			print("probe %s sun %.2f" % [place[0], atmosphere.dome().sun_at(player.global_position)])
			await snap("%s_%s" % [place[0], "sun" if lit else "cloud"])


## Blow the clouds on until the sun at the player is clear, or shut.
func _seek(dome: SkyDome, lit: bool) -> void:
	var start := dome.weather.start
	for second in 600:
		dome.weather.start = start + dome.weather.wind * second
		var through := dome.sun_at(player.global_position)
		if (through > 0.98) if lit else (through < 0.03):
			break
	dome.skip(0.0)


# ---------------------------------------------------------------- the match map

## Drydock with its own photograph (as shipped) and with the dawn weather.
func _drydock() -> void:
	var yard: Node
	for dawn: bool in [false, true]:
		main.map.queue_free()
		await get_tree().process_frame
		yard = (load("res://maps/drydock/drydock.tscn") as PackedScene).instantiate()
		main.add_child(yard)
		main.map = yard
		await ticks(5)
		var air := get_tree().get_nodes_in_group(&"atmosphere").back() as MapAtmosphere
		if dawn:
			air.weather = SkyWeather.dawn()
			air.call(&"_show_clouds")
		Events.player_spawned.emit(player)
		var label := "dawn" if dawn else "photo"
		# Places of tests/drydock.gd, looking a little higher to take in the sky.
		for view: Array in [["start", Vector3(-28.6, 0.05, -10.0), -90.0, 9.0], ["quay", Vector3(-9.0, 0.05, -15.0), -68.0, 14.0],
				["dock", Vector3(-9.5, 0.05, -8.6), -135.0, 6.0], ["east", Vector3(28.6, 0.05, -4.0), 90.0, 10.0]]:
			await place_at(view[1], view[2], view[3])
			await ticks(20)
			await snap("%s_%s" % [label, view[0]])
			# And with a cloud over the sun: gun and yard must go down together.
			if air.dome() != null and view[0] == "east":
				_seek(air.dome(), false)
				await ticks(180)
				await snap("dawn_east_cloud")
				_seek(air.dome(), true)


# ---------------------------------------------------------------- film

## One minute from a mast above the range: the clouds drift and their shadows cross the ground.
func _film() -> void:
	var camera := Camera3D.new()
	camera.fov = 68.0
	camera.far = 1200.0
	add_child(camera)
	camera.look_at_from_position(Vector3(24.0, 22.0, 46.0), Vector3(-10.0, 5.0, -30.0))
	camera.make_current()
	player.viewmodel.process_mode = Node.PROCESS_MODE_DISABLED
	player.viewmodel.visible = false
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(-30.0, 0.0, 20.0)))
	(main.get(&"_hud") as CanvasLayer).visible = false
	var dome := (get_tree().get_first_node_in_group(&"atmosphere") as MapAtmosphere).dome()
	dome.skip(28.0)
	await ticks(20)
	var count := 0
	for tick in 3600:
		await get_tree().physics_frame
		if tick % 5 == 0:
			await RenderingServer.frame_post_draw
			get_viewport().get_texture().get_image().save_jpg(out.path_join("f_%04d.jpg" % count), 0.92)
			count += 1
	print("probe film frames ", count)
