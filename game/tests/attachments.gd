extends TestDriver
## Checks everything that can be mounted on a gun: which gun takes what, what each thing changes, and
## that the things work in the hands. With --pictures it draws sheets instead: each gun from the side,
## from the hip and aimed.
## Run: godot --headless --fixed-fps 60 --path game -- --test=attachments
## Pictures: godot --fixed-fps 60 --position 4000,4000 --path game -- --test=attachments --pictures --out=C:/some/folder
## Extra: --only=m4a1+red_dot,ak47+silencer for chosen guns, --full to keep every picture at full size,
## --moves for rows of moments of the launcher, shotgun, pair, taped magazines and speed loader,
## --sides for every gun from the side, --soldiers for soldiers and the heat sight, --cost for timings.

const GunView := preload("res://weapons/viewmodel/gun_view.gd")
const AttachModels := preload("res://weapons/attachments/attach_models.gd")
const Leaf := preload("res://weapons/attachments/leaf_sight.gd")
const CELL := Vector2i(426, 240)
const ROWS := 8
## Every sight on five guns or more, and every kind of gun.
const SHOWN: Array[StringName] = [
	&"m4a1+red_dot", &"ak47+red_dot+silencer", &"mp5k+red_dot", &"hk21+red_dot+big_mag", &"famas+red_dot",
	&"m16+reflex+launcher", &"ak74u+reflex+grip", &"uzi+reflex+silencer+rapid", &"rpk+reflex+grip", &"aug+reflex",
	&"commando+scope4x+tape_mag", &"galil+scope4x", &"fnfal+scope4x+silencer", &"skorpion+scope4x+grip", &"stoner63+scope4x",
	&"enfield+heat", &"m14+heat+shotgun", &"m60+heat+grip", &"barrett+heat+big_mag", &"l96a1+heat+silencer",
	&"g11+vzoom", &"dragunov+vzoom+silencer", &"kar98k+vzoom+silencer", &"intervention+vzoom", &"psg1+vzoom+big_mag",
	&"wa2000+heat", &"m4a1+launcher", &"ak47+shotgun", &"aug+launcher", &"scarh+tape_mag+silencer",
	&"mp40+big_mag+grip", &"mac11+big_mag+silencer", &"pm63+rapid+silencer", &"kiparis+tape_mag", &"spectre+silencer",
	&"stakeout+grip", &"spas12+silencer", &"hs10+silencer",
	&"m1911+akimbo", &"cz75+big_mag+silencer", &"makarov+silencer", &"asp+silencer", &"python+speed_loader",
]

var _passed := 0
var _failed := 0
var _cells: Array[Image] = []
var _label := Label.new()
var _full := false
var _sheet := 0


func _run() -> void:
	var args := OS.get_cmdline_user_args()
	_full = "--full" in args
	var only := PackedStringArray()
	for argument in args:
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=").split(",")
	if "--cost" in args:
		await _cost()
		return
	if "--pictures" in args or "--moves" in args or "--sides" in args or "--soldiers" in args:
		_dress()
		var keys: Array = Array(only) if not only.is_empty() else SHOWN
		if "--soldiers" in args:
			await _soldiers()
		elif "--sides" in args:
			for key: Variant in (_everything() if only.is_empty() else keys):
				await _side(StringName(str(key)))
			_flush("sides", 4)
		elif "--moves" in args:
			await _moves()
		else:
			for key: Variant in keys:
				await _picture(StringName(str(key)))
			_flush("guns")
		return
	_table()
	_numbers()
	_models()
	await _in_hand()
	print("\n%d passed, %d failed" % [_passed, _failed])


func finish(_code: int = 0) -> void:
	super(1 if _failed > 0 else 0)


func check(label: String, value: float, low: float, high: float) -> void:
	var ok := value >= low and value <= high
	_passed += int(ok)
	_failed += int(not ok)
	print("%s  %-52s %9.3f  (want %.3f to %.3f)" % ["ok  " if ok else "FAIL", label, value, low, high])


func truth(label: String, ok: bool) -> void:
	check(label, float(ok), 1, 1)


# ---------------------------------------------------------------- the table

func _table() -> void:
	var none := 0
	var on := {}
	for id in Arsenal.IDS:
		var gun := Arsenal.data(id)
		var takes := Attachments.for_gun(gun)
		for part in takes:
			on[part] = int(on.get(part, 0)) + 1
		if gun.group in [WeaponData.Group.LAUNCHER, WeaponData.Group.SPECIAL]:
			none += takes.size()
	check("launchers and special weapons take nothing", none, 0, 0)
	truth("every sight fits five guns or more", Attachments.SIGHTS.all(func(s: StringName) -> bool: return on.get(s, 0) >= 5))
	truth("every attachment has a title and a line", Attachments.TABLE.keys().all(func(p: StringName) -> bool: return Attachments.title(p) != "" and Attachments.line(p) != "" and on.has(p)))
	truth("two sights cannot be mounted at once", Arsenal.data(&"m4a1+red_dot+reflex").fitted == ([&"red_dot"] as Array[StringName]))
	truth("launcher and shotgun exclude each other", Attachments.excludes(&"launcher", &"shotgun"))
	truth("a pair of pistols takes no sight, but a silencer", Arsenal.data(&"m1911+akimbo+red_dot+silencer").fitted == ([&"akimbo", &"silencer"] as Array[StringName]))
	truth("one part in every place, all at once", Arsenal.data(&"m4a1+holo+silencer+long_barrel+grip+laser+big_mag+cheek_pad").fitted.size() == 7)
	truth("only places with something for the gun are listed", Attachments.places(Arsenal.data(&"m72law")).is_empty() and Attachments.places(Arsenal.data(&"m4a1")).size() == 7)
	truth("a rifle takes no faster trigger", Arsenal.data(&"m4a1+rapid").fitted.is_empty())
	truth("only the Python takes a speed loader", Arsenal.IDS.filter(func(id: StringName) -> bool: return &"speed_loader" in Attachments.for_gun(Arsenal.data(id))) == [&"python"])


# ---------------------------------------------------------------- the numbers

func _numbers() -> void:
	var m4 := Arsenal.data(&"m4a1")
	check("silencer: range share", Arsenal.data(&"m4a1+silencer").range_near / m4.range_near, 0.7, 0.8)
	check("bigger magazine: rounds", Arsenal.data(&"m4a1+big_mag").magazine, 45, 45)
	check("bigger magazine: spare", Arsenal.data(&"m4a1+big_mag").reserve, 135, 135)
	check("grip: kick share", Arsenal.data(&"mp40+grip").kick_up.y / Arsenal.data(&"mp40").kick_up.y, 0.7, 0.85)
	check("faster trigger: rate share", Arsenal.data(&"uzi+rapid").rounds_per_minute / Arsenal.data(&"uzi").rounds_per_minute, 1.19, 1.21)
	check("red dot: zoom", Arsenal.data(&"m4a1+red_dot").aim_zoom, m4.aim_zoom - 0.05, m4.aim_zoom - 0.03)
	check("reflex: wider than red dot", Arsenal.data(&"m4a1+reflex").aim_zoom - Arsenal.data(&"m4a1+red_dot").aim_zoom, 0.05, 0.1)
	var bare := tan(deg_to_rad(Player.vertical_fov(80.0)) * 0.5)
	check("4x: magnification over the hip view", bare / tan(deg_to_rad(Player.vertical_fov(80.0) * Arsenal.data(&"m4a1+scope4x").aim_zoom) * 0.5), 3.7, 4.3)
	check("4x: slower to aim", Arsenal.data(&"m4a1+scope4x").aim_time - m4.aim_time, 0.05, 0.1)
	truth("magnifying sights fill the screen", Arsenal.data(&"m4a1+heat").scoped and Arsenal.data(&"m4a1+scope4x").scoped and not Arsenal.data(&"m4a1+reflex").scoped)
	truth("fitting leaves the gun itself alone", m4.fitted.is_empty() and m4.magazine == 30 and not m4.scoped)
	var under := Attachments.under_data(Arsenal.data(&"m4a1+launcher"))
	truth("under the barrel keeps the gun's key", under.key == &"m4a1+launcher" and under.shot == WeaponData.Shot.GRENADE)


func _models() -> void:
	var built := 0
	var bad := PackedStringArray()
	for id in Arsenal.IDS:
		for part in Attachments.for_gun(Arsenal.data(id)):
			var data := Arsenal.fitted(id, [part] as Array[StringName])
			var model := AttachModels.model(data)
			built += 1
			var plain := AttachModels.model(Arsenal.data(id))
			var fine := model != plain and model.parts.has(&"body")
			if part in [&"red_dot", &"reflex", &"scope4x"] or part in [&"heat", &"vzoom"] and not Arsenal.data(id).scoped:
				fine = fine and model.sight_height > 0.04 and model.rear_sight_z > model.front_sight_z
			if part == &"silencer":
				fine = fine and model.muzzle.z < plain.muzzle.z - 0.08 and model.flash == 0.0
			if part == &"big_mag":
				fine = fine and model.parts[&"magazine"].get_aabb().size.y > plain.parts[&"magazine"].get_aabb().size.y * 1.15
			var world := AttachModels.world_parts(model)
			fine = fine and (part in [&"big_mag", &"speed_loader", &"long_barrel", &"short_barrel"] or world.get_child_count() > 0)
			if part == &"long_barrel":
				fine = fine and model.muzzle.z < plain.muzzle.z - 0.09
			if part == &"short_barrel":
				fine = fine and model.muzzle.z > plain.muzzle.z + 0.02
			world.free()
			if not fine:
				bad.append(data.key)
	check("guns with one thing on them built", built, 600, 1200)
	check("of them wrong: %s" % ",".join(bad), bad.size(), 0, 0)


# ---------------------------------------------------------------- in the hands

func _take(key: StringName) -> void:
	var data := Arsenal.data(key)
	hold([])
	# Whatever kit the range hands out, its perks must not change the times measured here.
	player.kit.perks = [&"", &"", &""] as Array[StringName]
	player.give(0, Loadout.primary())
	player.give(0, data)
	player.switch_to(0)
	player.weapon.infinite_reserve = false
	await ticks(75)


func _press(button: StringName) -> void:
	hold([button])
	await ticks(2)
	hold([])


func _until(done: Callable, most: float = 8.0) -> float:
	var frames := 0
	while not done.call() and frames < most * 60.0:
		await ticks(1)
		frames += 1
	return frames / 60.0


func _in_hand() -> void:
	var loud := [1.0]
	Events.shot_fired.connect(func(_who: Node, _from: Vector3, loudness: float) -> void: loud[0] = loudness)
	var weapon := player.weapon

	await _take(&"m4a1+silencer")
	await _press(&"fire")
	await ticks(5)
	check("silenced shot carries", loud[0], 0.05, 0.15)

	await _take(&"m4a1+red_dot")
	hold([&"aim"])
	await ticks(60)
	weapon = player.weapon
	var model: GunModel = player.viewmodel._view.model
	var lens: Vector3 = player.viewmodel._gun.transform * (model.optic.at as Vector3)
	check("aimed: the red dot is on the eye's line, sideways mm", lens.x * 1000.0, -2.5, 2.5)
	check("aimed: the red dot is on the eye's line, up mm", lens.y * 1000.0, -2.5, 2.5)
	var glass := (player.viewmodel._view.parts[&"body"] as Node3D).get_children().filter(func(n: Node) -> bool: return n is MeshInstance3D and (n as MeshInstance3D).material_override is ShaderMaterial and (n as MeshInstance3D).mesh is QuadMesh)
	check("aimed: the glass is drawn over everything see-through", (glass[0] as MeshInstance3D).material_override.render_priority, 100, 127)
	await _take(&"ak74u+reflex")
	hold([&"aim"])
	await ticks(60)
	model = player.viewmodel._view.model
	lens = player.viewmodel._gun.transform * (model.optic.at as Vector3)
	check("aimed: the reflex window is on the eye's line, mm", Vector2(lens.x, lens.y).length() * 1000.0, 0.0, 3.0)

	await _take(&"commando+tape_mag")
	weapon = player.weapon
	var times: Array[float] = []
	for i in 3:
		weapon.ammo = 5
		weapon.start_reload()
		times.append(weapon.reload_length)
		await _until(func() -> bool: return weapon.state == Weapon.State.READY)
	check("taped magazines: first reload is quick, s", times[0], 0.9, 1.3)
	check("taped magazines: the next is full, s", times[1], 2.0, 2.1)
	check("taped magazines: and quick again, s", times[2], 0.9, 1.3)

	await _take(&"m4a1+launcher")
	weapon = player.weapon
	weapon.ammo = 17
	await _press(Attachments.UNDER_ACTION)
	await ticks(30)
	truth("key 6 takes up the launcher", weapon.under and weapon.ammo == 1 and weapon.data.display_name == "Grenade launcher")
	await _press(&"fire")
	await ticks(3)
	truth("it fires a grenade", weapon.ammo == 0 and not get_tree().get_nodes_in_group(&"projectiles").is_empty())
	await _press(&"reload")
	check("launcher reload, s", await _until(func() -> bool: return weapon.state == Weapon.State.READY), 2.3, 2.6)
	truth("and is loaded again from its own spare", weapon.ammo == 1 and weapon.reserve == 1)
	await _press(Attachments.UNDER_ACTION)
	await ticks(30)
	truth("key 6 again gives the rifle back as it was", not weapon.under and weapon.ammo == 17 and weapon.data.display_name == "M4A1")
	await _press(Attachments.UNDER_ACTION)
	await ticks(30)
	player.switch_to(1)
	await ticks(90)
	truth("putting the gun away lets go of the launcher", not player.weapons[0].under and player.weapons[0].ammo == 17)

	await _take(&"m4a1+launcher")
	await _press(Attachments.UNDER_ACTION)
	await ticks(30)
	hold([&"aim"])
	await ticks(60)
	weapon = player.weapon
	var held: GunModel = player.viewmodel._view.model
	var bead: Vector3 = player.viewmodel._gun.transform * (held.hinges[&"leaf_bead"] as Vector3)
	check("launcher aimed: the ladder's bead is on the eye's line, mm", Vector2(bead.x, bead.y).length() * 1000.0, 0.0, 3.0)
	# Put the middle of the screen as far above the mark as the 35 bar says, and see where it comes down.
	var lift := Leaf.elevation(35, weapon.data)
	player.pitch = rad_to_deg(lift)
	await ticks(2)
	var from := player.camera.global_position
	await _press(&"fire")
	var far := 0.0
	for i in 200:
		var flying := get_tree().get_nodes_in_group(&"projectiles")
		if flying.is_empty() or (flying[-1] as Node3D).global_position.y < from.y - 0.05:
			break
		var at: Vector3 = (flying[-1] as Node3D).global_position
		far = Vector2(at.x - from.x, at.z - from.z).length()
		await ticks(1)
	check("the 35 m bar lands the grenade at, m", far, 32.0, 37.5)
	player.pitch = 0.0
	hold([])
	await ticks(200)

	await _take(&"ak47+shotgun")
	weapon = player.weapon
	await _press(Attachments.UNDER_ACTION)
	await ticks(30)
	await _press(&"fire")
	await ticks(50)
	truth("the small shotgun fires one shell", weapon.under and weapon.ammo == 3 and weapon.data.pellets == 8)
	weapon.ammo = 0
	await ticks(30)
	await _press(&"reload")
	check("four shells go in one at a time, s", await _until(func() -> bool: return weapon.state == Weapon.State.READY), 2.6, 3.4)
	check("shells in", weapon.ammo, 4, 4)

	await _take(&"m1911+akimbo")
	weapon = player.weapon
	check("two pistols: rounds between them", weapon.ammo, 14, 14)
	await _press(&"fire")
	await ticks(20)
	truth("left button fires the left pistol", weapon.ammo == 13 and weapon.left_ammo == 6)
	await _press(&"aim")
	await ticks(20)
	truth("right button fires the right pistol", weapon.ammo == 12 and weapon.left_ammo == 6)
	hold([&"aim", &"fire"])
	await ticks(30)
	check("two pistols never aim", player.aim, 0.0, 0.01)
	hold([])
	weapon.ammo = 0
	weapon.left_ammo = 0
	await ticks(20)
	await _press(&"reload")
	var right_at := await _until(func() -> bool: return weapon.ammo > 0)
	check("the right pistol is loaded first, rounds", weapon.left_ammo, 0, 0)
	var both := right_at + await _until(func() -> bool: return weapon.state == Weapon.State.READY)
	truth("then the left", weapon.ammo == 14 and weapon.left_ammo == 7)
	check("two pistols: whole reload, s", both, 2.2, 4.0)

	await _take(&"m4a1+heat")
	var body := SoldierBody.new()
	add_child(body)
	body.setup(1, null)
	hold([&"aim"])
	await ticks(60)
	var late := SoldierBody.new()
	add_child(late)
	late.setup(2, null)
	await ticks(3)
	truth("heat: a soldier there before is painted", _painted(body) > 0)
	truth("heat: and one who turns up while looking", _painted(late) > 0)
	hold([])
	await ticks(4)
	truth("heat: the paint is gone as soon as the eye leaves", _painted(body) == 0 and _painted(late) == 0 and player.aim > 0.2)
	body.queue_free()
	late.queue_free()

	await _take(&"python+speed_loader")
	weapon = player.weapon
	weapon.ammo = 0
	await _press(&"reload")
	check("speed loader: empty to full, s", await _until(func() -> bool: return weapon.state == Weapon.State.READY), 1.6, 2.0)
	check("speed loader: rounds", weapon.ammo, 6, 6)

	await _take(&"uzi+rapid")
	weapon = player.weapon
	var before := weapon.ammo
	hold([&"fire"])
	await ticks(60)
	hold([])
	check("faster trigger: rounds in a second", before - weapon.ammo, 18, 20)

	await _take(&"l96a1+vzoom")
	weapon = player.weapon
	truth("a variable sight has its own numbers in hand", weapon.data != Arsenal.data(&"l96a1+vzoom") and weapon.data.key == &"l96a1+vzoom")


func _painted(body: Node) -> int:
	return body.find_children("*", "MeshInstance3D", true, false).filter(func(m: Node) -> bool: return (m as MeshInstance3D).material_overlay != null).size()


# ---------------------------------------------------------------- pictures

func _dress() -> void:
	Settings.put(&"render_scale", 1.0)
	for child in main.get_children():
		if child is CanvasLayer:
			for part in child.find_children("*", "HudWidget", true, false):
				(part as Control).visible = part.get_script().resource_path == "res://ui/scope.gd"
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_label.position = Vector2(16, 8)
	_label.add_theme_font_size_override(&"font_size", 34)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 10)
	layer.add_child(_label)


## Through a red dot or reflex sight the middle of the screen must be red, whatever is behind it.
func _mark_shows(key: StringName) -> void:
	var data := player.weapon.data
	if not (&"red_dot" in data.fitted or &"reflex" in data.fitted):
		return
	var image := get_viewport().get_texture().get_image()
	var reddest := 0.0
	for x in range(-2, 3):
		for y in range(-2, 3):
			var seen := image.get_pixel(image.get_width() / 2 + x, image.get_height() / 2 + y)
			reddest = maxf(reddest, seen.r - maxf(seen.g, seen.b))
	truth_print("%s: the mark is seen, red %.2f" % [key, reddest], reddest > 0.35)


func _cell(title: String, image: Image = null) -> void:
	_label.text = title
	if image == null:
		await RenderingServer.frame_post_draw
		image = get_viewport().get_texture().get_image()
	if _full:
		image.save_png(out.path_join("%s.png" % title.replace(" ", "_").replace("+", "-")))
	var small := image.duplicate() as Image
	small.convert(Image.FORMAT_RGB8)
	small.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	_cells.append(small)


func _flush(name: String, columns: int = 3) -> void:
	var per := columns * ROWS
	while not _cells.is_empty():
		var page := _cells.slice(0, per)
		_cells = _cells.slice(per)
		var sheet := Image.create(CELL.x * columns, CELL.y * ceili(page.size() / float(columns)), false, Image.FORMAT_RGB8)
		for i in page.size():
			sheet.blit_rect(page[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % columns, i / columns) * CELL)
		_sheet += 1
		sheet.save_png(out.path_join("%s_%d.png" % [name, _sheet]))
		print("saved sheet ", _sheet)


func _picture(key: StringName) -> void:
	await _take(key)
	player.teleport((main.map.get_node("PlayerSpawn") as Node3D).global_transform)
	await ticks(20)
	await _side(key)
	await _cell("%s hip" % key)
	hold([&"aim"])
	await ticks(75)
	await _cell("%s aimed" % key)
	_mark_shows(key)
	hold([])
	await ticks(20)


## Every gun that takes anything, dressed two or three ways, so that every mount gets looked at.
func _everything() -> Array[StringName]:
	var out: Array[StringName] = []
	for id in Arsenal.IDS:
		var takes := Attachments.for_gun(Arsenal.data(id))
		if takes.is_empty():
			continue
		for wanted: Array in [[&"red_dot", &"heat", &"akimbo", &"speed_loader"], [&"launcher", &"grip", &"silencer"],
				[&"shotgun", &"tape_mag", &"big_mag"], [&"scope4x", &"vzoom", &"reflex", &"silencer"]]:
			for part: StringName in wanted:
				if part in takes:
					out.append(StringName("%s+%s" % [id, part]))
					break
	return out


## The gun alone from its left side, against plain grey.
func _side(key: StringName) -> void:
	var stage := SubViewport.new()
	stage.size = Vector2i(1280, 720)
	stage.own_world_3d = true
	stage.render_target_update_mode = SubViewport.UPDATE_ALWAYS
	stage.msaa_3d = Viewport.MSAA_4X
	add_child(stage)
	var world := WorldEnvironment.new()
	world.environment = Environment.new()
	world.environment.background_mode = Environment.BG_COLOR
	world.environment.background_color = Color("6b7378")
	world.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	world.environment.ambient_light_color = Color.WHITE
	world.environment.ambient_light_energy = 0.6
	stage.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-40, -60, 0)
	stage.add_child(sun)
	var camera := Camera3D.new()
	camera.fov = 14.0
	stage.add_child(camera)
	var model := Viewmodel.model_for(Arsenal.data(key))
	var world_gun := Node3D.new()
	stage.add_child(world_gun)
	# Drawn as the world would draw it, which is how soldiers carry it.
	var box := AABB()
	for part: StringName in model.parts:
		if part == &"round":
			continue
		var node := MeshInstance3D.new()
		node.mesh = model.parts[part]
		node.material_override = model.world_skin()
		world_gun.add_child(node)
		box = node.mesh.get_aabb() if box.size == Vector3.ZERO else box.merge(node.mesh.get_aabb())
	var extra := AttachModels.world_parts(model)
	world_gun.add_child(extra)
	for node: MeshInstance3D in extra.get_children():
		box = box.merge(node.transform * node.mesh.get_aabb())
	var middle := box.get_center()
	var far := maxf(box.size.z / 1.78, box.size.y) * 0.56 / tan(deg_to_rad(camera.fov * 0.5))
	camera.position = middle + Vector3(-far, 0.0, 0.0)
	camera.look_at(middle)
	for i in 3:
		await RenderingServer.frame_post_draw
	await _cell("%s" % key, stage.get_texture().get_image())
	stage.queue_free()


## Rows of moments for everything that moves.
func _moves() -> void:
	if "--loader" in OS.get_cmdline_user_args():
		await _take(&"python+speed_loader")
		await ticks(10)
		await _film("loader", [0.1, 0.22, 0.34, 0.46, 0.55, 0.64, 0.74, 0.88], 0)
		_flush("moves_loader", 4)
		return
	await _take(&"m4a1+launcher")
	await _press(Attachments.UNDER_ACTION)
	await ticks(40)
	await _cell("launcher held")
	hold([&"aim"])
	await ticks(60)
	await _cell("launcher aimed")
	hold([])
	await ticks(40)
	await _press(&"fire")
	await ticks(2)
	await _cell("fired")
	await ticks(40)
	await _film("launcher reload", [0.12, 0.22, 0.4, 0.55, 0.64, 0.72, 0.84, 0.95])
	await _take(&"ak47+shotgun")
	await _press(Attachments.UNDER_ACTION)
	await ticks(40)
	await _cell("shotgun held")
	await _press(&"fire")
	await ticks(16)
	await _cell("pump back")
	await ticks(40)
	player.weapon.ammo = 2
	await _film("shell", [0.08, 0.2, 0.32, 0.45, 0.6, 0.75, 0.9])
	_flush("moves_under", 3)
	await _take(&"commando+tape_mag")
	await ticks(10)
	await _cell("taped")
	await _film("flip", [0.14, 0.28, 0.38, 0.46, 0.55, 0.68, 0.84])
	await _take(&"python+speed_loader")
	await ticks(10)
	player.weapon.ammo = 0
	await _cell("python")
	await _film("loader", [0.1, 0.22, 0.34, 0.48, 0.58, 0.68, 0.85], 0)
	_flush("moves_reload", 4)
	await _take(&"m1911+akimbo")
	await ticks(10)
	await _cell("pair hip")
	await _press(&"fire")
	await ticks(1)
	await _cell("left fires")
	await ticks(20)
	await _press(&"aim")
	await ticks(1)
	await _cell("right fires")
	await ticks(20)
	await _film("pair reload", [0.14, 0.25, 0.36, 0.55, 0.68, 0.8], 0)
	hold([&"sprint"], Vector2(0, 1))
	await ticks(30)
	await _cell("pair sprint")
	hold([])
	await ticks(30)
	hold([&"melee"])
	await ticks(9)
	await _cell("pair knife")
	_flush("moves_pair", 3)
	await _take(&"stakeout+grip")
	await _press(&"fire")
	for i in 3:
		await ticks(14)
		await _cell("grip pump %d" % i)
	_flush("moves_grip", 3)


func _film(name: String, shares: Array, rounds: int = -1) -> void:
	var weapon := player.weapon
	if rounds >= 0:
		weapon.ammo = rounds
		weapon.left_ammo = 0
	elif weapon.ammo >= weapon.data.magazine:
		weapon.ammo = 1
	weapon.start_reload()
	var whole := weapon.reload_length
	var began := Engine.get_physics_frames()
	for share: float in shares:
		while weapon.state == Weapon.State.RELOADING and Engine.get_physics_frames() - began < share * whole * 60.0:
			await ticks(1)
		await _cell("%s %.0f%%" % [name, share * 100.0])
	await _until(func() -> bool: return weapon.state == Weapon.State.READY)


## Soldiers carrying fitted guns, side by side, then through the heat sight at two ranges; and what
## building and drawing the parts costs.
func _soldiers() -> void:
	var spawn: Transform3D = (main.map.get_node("PlayerSpawn") as Node3D).global_transform
	var keys: Array[StringName] = [&"m4a1+red_dot+silencer", &"ak47+shotgun+big_mag", &"m16+launcher+scope4x", &"m1911+akimbo",
		&"mp5k+tape_mag+silencer", &"l96a1+heat+silencer"]
	var bodies: Array[SoldierBody] = []
	var states: Array[BodyState] = []
	for i in keys.size():
		var body := SoldierBody.new()
		add_child(body)
		body.setup(1 + i % 2, null)
		bodies.append(body)
		var state := BodyState.new()
		state.at = spawn.origin + spawn.basis * Vector3(-3.0 + i * 1.2, 0.0, -5.0 - (i % 2) * 0.4)
		state.yaw = rad_to_deg(spawn.basis.get_euler().y) + 180.0 + 55.0
		state.gun = keys[i]
		state.gun_state = Weapon.State.READY
		states.append(state)
	var pose := func(frames: int) -> void:
		for f in frames:
			for i in bodies.size():
				bodies[i].show_state(states[i], 1.0 / 60.0)
			await ticks(1)
	await _take(&"m4a1")
	player.visible = false
	var camera := Camera3D.new()
	add_child(camera)
	camera.fov = 42.0
	camera.global_transform = Transform3D(spawn.basis, spawn.origin + spawn.basis * Vector3(0.0, 1.35, 0.0))
	camera.current = true
	await pose.call(40)
	await _cell("soldiers")
	camera.fov = 18.0
	for pair: Array in [["near three", -2.0], ["far three", 1.6]]:
		camera.global_position = spawn.origin + spawn.basis * Vector3(pair[1], 1.35, 0.0)
		await pose.call(4)
		await _cell(pair[0])
	camera.queue_free()
	player.visible = true
	player.camera.current = true
	for far: float in [8.0, 30.0]:
		for i in bodies.size():
			states[i].at = spawn.origin + spawn.basis * Vector3(-3.0 + i * 1.2, 0.0, -far)
		await _take(&"m4a1+heat")
		await pose.call(5)
		hold([&"aim"])
		await pose.call(70)
		await _cell("heat at %d m" % int(far))
		hold([])
		await pose.call(30)
	truth_print("warm paint comes off again", bodies.all(func(b: SoldierBody) -> bool:
		return b.find_children("*", "MeshInstance3D", true, false).all(func(m: Node) -> bool: return (m as MeshInstance3D).material_overlay == null)))
	_flush("soldiers", 2)
	for body in bodies:
		body.queue_free()


func truth_print(label: String, ok: bool) -> void:
	print("%s  %s" % ["ok  " if ok else "FAIL", label])


func _cost() -> void:
	var total := 0.0
	var worst := 0.0
	var worst_key := &""
	for key: StringName in SHOWN:
		var data := Arsenal.data(key)
		Viewmodel.model_for(Arsenal.data(data.id))
		var began := Time.get_ticks_usec()
		AttachModels.model(data)
		var took := (Time.get_ticks_usec() - began) / 1000.0
		total += took
		if took > worst:
			worst = took
			worst_key = key
	print("building a fitted gun: mean %.0f ms, worst %.0f ms (%s)" % [total / SHOWN.size(), worst, worst_key])
	for key: StringName in [&"m4a1", &"m4a1+red_dot+silencer+tape_mag", &"m16+reflex+launcher", &"m4a1+heat"]:
		await _take(key)
		player.teleport((main.map.get_node("PlayerSpawn") as Node3D).global_transform)
		for aimed: bool in [false, true]:
			hold([&"aim"] if aimed else [])
			await ticks(70)
			var draws := 0
			var triangles := 0
			await RenderingServer.frame_post_draw
			draws = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)
			triangles = RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_PRIMITIVES_IN_FRAME)
			var began := Time.get_ticks_usec()
			for i in 90:
				await RenderingServer.frame_post_draw
			print("cost %-36s %-5s %4d draws %7d triangles %6.1f ms a frame" % [key, "aimed" if aimed else "hip", draws, triangles, (Time.get_ticks_usec() - began) / 90000.0])
