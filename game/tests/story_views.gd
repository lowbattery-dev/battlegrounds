extends TestDriver
## Looks at mission 1 as built, from chosen places, without playing it.
## Run with a window: -- --test=story_views --out=<folder> [--set=slip,quay,...]

const SAVE := "user://story_test.cfg"
## Set name to views: [name, eye, looks at, field of view].
const SETS := {
	"slip": [["start", Vector3(-28.6, 1.65, 5.8), Vector3(-28.6, 1.2, -6.0), 62.0], ["chain", Vector3(-28.0, 1.2, 3.4), Vector3(-29.0, 0.7, 1.0), 62.0],
			["tower", Vector3(-28.6, 2.95, -4.6), Vector3(-14.0, 14.0, -55.0), 40.0], ["beacon", Vector3(-28.6, 2.95, -4.6), Vector3(-44.0, 4.0, -2.0), 40.0]],
	"top": [["top", Vector3(0.0, 60.0, 0.1), Vector3(0.0, 0.0, 0.0), 58.0], ["east", Vector3(16.0, 6.0, 8.0), Vector3(30.0, 0.0, -2.0), 62.0],
			["north", Vector3(-3.0, 1.65, -9.0), Vector3(14.0, 1.5, -18.0), 68.0], ["dock", Vector3(2.0, 1.65, 9.5), Vector3(-2.0, 1.0, -10.0), 68.0]],
	"office": [["sheds", Vector3(-22.0, 1.65, 3.0), Vector3(-12.0, 1.0, 10.0), 68.0], ["nets", Vector3(-20.5, 1.65, 6.0), Vector3(-13.0, 1.2, 9.5), 62.0],
			["desk", Vector3(-4.6, 1.65, 14.0), Vector3(-2.6, 0.7, 12.0), 62.0], ["tracks", Vector3(-1.0, 1.65, 9.6), Vector3(12.0, 0.0, 8.0), 68.0]],
	"end": [["hut", Vector3(24.8, 1.65, -13.0), Vector3(23.6, 1.0, -18.0), 62.0], ["crane", Vector3(-4.0, 1.65, -9.5), Vector3(1.0, 4.0, -15.4), 68.0],
			["lamp", Vector3(21.0, 1.65, 6.0), Vector3(28.0, 2.6, -0.5), 62.0], ["horn", Vector3(8.0, 1.65, -8.4), Vector3(12.0, 3.0, -11.6), 62.0], ["lock", Vector3(25.2, 1.55, -16.0), Vector3(24.3, 1.0, -18.0), 62.0]],
	# With the lamp lit: the mission's card picture and the end of the mission as the player sees it.
	"lit": [["card", Vector3(23.4, 1.5, 5.6), Vector3(29.5, 2.1, -3.0), 56.0], ["pump", Vector3(29.4, 1.65, 3.0), Vector3(27.6, 1.0, -1.0), 62.0],
			["beam", Vector3(26.0, 2.2, 2.6), Vector3(44.0, 3.0, -10.0), 66.0], ["walk", Vector3(-6.0, 1.65, -4.0), Vector3(-10.0, 3.0, -11.6), 62.0]],
}


## Draw calls and triangles of the last frame.
func _drawn() -> Vector2i:
	return Vector2i(int(Performance.get_monitor(Performance.RENDER_TOTAL_DRAW_CALLS_IN_FRAME)),
			int(Performance.get_monitor(Performance.RENDER_TOTAL_PRIMITIVES_IN_FRAME)))


func _ready() -> void:
	var sets := ["slip", "top"]
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
			DirAccess.make_dir_recursive_absolute(out)
		elif argument.begins_with("--set="):
			sets = Array(argument.trim_prefix("--set=").split(","))
	seed(7)
	main.leave()
	await get_tree().process_frame
	DirAccess.remove_absolute(SAVE)
	var campaign := Campaign.new(SAVE)
	var mission := campaign.start(1, false)
	mission.show_briefing = false
	add_child(mission)
	while not mission.checkpoint_state.has("beat"):
		await get_tree().physics_frame
	player = mission.player
	player.scripted = true
	await ticks(30)
	var eye := Camera3D.new()
	eye.far = 600.0
	add_child(eye)
	eye.current = true
	mission.hud.visible = false
	mission.screen.visible = false
	mission.voice.stop_all()
	for name: String in sets:
		if name == "lit":
			mission.world_set.light_lamp(1.0)
		for view: Array in SETS[name]:
			eye.global_position = view[1]
			eye.fov = view[3]
			eye.look_at(view[2], Vector3.FORWARD if name == "top" and view[0] == "top" else Vector3.UP)
			await ticks(12)
			await snap(view[0])
			# What the mission's own things cost here: with them, then without.
			var with := _drawn()
			mission.world_set.visible = false
			await ticks(3)
			var without := _drawn()
			mission.world_set.visible = true
			print("cost %-8s draws %d (%+d for the mission), triangles %d (%+d)" % [view[0], with.x, with.x - without.x, with.y, with.y - without.y])
	finish()
