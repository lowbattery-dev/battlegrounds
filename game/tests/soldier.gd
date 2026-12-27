extends TestDriver
## Film sheets and measurements of the soldiers. Run (off screen):
## godot --fixed-fps 60 --position 4000,4000 --path game -- --test=soldier --out=C:/folder [--only=walk,lineup]
## Each movement is filmed from the side, the front and above beside a half-metre grid.

const FLOOR := Vector3(0.0, 60.0, 0.0)
const CELL := Vector2i(240, 300)
const COLUMNS := 8
const VIEWS: Array[String] = ["side", "front", "above"]
## The work of the hands is filmed from close by.
const NEAR: Array[String] = ["look", "look_crouched", "aim", "fire", "reload", "reload_shells", "pump", "bolt", "switch", "knife", "grenade", "hit"]
const NEAR_VIEWS: Array[String] = ["side", "front", "quarter"]

var _camera := Camera3D.new()
var _stage := Node3D.new()
var _only := PackedStringArray()
var _worst := {}
## Lowest and highest the head went in each film, standing films only.
var _heads := {}


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			_only = argument.trim_prefix("--only=").split(",")
	Settings.put(&"render_scale", 1.0)
	for child in main.get_children():
		if child is CanvasLayer:
			(child as CanvasLayer).visible = false
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(0.0, 0.0, 200.0)))
	player.visible = false
	_build_stage()
	add_child(_camera)
	_camera.fov = 30.0
	_camera.current = true
	await ticks(20)
	for sheet_name: String in _scenes():
		if _only.is_empty() or sheet_name in _only:
			await _film(sheet_name, _scenes()[sheet_name])
	if _wanted("models"):
		await _models()
	if _wanted("lineup"):
		await _lineup()
	if _wanted("holds"):
		await _holds()
	if _wanted("deaths"):
		await _deaths()
	if _wanted("fit"):
		_fit()
	if _wanted("cost"):
		await _cost()
	for key in _heads:
		print("saved head height ", key, ": %.2f to %.2f m" % [_heads[key][0], _heads[key][1]])
	for key in _worst:
		print("slide ", key, ": worst %.1f cm, mean %.1f cm over %d steps" % [_worst[key].max, _worst[key].sum / maxf(_worst[key].count, 1), _worst[key].count])


func _wanted(what: String) -> bool:
	return _only.is_empty() or what in _only


func _build_stage() -> void:
	add_child(_stage)
	_stage.position = FLOOR
	var floor_mesh := MeshInstance3D.new()
	var plane := PlaneMesh.new()
	plane.size = Vector2(120.0, 120.0)
	floor_mesh.mesh = plane
	var grey := StandardMaterial3D.new()
	grey.albedo_color = Color(0.36, 0.35, 0.33)
	grey.roughness = 0.95
	floor_mesh.material_override = grey
	_stage.add_child(floor_mesh)
	var lines := ImmediateMesh.new()
	lines.surface_begin(Mesh.PRIMITIVE_LINES)
	for i in range(-60, 61):
		var at := i * 0.5
		var shade := Color(0.08, 0.08, 0.08) if i % 2 == 0 else Color(0.22, 0.22, 0.22)
		for pair: Array in [[Vector3(at, 0.004, -30.0), Vector3(at, 0.004, 30.0)], [Vector3(-30.0, 0.004, at), Vector3(30.0, 0.004, at)]]:
			lines.surface_set_color(shade)
			lines.surface_add_vertex(pair[0])
			lines.surface_set_color(shade)
			lines.surface_add_vertex(pair[1])
	lines.surface_end()
	var drawn := MeshInstance3D.new()
	drawn.mesh = lines
	var line_skin := StandardMaterial3D.new()
	line_skin.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	line_skin.vertex_color_use_as_albedo = true
	drawn.material_override = line_skin
	_stage.add_child(drawn)
	var solid := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(120.0, 1.0, 120.0)
	shape.shape = form
	shape.position.y = -0.5
	solid.add_child(shape)
	_stage.add_child(solid)


func _soldier(team: int) -> SoldierBody:
	var body := SoldierBody.new()
	add_child(body)
	var health := Health.new()
	health.name = "Health"
	body.add_child(health)
	body.setup(team, health)
	return body


func _state(at: Vector3 = Vector3.ZERO) -> BodyState:
	var state := BodyState.new()
	state.at = FLOOR + at
	return state


## Name to [seconds to settle, seconds filmed, gun, a function of (state, time)].
func _scenes() -> Dictionary:
	var move := func(velocity: Vector3) -> Callable:
		return func(state: BodyState, _t: float) -> void: state.velocity = velocity
	return {
		"idle": [1.0, 6.0, &"m4a1", func(_s: BodyState, _t: float) -> void: pass],
		"look": [0.5, 3.0, &"m4a1", func(s: BodyState, t: float) -> void:
			s.aim = 1.0
			s.pitch = [0.0, 40.0, 80.0, -40.0, -80.0, 0.0][mini(int(t / 0.5), 5)]],
		"look_crouched": [0.5, 3.0, &"ak47", func(s: BodyState, t: float) -> void:
			s.level = 1.0
			s.pitch = [0.0, 40.0, 80.0, -40.0, -80.0, 0.0][mini(int(t / 0.5), 5)]],
		"reverse": [1.0, 1.4, &"m4a1", func(s: BodyState, t: float) -> void:
			s.velocity = Vector3(0.0, 0.0, move_toward(-4.83, 3.4, maxf(t - 0.2, 0.0) * 30.0))],
		"turn_about": [1.0, 0.8, &"m4a1", func(s: BodyState, t: float) -> void:
			s.yaw = 180.0 if t > 0.05 else 0.0],
		"aim": [0.5, 1.6, &"m4a1", func(s: BodyState, t: float) -> void:
			s.aim = clampf(t / 0.3, 0.0, 1.0)
			s.pitch = sin(maxf(t - 0.5, 0.0) * 5.0) * 55.0],
		"walk": [1.0, 1.0, &"m4a1", move.call(Vector3(0.0, 0.0, -4.83))],
		"walk_back": [1.0, 1.2, &"m4a1", move.call(Vector3(0.0, 0.0, 3.4))],
		"strafe_right": [1.0, 1.0, &"m4a1", move.call(Vector3(3.86, 0.0, 0.0))],
		"strafe_left": [1.0, 1.0, &"m4a1", move.call(Vector3(-3.86, 0.0, 0.0))],
		"walk_diagonal": [1.0, 1.0, &"m4a1", move.call(Vector3(2.9, 0.0, -3.1))],
		"aim_walk": [1.0, 1.4, &"m4a1", func(s: BodyState, _t: float) -> void:
			s.aim = 1.0
			s.velocity = Vector3(0.0, 0.0, -2.4)],
		"sprint": [1.0, 0.8, &"m4a1", func(s: BodyState, _t: float) -> void:
			s.sprinting = true
			s.velocity = Vector3(0.0, 0.0, -7.2)],
		"sprint_pistol": [1.0, 0.8, &"m1911", func(s: BodyState, _t: float) -> void:
			s.sprinting = true
			s.velocity = Vector3(0.0, 0.0, -7.2)],
		"start_stop": [0.5, 2.4, &"m4a1", func(s: BodyState, t: float) -> void:
			s.velocity = Vector3(0.0, 0.0, -4.83 if t > 0.2 and t < 1.4 else 0.0)],
		"turn": [1.0, 2.4, &"m4a1", func(s: BodyState, t: float) -> void:
			s.yaw = clampf((t - 0.2) * 130.0, 0.0, 180.0)],
		"crouch": [0.5, 1.6, &"ak47", func(s: BodyState, t: float) -> void:
			s.level = clampf((t - 0.2) / 0.2, 0.0, 1.0)],
		"crouch_walk": [1.0, 1.2, &"ak47", func(s: BodyState, _t: float) -> void:
			s.level = 1.0
			s.velocity = Vector3(0.0, 0.0, -3.1)],
		"get_down": [0.5, 1.6, &"m4a1", func(s: BodyState, t: float) -> void:
			s.level = clampf((t - 0.2) / 0.55, 0.0, 1.0) * 2.0],
		"get_up": [1.0, 1.6, &"m4a1", func(s: BodyState, t: float) -> void:
			s.level = 2.0 if t <= 0.0 else clampf(1.0 - (t - 0.4) / 0.55, 0.0, 1.0) * 2.0],
		"crawl": [1.0, 2.4, &"m4a1", func(s: BodyState, _t: float) -> void:
			s.level = 2.0
			s.velocity = Vector3(0.0, 0.0, -0.7)],
		"jump": [0.5, 1.2, &"m4a1", func(s: BodyState, t: float) -> void:
			var up := 6.3 * (t - 0.1) - 10.0 * pow(t - 0.1, 2.0)
			s.on_ground = t < 0.1 or up <= 0.0
			s.velocity = Vector3(0.0, 0.0 if s.on_ground else 6.3 - 20.0 * (t - 0.1), -3.0)
			s.at.y = FLOOR.y + maxf(up, 0.0)],
		"climb": [0.5, 1.0, &"m4a1", func(s: BodyState, t: float) -> void:
			var u := clampf((t - 0.15) / 0.5, 0.0, 1.0)
			s.mantling = u > 0.0 and u < 1.0
			s.at.y = FLOOR.y + u * 1.3],
		"dive": [1.0, 1.4, &"m4a1", func(s: BodyState, t: float) -> void:
			var air := t - 0.15
			if air <= 0.0:
				s.sprinting = true
				s.velocity = Vector3(0.0, 0.0, -7.2)
				return
			var up := 2.9 * air - 10.0 * air * air
			s.diving = up > 0.0
			s.on_ground = up <= 0.0
			s.level = clampf(air / 0.16, 0.0, 1.0) * 2.0
			s.at.y = FLOOR.y + maxf(up, 0.0)
			s.velocity = Vector3(0.0, 0.0, -7.4 if up > 0.0 else 0.0)],
		"fire": [1.0, 0.4, &"ak47", func(s: BodyState, t: float) -> void:
			s.shots = int(t * 10.0)],
		"reload": [1.0, 2.4, &"m4a1", func(s: BodyState, t: float) -> void:
			s.gun_state = Weapon.State.RELOADING if t < 2.2 else Weapon.State.READY
			s.reload = clampf(t / 2.2, 0.0, 1.0)],
		"reload_shells": [1.0, 1.0, &"spas12", func(s: BodyState, t: float) -> void:
			s.gun_state = Weapon.State.RELOADING
			s.reload = fmod(t / 0.5, 1.0)],
		"pump": [1.0, 0.8, &"stakeout", func(s: BodyState, t: float) -> void:
			s.shots = 1 if t > 0.02 else 0],
		"bolt": [1.0, 1.2, &"l96a1", func(s: BodyState, t: float) -> void:
			s.shots = 1 if t > 0.02 else 0],
		"switch": [1.0, 1.2, &"m4a1", func(s: BodyState, t: float) -> void:
			s.gun_state = Weapon.State.LOWERING if t > 0.1 and t < 0.45 else Weapon.State.READY
			s.gun = &"m1911" if t >= 0.45 else &"m4a1"],
		"knife": [1.0, 0.8, &"m4a1", func(s: BodyState, t: float) -> void:
			s.stabs = 1 if t > 0.03 else 0],
		"grenade": [1.0, 1.6, &"m4a1", func(s: BodyState, t: float) -> void:
			s.cooking = t > 0.05 and t < 0.8
			s.throws = 1 if t >= 0.8 else 0],
		"hit": [1.0, 0.8, &"m4a1", func(s: BodyState, t: float) -> void:
			s.hit_way = Vector3(0.0, 0.0, 1.0)
			s.hit_zone = &"chest"
			s.hurts = 1 if t > 0.05 else 0],
	}


func _film(sheet_name: String, scene: Array) -> void:
	var body := _soldier(Teams.LANTERN)
	var state := _state()
	state.gun = scene[2]
	var act: Callable = scene[3]
	var step := 1.0 / 60.0
	var drive := func(t: float) -> void:
		act.call(state, t)
		state.at.x += state.velocity.x * step
		state.at.z += state.velocity.z * step
		body.show_state(state, step)
	for i in int(scene[0] * 60.0):
		_look(body, "side", state)
		drive.call(minf(0.0, i * step - scene[0]))
		await get_tree().process_frame
	var frames := int(scene[1] * 60.0)
	var columns := COLUMNS
	var sheet := Image.create(CELL.x * columns, CELL.y * VIEWS.size(), false, Image.FORMAT_RGB8)
	var taken := 0
	var stance := [null, null]
	for i in frames:
		var t := i * step
		# Kept in front of the camera, or it would be posed less often.
		_look(body, "side", state)
		drive.call(t)
		_slide(sheet_name, body, stance)
		if state.level < 0.1 and state.on_ground and not state.diving:
			var head: float = (body.global_transform * body._rig.places[body._rig.id("Head")]).y - FLOOR.y
			var span: Array = _heads.get(sheet_name, [head, head])
			_heads[sheet_name] = [minf(span[0], head), maxf(span[1], head)]
		if i == int(float(taken) * (frames - 1) / (columns - 1)):
			var near := sheet_name in NEAR
			var views := NEAR_VIEWS if near else VIEWS
			for v in views.size():
				_look(body, views[v], state, 2.9 if near else 5.2)
				if near:
					_camera.global_position.y += 0.35
					_camera.look_at(body.global_position + Vector3.UP * 1.3)
				sheet.blit_rect(await _grab(), Rect2i(Vector2i.ZERO, CELL), Vector2i(taken * CELL.x, v * CELL.y))
			taken += 1
		else:
			await get_tree().process_frame
	_save(sheet, sheet_name)
	body.queue_free()


## How far a planted foot creeps while it is on the ground.
func _slide(sheet_name: String, body: SoldierBody, stance: Array) -> void:
	var rig: SoldierRig = body._rig
	var gait: SoldierGait = body._motion.gait
	if body._motion.air > 0.0 or body._motion.dive > 0.0 or body._motion.mantle > 0.0 or body._pose.hips_at.y < 0.45:
		return
	for i in 2:
		var ball: Vector3 = body.global_transform * rig.places[rig.id("ball_" + SoldierRig.SIDES[i])]
		var down := gait.planted[i] and gait.going > 0.9
		if down and stance[i] == null:
			stance[i] = {"at": ball, "far": 0.0}
		elif down:
			stance[i].far = maxf(stance[i].far, Vector2(ball.x - stance[i].at.x, ball.z - stance[i].at.z).length())
		elif stance[i] != null:
			if not _worst.has(sheet_name):
				_worst[sheet_name] = {"max": 0.0, "sum": 0.0, "count": 0}
			var cm: float = stance[i].far * 100.0
			_worst[sheet_name].max = maxf(_worst[sheet_name].max, cm)
			_worst[sheet_name].sum += cm
			_worst[sheet_name].count += 1
			stance[i] = null


func _look(body: SoldierBody, view: String, state: BodyState, distance: float = 5.2) -> void:
	var middle := Vector3(body.global_position.x, FLOOR.y + 0.9 + (state.at.y - FLOOR.y) * 0.5, body.global_position.z)
	if state.level > 1.2:
		middle.y -= 0.5
	_camera.fov = 26.0
	match view:
		"side":
			_camera.global_position = middle + Vector3(distance, 0.25, 0.0)
		"front":
			_camera.global_position = middle + Vector3(0.0, 0.25, -distance)
		"quarter":
			_camera.global_position = middle + Vector3(distance * 0.7, 0.7, -distance * 0.7)
		"back":
			_camera.global_position = middle + Vector3(-distance * 0.6, 0.5, distance * 0.8)
		"above":
			_camera.global_position = middle + Vector3(0.01, distance, 0.0)
	_camera.look_at(middle, Vector3.FORWARD if view == "above" else Vector3.UP)


## The middle of the screen, sized to one cell of a sheet.
func _grab() -> Image:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var high := image.get_height()
	var wide := high * CELL.x / CELL.y
	var part := image.get_region(Rect2i((image.get_width() - wide) / 2, 0, wide, high))
	part.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	return part


func _save(image: Image, sheet_name: String) -> void:
	image.save_png(out.path_join(sheet_name + ".png"))
	print("saved ", sheet_name)


func _settle(body: SoldierBody, state: BodyState, count: int = 45) -> void:
	for i in count:
		body.show_state(state, 1.0 / 60.0)
		await get_tree().process_frame


## Close-ups of every head and pack of both sides.
func _models() -> void:
	for team: int in [Teams.LANTERN, Teams.CORVANE]:
		SoldierBody._made[team] = 0
		var sheet := Image.create(400 * 4, 600 * 3, false, Image.FORMAT_RGB8)
		for variant in 3:
			var body := _soldier(team)
			var state := _state()
			await _settle(body, state)
			var column := 0
			for view: String in ["front", "quarter", "side", "back"]:
				_look(body, view, state, 4.6)
				await RenderingServer.frame_post_draw
				var image := get_viewport().get_texture().get_image()
				image.convert(Image.FORMAT_RGB8)
				sheet.blit_rect(image.get_region(Rect2i(400, 40, 480, 680)).duplicate(), Rect2i(40, 0, 400, 600), Vector2i(column * 400, variant * 600))
				column += 1
			if variant == 0:
				_camera.fov = 12.0
				_camera.global_position = state.at + Vector3(0.9, 1.65, -1.8)
				_camera.look_at(state.at + Vector3(0.0, 1.45, 0.0))
				await snap("head_%s" % Teams.NAMES[team])
				_camera.fov = 30.0
				_camera.global_position = state.at + Vector3(1.4, 1.4, -2.0)
				_camera.look_at(state.at + Vector3(0.0, 1.05, 0.0))
				await snap("close_%s" % Teams.NAMES[team])
			body.queue_free()
		_save(sheet, "models_%s" % Teams.NAMES[team])


## Both sides together at 5, 20 and 50 metres, on the grid and on the range.
func _lineup() -> void:
	for place: Array in [["stage", FLOOR], ["range", Vector3.ZERO]]:
		var origin: Vector3 = place[1]
		if place[0] == "range":
			origin = (main.map.get_node("PlayerSpawn") as Node3D).global_position + Vector3(0.0, 0.0, -2.0)
		for far: float in [5.0, 20.0, 50.0]:
			var bodies: Array[SoldierBody] = []
			var states: Array[BodyState] = []
			for i in 6:
				var body := _soldier(Teams.LANTERN if i < 3 else Teams.CORVANE)
				var state := BodyState.new()
				state.at = origin + Vector3((i - 2.5) * 0.95 + (0.5 if i > 2 else -0.5), 0.0, -far)
				state.yaw = 180.0 + [15.0, -10.0, 0.0, 10.0, -20.0, 0.0][i]
				state.gun = [&"m4a1", &"mp5k", &"l96a1", &"ak47", &"hk21", &"spas12"][i]
				state.level = 1.0 if i == 1 or i == 4 else 0.0
				bodies.append(body)
				states.append(state)
			_camera.fov = 55.0
			_camera.global_position = origin + Vector3(0.0, 1.65, 0.0)
			_camera.look_at(origin + Vector3(0.0, 1.0, -far))
			for frame in 40:
				for i in 6:
					bodies[i].show_state(states[i], 1.0 / 60.0)
				await get_tree().process_frame
			await snap("lineup_%s_%dm" % [place[0], int(far)])
			for body in bodies:
				body.queue_free()
			await get_tree().process_frame


## Every gun, held from the hip and aimed.
func _holds() -> void:
	var ids: Array = Arsenal.IDS.duplicate()
	ids.append_array([&"scarh", &"mp40", &"kar98k", &"barrett", &"intervention"])
	var body := _soldier(Teams.LANTERN)
	var sheet := Image.create(CELL.x * 8, CELL.y * 6, false, Image.FORMAT_RGB8)
	var n := 0
	var page := 0
	for id: StringName in ids:
		if Arsenal.data(id) == null:
			continue
		for aim: float in [0.0, 1.0]:
			var state := _state()
			state.gun = id
			state.aim = aim
			await _settle(body, state, 3)
			_look(body, "quarter" if aim == 0.0 else "side", state, 3.6)
			_camera.fov = 34.0
			sheet.blit_rect(await _grab(), Rect2i(Vector2i.ZERO, CELL), Vector2i(n % 8 * CELL.x, n / 8 * CELL.y))
			n += 1
		if n == 48:
			_save(sheet, "holds_%d" % page)
			page += 1
			n = 0
			sheet.fill(Color.BLACK)
	if n > 0:
		_save(sheet, "holds_%d" % page)
	body.queue_free()


## Deaths by every cause: each row one death over time.
func _deaths() -> void:
	var cases := [
		["chest, standing", &"chest", Vector3(0, 0, 1), 0.7, Vector3.ZERO, 0.0],
		["chest, again", &"chest", Vector3(0, 0, 1), 0.7, Vector3.ZERO, 0.0],
		["head", &"head", Vector3(0, 0, 1), 1.0, Vector3.ZERO, 0.0],
		["from the side", &"chest", Vector3(-1, 0, 0), 1.0, Vector3.ZERO, 0.0],
		["from behind", &"stomach", Vector3(0, 0, -1), 1.0, Vector3.ZERO, 0.0],
		["sprinting", &"limb", Vector3(0, 0, 1), 0.8, Vector3(0, 0, -7.0), 0.0],
		["blast", &"chest", Vector3(1, 0, 0.3), 3.0, Vector3.ZERO, 0.0],
		["crouched", &"chest", Vector3(0, 0, 1), 1.0, Vector3.ZERO, 1.0],
		["lying", &"head", Vector3(0, 0, 1), 1.0, Vector3.ZERO, 2.0],
		["pistol", &"chest", Vector3(0, 0, 1), 0.7, Vector3.ZERO, 0.0, &"pistol"],
		["shotgun close", &"chest", Vector3(0, 0, 1), 1.0, Vector3.ZERO, 0.0, &"heavy"],
		["knife", &"chest", Vector3(0, 0, 1), 2.7, Vector3.ZERO, 0.0, &"knife"],
	]
	var sheet := Image.create(CELL.x * COLUMNS, CELL.y * cases.size(), false, Image.FORMAT_RGB8)
	for row in cases.size():
		var case: Array = cases[row]
		var body := _soldier(Teams.CORVANE if row % 2 else Teams.LANTERN)
		var state := _state()
		state.level = case[5]
		state.velocity = case[4]
		for i in 60:
			state.at += state.velocity / 60.0
			body.show_state(state, 1.0 / 60.0)
			await get_tree().process_frame
		state.down = true
		state.hurts = 1
		state.hit_zone = case[1]
		state.hit_way = case[2]
		state.hit_force = case[3]
		state.hit_kind = case[6] if case.size() > 6 else (&"blast" if case[3] >= 2.9 else &"rifle")
		state.hit_at = state.at + Vector3(0.05, 1.3, 0.0)
		var times := [0, 8, 16, 26, 40, 65, 110, 330]
		var taken := 0
		var at := state.at
		for i in 331:
			body.show_state(state, 1.0 / 60.0)
			if i == times[taken]:
				_camera.fov = 34.0
				# Follow a body that is thrown or carried off.
				var seen := body.lying_at() if body._was_down else at
				seen.y = at.y
				_camera.global_position = seen + Vector3(4.6, 2.2, -2.6)
				_camera.look_at(seen + Vector3(0.0, 0.6, 0.0))
				sheet.blit_rect(await _grab(), Rect2i(Vector2i.ZERO, CELL), Vector2i(taken * CELL.x, row * CELL.y))
				taken = mini(taken + 1, times.size() - 1)
			else:
				await get_tree().physics_frame
		print("death ", case[0], ": resting ", not body._ragdoll.running, ", lies ", (body.lying_at() - at).snapped(Vector3.ONE * 0.01))
		# Coming back to life must leave no trace of the fall.
		state.down = false
		state.velocity = Vector3.ZERO
		state.level = 0.0
		await _settle(body, state, 30)
		var rig: SoldierRig = body._rig
		var head := rig.skeleton.get_bone_global_pose(rig.id("Head")).origin
		print("revived ", case[0], ": head at ", head.snapped(Vector3.ONE * 0.01), ", boxes live ", body._boxes.boxes[0].collision_layer == 4)
		if row == 0:
			_look(body, "front", state)
			await snap("revived")
			body.show_from_inside(true)
			_camera.fov = 75.0
			_camera.global_position = body.eyes()
			_camera.rotation = Vector3(-0.35, deg_to_rad(state.yaw), 0.0)
			await snap("from_inside")
		body.queue_free()
		await get_tree().process_frame
	_save(sheet, "deaths")


## How far the skin strays from the hitboxes, in several poses.
func _fit() -> void:
	var body := _soldier(Teams.LANTERN)
	var model := SoldierLook.model("lantern")
	var arrays := (model.meshes["body 0"] as ArrayMesh).surface_get_arrays(0)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var scenes := _scenes()
	for pose_name: String in ["idle", "aim", "walk", "sprint", "crouch_walk", "crawl", "knife", "grenade", "dive"]:
		var scene: Array = scenes[pose_name]
		var state := _state()
		state.gun = scene[2]
		_look(body, "side", state)
		for i in 90:
			(scene[3] as Callable).call(state, maxf(i / 60.0 - 1.0, 0.0))
			body.show_state(state, 1.0 / 60.0)
		var rig: SoldierRig = body._rig
		var outside := PackedFloat32Array()
		for v in range(0, verts.size(), 3):
			var at := Vector3.ZERO
			for k in 4:
				var bone := bones[v * 4 + k]
				at += (rig.places[bone] + rig.turns[bone] * (verts[v] - rig.rest[bone])) * weights[v * 4 + k]
			var nearest := 9.0
			for box in body._boxes.boxes:
				nearest = minf(nearest, _distance(box, at))
			outside.append(maxf(nearest, 0.0))
		outside.sort()
		var over := 0
		for d in outside:
			over += int(d > 0.02)
		print("fit %s: %.1f%% of the skin over 2 cm outside, 95th %.1f cm, worst %.1f cm" % [pose_name,
				100.0 * over / outside.size(), outside[int(outside.size() * 0.95)] * 100.0, outside[-1] * 100.0])
	body.queue_free()


## Distance from a point in the body's space to the surface of a hitbox; negative inside.
func _distance(box: Hitbox, at: Vector3) -> float:
	var shape := (box.get_child(0) as CollisionShape3D).shape
	var p := box.transform.affine_inverse() * at
	if shape is CapsuleShape3D:
		var half: float = shape.height * 0.5 - shape.radius
		return p.distance_to(Vector3(0.0, clampf(p.y, -half, half), 0.0)) - shape.radius
	var q: Vector3 = p.abs() - (shape as BoxShape3D).size * 0.5
	return q.max(Vector3.ZERO).length() + minf(maxf(q.x, maxf(q.y, q.z)), 0.0)


## Script time and frame time with twelve soldiers running about in front of the camera.
func _cost() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var viewport := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(viewport, true)
	var origin := (main.map.get_node("PlayerSpawn") as Node3D).global_position + Vector3(0.0, 0.0, -2.0)
	_camera.fov = 75.0
	_camera.global_position = origin + Vector3(0.0, 1.65, 0.0)
	_camera.look_at(origin + Vector3(0.0, 1.0, -10.0))
	var base := await _timed([], [], viewport)
	var bodies: Array[SoldierBody] = []
	var states: Array[BodyState] = []
	for i in 12:
		var body := _soldier(Teams.LANTERN if i < 6 else Teams.CORVANE)
		var state := BodyState.new()
		state.at = origin + Vector3((i % 4 - 1.5) * 2.2, 0.0, -4.0 - (i / 4) * 7.0)
		state.gun = [&"m4a1", &"ak47", &"mp5k", &"l96a1"][i % 4]
		bodies.append(body)
		states.append(state)
	var with := await _timed(bodies, states, viewport)
	print("cost: without soldiers gpu %.2f ms; with 12 gpu %.2f ms (+%.2f), script %.2f ms a frame, +%d draws, +%d triangles" % [
			base.gpu, with.gpu, with.gpu - base.gpu, with.script, with.draws - base.draws, with.triangles - base.triangles])
	# What the shadows cost, taken turn about so that other work on the machine averages out.
	var ways := {"as made": [1, true], "shadows from the coarsest": [2, true], "no shadows": [1, false]}
	var sums := {}
	for turn in 3:
		for way: String in ways:
			for body in bodies:
				body._shadow.mesh = SoldierLook.mesh(body._side, body._head, body._pack, ways[way][0])
				body._shadow.visible = ways[way][1]
			var got := await _timed(bodies, states, viewport)
			sums[way] = sums.get(way, 0.0) + got.gpu / 3.0
	for way: String in sums:
		print("cost, %s: gpu %.2f ms" % [way, sums[way]])
	for body in bodies:
		body.queue_free()


func _timed(bodies: Array[SoldierBody], states: Array[BodyState], viewport: RID) -> Dictionary:
	var gpu := 0.0
	var script := 0.0
	var count := 0
	for frame in 240:
		var began := Time.get_ticks_usec()
		for i in bodies.size():
			var way := Vector3(0.0, 0.0, 3.0 if int(frame / 60.0 + i) % 2 == 0 else -3.0)
			states[i].velocity = way
			states[i].at += way / 60.0
			bodies[i].show_state(states[i], 1.0 / 60.0)
		var spent := (Time.get_ticks_usec() - began) / 1000.0
		await RenderingServer.frame_post_draw
		if frame >= 60:
			gpu += RenderingServer.viewport_get_measured_render_time_gpu(viewport)
			script += spent
			count += 1
		await get_tree().process_frame
	return {"gpu": gpu / count, "script": script / count,
			"draws": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME),
			"triangles": RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)}

