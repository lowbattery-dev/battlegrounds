extends TestDriver
## Takes pictures of one gun in every pose and tiles them into sheets, so a modeller can check
## the work in one go. Run (add --full to also keep every picture at full size):
## godot --fixed-fps 60 --position 4000,4000 --path game -- --test=gun_preview --gun=m4a1 --out=C:/some/folder
## Several guns after each other: --gun=m4a1,ak47. A quick look at each in one small sheet: --only=row.
## Films of what moves, a picture every few ticks: --only=throw,stab,film (the reload from empty),
## life (the first draw, the look over after quiet seconds, and close to a wall).

const GunView := preload("res://weapons/viewmodel/gun_view.gd")
const Arms := preload("res://weapons/viewmodel/arms.gd")
const GUN_SHADER := preload("res://weapons/viewmodel/gun.gdshader")
const CELL := Vector2i(426, 240)
const COLUMNS := 4
const FRAG_HOLD := 1.0

var _cells: Array[Image] = []
var _label := Label.new()
var _id: StringName = &"m4a1"
var _full := false
## Which sheets to make, from --only=model,part,empty,moves,row.
var _only := PackedStringArray(["model", "part", "empty", "moves"])


func _run() -> void:
	var ids := PackedStringArray([_id])
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--gun="):
			ids = argument.trim_prefix("--gun=").split(",")
		elif argument == "--full":
			_full = true
		elif argument.begins_with("--only="):
			_only = argument.trim_prefix("--only=").split(",")
	Settings.put(&"render_scale", 1.0)
	for child in main.get_children():
		if child is CanvasLayer:
			(child as CanvasLayer).visible = false
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_label.position = Vector2(20, 12)
	_label.add_theme_font_size_override(&"font_size", 36)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 10)
	layer.add_child(_label)
	for id in ids:
		_id = StringName(id)
		await _gun(Arsenal.data(_id))


func _gun(data: WeaponData) -> void:
	var other := 0 if Arsenal.is_secondary(data) else 1
	player.give(1 - other, data)
	player.switch_to(1 - other)
	for gun in player.weapons:
		gun.infinite_reserve = true
	player.infinite_grenades = true
	await ticks(90)

	if "row" in _only:
		await _row(data)
		_sheet("row")
	if "throw" in _only:
		await _film_throw()
		_sheet("throw")
	if "stab" in _only:
		await _film_stab(1 - other)
		_sheet("stab")
	if "life" in _only:
		await _film_life(data, 1 - other)
		_sheet("life")
	if "film" in _only:
		await _film_reload()
		_sheet("film")
	if "model" in _only:
		await _outside(data)
		await _held(data)
		_sheet("model")
	if "part" in _only:
		await _loading(data, data.magazine - 1 if data.magazine > 1 else 0, "part")
		_sheet("reload_part")
	if "empty" in _only:
		await _loading(data, 0, "empty")
		_sheet("reload_empty")
	if "moves" in _only:
		await _moves(data, other)
		_sheet("moves")


func _cell(title: String, image: Image = null) -> void:
	_label.text = title
	if image == null:
		await RenderingServer.frame_post_draw
		image = get_viewport().get_texture().get_image()
	if _full:
		image.save_png(out.path_join("%s_%s.png" % [_id, title.validate_filename().replace(" ", "_")]))
	var small := image.duplicate() as Image
	small.convert(Image.FORMAT_RGB8)
	small.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	_cells.append(small)


func _sheet(sheet_name: String) -> void:
	if _cells.is_empty():
		return
	var rows := ceili(_cells.size() / float(COLUMNS))
	var sheet := Image.create(CELL.x * COLUMNS, CELL.y * rows, false, Image.FORMAT_RGB8)
	for i in _cells.size():
		sheet.blit_rect(_cells[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % COLUMNS, i / COLUMNS) * CELL)
	var path := out.path_join("%s_%s.png" % [_id, sheet_name])
	sheet.save_png(path)
	print("saved ", path)
	_cells.clear()


## The model on its own, from the side and three quarters, against plain grey.
func _outside(data: WeaponData) -> void:
	var stage := SubViewport.new()
	stage.size = Vector2i(1280, 720)
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	add_child(stage)
	var environment := WorldEnvironment.new()
	environment.environment = Environment.new()
	environment.environment.background_mode = Environment.BG_COLOR
	environment.environment.background_color = Color("5d6468")
	environment.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	environment.environment.ambient_light_color = Color.WHITE
	environment.environment.ambient_light_energy = 0.5
	stage.add_child(environment)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -60, 0)
	stage.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 14.0
	stage.add_child(camera)
	var material := ShaderMaterial.new()
	material.shader = GUN_SHADER
	material.set_shader_parameter(&"view_fov", camera.fov)
	material.set_shader_parameter(&"depth_scale", 1.0)
	var model := Viewmodel.model_for(data).duplicate() as GunModel
	if model.skin:
		model.skin = model.skin.duplicate() as ShaderMaterial
		(model.skin as ShaderMaterial).set_shader_parameter(&"view_fov", camera.fov)
		(model.skin as ShaderMaterial).set_shader_parameter(&"depth_scale", 1.0)
	var view := GunView.new()
	view.setup(model, material)
	var arms := Arms.new()
	stage.add_child(arms)
	arms.take(model, view.rest)
	for skin in ViewArm.materials():
		skin.set_shader_parameter(&"view_fov", camera.fov)
		skin.set_shader_parameter(&"depth_scale", 1.0)
	stage.add_child(view)
	for part: StringName in view.parts:
		view.set_part(part, Transform3D.IDENTITY, not (part in [&"round", &"round2"]))
	view.set_string(1.0)
	var box := AABB()
	for part: StringName in view.parts:
		if part not in [&"round", &"round2"]:
			var bounds: AABB = (view.parts[part] as MeshInstance3D).mesh.get_aabb()
			box = bounds if box.size == Vector3.ZERO else box.merge(bounds)
	var middle := box.get_center()
	var far := maxf(box.size.z / 1.78, box.size.y) * 0.62 / tan(deg_to_rad(camera.fov * 0.5))
	for shot: Array in [["side", Vector3(-1, 0, 0), false], ["right", Vector3(1, 0.08, -0.12), false],
		["behind left", Vector3(-0.62, 0.42, 0.75), false], ["front right", Vector3(0.7, 0.35, -0.7), false],
		["hands left", Vector3(-1, 0.05, 0), true], ["hands above right", Vector3(0.55, 0.6, 0.55), true],
		["hands under", Vector3(-0.4, -0.75, 0.2), true], ["hands front", Vector3(-0.35, 0.1, -1.0), true]]:
		if shot[2]:
			for side in 2:
				arms.pose(side, Transform3D.IDENTITY, view.rest.wrist[side], Quaternion.IDENTITY, view.rest.shape[side], 0.0, 0.0,
						view.rest.wrist[side])
		camera.position = middle + (shot[1] as Vector3).normalized() * far
		camera.look_at(middle)
		for i in 24 if shot[2] else 3:
			await RenderingServer.frame_post_draw
		await _cell(shot[0], stage.get_texture().get_image())
	stage.queue_free()
	for skin in ViewArm.materials():
		skin.set_shader_parameter(&"view_fov", Viewmodel.VIEW_FOV)
		skin.set_shader_parameter(&"depth_scale", 0.2)


func _held(data: WeaponData) -> void:
	hold([])
	await ticks(20)
	await _cell("hip")
	player.weapon.refill()
	player.weapon.pull_trigger()
	player.script_buttons[&"fire"] = true
	await ticks(1)
	await _cell("firing")
	await ticks(2)
	await _cell("recoil")
	hold([])
	await ticks(90)
	player.weapon.refill()
	hold([&"aim"])
	var at := Time.get_ticks_msec()
	while player.aim < 0.8 and Time.get_ticks_msec() - at < 3000:
		await ticks(1)
	await _cell("aiming 0.8")
	await ticks(45)
	await _cell("aimed")
	player.weapon.refill()
	player.weapon.pull_trigger()
	await ticks(1)
	await _cell("aimed firing")
	hold([])
	await ticks(90)
	hold([&"sprint"], Vector2(0, 1))
	await ticks(30)
	await _cell("sprint")
	hold([])
	await ticks(30)
	_back()


## The moments that show whether hands, sights and reload are right, in two rows of four.
func _row(data: WeaponData) -> void:
	hold([])
	_back()
	await ticks(20)
	await _cell("%s hip" % _id)
	hold([&"sprint"], Vector2(0, 1))
	await ticks(24)
	await _cell("sprint")
	hold([&"aim"])
	await ticks(50)
	await _cell("aimed")
	player.weapon.refill()
	player.weapon.pull_trigger()
	await ticks(1)
	await _cell("aimed firing")
	hold([])
	await ticks(80)
	var weapon := player.weapon
	if data.reserve <= 0:
		return
	weapon.cancel_reload()
	weapon.ammo = 0
	await ticks(10)
	weapon.start_reload()
	var whole := weapon.reload_length if data.reload_style == WeaponData.Reload.MAGAZINE else data.first_round_time + data.next_round_time
	var began := Engine.get_physics_frames()
	for share: float in [0.22, 0.42, 0.62, 0.84]:
		while weapon.state == Weapon.State.RELOADING and Engine.get_physics_frames() - began < share * whole * 60.0:
			await ticks(1)
		await _cell("reload %.0f%%" % (share * 100.0))
	weapon.cancel_reload()
	await ticks(20)


func _back() -> void:
	player.teleport((main.map.get_node("PlayerSpawn") as Node3D).global_transform)


func _loading(data: WeaponData, from: int, kind: String) -> void:
	var weapon := player.weapon
	if data.reserve <= 0 and not weapon.infinite_reserve:
		return
	hold([])
	_back()
	await ticks(60)
	weapon.cancel_reload()
	weapon.ammo = from
	await ticks(20)
	weapon.start_reload()
	if data.reload_style == WeaponData.Reload.MAGAZINE:
		for i in 16:
			var share := (i + 0.5) / 16.0
			while weapon.state == Weapon.State.RELOADING and weapon.reload_elapsed < share * weapon.reload_length:
				await ticks(1)
			await _cell("%s %.2fs" % [kind, weapon.reload_elapsed])
	else:
		var wanted := {Weapon.Phase.FIRST: [0.2, 0.4, 0.55, 0.7, 0.85, 0.97], Weapon.Phase.NEXT: [0.25, 0.55, 0.72, 0.85],
			Weapon.Phase.FINISH: [0.2, 0.4, 0.55, 0.7, 0.85, 0.97]}
		var names := ["", "first", "next", "finish"]
		var done := {}
		while weapon.state == Weapon.State.RELOADING:
			var phase := weapon.phase
			for share: float in wanted[phase]:
				if done.has([phase, share]):
					continue
				while weapon.state == Weapon.State.RELOADING and weapon.phase == phase and weapon.phase_elapsed < share * weapon.phase_length:
					await ticks(1)
				if weapon.phase == phase and weapon.state == Weapon.State.RELOADING:
					done[[phase, share]] = true
					await _cell("%s %s %.2f" % [kind, names[phase], share])
			while weapon.state == Weapon.State.RELOADING and weapon.phase == phase:
				await ticks(1)
	while weapon.state == Weapon.State.RELOADING:
		await ticks(1)
	await ticks(10)
	await _cell(kind + " done")


func _moves(data: WeaponData, other: int) -> void:
	hold([])
	_back()
	await ticks(60)
	if data.action != WeaponData.Action.SELF:
		player.weapon.refill()
		player.weapon.pull_trigger()
		for share: float in [0.15, 0.3, 0.45, 0.55, 0.7, 0.85]:
			var target := Engine.get_physics_frames() + int(share * data.seconds_per_shot() * 60.0)
			await ticks(1)
			while Engine.get_physics_frames() < target:
				await ticks(1)
			await _cell("work %.2f" % share)
			await ticks(100)
			player.weapon.refill()
			player.weapon.pull_trigger()
		await ticks(100)
	# Putting it away and drawing it again.
	player.switch_to(other)
	await ticks(int(data.lower_time * 30.0))
	await _cell("lower")
	await ticks(60)
	player.switch_to(1 - other)
	for share: float in [0.2, 0.45, 0.75]:
		while player.weapon.data.id != _id or player.weapon.state == Weapon.State.RAISING and player.weapon._state_left > data.raise_time * (1.0 - share):
			await ticks(1)
		await _cell("raise %.2f" % share)
	await ticks(60)
	hold([&"melee"])
	await ticks(2)
	hold([])
	for moment: float in [0.08, 0.14, 0.24, 0.45]:
		while player.melee_time >= 0.0 and player.melee_time < moment:
			await ticks(1)
		await _cell("knife %.2f" % moment)
	await ticks(60)
	hold([&"grenade"])
	for moment: float in [0.2, 0.3, 0.8]:
		while player.cook_time < moment:
			await ticks(1)
		await _cell("grenade %.2f" % moment)
	hold([])
	await ticks(5)
	await _cell("throw")
	await ticks(5)
	await _cell("throw on")
	await ticks(60)
	_back()
	hold([&"crouch"])
	await ticks(30)
	hold([&"prone"])
	await ticks(1)
	hold([], Vector2(0, 1))
	await ticks(60)
	await _cell("crawl")
	hold([])
	await ticks(30)
	await _cell("lying")


## A grenade from the pulled pin to the gun back in place, a picture every 3 ticks once the button is let go.
func _film_throw() -> void:
	hold([])
	_back()
	await ticks(30)
	hold([&"grenade"])
	await ticks(40)
	await _cell("cooking")
	hold([])
	for i in 19:
		await ticks(3)
		await _cell("throw %.2f" % ((i + 1) * 0.05))
	await ticks(30)


## The strong stab with the knife in the hand.
func _film_stab(slot: int) -> void:
	hold([])
	_back()
	await ticks(20)
	player.switch_to(2)
	await ticks(70)
	await _cell("knife in hand")
	hold([&"aim"])
	await ticks(2)
	hold([])
	for i in 19:
		await ticks(3)
		await _cell("stab %.2f" % ((i + 1) * 0.05))
	await ticks(30)
	player.switch_to(slot)
	await ticks(60)


## A reload from empty, a picture every 9 ticks.
func _film_reload() -> void:
	var weapon := player.weapon
	hold([])
	_back()
	await ticks(30)
	weapon.cancel_reload()
	weapon.ammo = 0
	await ticks(10)
	weapon.start_reload()
	var passed := 0
	while weapon.state == Weapon.State.RELOADING and passed < 600:
		await ticks(1)
		passed += 1
		if passed % 9 == 1:
			await _cell("%s %.2f" % [_id, passed / 60.0])
	await ticks(10)


## The first draw of a life, the look over after quiet seconds, and a wall right ahead.
func _film_life(data: WeaponData, slot: int) -> void:
	hold([])
	player.revive((main.map.get_node("PlayerSpawn") as Node3D).global_transform)
	player.give(slot, data)
	player.switch_to(slot)
	for i in 8:
		await ticks(9)
		await _cell("first %.2f" % ((i + 1) * 0.15))
	await ticks(int(9.0 * 60.0) - 60)
	for i in 14:
		await ticks(18)
		await _cell("look %.1f" % (i * 0.3))
	var wall := StaticBody3D.new()
	var slab := CollisionShape3D.new()
	slab.shape = BoxShape3D.new()
	(slab.shape as BoxShape3D).size = Vector3(3.0, 3.0, 0.1)
	wall.add_child(slab)
	var face := MeshInstance3D.new()
	face.mesh = BoxMesh.new()
	(face.mesh as BoxMesh).size = Vector3(3.0, 3.0, 0.1)
	wall.add_child(face)
	add_child(wall)
	var eye := player.camera.global_transform
	for far: float in [0.8, 0.6, 0.45]:
		wall.global_transform = Transform3D(eye.basis, eye.origin - eye.basis.z * (far + 0.05))
		await ticks(30)
		await _cell("wall at %.2f" % far)
	wall.queue_free()
	await ticks(30)
