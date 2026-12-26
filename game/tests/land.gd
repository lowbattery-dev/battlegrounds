extends TestDriver
## Pictures of the land all round the range, and what a frame there costs.
## Run: godot --fixed-fps 60 --position 4000,4000 --path game -- --test=land --out=C:/folder


func _run() -> void:
	Settings.put(&"render_scale", 1.0)
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	await ticks(90)
	var views := [["n", Vector3(0, 0, -30), 0.0, 0.02], ["ne", Vector3(0, 0, -30), -60.0, 0.05], ["se", Vector3(0, 0, -30), -120.0, 0.08],
			["s", Vector3(0, 0, -30), 180.0, 0.05], ["sw", Vector3(0, 0, -30), 120.0, 0.0], ["nw", Vector3(0, 0, -30), 60.0, 0.0],
			["grass", Vector3(-24, 0, -36), 40.0, -0.3], ["bank", Vector3(-12, 0, -30), 8.0, -0.08], ["yard", Vector3(0, 0, 4.0), -35.0, -0.05]]
	for view: Array in views:
		await place_at(view[1], view[2], view[3])
		var gpu := 0.0
		for i in 60:
			await RenderingServer.frame_post_draw
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(rid)
		print("cost %s gpu %.2f ms, triangles %d, draws %d" % [view[0], gpu / 60.0,
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME),
				RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
		await snap(view[0])
