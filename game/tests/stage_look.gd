extends TestDriver
## (Temporary, crew stage) pictures of the boathouse from every page's framing.

const StartScreen := preload("res://ui/match/start_screen.gd")


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
	main.open_start_screen()
	var screen: Control = main.start_screen
	var stage: Control = screen._stage
	var started := Time.get_ticks_msec()
	await get_tree().process_frame
	while stage._theatre.shown <= 0.0:
		await get_tree().process_frame
	print("hall shown after ", Time.get_ticks_msec() - started, " ms, since start ", Time.get_ticks_msec())
	var shots: PackedStringArray = ["main"]
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			shots = argument.trim_prefix("--shots=").split(",")
	for i in 90:
		await get_tree().process_frame
	var ports := {"picture": stage._theatre.viewport, "mirror": stage._theatre._mirror, "below": stage._theatre._below, "star": stage._theatre.star, "window": get_viewport()}
	for port: Viewport in ports.values():
		RenderingServer.viewport_set_measure_render_time(port.get_viewport_rid(), true)
	var count := 0
	for shot in shots:
		var wait := 60
		match shot.get_slice(":", 0):
			"main":
				screen.show_page(StartScreen.Page.MAIN)
			"play":
				screen.show_page(StartScreen.Page.SETUP)
			"settings":
				screen.show_page(StartScreen.Page.SETTINGS)
			"kit":
				screen.open_kits(&"primary")
			"shop":
				screen.open_kits(&"primary")
				screen._kits._press(&"primary_parts")
			"story", "rewards":
				screen.show_page(StartScreen.Page.MAIN)
				screen._main.visible = false
				screen._words.visible = false
				stage.show_place(StringName(shot))
			"plain":
				Settings.read_only = true
				Settings.put(&"reflections", false)
				screen.show_page(StartScreen.Page.MAIN)
				wait = 90
			"wait":
				wait = int(shot.get_slice(":", 1))
		for i in wait:
			await get_tree().process_frame
		count += 1
		await snap("%02d_%s" % [count, shot.replace(":", "_")])
		var cost := {}
		for i in 40:
			await get_tree().process_frame
			for named: String in ports:
				var rid: RID = (ports[named] as Viewport).get_viewport_rid()
				cost[named + " gpu"] = cost.get(named + " gpu", 0.0) + RenderingServer.viewport_get_measured_render_time_gpu(rid) / 40.0
				cost[named + " cpu"] = cost.get(named + " cpu", 0.0) + RenderingServer.viewport_get_measured_render_time_cpu(rid) / 40.0
		print(shot, " fps ", Engine.get_frames_per_second(), " size ", stage._theatre.viewport.size, " ms ", cost)
		print("video MB ", Performance.get_monitor(Performance.RENDER_VIDEO_MEM_USED) / 1048576.0, " textures MB ", Performance.get_monitor(Performance.RENDER_TEXTURE_MEM_USED) / 1048576.0,
				" draws ", Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME), " tris ", Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME))
	if "--cost" in OS.get_cmdline_user_args():
		screen.show_page(StartScreen.Page.MAIN)
		var t: Node = stage._theatre
		var sheet: Node3D = t.camera.get_child(0)
		var scatter: Node3D
		for child in t.viewport.get_children():
			if child.get_script() == preload("res://ui/lobby/place/scatter.gd"):
				scatter = child
		var mask: int = t.camera.cull_mask
		var trials: Array = [
			["all", func() -> void: pass, func() -> void: pass],
			["nothing", func() -> void: t.camera.cull_mask = 0, func() -> void: t.camera.cull_mask = mask],
			["only last pass", func() -> void: t.camera.cull_mask = 1 << 19, func() -> void: t.camera.cull_mask = mask],
			["no shadow", func() -> void: t._key_lamps[0].shadow_enabled = false, func() -> void: t._key_lamps[0].shadow_enabled = true],
			["no soldier lamps", func() -> void:
				for lamp in t._key_lamps:
					lamp.visible = false, func() -> void:
				for lamp in t._key_lamps:
					lamp.visible = true],
			["no outside", func() -> void: t._outside.visible = false, func() -> void: t._outside.visible = true],
			["no scatter", func() -> void: scatter.visible = false, func() -> void: scatter.visible = true],
			["all again", func() -> void: pass, func() -> void: pass],
		]
		for trial: Array in trials:
			trial[1].call()
			for i in 20:
				await get_tree().process_frame
			var sum := 0.0
			for i in 60:
				await get_tree().process_frame
				sum += RenderingServer.viewport_get_measured_render_time_gpu(t.viewport.get_viewport_rid())
			print("cost ", trial[0], " ", snappedf(sum / 60.0, 0.1))
			trial[2].call()
	finish()
