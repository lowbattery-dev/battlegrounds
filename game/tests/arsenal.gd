extends TestDriver
## Fires, reloads and measures every gun, and compares it with its data file.
## Run: godot --headless --fixed-fps 60 --path game -- --test=arsenal

const SITE := Vector3(500.0, 0.0, 500.0)

var _failed := 0
var _passed := 0
var _victim: Node3D


func _run() -> void:
	_floor()
	# "--part=2/3" tests only the second third of the guns, so parts can run side by side.
	# "--guns=ak47,m16" tests only those.
	var part := Vector2i(1, 1)
	var guns := Arsenal.IDS.duplicate()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--part="):
			var numbers := argument.trim_prefix("--part=").split("/")
			part = Vector2i(int(numbers[0]), int(numbers[1]))
		elif argument.begins_with("--guns="):
			guns.clear()
			for id in argument.trim_prefix("--guns=").split(","):
				guns.append(StringName(id))
	print("%-12s %7s %7s %7s %7s %8s %8s  %s" % ["gun", "rate", "reload", "empty", "aim s", "near", "far", "shots to kill, body"])
	for i in guns.size():
		if i % part.y == part.x - 1:
			await _test(Arsenal.data(guns[i]))
	print("\n%d passed, %d failed" % [_passed, _failed])


func finish(_code: int = 0) -> void:
	super(1 if _failed > 0 else 0)


func check(gun: WeaponData, label: String, value: float, wanted: float, slack: float) -> void:
	if absf(value - wanted) <= slack:
		_passed += 1
		return
	_failed += 1
	print("FAIL  %s: %s is %.3f, should be %.3f" % [gun.id, label, value, wanted])


func _test(gun: WeaponData) -> void:
	var slot := int(Arsenal.is_secondary(gun))
	player.slot = slot
	player.give(slot, gun)
	var weapon := player.weapon
	weapon.infinite_reserve = false
	await place_at(SITE)
	weapon.state = Weapon.State.READY
	weapon.refill()
	hold([&"aim"])
	var aim_ticks := 0
	while player.aim < 1.0 and aim_ticks < 90:
		await get_tree().physics_frame
		aim_ticks += 1
	check(gun, "aim time", aim_ticks / 60.0, gun.aim_time, 0.04)

	var rate := 0.0
	if gun.magazine > 1 and gun.lock != WeaponData.Lock.NEEDED:
		rate = await _rate(gun)
	var part := 0.0
	var empty := 0.0
	if gun.reserve > 0:
		hold([])
		empty = await _reload(gun, 0)
		if gun.magazine > 1:
			part = await _reload(gun, gun.magazine - 1)
	var near := 0
	var far := 0
	if gun.shot == WeaponData.Shot.BULLET:
		near = await _kill(gun, minf(5.0, gun.range_near))
		far = await _kill(gun, minf(gun.range_far + 5.0, gun.max_range - 0.5))
	elif gun.lock != WeaponData.Lock.NEEDED:
		near = await _kill(gun, 9.0)
	print("%-12s %7.0f %7.2f %7.2f %7.2f %8s %8s" % [gun.id, rate, part, empty, aim_ticks / 60.0, near if near else "-", far if far else "-"])


## Shots per minute, pulling the trigger as fast as the gun allows.
func _rate(gun: WeaponData) -> float:
	var weapon := player.weapon
	await ticks(30)
	weapon.refill()
	var times: Array[float] = []
	var record := func(_shot: int, _end: Vector3) -> void: times.append(Engine.get_physics_frames() / 60.0)
	weapon.fired.connect(record)
	var seconds := 0.0
	while weapon.ammo > 0 and seconds < 15.0:
		weapon.trigger = true
		player.script_buttons[&"fire"] = true
		weapon.pull_trigger()
		await get_tree().physics_frame
		seconds += 1.0 / 60.0
	weapon.fired.disconnect(record)
	hold([])
	check(gun, "rounds fired", times.size(), gun.magazine, 0)
	var rate := 60.0 * (times.size() - 1) / maxf(times[-1] - times[0], 0.001)
	var wanted := gun.rounds_per_minute
	if gun.fire_mode == WeaponData.FireMode.BURST:
		# The last burst has no pause after it.
		var bursts := float(gun.magazine) / gun.burst_count
		wanted = 60.0 * (gun.magazine - 1) / (gun.seconds_per_shot() * (gun.burst_count - 1) * bursts + gun.burst_pause * (bursts - 1.0))
	check(gun, "rounds a minute", rate, wanted, wanted * (0.05 if gun.magazine > 6 else 0.14))
	await ticks(60)
	return rate


func _reload(gun: WeaponData, from: int) -> float:
	var weapon := player.weapon
	weapon.cancel_reload()
	weapon.state = Weapon.State.READY
	weapon.refill()
	weapon.ammo = from
	await ticks(2)
	weapon.start_reload()
	var frames := 0
	while weapon.state == Weapon.State.RELOADING and frames < 900:
		await get_tree().physics_frame
		frames += 1
	var loaded := mini(gun.magazine, from + gun.reserve)
	var wanted := gun.reload_empty_time if from == 0 else gun.reload_time
	if gun.reload_style == WeaponData.Reload.ROUNDS:
		wanted = gun.first_round_time + gun.next_round_time * (loaded - from - 1) + gun.finish_time
	check(gun, "reload from %d" % from, frames / 60.0, wanted, 0.08)
	check(gun, "rounds after reload", weapon.ammo, loaded, 0)
	check(gun, "spare rounds left", weapon.reserve, gun.reserve - (loaded - from), 0)
	return frames / 60.0


func _kill(gun: WeaponData, distance: float) -> int:
	_target(distance)
	var weapon := player.weapon
	var health := _victim.get_node("Health") as Health
	# Sprint holds the breath, which steadies a telescopic sight.
	hold([&"aim", &"sprint"] if gun.scoped else [&"aim"])
	for i in 90:
		await get_tree().physics_frame
		if player.aim >= 1.0:
			break
	await ticks(20)
	# The bolt may still be moving after the shot that ended the test before this one.
	for i in 160:
		if weapon._cooldown <= 0.0 and player.aim >= 1.0:
			break
		await get_tree().physics_frame
	var fired := [0]
	var count := func(_shot: int, _end: Vector3) -> void: fired[0] += 1
	weapon.fired.connect(count)
	var pulls := 0
	while not health.dead and pulls < 12:
		weapon.ammo = 1
		weapon.state = Weapon.State.READY
		player.recoil.clear()
		player._sway_amount = 0.0
		# The camera takes the calm aim over on its next frame; shooting sooner would use the kicked one.
		for i in 2:
			await get_tree().process_frame
		weapon.pull_trigger()
		await ticks(2)
		pulls += 1
		for i in 160:
			await get_tree().physics_frame
			if health.dead or (gun.shot == WeaponData.Shot.BULLET and i > 6 and weapon._cooldown <= 0.0 and player.aim >= 1.0):
				break
			weapon.ammo = maxi(weapon.ammo, 1)
			player.breath = Player.BREATH_SECONDS
	weapon.fired.disconnect(count)
	var shots: int = fired[0]
	if gun.shot == WeaponData.Shot.BULLET and gun.pellets == 1:
		var each := gun.damage_at(distance, &"chest")
		check(gun, "shots to kill at %.0f m" % distance, shots, ceilf(100.0 / each - 0.001), 0)
	_victim.free()
	return shots


func _target(distance: float) -> void:
	_victim = Node3D.new()
	var health := Health.new()
	health.name = "Health"
	_victim.add_child(health)
	var box := Hitbox.new()
	box.health = health
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(1.4, 1.4, 0.3)
	shape.shape = form
	box.add_child(shape)
	_victim.add_child(box)
	add_child(_victim)
	_victim.global_position = SITE + Vector3(0, 1.62, -distance)


func _floor() -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(60, 1, 300)
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.global_position = SITE + Vector3(0, -0.5, 0)
