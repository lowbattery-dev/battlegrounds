extends TestDriver
## Drives the player like a robot and measures the results against the design.
## Run: godot --headless --fixed-fps 60 --path game -- --test=mechanics

const SITE := Vector3(500.0, 0.0, 500.0)

var _failed := 0
var _passed := 0


func _run() -> void:
	_build()
	player.give(0, Arsenal.data(&"m4a1"))
	player.give(1, Arsenal.data(&"m1911"))
	for gun in player.weapons:
		gun.infinite_reserve = false
	await _movement()
	await _stances()
	await _obstacles()
	await _shooting()
	await _handling()
	await _hands()
	await _knife()
	await _using()
	_kits()
	_recoil_rate()
	await _healing()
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
	player.weapon.state = Weapon.State.READY
	await ticks(30)


func _speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


func _frames_until(done: Callable, most: int = 90) -> int:
	var frames := 0
	while not done.call() and frames < most:
		await get_tree().physics_frame
		frames += 1
	return frames


func _movement() -> void:
	await place(Vector3(0, 0.05, 0))
	hold([], Vector2(0, 1))
	check("time to reach 4 m/s", await _frames_until(func() -> bool: return _speed() > 4.0) / 60.0, 0.05, 0.25, "s")
	await ticks(40)
	check("walking speed", _speed(), 4.5, 4.7, "m/s")
	hold([], Vector2(1, 0))
	await ticks(60)
	hold([])
	check("time to stop from a walk or a strafe", await _frames_until(func() -> bool: return _speed() < 0.2) / 60.0, 0.05, 0.14, "s")
	hold([], Vector2(1, 0))
	await ticks(60)
	check("sideways speed", _speed(), 3.6, 3.75, "m/s")
	hold([], Vector2(0, -1))
	await ticks(60)
	check("backwards speed", _speed(), 3.15, 3.3, "m/s")
	hold([&"sprint"], Vector2(0, 1))
	await ticks(60)
	check("sprint speed", _speed(), 6.8, 7.0, "m/s")
	hold([])
	# The owner wants no floating: walking stops in about a tenth of a second, a sprint a little more.
	check("time to stop from a sprint", await _frames_until(func() -> bool: return _speed() < 0.2) / 60.0, 0.08, 0.2, "s")
	await place(Vector3(0, 0.05, 0))
	hold([&"sprint"], Vector2(0, 1))
	await ticks(20)
	check("how long a sprint lasts", (20 + await _frames_until(func() -> bool: return not player.sprinting, 400)) / 60.0, 3.8, 4.3, "s")
	await place(Vector3(0, 0.05, 0))
	var floor_y := player.global_position.y
	hold([&"jump"])
	var top := 0.0
	for i in 60:
		await get_tree().physics_frame
		top = maxf(top, player.global_position.y - floor_y)
	check("jump height", top, 0.85, 1.05, "m")
	check("back on the ground", float(player.on_ground), 1, 1)


func _stances() -> void:
	await place(Vector3(0, 0.05, 0))
	hold([&"crouch"], Vector2(0, 1))
	await ticks(60)
	check("crouched speed", _speed(), 2.9, 3.1, "m/s")
	check("eye height crouched", player.camera.global_position.y - player.global_position.y, 0.9, 1.1, "m")
	hold([&"prone"])
	await ticks(2)
	hold([], Vector2(0, 1))
	await ticks(60)
	check("crawling speed", _speed(), 0.6, 0.8, "m/s")
	check("eye height lying down", player.camera.global_position.y - player.global_position.y, 0.3, 0.42, "m")
	hold([&"jump"])
	await ticks(2)
	hold([])
	await ticks(50)
	check("jump key stands you up", player.level, 0.0, 0.0)
	await place(Vector3(0, 0.05, 0))
	hold([&"sprint"], Vector2(0, 1))
	await ticks(40)
	var from := player.global_position
	# The dive is on the lie-down key: running and crouching slides (tests/slide.gd).
	hold([&"sprint", &"prone"], Vector2(0, 1))
	await ticks(90)
	hold([])
	check("dive distance", player.global_position.distance_to(from), 2.5, 5.0, "m")
	check("lying down after a dive", player.level, 2.0, 2.0)
	check("can fire after a dive", float(player.hands_busy()), 0.0, 0.0)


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
	for i in 170:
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
	# Under a low roof the player must stay down.
	await place(Vector3(70, 0.05, 0))
	hold([&"crouch"], Vector2(0, 1))
	await ticks(110)
	hold([])
	await ticks(40)
	check("stays crouched under a low roof", player.crouch, 1.0, 1.0)


func _shooting() -> void:
	var weapon := player.weapon
	await place(Vector3(0, 0.05, 0))
	await fresh_gun()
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
		peak = maxf(peak, player.recoil.angle.length())
		if weapon.ammo == 0:
			break
	weapon.fired.disconnect(record)
	check("fire rate", 60.0 * (times.size() - 1) / ((times[-1] - times[0]) / 60.0), 685.0, 715.0, "per min")
	check("rounds in a magazine", times.size(), 30, 30)
	# Chance decides every kick: over many magazines this fell between 0.69 and 2.1.
	check("furthest the aim is thrown", peak, 0.6, 5.0, "deg")
	hold([])
	await ticks(45)
	check("aim settles back after firing", player.recoil.angle.length(), 0.0, 0.1, "deg")

	# Hip fire opens up while spraying and closes again.
	await fresh_gun()
	check("aimed spread", _spread_at(1.0, 0.0), 0.0, 0.05, "deg")
	check("hip spread, still", _spread_at(0.0, 0.0), 2.4, 2.8, "deg")
	check("hip spread, walking", _spread_at(0.0, 1.0), 3.9, 4.5, "deg")
	await ticks(2)
	hold([&"fire"])
	await ticks(60)
	check("hip spread after a second of firing", weapon.spread(), 5.5, 6.1, "deg")
	hold([])
	await ticks(50)
	check("hip spread closes again", weapon.spread(), 2.4, 2.8, "deg")

	# The player's own pull down uses up the kick instead of dipping below the target.
	await fresh_gun()
	var start_pitch := player.pitch
	player.recoil.angle = Vector2(0.0, 2.0)
	player.look(Vector2(0.0, -2.0))
	await ticks(60)
	check("pulling down does not dip the aim", player.pitch - start_pitch, -0.6, 0.1, "deg")


func _handling() -> void:
	var weapon := player.weapon
	# Clicking while running must fire, even with sprint still held.
	await fresh_gun()
	await place(Vector3(0, 0.05, 0))
	hold([&"sprint"], Vector2(0, 1))
	await ticks(40)
	hold([&"sprint", &"fire"], Vector2(0, 1))
	await ticks(4)
	hold([&"sprint"], Vector2(0, 1))
	await ticks(40)
	check("a click out of a sprint fires one round", 30 - weapon.ammo, 1, 1)
	hold([])
	await fresh_gun()
	weapon.raise()
	weapon.pull_trigger()
	await ticks(50)
	check("a tap while drawing the gun is forgotten", 30 - weapon.ammo, 0, 0)

	await fresh_gun()
	weapon.ammo = 0
	weapon.start_reload()
	check("empty reload", await _reload_seconds(), 2.95, 3.06, "s")
	check("rounds after empty reload", weapon.ammo, 30, 30)
	check("reserve goes down by 30", weapon.reserve, 60, 60)
	weapon.ammo = 12
	weapon.start_reload()
	check("part reload", await _reload_seconds(), 2.35, 2.46, "s")
	check("reserve goes down by 18", weapon.reserve, 42, 42)
	weapon.ammo = 5
	weapon.start_reload()
	await ticks(30)
	weapon.cancel_reload()
	check("early cancel gives no rounds", weapon.ammo, 5, 5)

	await fresh_gun()
	await place(Vector3(0, 0.05, 0))
	hold([&"sprint"], Vector2(0, 1))
	await ticks(40)
	hold([&"aim"], Vector2(0, 1))
	check("from a run to the sights", await _frames_until(func() -> bool: return player.aim >= 1.0) / 60.0, 0.2, 0.34, "s")
	hold([])
	await ticks(40)

	# Switching to the pistol and back.
	await fresh_gun()
	hold([&"weapon_2"])
	await ticks(2)
	hold([])
	var frames := await _frames_until(func() -> bool: return player.weapon.data.id == &"m1911" and player.weapon.state == Weapon.State.READY)
	# Changing is quicker than before: the owner wants it quick.
	check("switch to the pistol", frames / 60.0, 0.35, 0.65, "s")
	check("the pistol is full", player.weapon.ammo, 7, 7)
	hold([&"weapon_1"])
	await ticks(2)
	hold([])
	await ticks(70)
	check("and back to the rifle", float(player.weapon.data.id == &"m4a1"), 1, 1)


func _hands() -> void:
	await fresh_gun()
	var near := _dummy(1.5)
	await place(Vector3(0, 0.05, 0))
	hold([&"melee"])
	await ticks(20)
	hold([])
	check("knife kills at 1.5 m", float((near.get_node("Health") as Health).dead), 1, 1)
	near.queue_free()
	await ticks(40)
	var far := _dummy(5.0)
	hold([&"melee"])
	await ticks(20)
	hold([])
	check("knife misses at 5 m", float((far.get_node("Health") as Health).dead), 0, 0)
	far.queue_free()
	await ticks(60)

	# A grenade at the feet of someone 12 m away.
	var target := _dummy(12.0)
	target.global_position.y = SITE.y + 0.8
	player.pitch = 4.0
	hold([&"grenade"])
	await ticks(30)
	hold([])
	var health := target.get_node("Health") as Health
	var frames := await _frames_until(func() -> bool: return health.current < 100.0, 300)
	check("grenade goes off 3.5 s after the pin", (30 + frames) / 60.0, 3.3, 3.7, "s")
	target.queue_free()
	await ticks(30)
	check("gun is back after a throw", float(player.hands_busy()), 0, 0)


## The knife: the quick cut while running past, never through a wall, and as the third weapon.
func _knife() -> void:
	await fresh_gun()
	await place(Vector3(0, 0.05, 0))
	# Somebody a metre to the side of the way, passed at a full run.
	var passed := _dummy(5.0)
	passed.global_position.x += 1.1
	var health := passed.get_node("Health") as Health
	hold([&"sprint"], Vector2(0, 1))
	await _frames_until(func() -> bool: return player.global_position.z - passed.global_position.z < 1.4, 120)
	var pace := _speed()
	var from := player.global_position.x
	hold([&"sprint", &"melee"], Vector2(0, 1))
	var frames := await _frames_until(func() -> bool: return health.dead, 30)
	check("running past: cut after", frames / 60.0, 0.08, 0.15, "s")
	await ticks(20)
	check("still at full pace", _speed() / pace, 0.97, 1.03)
	check("not pulled off the way", player.global_position.x - from, -0.05, 0.05, "m")
	hold([])
	passed.queue_free()
	await ticks(60)

	# A step in to somebody right in front, a little too far to reach.
	await place(Vector3(0, 0.05, 0))
	var ahead := _dummy(2.7)
	await ticks(3)
	hold([&"melee"])
	await ticks(30)
	check("steps in to 2.7 m and cuts", float((ahead.get_node("Health") as Health).dead), 1, 1)
	check("by a step, not a leap", SITE.z - player.global_position.z, 0.3, 1.8, "m")
	hold([])
	ahead.queue_free()
	await ticks(60)

	await place(Vector3(0, 0.05, 0))
	var hidden := _dummy(1.6)
	_block(Vector3(0, 1.5, -1.0), Vector3(3, 3, 0.2))
	var wall := get_child(get_child_count() - 1)
	await ticks(3)
	hold([&"melee"])
	await ticks(30)
	check("never through a wall", float((hidden.get_node("Health") as Health).dead), 0, 0)
	hold([])
	wall.queue_free()
	hidden.queue_free()
	await ticks(60)

	await place(Vector3(0, 0.05, 0))
	hold([&"weapon_3"])
	await ticks(2)
	hold([])
	frames = await _frames_until(func() -> bool: return player.knife_out() and player.weapon.state == Weapon.State.READY)
	check("the knife is out after", frames / 60.0, 0.4, 0.75, "s")
	hold([], Vector2(0, 1))
	await ticks(60)
	check("a little faster with it", _speed(), 4.95, 5.2, "m/s")
	hold([])
	await ticks(30)
	await place(Vector3(0, 0.05, 0))
	for attack: StringName in [&"fire", &"aim"]:
		var near := _dummy(1.5)
		await ticks(3)
		hold([attack])
		await ticks(2)
		hold([])
		frames = await _frames_until(func() -> bool: return (near.get_node("Health") as Health).dead, 40)
		check("knife in hand, %s click kills" % ("left" if attack == &"fire" else "right"), (frames + 2) / 60.0, 0.08, 0.34, "s")
		near.queue_free()
		await ticks(80)
	# Two quick clicks: two cuts, from one side and then the other.
	var cuts: Array[StringName] = []
	var note := func() -> void: cuts.append(player.melee_kind)
	player.melee_started.connect(note)
	for i in 2:
		hold([&"fire"])
		await ticks(2)
		hold([])
		await ticks(12)
	await ticks(60)
	player.melee_started.disconnect(note)
	check("a click during a cut is remembered", cuts.size(), 2, 2)
	truth_of("from the other side", cuts.size() == 2 and cuts[0] != cuts[1])
	hold([&"weapon_3"])
	await ticks(2)
	hold([])
	await ticks(60)
	truth_of("the knife's key again: the gun is back", player.weapon.data.id == &"m4a1")
	# A click while changing is remembered and fires as the gun comes up.
	await fresh_gun()
	hold([&"weapon_2"])
	await ticks(2)
	hold([&"fire"])
	await ticks(2)
	hold([])
	await ticks(60)
	check("a click while changing fires once", player.weapon.data.magazine - player.weapon.ammo, 1, 1)
	hold([&"weapon_1"])
	await ticks(2)
	hold([])
	await ticks(60)


func truth_of(label: String, value: bool) -> void:
	check(label, float(value), 1, 1)


## Holding the use key on a thing, and in a place.
func _using() -> void:
	await fresh_gun()
	await place(Vector3(0, 0.05, 0))
	var counts := {"used": 0, "stopped": 0}
	var crate := Usable.new()
	crate.seconds = 0.5
	crate.used.connect(func(_by: Fighter) -> void: counts.used += 1)
	crate.stopped.connect(func(_by: Fighter) -> void: counts.stopped += 1)
	add_child(crate)
	crate.global_position = player.eyes() + Vector3(0.0, -0.1, -1.4)
	await ticks(2)
	check("a thing in reach is offered", float(player.usable == crate), 1, 1)
	hold([&"interact"])
	await ticks(15)
	check("the gun waits meanwhile", float(player.hands_busy()), 1, 1)
	check("half done after a quarter second", crate.progress, 0.35, 0.6)
	hold([])
	await ticks(3)
	check("letting go gives up", counts.stopped, 1, 1)
	hold([&"interact"])
	var frames := await _frames_until(func() -> bool: return counts.used > 0, 60)
	check("done in half a second", frames / 60.0, 0.45, 0.56, "s")
	await ticks(40)
	check("one press uses it once", counts.used, 1, 1)
	hold([])
	crate.allowed = func(_who: Fighter) -> bool: return false
	await ticks(3)
	check("not offered to those it is not for", float(player.usable == null), 1, 1)
	crate.allowed = Callable()
	crate.global_position.z -= 3.0
	await ticks(3)
	check("nor from too far away", float(player.usable == null), 1, 1)
	crate.global_position = player.global_position
	crate.area = Vector3(4, 2, 4)
	crate.kneel = true
	crate.seconds = 1.0
	await ticks(3)
	hold([&"interact"], Vector2(0, 1))
	await ticks(40)
	check("a place to stand in works wherever you look", crate.progress, 0.5, 0.75)
	check("kneeling for it", player.level, 0.99, 1.01)
	check("and staying put", _speed(), 0, 0.3, "m/s")
	hold([])
	crate.queue_free()
	await ticks(40)
	check("hands are free afterwards", float(player.hands_busy()), 0, 0)


## A set of gear survives being stored, and a fitted gun is a gun of its own.
func _kits() -> void:
	var kit := Kit.new()
	kit.primary = &"ak47"
	kit.primary_parts = [&"red_dot"]
	kit.perks = [&"light_kit", &"", &"soft_soles"]
	var back := Kit.from(str_to_var(var_to_str(kit.store())))
	check("a stored kit comes back whole", float(back.primary == &"ak47" and back.primary_parts == [&"red_dot"] and back.has_perk(&"soft_soles")), 1, 1)
	player.equip(back)
	check("the fitted gun is in hand", float(player.weapon.data.key == &"ak47+red_dot" and player.weapon.data.id == &"ak47"), 1, 1)
	check("one fitted gun is made only once", float(Arsenal.data(&"ak47+red_dot") == player.weapon.data), 1, 1)
	check("the plain gun stays plain", float(Arsenal.data(&"ak47").fitted.is_empty()), 1, 1)
	player.equip(Kit.new())


## The same shots must move the view the same way at any frame rate.
func _recoil_rate() -> void:
	var peaks: Array[float] = []
	for rate: float in [30.0, 60.0, 144.0]:
		var recoil := Recoil.new()
		recoil._rng.seed = 99
		var gun := Arsenal.data(&"ak47")
		var clock := 0.0
		var next := 0.0
		var peak := 0.0
		while clock < 2.4:
			if clock >= next - 0.0001:
				recoil.kick(gun)
				next += 0.1
			recoil.update(1.0 / rate)
			clock += 1.0 / rate
			peak = maxf(peak, recoil.angle.length())
		peaks.append(peak)
	check("recoil at 30 fps against 144 fps", peaks[0] / peaks[2], 0.75, 1.25, "times")
	check("recoil at 60 fps against 144 fps", peaks[1] / peaks[2], 0.8, 1.2, "times")


func _healing() -> void:
	var hurt := HitInfo.new()
	hurt.damage = 60.0
	player.health.reset()
	player.health.apply(hurt)
	await ticks(280)
	check("no healing before 5 s", player.health.current, 40.0, 40.0)
	await ticks(110)
	check("fully healed after 6.5 s", player.health.current, 100.0, 100.0)


func _reload_seconds() -> float:
	return await _frames_until(func() -> bool: return player.weapon.state != Weapon.State.RELOADING, 400) / 60.0


func _dummy(distance: float) -> Node3D:
	var holder := Node3D.new()
	var health := Health.new()
	health.name = "Health"
	holder.add_child(health)
	var box := Hitbox.new()
	box.health = health
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(0.6, 1.5, 0.3)
	shape.shape = form
	box.add_child(shape)
	holder.add_child(box)
	add_child(holder)
	holder.global_position = SITE + Vector3(0, 1.3, -distance)
	return holder


func _spread_at(aim: float, moving: float) -> float:
	var weapon := player.weapon
	weapon._bloom = 0.0
	weapon.airborne = false
	weapon.crouched = false
	weapon.prone = false
	weapon.aim = aim
	weapon.moving = moving
	return weapon.spread()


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
