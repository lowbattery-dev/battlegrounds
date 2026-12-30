extends TestDriver
## Film sheets of recorded movements: a row of people, each doing one of them, seen at eye height; one row
## of the sheet for each moment asked for.
##   -- --test=moves_preview --who=lantern --clips=weight,talk_calm --at=0.5,3,6 [--armed] [--side] [--far=3.4]
## --who may name several people, taken in turn. A clip may also be point, up, ear, idle or a posture.
## --body shows real soldiers with their guns instead. --face looks at heads from close by.

var _who := "lantern"
var _clips := PackedStringArray(["breathe", "weight", "look_round", "roll_neck", "wait", "shift"])
var _times := PackedFloat32Array([0.5, 2.5, 4.5])
var _armed := false
var _side := false
var _far := 3.4
var _name := "moves"
var _dolls: Array[Doll] = []
var _face := false
var _soldiers := false
var _bodies: Array[Array] = []


class Doll extends Node3D:
	var rig: SoldierRig
	var pose := SoldierPose.new()
	var moves := MovePlayer.new()
	var clip := ""
	## Microseconds the recordings took, without the rig's own solving.
	var spent := 0

	func setup(who: String, what: String, armed: bool) -> void:
		clip = what
		var model := load("res://characters/models/%s.res" % who) as SoldierModel
		rig = SoldierRig.new(model)
		add_child(rig.skeleton)
		var body := MeshInstance3D.new()
		var out := ArrayMesh.new()
		var head := "head 0" if model.meshes.has("head 0") else "head_a 0"
		out.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, SoldierLook._join(model.meshes, ["body 0", head] as Array[String]))
		var person := who != "lantern" and who != "corvane"
		out.surface_set_material(0, PersonLook.material(who) if person else SoldierLook.material(who))
		body.mesh = out
		body.custom_aabb = AABB(Vector3(-1.4, -0.4, -1.6), Vector3(2.8, 2.8, 3.2))
		rig.skeleton.add_child(body)
		body.skin = rig.skin()
		body.skeleton = body.get_path_to(rig.skeleton)
		moves.space = self
		moves.armed = armed
		moves.idle(MovePlayer.WAITING)
		if what in ["sit", "sit_wait", "crouch", "work_table", "read", "hurt_walk", "look_out"]:
			moves.posture(StringName(what))
		elif what == "up":
			moves.arms.hands_up = true
		elif what != "point" and what != "ear" and what != "idle":
			moves.gesture(StringName(what))

	func step(delta: float) -> void:
		if clip == "point" and not moves.arms.pointing():
			moves.arms.point(global_transform * Vector3(-2.0, 0.9, -3.0), 1, 60.0)
		if clip == "ear":
			moves.arms.to_ear(1.0)
		var from := Time.get_ticks_usec()
		moves.tick(delta)
		spent += Time.get_ticks_usec() - from
		pose.reset()
		# The rest hands and feet, for what the recordings leave alone.
		pose.feet = [Vector3(0.12, 0.095, 0.03), Vector3(-0.14, 0.095, -0.08)]
		pose.hands = [Transform3D(Basis.IDENTITY, Vector3(0.14, 1.08, -0.2)), Transform3D(Basis.IDENTITY, Vector3(-0.02, 1.14, -0.42))]
		from = Time.get_ticks_usec()
		moves.lay(pose, rig)
		spent += Time.get_ticks_usec() - from
		rig.solve_trunk(pose)
		rig.solve_limbs(pose)
		from = Time.get_ticks_usec()
		moves.finish(rig)
		spent += Time.get_ticks_usec() - from


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		var value := argument.get_slice("=", 1)
		if argument.begins_with("--who="):
			_who = value
		elif argument.begins_with("--clips="):
			_clips = value.split(",")
		elif argument.begins_with("--at="):
			_times = PackedFloat32Array(Array(value.split(",")).map(func(v: String) -> float: return float(v)))
		elif argument == "--armed":
			_armed = true
		elif argument == "--face":
			_face = true
		elif argument == "--body":
			_soldiers = true
		elif argument == "--side":
			_side = true
		elif argument.begins_with("--far="):
			_far = float(value)
		elif argument.begins_with("--name="):
			_name = value
	Settings.put(&"render_scale", 1.0)
	for child in main.get_children():
		if child is CanvasLayer:
			(child as CanvasLayer).visible = false
	_stage()
	var cells: Array[Image] = []
	var clock := 0.0
	var wide := int(1280.0 / maxf(_clips.size(), 1.0))
	var poses := 0
	for when in _times:
		while clock < when:
			await get_tree().process_frame
			for doll in _dolls:
				doll.step(1.0 / 60.0)
			for pair in _bodies:
				(pair[0] as SoldierBody).show_state(pair[1], 1.0 / 60.0)
			poses += _dolls.size()
			clock += 1.0 / 60.0
		await RenderingServer.frame_post_draw
		var shot := get_viewport().get_texture().get_image()
		cells.append(shot)
	var sheet := Image.create_empty(1280, 720 * cells.size(), false, cells[0].get_format())
	for i in cells.size():
		sheet.blit_rect(cells[i], Rect2i(0, 0, 1280, 720), Vector2i(0, 720 * i))
	sheet.save_jpg(out.path_join(_name + ".jpg"), 0.9)
	var spent := 0
	for doll in _dolls:
		spent += doll.spent
	print("saved ", out.path_join(_name + ".jpg"), " recordings ", spent / maxi(poses, 1), " us a body a frame, column ", wide)


## A bare floor high above the map, two lamps and a camera at eye height.
func _stage() -> void:
	var root := Node3D.new()
	add_child(root)
	root.global_position = Vector3(0.0, 120.0, 0.0)
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(30.0, 30.0)
	floor_mesh.mesh = plane
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.36, 0.37, 0.38)
	floor_mesh.material_override = paint
	root.add_child(floor_mesh)
	var wall := MeshInstance3D.new()
	var back := QuadMesh.new()
	back.size = Vector2(30.0, 12.0)
	wall.mesh = back
	wall.material_override = paint
	wall.position = Vector3(0.0, 5.0, -2.0)
	root.add_child(wall)
	var camera := Camera3D.new()
	camera.fov = 40.0
	root.add_child(camera)
	camera.position = Vector3(0.0, 1.25, _far)
	camera.rotation_degrees.x = -5.0
	if _face:
		camera.position = Vector3(0.0, 1.66, _far)
		camera.rotation_degrees.x = 0.0
	camera.make_current()
	var lamp := OmniLight3D.new()
	lamp.position = Vector3(-1.6, 2.4, 2.0)
	lamp.omni_range = 9.0
	lamp.light_energy = 1.6
	root.add_child(lamp)
	var across := _far * tan(deg_to_rad(camera.fov) * 0.5) * 2.0 * 1.62
	for i in _clips.size():
		if _soldiers:
			_soldier(root, Vector3((i - (_clips.size() - 1) * 0.5) * across / _clips.size(), 0.0, 0.0), _clips[i], _who.split(",")[i % _who.split(",").size()])
			continue
		var doll := Doll.new()
		root.add_child(doll)
		doll.position = Vector3((i - (_clips.size() - 1) * 0.5) * across / _clips.size(), 0.0, 0.0)
		# Facing the camera (their forward is -Z), or showing a side.
		doll.rotation.y = PI * 0.5 if _side else PI
		var people := _who.split(",")
		doll.setup(people[i % people.size()], _clips[i], _armed)
		_dolls.append(doll)


## A real soldier with his rifle, doing one movement as the story's people do.
func _soldier(root: Node3D, at: Vector3, what: String, who: String) -> void:
	var body := SoldierBody.new()
	root.add_child(body)
	if who.begins_with("story_"):
		body.person = who
	body.setup(Teams.LANTERN)
	var state := BodyState.new()
	state.at = root.global_position + at
	state.yaw = 90.0 if _side else 180.0
	state.gun = &"commando"
	body.moves = MovePlayer.new()
	body.moves.space = body
	body.moves.relaxed = true
	body.moves.idle(MovePlayer.WAITING)
	if what == "point":
		body.moves.arms.point(state.at + Vector3(2.0, 0.9, 3.0), 1, 60.0)
	elif what == "ear":
		body.moves.arms.to_ear(60.0)
	elif what in ["sit", "crouch", "work_table", "read", "look_out"]:
		body.moves.posture(StringName(what))
	elif what != "idle":
		body.moves.gesture(StringName(what))
	_bodies.append([body, state])
