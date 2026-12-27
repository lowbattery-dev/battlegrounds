extends TestDriver
## Films hits from the shooter's own eyes: what can be read of a hit and a kill, frame by frame.
## godot --fixed-fps 60 --resolution 1280x720 --position 4000,4000 --path game -- --test=hit_film --out=C:/folder [--only=ak_12,...] [--zoom=2]
## Each sheet is one moment per cell, in frames (sixtieths) after the shot that did it.

const CELL := Vector2i(480, 300)
const COLUMNS := 4
const AFTER: Array[int] = [0, 1, 2, 3, 5, 8, 11, 15, 21, 30, 48, 90]
## Name: gun, metres, how ("one", "burst", "kill"), aimed, what the enemy is doing, where the shot goes.
const SCENES := {
	"ak_4": [&"ak47", 4.0, "kill", false, "stand", "chest"],
	"ak_12_one": [&"ak47", 12.0, "one", true, "stand", "chest"],
	"ak_12_burst": [&"ak47", 12.0, "burst", true, "stand", "chest"],
	"ak_12_kill": [&"ak47", 12.0, "kill", true, "stand", "chest"],
	"ak_25_kill": [&"ak47", 25.0, "kill", true, "stand", "chest"],
	"ak_50_one": [&"ak47", 50.0, "one", true, "stand", "chest"],
	"ak_50_kill": [&"ak47", 50.0, "kill", true, "stand", "chest"],
	"ak_hip_12": [&"ak47", 12.0, "burst", false, "stand", "chest"],
	"ak_run": [&"ak47", 12.0, "burst", true, "run", "chest"],
	"ak_crouch": [&"ak47", 12.0, "kill", true, "crouch", "chest"],
	"ak_cover": [&"ak47", 12.0, "burst", true, "cover", "head"],
	"ak_head": [&"ak47", 12.0, "kill", true, "stand", "head"],
	"pistol_4": [&"m1911", 4.0, "kill", true, "stand", "chest"],
	"shotgun_4": [&"spas12", 4.0, "kill", false, "stand", "chest"],
	"sniper_50": [&"l96a1", 50.0, "kill", true, "stand", "chest"],
}

var _only := PackedStringArray()
var _from := Vector3.ZERO
var _way := Vector3.FORWARD
var _bot: Bot
var _shot := false
var _ground: BattleMap
var _zoom := 1.0


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			_only = argument.trim_prefix("--only=").split(",")
		if argument.begins_with("--zoom="):
			_zoom = argument.trim_prefix("--zoom=").to_float()
	Settings.put(&"render_scale", 1.0)
	main.map.queue_free()
	_ground = (load("res://maps/drydock/drydock.tscn") as PackedScene).instantiate()
	main.add_child(_ground)
	BotWorld.of(main)
	await ticks(3)
	BotWorld.of(main).use_map(_ground)
	await ticks(30)
	_find_lane()
	player.fired.connect(func(_n: int, _end: Vector3) -> void: _shot = true)
	for scene: String in SCENES:
		if _only.is_empty() or scene in _only:
			await _film(scene, SCENES[scene])


## A long, open, level stretch to shoot along.
func _find_lane() -> void:
	var space := player.get_world_3d().direct_space_state
	var best := 0.0
	for spawn in _ground.spawns:
		for turn in 24:
			var way := Vector3.FORWARD.rotated(Vector3.UP, TAU * turn / 24.0)
			var from: Vector3 = spawn.at.origin
			var side := way.cross(Vector3.UP)
			var clear := 56.0
			for offset: float in [-0.7, 0.0, 0.7]:
				for height: float in [0.5, 1.6]:
					var start := from + side * offset + Vector3.UP * height
					var found := space.intersect_ray(PhysicsRayQueryParameters3D.create(start, start + way * clear, 1))
					if not found.is_empty():
						clear = start.distance_to(found.position)
			if clear > best:
				best = clear
				_from = from
				_way = way
	print("lane: %.0f m from %s" % [best, _from])


func _film(scene: String, spec: Array) -> void:
	var gun := Arsenal.data(spec[0])
	var far: float = spec[1]
	var how: String = spec[2]
	var aimed: bool = spec[3]
	var doing: String = spec[4]
	seed(11)
	Fx.clear()
	var slot := 1 if Arsenal.is_secondary(gun) else 0
	player.give(slot, gun)
	player.switch_to(slot)
	for held in player.weapons:
		held.infinite_reserve = true
	var facing := rad_to_deg(atan2(-_way.x, -_way.z))
	await place_at(_from, facing)
	_bot = Bot.create(Teams.CORVANE, "Target", BotSkill.Level.REGULAR, [&"m4a1", &"m1911"], -1, false)
	main.add_child(_bot)
	_bot.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(facing + 180.0)), _from + _way * far))
	_bot.frozen = true
	_bot.weapon.raise()
	# A burst is for watching the living take it.
	if how != "kill":
		_bot.health.maximum = 1000.0
		_bot.health.reset()
	if doing == "crouch":
		_bot.level = 1.0
		_bot._fit_body()
	var wall := _wall(far) if doing == "cover" else null
	await ticks(50)
	_bot.set_physics_process(false)
	var side := _way.cross(Vector3.UP)
	var run := side * 3.5 if doing == "run" else Vector3.ZERO
	_drive(-run * 1.2)
	for i in 72:
		_drive(run)
		await get_tree().physics_frame
		_aim_at(spec[5])
		if aimed:
			hold([&"aim"])
	var sheet := Image.create(CELL.x * COLUMNS, CELL.y * ceili(AFTER.size() / float(COLUMNS)), false, Image.FORMAT_RGB8)
	var buttons: Array = [&"aim"] if aimed else []
	var taken := 0
	var since := -1
	var fired := 0
	_shot = false
	var down_at := -1
	for i in 400:
		var pull := since < 0 or (how == "burst" and fired < 4) or (how == "kill" and not _bot.health.dead)
		# A tap for each shot of a gun that fires one at a time.
		if gun.fire_mode != WeaponData.FireMode.AUTO:
			pull = pull and i % 8 < 4
		hold(buttons + [&"fire"] if pull else buttons)
		if how != "one":
			_aim_at(spec[5])
		_drive(run if not _bot.health.dead else Vector3.ZERO)
		await get_tree().physics_frame
		await RenderingServer.frame_post_draw
		if _shot:
			_shot = false
			fired += 1
			if since < 0 and how != "kill":
				since = 0
		if how == "kill" and _bot.health.dead and down_at < 0:
			down_at = i
			since = 0
			Events.score_popup.emit(100, "")
		if since >= 0:
			if taken < AFTER.size() and since >= AFTER[taken]:
				_grab(sheet, taken)
				taken += 1
			since += 1
			if taken >= AFTER.size():
				break
	hold([])
	sheet.save_png(out.path_join(scene + ".png"))
	print("saved ", scene, ": ", fired, " shots, health ", _bot.health.current)
	_bot.queue_free()
	if wall:
		wall.queue_free()
	await ticks(30)


## Move the target along and let its body know.
func _drive(velocity: Vector3) -> void:
	if _bot.down:
		_bot._note_state()
		return
	_bot._prev_position = _bot.global_position
	_bot.global_position += velocity / 60.0
	_bot.velocity = velocity
	_bot.state.pitch = 0.0
	_bot._note_state()


func _aim_at(zone: String) -> void:
	var high := {"chest": 1.3, "head": 1.62}[zone] as float
	if _bot.level > 0.5:
		high -= 0.42
	var spot := _bot.global_position + Vector3.UP * high
	var to := spot - player.eyes()
	player.yaw = rad_to_deg(atan2(-to.x, -to.z))
	player.pitch = rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))


## Something for the target to stand behind, up to its chest.
func _wall(far: float) -> StaticBody3D:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(1.8, 1.25, 0.25)
	shape.shape = form
	body.add_child(shape)
	var seen := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = form.size
	seen.mesh = box
	var skin := StandardMaterial3D.new()
	skin.albedo_color = Color(0.42, 0.4, 0.36)
	seen.material_override = skin
	body.add_child(seen)
	main.add_child(body)
	body.global_position = _from + _way * (far - 0.8) + Vector3.UP * 0.62
	body.look_at(body.global_position + _way)
	return body


## The middle of the screen, where the enemy is, at full size.
func _grab(sheet: Image, index: int) -> void:
	var image := get_viewport().get_texture().get_image()
	image.convert(Image.FORMAT_RGB8)
	var cut := Vector2i(Vector2(CELL) / _zoom)
	var part := image.get_region(Rect2i((image.get_size() - cut) / 2, cut))
	if _zoom != 1.0:
		part.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	sheet.blit_rect(part, Rect2i(Vector2i.ZERO, CELL), Vector2i((index % COLUMNS) * CELL.x, (index / COLUMNS) * CELL.y))
