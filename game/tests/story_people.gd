extends TestDriver
## The story's people inside a running mission: their own faces and bodies, standing, talking, pointing,
## sitting. Needs a window: -- --test=story_people --out=C:/folder

const WHO: Array[StringName] = [&"marrow", &"ruta", &"pell", &"bas"]

var mission: Mission


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
			DirAccess.make_dir_recursive_absolute(out)
	seed(7)
	Settings.put(&"render_scale", 1.0)
	main.leave()
	await get_tree().process_frame
	DirAccess.remove_absolute("user://people_test.cfg")
	mission = Campaign.new("user://people_test.cfg").start(1, true)
	add_child(mission)
	player = mission.player
	player.scripted = true
	for i in 1800:
		if mission.checkpoint_state.has("beat") and not mission.screen.briefing_up():
			break
		await get_tree().physics_frame
	await _run()
	finish()


func _run() -> void:
	await ticks(60)
	var ahead := Basis(Vector3.UP, deg_to_rad(player.yaw)) * Vector3.FORWARD
	var right := ahead.cross(Vector3.UP)
	var people: Array[Companion] = []
	for i in WHO.size():
		var at := player.global_position + ahead * 3.2 + right * (i - 1.5) * 0.95
		var man := mission.friend(WHO[i], at, player.yaw + 180.0)
		mission.put(man, at, player.yaw + 180.0)
		man.stand()
		people.append(man)
	var camera := Camera3D.new()
	camera.fov = 52.0
	add_child(camera)
	camera.global_position = player.eyes()
	camera.look_at(player.global_position + ahead * 3.2 + Vector3.UP * 1.15)
	camera.make_current()
	await ticks(90)
	for man in people:
		print("saved ", man.display_name, " body '", man.body.person, "' moves ", man.moves != null, " armed ", man.moves.armed if man.moves else false)
	mission.screen.visible = false
	await snap("people_1")
	people[0].gesture(&"talk_calm")
	people[1].point(player.global_position + ahead * 8.0 - right * 6.0 + Vector3.UP * 1.4)
	people[2].gesture(&"shrug")
	people[3].look_at_person(people[0])
	await ticks(75)
	await snap("people_2")
	people[3].look_at_person(null)
	people[2].posture(&"work_table")
	people[0].give_up()
	people[0].team = Teams.LANTERN
	await ticks(100)
	await snap("people_3")
	await _faces(camera, people)


## Each of them close up, at eye height, saying something.
func _faces(camera: Camera3D, people: Array[Companion]) -> void:
	player.visible = false
	for child in mission.get_children():
		if child is CanvasLayer:
			(child as CanvasLayer).visible = false
	camera.fov = 26.0
	for man in people:
		man.pose = &""
		man.posture(&"")
		man.stand()
		man.moves.rest()
	await ticks(60)
	mission.say(&"l1_090")
	for i in people.size():
		var man := people[i]
		man.moves.face.say(&"l1_090")
		var ahead := Basis(Vector3.UP, deg_to_rad(man.yaw)) * Vector3.FORWARD
		var head := man.body.eyes()
		camera.global_position = head + ahead * 0.95 + Vector3.UP * 0.02
		camera.look_at(head + Vector3.DOWN * 0.05)
		man.look_at_person(camera)
		await ticks(33)
		await snap("face_%s" % man.display_name.to_lower())
