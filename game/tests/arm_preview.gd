extends TestDriver
## Shows every hand pose holding an object of the size it was made for, from the player's eye and
## from the side, and saves contact sheets. Also a two-arm rifle hold, and the cost of the arms.
## Run: <godot> --fixed-fps 60 --position 4000,4000 --path game -- --test=arm_preview --out=<folder>

const LEFT_POSES: Array[StringName] = [&"guard", &"guard_slim", &"foregrip", &"pump", &"support",
	&"magazine", &"magazine_small", &"slide", &"palm", &"tube", &"flat", &"hook"]
## Poses shown empty, with how the hand is turned (degrees) to be seen well.
const EMPTY_TURN := {&"relaxed": Vector3(10, 20, 55), &"open": Vector3(25, 10, 35), &"reach": Vector3(10, 25, 45),
	&"palm": Vector3(15, 15, 40), &"flat": Vector3(20, 10, 25), &"push": Vector3(5, 55, -75), &"pin": Vector3(5, 55, -75), &"pinch": Vector3(0, 60, -80),
	&"knob": Vector3(0, 60, -80), &"knife": Vector3(10, 50, -85), &"hook": Vector3(20, 45, -40)}
const CELL := Vector2i(384, 288)

var _stage := Node3D.new()


func _run() -> void:
	Settings.put(&"render_scale", 1.0)
	await ticks(20)
	await place_at((main.map.get_node("PlayerSpawn") as Node3D).global_position, 0.0, 0.0)
	for node in player.camera.find_children("*", "Node3D", true, false):
		if node is Viewmodel:
			# The player keeps turning it back on, so send it out of sight instead.
			node.position = Vector3(0.0, -50.0, 0.0)
	for child in main.get_children():
		if child is CanvasLayer:
			child.visible = false
	player.camera.add_child(_stage)
	var names := ViewArm.pose_names()
	for view: Array in [["eye", Basis.IDENTITY], ["side", Basis(Vector3.UP, deg_to_rad(95.0))],
			["under", Basis(Vector3.RIGHT, deg_to_rad(-80.0))]]:
		var sheet := Image.create_empty(CELL.x * 5, CELL.y * 5, false, Image.FORMAT_RGB8)
		for i in names.size():
			var image := await _show(names[i], view[1])
			sheet.blit_rect(image, Rect2i(Vector2i.ZERO, CELL), Vector2i(i % 5, i / 5) * CELL)
		sheet.save_png(out.path_join("poses_%s.png" % view[0]))
		print("saved sheet ", view[0])
	await _joints()
	await _rifle()
	await _cost()


func _clear() -> void:
	for child in _stage.get_children():
		child.free()


func _arm(is_left: bool) -> ViewArm:
	var arm := ViewArm.new()
	arm.left = is_left
	arm.alive = false
	_stage.add_child(arm)
	return arm


func _show(pose: StringName, view: Basis) -> Image:
	_clear()
	var is_left := pose in LEFT_POSES
	var arm := _arm(is_left)
	arm.set_pose(pose, 0.0)
	var side := -1.0 if is_left else 1.0
	var at := Vector3(0.0, -0.045, -0.34)
	var grip := Transform3D(Basis.from_euler(Vector3(0.12, 0.12 * side, 0.0)), at)
	var wrist := arm.wrist_for_grip(grip, pose)
	if EMPTY_TURN.has(pose):
		var turn: Vector3 = EMPTY_TURN[pose] * Vector3(1, side, side) * (PI / 180.0)
		var facing := Basis.from_euler(turn)
		if ViewArm.table().poses[String(pose)].shape == null:
			wrist = Transform3D(facing, at + Vector3(0.02 * side, -0.02, 0.07))
		else:
			# Keep the thing held in the middle of the picture.
			wrist = Transform3D(facing, at - facing * arm.grip_point(pose).origin)
	var elbow := wrist.origin + Vector3(0.14 * side, -0.2, 0.22)
	# Turn the whole picture about the thing held, to look from elsewhere.
	var spin := Transform3D(view if not is_left else view.inverse() if view.x.y == 0.0 and view.y.y == 1.0 else view, Vector3.ZERO)
	var about := Transform3D(Basis.IDENTITY, at) * spin * Transform3D(Basis.IDENTITY, -at)
	arm.aim_elbow(about * elbow)
	arm.place_wrist(about * wrist)
	var shape: Variant = ViewArm.table().poses[String(pose)].shape
	if shape != null:
		arm.add_child(_object(shape, arm.grip_point(pose)))
	for i in 3:
		await get_tree().process_frame
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	# The middle of the screen, a touch low.
	var crop := image.get_region(Rect2i(image.get_width() / 2 - 272, image.get_height() / 2 - 168, 544, 408))
	crop.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	return crop


func _object(shape: Dictionary, grip: Transform3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	var turn := Basis.IDENTITY
	match String(shape.kind):
		"sphere":
			var ball := SphereMesh.new()
			ball.radius = shape.r
			ball.height = shape.r * 2.0
			node.mesh = ball
		"rod":
			var rod := CylinderMesh.new()
			rod.top_radius = shape.r
			rod.bottom_radius = shape.r
			rod.height = shape.half * 2.0
			rod.radial_segments = 32
			node.mesh = rod
			if shape.axis == "z":
				turn = Basis(Vector3.RIGHT, PI / 2)
			elif shape.axis == "x":
				turn = Basis(Vector3.BACK, PI / 2)
		_:
			var box := BoxMesh.new()
			box.size = Vector3(shape.half[0], shape.half[1], shape.half[2]) * 2.0
			node.mesh = box
	var material := ShaderMaterial.new()
	var shader := Shader.new()
	shader.code = "shader_type spatial;\n#include \"res://weapons/viewmodel/view.gdshaderinc\"\n" \
		+ "void vertex() {\n#include \"res://weapons/viewmodel/view_vertex.gdshaderinc\"\n}\n" \
		+ "void fragment() { ALBEDO = vec3(0.09, 0.12, 0.16); ROUGHNESS = 0.4; METALLIC = 0.3; EMISSION = vec3(0.012, 0.016, 0.022); }"
	material.shader = shader
	node.material_override = material
	node.transform = grip * Transform3D(turn, Vector3.ZERO)
	node.extra_cull_margin = 2.0
	return node


## Both arms where they would be on a rifle, at the full screen.
func _rifle() -> void:
	_clear()
	var gun := Transform3D(Basis.from_euler(Vector3(0.03, 0.14, -0.03)), Vector3(0.11, -0.14, -0.36))
	var right := _arm(false)
	right.set_pose(&"trigger", 0.0)
	right.aim_elbow(Vector3(0.27, -0.48, -0.02))
	right.place_wrist(right.wrist_for_grip(gun, &"trigger"))
	var hand := _arm(true)
	hand.set_pose(&"guard", 0.0)
	hand.aim_elbow(Vector3(-0.27, -0.44, -0.1))
	hand.place_wrist(hand.wrist_for_grip(gun * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.035, -0.27)), &"guard"))
	right.add_child(_object({"kind": "box", "half": [0.015, 0.055, 0.0235]}, right.grip_point(&"trigger")))
	var body := _object({"kind": "box", "half": [0.022, 0.03, 0.2]}, Transform3D.IDENTITY)
	body.transform = gun * Transform3D(Basis.IDENTITY, Vector3(0.0, 0.065, -0.14))
	_stage.add_child(body)
	hand.add_child(_object({"kind": "rod", "r": 0.025, "half": 0.11, "axis": "z"}, hand.grip_point(&"guard")))
	for i in 4:
		await get_tree().process_frame
	await snap("rifle_hold")
	# A look at the left hand and watch, turned up as in a reload.
	_clear()
	var up := _arm(true)
	up.set_pose(&"reach", 0.0)
	up.aim_elbow(Vector3(-0.3, -0.3, -0.1))
	up.place_wrist(Transform3D(Basis.from_euler(Vector3(0.75, -0.5, -0.25)), Vector3(-0.105, -0.075, -0.3)))
	var other := _arm(false)
	other.set_pose(&"relaxed", 0.0)
	other.aim_elbow(Vector3(0.3, -0.32, -0.1))
	other.place_wrist(Transform3D(Basis.from_euler(Vector3(0.4, 0.5, -0.9)), Vector3(0.14, -0.085, -0.31)))
	for i in 4:
		await get_tree().process_frame
	await snap("hands_close")


## Every joint through its range: a closing fist, the thumb, the spread and a bent wrist.
func _joints() -> void:
	var sheet := Image.create_empty(CELL.x * 5, CELL.y * 4, false, Image.FORMAT_RGB8)
	for row in 4:
		for step in 5:
			var share := step / 4.0
			var angles := {}
			for digit: String in ["index", "middle", "ring", "pinky"]:
				var spread := 0.0
				if row == 2:
					spread = (share * 2.0 - 1.0) * {"index": -14.0, "middle": -5.0, "ring": 6.0, "pinky": 14.0}[digit]
				var bend := share if row < 2 else 0.0
				angles[digit + "1"] = [spread, bend * 85.0]
				angles[digit + "2"] = [bend * 100.0]
				angles[digit + "3"] = [bend * 70.0]
			var thumb := share if row < 3 else 0.0
			angles["thumb1"] = [thumb * 30.0, thumb * 30.0, thumb * -10.0]
			angles["thumb2"] = [thumb * 45.0]
			angles["thumb3"] = [thumb * 60.0]
			ViewArm.table().poses["_test"] = {"angles": angles, "grip": [1, 0, 0, 0, 1, 0, 0, 0, 1, 0, 0, 0], "shape": null}
			_clear()
			var arm := _arm(false)
			arm.set_pose(&"_test", 0.0)
			# Row by row: fist from the thumb side, fist from the front, spread from above, wrist bend.
			var turn: Vector3 = [Vector3(0, 90, 0), Vector3(15, 165, 0), Vector3(75, 0, 0), Vector3(0, 90, 0)][row]
			var wrist := Transform3D(Basis.from_euler(turn * (PI / 180.0)), Vector3(0.0, -0.045, -0.34))
			if row < 2 or row == 3:
				wrist.origin += wrist.basis.z * 0.07
			else:
				wrist.origin += wrist.basis.z * 0.06
			var back := wrist.basis.z
			if row == 3:
				back = back.rotated(wrist.basis.x, deg_to_rad((share - 0.5) * 130.0))
			arm.aim_elbow(wrist.origin + back * 0.3)
			arm.place_wrist(wrist)
			for i in 3:
				await get_tree().process_frame
			await RenderingServer.frame_post_draw
			var image := get_viewport().get_texture().get_image()
			image.convert(Image.FORMAT_RGB8)
			var crop := image.get_region(Rect2i(image.get_width() / 2 - 272, image.get_height() / 2 - 168, 544, 408))
			crop.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
			sheet.blit_rect(crop, Rect2i(Vector2i.ZERO, CELL), Vector2i(step, row) * CELL)
	ViewArm.table().poses.erase("_test")
	sheet.save_png(out.path_join("joints.png"))
	# The whole sleeve from the side.
	_clear()
	var whole := _arm(true)
	var at := Transform3D(Basis.from_euler(Vector3(0.0, -PI / 2.0, 0.35)), Vector3(0.05, -0.03, -0.45))
	whole.aim_elbow(at.origin + at.basis.z * 0.3)
	whole.place_wrist(at)
	for i in 4:
		await get_tree().process_frame
	await snap("sleeve_side")


func _cost() -> void:
	var arms: Array[Node] = _stage.get_children()
	var began := Time.get_ticks_usec()
	for i in 600:
		for arm: ViewArm in arms:
			# A new pose every few frames, so the fingers never settle.
			if i % 10 == 0:
				arm.set_pose(&"knife" if i % 20 == 0 else &"open", 0.15)
			arm._process(1.0 / 60.0)
			arm.place_wrist(arm.transform)
	print("COST both arms %.3f ms a frame while fingers move" % ((Time.get_ticks_usec() - began) / 600.0 / 1000.0))
	for arm: ViewArm in arms:
		arm.alive = true
	var start := Time.get_ticks_usec()
	for i in 2000:
		for arm: ViewArm in arms:
			arm._process(1.0 / 60.0)
			arm.place_wrist(arm.transform)
	print("COST both arms %.3f ms a frame at rest" % ((Time.get_ticks_usec() - start) / 2000.0 / 1000.0))
	var viewport := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	for shown: bool in [false, true, false, true]:
		_stage.visible = shown
		await ticks(20)
		var total := 0.0
		for i in 60:
			await get_tree().process_frame
			total += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
		print("GPU arms %s: %.2f ms, draw calls %d, primitives %d" % [shown, total / 60.0,
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)])
