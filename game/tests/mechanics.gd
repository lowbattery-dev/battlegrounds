extends TestDriver
## Drives the player like a robot and measures the results against the design.
## Run: godot --headless --fixed-fps 60 --path game -- --test=mechanics

const SITE := Vector3(500.0, 0.0, 500.0)

var _failed := 0
var _passed := 0


func _run() -> void:
	_build()
	await _measure()
	print("\n%d passed, %d failed" % [_passed, _failed])


func finish(_code: int = 0) -> void:
	super(1 if _failed > 0 else 0)


func check(label: String, value: float, low: float, high: float, unit: String = "") -> void:
	var ok := value >= low and value <= high
	_passed += int(ok)
	_failed += int(not ok)
	print("%s  %-46s %8.3f %s  (want %.3f to %.3f)" % ["ok  " if ok else "FAIL", label, value, unit, low, high])


func place(offset: Vector3, facing: float = 0.0) -> void:
	await place_at(SITE + offset, facing)


func fresh_gun() -> void:
	player.weapon.cancel_reload()
	player.weapon.refill()
	player.weapon.infinite_reserve = false
	player.weapon.state = Weapon.State.READY
	await ticks(30)


func _measure() -> void:
	var weapon := player.weapon
	await _movement()
	await _obstacles()

	await place(Vector3(0, 0.05, 0))
	await fresh_gun()
	# Fire rate over a full magazine.
	var times: Array[int] = []
	var record := func(_shot: int, _end: Vector3) -> void: times.append(Engine.get_physics_frames())
	weapon.fired.connect(record)
	hold([&"aim"])
	await ticks(40)
	check("aimed after 0.24 s", player.aim, 1.0, 1.0)
	hold([&"aim", &"fire"])
	var peak := 0.0
	for i in 170:
		await get_tree().physics_frame
		peak = maxf(peak, player.recoil.offset().y)
		if weapon.ammo == 0:
			break
	weapon.fired.disconnect(record)
	var rate := 60.0 * (times.size() - 1) / ((times[-1] - times[0]) / 60.0)
	check("fire rate", rate, 685.0, 715.0, "per min")
	check("rounds in a magazine", times.size(), 30, 30)
	check("furthest the aim climbs", peak, 2.0, 9.0, "deg")
	hold([])
	await ticks(75)
	check("aim settles back after firing", absf(player.recoil.offset().y), 0.0, 0.1, "deg")

	# A tap while sprinting still fires once the gun is up. A tap much too early does not.
	await fresh_gun()
	hold([&"sprint"], Vector2(0, 1))
	await ticks(40)
	hold([&"fire"], Vector2(0, 1))
	await ticks(2)
	hold([], Vector2(0, 1))
	await ticks(30)
	check("a tap out of a sprint fires one round", 30 - weapon.ammo, 1, 1)
	await fresh_gun()
	weapon.raise()
	weapon.pull_trigger()
	await ticks(50)
	check("a tap while drawing the gun is forgotten", 30 - weapon.ammo, 0, 0)

	# Reload times and rounds.
	await fresh_gun()
	weapon.ammo = 0
	weapon.start_reload()
	check("empty reload", await _reload_seconds(), 2.95, 3.06, "s")
	check("rounds after empty reload", weapon.ammo, 30, 30)
	check("reserve goes down by 30", weapon.reserve, 90, 90)
	weapon.ammo = 12
	weapon.start_reload()
	check("part reload", await _reload_seconds(), 2.35, 2.46, "s")
	check("reserve goes down by 18", weapon.reserve, 72, 72)
	weapon.ammo = 5
	weapon.start_reload()
	await ticks(30)
	weapon.cancel_reload()
	check("early cancel gives no rounds", weapon.ammo, 5, 5)
	await fresh_gun()

	# Shots to kill at each range, body and head.
	check("body shots to kill at 10 m", await _shots_to_kill(10.0, &"chest"), 3, 3)
	check("body shots to kill at 55 m", await _shots_to_kill(55.0, &"chest"), 4, 4)
	check("head shots to kill at 10 m", await _shots_to_kill(10.0, &"head"), 2, 2)

	# Accuracy.
	check("aimed spread", _spread_at(1.0, 0.0), 0.0, 0.05, "deg")
	check("hip spread, still", _spread_at(0.0, 0.0), 1.8, 2.6, "deg")
	check("hip spread, walking", _spread_at(0.0, 1.0), 3.0, 4.6, "deg")

	# The player's own pull down cancels the climb instead of dipping below the target.
	await fresh_gun()
	var start_pitch := player.pitch
	hold([&"aim"])
	await ticks(30)
	hold([&"aim", &"fire"])
	await ticks(45)
	player.look(Vector2(0.0, -player.recoil.climb.y))
	hold([&"aim"])
	await ticks(60)
	check("pulling down does not dip the aim", player.pitch - start_pitch, -0.6, 0.1, "deg")

	# Healing.
	var hurt := HitInfo.new()
	hurt.damage = 60.0
	player.health.apply(hurt)
	await ticks(280)
	check("no healing before 5 s", player.health.current, 40.0, 40.0)
	await ticks(110)
	check("fully healed after 6.5 s", player.health.current, 100.0, 100.0)


func _movement() -> void:
	await place(Vector3(0, 0.05, 0))
	hold([], Vector2(0, 1))
	await ticks(60)
	check("walking speed", _speed(), 4.4, 4.9, "m/s")
	await place(Vector3(0, 0.05, 0))
	hold([], Vector2(0, 1))
	var frames := 0
	while _speed() < 4.0 and frames < 60:
		await get_tree().physics_frame
		frames += 1
	check("time to reach walking speed", frames / 60.0, 0.03, 0.15, "s")
	hold([&"sprint"], Vector2(0, 1))
	await ticks(60)
	check("sprint speed", _speed(), 6.3, 7.1, "m/s")
	hold([])
	frames = 0
	while _speed() > 0.2 and frames < 60:
		await get_tree().physics_frame
		frames += 1
	check("time to stop from a sprint", frames / 60.0, 0.05, 0.25, "s")
	hold([&"crouch"], Vector2(0, 1))
	await ticks(60)
	check("crouched speed", _speed(), 1.9, 2.4, "m/s")
	check("eye height when crouched", player.camera.global_position.y - player.global_position.y, 0.9, 1.1, "m")
	await place(Vector3(0, 0.05, 0))
	var floor_y := player.global_position.y
	hold([&"jump"])
	var top := 0.0
	for i in 60:
		await get_tree().physics_frame
		top = maxf(top, player.global_position.y - floor_y)
	check("jump height", top, 0.8, 1.1, "m")
	check("back on the ground", float(player.on_ground), 1, 1)


func _obstacles() -> void:
	# Six stairs of 0.3 m in front.
	await place(Vector3(20, 0.05, 0))
	hold([], Vector2(0, 1))
	var worst := 0.0
	var last := player.camera.global_position.y
	for i in 110:
		await get_tree().process_frame
		var now := player.camera.global_position.y
		worst = maxf(worst, absf(now - last))
		last = now
	check("walked up the stairs", player.global_position.y - SITE.y, 1.75, 1.95, "m")
	check("biggest camera jump on stairs", worst, 0.0, 0.12, "m per frame")
	# And back down without leaving the ground.
	hold([], Vector2(0, -1))
	var air := 0
	for i in 130:
		await get_tree().physics_frame
		air += int(not player.on_ground)
	check("ticks in the air going down", air, 0, 3)
	check("back at the bottom", player.global_position.y - SITE.y, -0.05, 0.1, "m")

	for height: float in [0.9, 1.2, 1.6]:
		await place(Vector3(30.0 + height * 10.0, 0.05, 0))
		hold([], Vector2(0, 1))
		await ticks(40)
		hold([&"jump"], Vector2(0, 1))
		await ticks(20)
		hold([], Vector2(0, 0))
		await ticks(50)
		check("climbs a %.1f m wall" % height, player.global_position.y - SITE.y, height - 0.05, height + 0.1, "m")
	await place(Vector3(60, 0.05, 0))
	hold([], Vector2(0, 1))
	await ticks(40)
	hold([&"jump"], Vector2(0, 1))
	await ticks(90)
	check("cannot climb a 3.2 m wall", player.global_position.y - SITE.y, -0.05, 0.1, "m")
	# Under a low roof the player must stay crouched.
	await place(Vector3(70, 0.05, 0))
	hold([&"crouch"], Vector2(0, 1))
	await ticks(110)
	hold([])
	await ticks(40)
	check("stays crouched under a low roof", player.crouch, 1.0, 1.0)


func _reload_seconds() -> float:
	var frames := 0
	while player.weapon.state == Weapon.State.RELOADING and frames < 400:
		await get_tree().physics_frame
		frames += 1
	return frames / 60.0


func _shots_to_kill(distance: float, zone: StringName) -> int:
	await place(Vector3(0, 0.05, 0))
	await fresh_gun()
	var dummy := _dummy(distance, zone)
	hold([&"aim"])
	await ticks(40)
	var shots := 0
	while not (dummy.get_node("Health") as Health).dead and shots < 12:
		hold([&"aim", &"fire"])
		await ticks(2)
		hold([&"aim"])
		await ticks(70)
		shots += 1
	dummy.queue_free()
	return shots


func _dummy(distance: float, zone: StringName) -> Node3D:
	var holder := Node3D.new()
	var health := Health.new()
	health.name = "Health"
	holder.add_child(health)
	var box := Hitbox.new()
	box.zone = zone
	box.health = health
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(1.5, 1.5, 0.3)
	shape.shape = form
	box.add_child(shape)
	holder.add_child(box)
	add_child(holder)
	holder.global_position = SITE + Vector3(0, 1.6, -distance)
	return holder


func _spread_at(aim: float, moving: float) -> float:
	var weapon := player.weapon
	weapon._bloom = 0.0
	weapon.airborne = false
	weapon.crouched = false
	weapon.aim = aim
	weapon.moving = moving
	return weapon.spread()


func _speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


func _build() -> void:
	_block(Vector3(40, -0.5, -40), Vector3(140, 1, 140))
	for i in 6:
		_block(Vector3(20, 0.15 + i * 0.15, -2.0 - i * 0.3), Vector3(3, 0.3 + i * 0.3, 0.3))
	_block(Vector3(20, 0.9, -7.65), Vector3(3, 1.8, 8.0))
	for height: float in [0.9, 1.2, 1.6]:
		_block(Vector3(30.0 + height * 10.0, height * 0.5, -3.5), Vector3(2, height, 3))
	_block(Vector3(60, 1.6, -3.5), Vector3(3, 3.2, 3))
	_block(Vector3(70, 1.8, -5.0), Vector3(4, 0.8, 9))


func _block(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.global_position = SITE + at
