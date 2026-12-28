extends TestDriver
## The slide's proof: every rule one by one, then a robot that slides hundreds of times at random over the
## range and Drydock with all the other keys mixed in, looking for a way to break it.
## Run: godot --headless --fixed-fps 60 --path game -- --test=slide
##   --do=rules, range or yard runs one part only. --fixed-fps 30 or 144 runs the same at another frame rate.

const SITE := Vector3(500.0, 0.0, 500.0)
## How many random slides each map must see, and the longest a run may take.
const WANTED := 100
const MOST_TICKS := 60000
const YARD: Array[Vector3] = [
	Vector3(-28.6, 0.05, -10.0), Vector3(-25.0, 0.05, -15.8), Vector3(-9.0, 0.05, -15.0), Vector3(9.0, 0.05, -16.5),
	Vector3(-14.0, -1.55, -5.6), Vector3(-14.5, 0.05, 3.8), Vector3(-8.6, -1.15, -2.6), Vector3(3.4, -1.55, -7.0),
	Vector3(14.0, 0.05, 9.0), Vector3(-4.0, 0.05, 6.6), Vector3(-18.8, 0.05, 11.4), Vector3(-4.8, 0.05, 11.2),
	Vector3(3.6, 3.05, 13.4), Vector3(11.4, 0.05, 11.4), Vector3(28.6, 0.05, -4.0), Vector3(25.0, 0.05, -15.8),
]

var _failed := 0
var _passed := 0


func _run() -> void:
	var what := "rules range yard"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--do="):
			what = argument.trim_prefix("--do=")
	_build()
	_arm()
	if what.contains("rules"):
		await _rules()
		await _ground()
		await _toggles()
		await _seen_from_outside()
	if what.contains("range"):
		await _fuzz("range", _range_starts(), -0.6)
	if what.contains("yard"):
		await _enter_yard()
		await _fuzz("yard", YARD, -2.0)
	print("\n%d passed, %d failed" % [_passed, _failed])


func finish(_code: int = 0) -> void:
	super(1 if _failed > 0 else 0)


func check(label: String, value: float, low: float, high: float, unit: String = "") -> void:
	var ok := value >= low and value <= high
	_passed += int(ok)
	_failed += int(not ok)
	print("%s  %-52s %8.3f %s  (want %.3f to %.3f)" % ["ok  " if ok else "FAIL", label, value, unit, low, high])


func truth(label: String, value: bool) -> void:
	check(label, float(value), 1.0, 1.0)


func _arm() -> void:
	player.give(0, Arsenal.data(&"m4a1"))
	player.give(1, Arsenal.data(&"m1911"))
	for gun in player.weapons:
		gun.infinite_reserve = true
	player.infinite_grenades = true


func _speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


func _until(done: Callable, most: int = 180) -> int:
	var frames := 0
	while not done.call() and frames < most:
		await get_tree().physics_frame
		frames += 1
	return frames


## Full gun, standing still on the flat, rested.
func _start(offset: Vector3 = Vector3.ZERO, facing: float = 0.0) -> void:
	await place_at(SITE + offset + Vector3(0.0, 0.05, 0.0), facing)
	player.weapon.cancel_reload()
	player.weapon.refill()
	player.catch_breath()
	await ticks(30)


## Run for so long, then press crouch. The keys in "with" stay down as well.
func _slide_after(seconds: float = 0.6, with: Array = []) -> void:
	hold([&"sprint"], Vector2(0, 1))
	await ticks(roundi(seconds * 60.0))
	hold([&"sprint", &"crouch"] + with, Vector2(0, 1))
	await ticks(1)


func _rules() -> void:
	await _start()
	await _slide_after()
	truth("running + crouch slides at once", player.slide.on)
	var from := player.global_position
	var sprint := player.sprint_pace()
	var fastest := 0.0
	var down_after := -1.0
	var ticks_on := 1
	hold([&"sprint"], Vector2(0, 1))
	while player.slide.on and ticks_on < 180:
		await get_tree().physics_frame
		ticks_on += 1
		fastest = maxf(fastest, _speed())
		if down_after < 0.0 and player.eye_height() <= FighterSlide.EYE + 0.005:
			down_after = ticks_on / 60.0
	check("top pace, times the sprint", fastest / sprint, 1.27, 1.31)
	check("the slide lasts", ticks_on / 60.0, 0.75, 0.9, "s")
	check("and carries", player.global_position.distance_to(from), 4.6, 6.2, "m")
	check("the eyes are down after", down_after, 0.05, 0.17, "s")
	var frames := await _until(func() -> bool: return player.sprinting)
	check("shift held: running again after", frames / 60.0, 0.0, 0.3, "s")
	await ticks(20)
	check("and standing", player.level, 0.0, 0.0)
	check("at full sprint", _speed(), sprint - 0.1, sprint + 0.1, "m/s")

	await _start()
	await _slide_after(0.6)
	hold([&"crouch"], Vector2(0, 1))
	await ticks(90)
	check("crouch held: stays crouched", player.level, 1.0, 1.0)
	check("and walks on crouched", _speed(), 2.8, 3.2, "m/s")
	hold([])
	await ticks(30)
	check("let go: stands up", player.level, 0.0, 0.0)

	await _start()
	await _slide_after(0.6)
	hold([])
	await ticks(100)
	check("nothing held: stands where it ran out", player.level, 0.0, 0.0)

	await _start()
	hold([], Vector2(0, 1))
	await ticks(40)
	hold([&"crouch"], Vector2(0, 1))
	await ticks(2)
	truth("no slide from a walk", not player.slide.on)

	await _start()
	await _slide_after(0.08)
	await ticks(20)
	truth("no slide from a run just begun", not player.slide.on)
	await _start()
	await _slide_after(0.2)
	await ticks(8)
	truth("a crouch a moment early still slides", player.slide.on)

	await _start()
	await _slide_after(0.6)
	await _until(func() -> bool: return not player.slide.on)
	hold([&"sprint"], Vector2(0, 1))
	await _until(func() -> bool: return player.sprinting)
	await ticks(1)
	hold([&"sprint", &"crouch"], Vector2(0, 1))
	await ticks(3)
	truth("no second slide within half a second", not player.slide.on)
	await _start()
	await _slide_after(0.6)
	await _until(func() -> bool: return not player.slide.on)
	hold([&"sprint"], Vector2(0, 1))
	await ticks(50)
	hold([&"sprint", &"crouch"], Vector2(0, 1))
	await ticks(2)
	truth("but one a moment later", player.slide.on)

	await _doing()
	await _leaving()


## Everything the hands can do on the way down.
func _doing() -> void:
	await _start()
	await _slide_after()
	var ammo := player.weapon.ammo
	hold([&"sprint", &"fire"], Vector2(0, 1))
	var frames := await _until(func() -> bool: return player.weapon.ammo < ammo)
	check("first shot in a slide after", frames / 60.0, 0.0, player.weapon.data.sprint_out_time + 0.1, "s")
	await ticks(10)
	truth("firing does not stop it", player.slide.on)

	await _start()
	await _slide_after()
	hold([&"aim"])
	frames = await _until(func() -> bool: return player.aim >= 1.0)
	check("aimed in a slide after", frames / 60.0, 0.2, 0.55, "s")
	truth("still sliding when aimed", player.slide.on)

	await _start()
	player.weapon.ammo = 3
	await _slide_after()
	hold([&"sprint", &"reload"], Vector2(0, 1))
	await ticks(2)
	hold([&"sprint"], Vector2(0, 1))
	await ticks(20)
	truth("reloads in a slide, shift held", player.weapon.state == Weapon.State.RELOADING and player.slide.on)

	await _start()
	await _slide_after()
	hold([&"sprint", &"grenade"], Vector2(0, 1))
	await ticks(12)
	truth("cooks a grenade in a slide", player.cook_time >= 0.0 and player.slide.on)
	hold([&"sprint"], Vector2(0, 1))
	await ticks(90)

	await _start()
	await _slide_after()
	hold([&"sprint", &"melee"], Vector2(0, 1))
	await ticks(4)
	truth("knifes in a slide", player.melee_time >= 0.0 and player.slide.on)
	await ticks(60)

	await _start()
	hold([&"sprint"], Vector2(0, 1))
	await ticks(40)
	hold([&"sprint", &"grenade"], Vector2(0, 1))
	await ticks(8)
	hold([&"sprint", &"grenade", &"crouch"], Vector2(0, 1))
	await ticks(3)
	truth("no slide with a grenade in the hand", not player.slide.on)
	await ticks(200)


## Ways out of it.
func _leaving() -> void:
	await _start()
	await _slide_after()
	await ticks(12)
	hold([&"sprint", &"jump"], Vector2(0, 1))
	await ticks(2)
	truth("jump leaves the slide", not player.slide.on and not player.on_ground)
	check("with no more than sprint pace", _speed(), player.sprint_pace() - 0.4, player.sprint_pace() + 0.05, "m/s")
	await ticks(25)
	check("standing in the air", player.level, 0.0, 0.05)
	await ticks(40)

	await _start()
	await _slide_after()
	await ticks(10)
	hold([&"sprint", &"prone"], Vector2(0, 1))
	await ticks(60)
	truth("lie down leaves it lying", not player.slide.on and player.level > 1.9)

	await _start()
	await _slide_after()
	await ticks(10)
	var hurt := HitInfo.new()
	hurt.damage = 500.0
	player.health.apply(hurt)
	await ticks(30)
	truth("killed in a slide: down, not sliding", player.down and not player.slide.on)
	hold([])
	player.revive(Transform3D(Basis.IDENTITY, SITE + Vector3(0, 0.05, 0)))
	await ticks(30)
	truth("back on the feet after it", player.level == 0.0 and player.slide.low == 0.0 and absf(player.eye_height() - 1.62) < 0.01)
	_arm()

	await _start()
	await _slide_after()
	player.frozen = true
	await ticks(90)
	truth("the match ends mid slide: it runs out and stands", not player.slide.on and player.level == 0.0 and _speed() < 0.05)
	player.frozen = false


func _ground() -> void:
	# A wall met head on, 3.5 m into the slide.
	await _start(Vector3(20, 0, 0))
	await _slide_after(0.6)
	var wall := -100.0
	for i in 60:
		await get_tree().physics_frame
		if not player.slide.on and wall < -99.0:
			wall = player.global_position.z - SITE.z
	check("stops at the wall, not through it", player.global_position.z - SITE.z, -9.7, -8.9, "m")
	truth("the slide ended there", not player.slide.on)

	# A slanting wall turns it.
	await _start(Vector3(40, 0, 0))
	await _slide_after(0.6)
	await ticks(36)
	truth("a slanting wall turns it", player.slide.on and absf(player.slide.way.x) > 0.3)
	await ticks(60)

	# Under something one can only crouch under (1.3 m): slides in and stays low.
	await _start(Vector3(60, 0, 0))
	await _slide_after(0.6)
	hold([], Vector2.ZERO)
	await ticks(90)
	truth("slid in under the low roof", player.global_position.z - SITE.z < -8.0)
	check("and stays crouched there", player.level, 1.0, 1.0)
	hold([], Vector2(0, 1))
	await ticks(240)
	hold([])
	await ticks(30)
	check("walks out and stands", player.level, 0.0, 0.0)

	# Off the edge of a 2 m stage.
	await place_at(SITE + Vector3(80, 2.05, 0))
	await ticks(10)
	await _slide_after(0.45)
	var sprint := player.sprint_pace()
	var fell := false
	var landed_low := false
	var pace_off := 0.0
	var was_air := false
	for i in 90:
		await get_tree().physics_frame
		if not player.on_ground:
			fell = true
			was_air = true
			pace_off = maxf(pace_off, _speed())
		elif was_air:
			was_air = false
			landed_low = player.level > 0.9
	truth("over an edge it falls", fell)
	check("with the pace kept", pace_off, sprint - 1.0, sprint * 1.3, "m/s")
	truth("and lands crouched", landed_low)

	# Ramps of 12 degrees: down carries further, up less far.
	var lengths: Array[float] = []
	for way: float in [100.0, 130.0]:
		await place_at(SITE + Vector3(way, 4.3 if way == 100.0 else 0.05, 4.0))
		hold([&"sprint"], Vector2(0, 1))
		await ticks(45)
		hold([&"sprint", &"crouch"], Vector2(0, 1))
		await ticks(1)
		hold([])
		lengths.append((1 + await _until(func() -> bool: return not player.slide.on)) / 60.0)
		await ticks(40)
	check("downhill it lasts longer", lengths[0], 0.95, 1.55, "s")
	check("uphill shorter", lengths[1], 0.4, 0.74, "s")

	# Down stairs.
	await place_at(SITE + Vector3(150, 1.85, 6.0))
	await _slide_after(0.45)
	var air := 0
	var worst := 0.0
	var last := player.camera.global_position
	while player.slide.on:
		await get_tree().process_frame
		air += int(not player.on_ground)
		var step := absf(player.camera.global_position.y - last.y) / get_process_delta_time()
		# These stairs are as steep as 45 degrees, so the view may sink as fast as the body travels, no faster.
		if player.slide.low >= 1.0:
			worst = maxf(worst, step - _speed())
		last = player.camera.global_position
	check("stays on the stairs going down (frames in air)", air, 0, 3)
	check("no view jump on stairs (over the pace)", worst, -20.0, 3.0, "m/s")
	hold([])
	await ticks(60)

	# A kerb of 0.15 m in the way is run over, not stopped at.
	await _start(Vector3(170, 0, 0))
	await _slide_after(0.6)
	var on_ticks := 0
	while player.slide.on:
		await get_tree().physics_frame
		on_ticks += 1
	check("over a kerb and on", on_ticks / 60.0, 0.65, 0.95, "s")


## With press-to-crouch and press-to-aim, through the real keys.
func _toggles() -> void:
	var held_before := Settings.on(&"hold_to_crouch")
	var aim_before := Settings.on(&"hold_to_aim")
	for setting: bool in [true, false]:
		Settings.put(&"hold_to_crouch", setting)
		Settings.put(&"hold_to_aim", setting)
		var word := "held" if setting else "pressed"
		await _start()
		player.scripted = false
		Input.action_press(&"move_forward")
		Input.action_press(&"sprint")
		await ticks(36)
		Input.action_press(&"crouch")
		await ticks(2)
		truth("crouch %s: slides" % word, player.slide.on)
		await ticks(6)
		Input.action_release(&"crouch")
		Input.action_release(&"sprint")
		Input.action_press(&"aim")
		await ticks(2)
		Input.action_release(&"aim") if not setting else null
		await ticks(70)
		check("crouch %s: stands after a tap" % word, player.level, 0.0, 0.0)
		check("aim %s: aimed out of the slide" % word, player.aim, 1.0, 1.0)
		Input.action_release(&"aim")
		if not setting:
			Input.action_press(&"aim")
			await ticks(1)
			Input.action_release(&"aim")
		await ticks(30)

		Input.action_press(&"sprint")
		await ticks(50)
		Input.action_press(&"crouch")
		await ticks(90)
		Input.action_release(&"sprint")
		check("crouch %s: kept down, stays down" % word, player.level, 1.0, 1.0)
		Input.action_release(&"crouch")
		await ticks(30)
		if not setting:
			# One more press stands up.
			Input.action_press(&"crouch")
			await ticks(1)
			Input.action_release(&"crouch")
			await ticks(30)
		check("crouch %s: then stands" % word, player.level, 0.0, 0.0)
		Input.action_release(&"move_forward")
		player.scripted = true
		await ticks(20)
	Settings.put(&"hold_to_crouch", held_before)
	Settings.put(&"hold_to_aim", aim_before)


## The body others see, and the replay's copy.
func _seen_from_outside() -> void:
	await _start()
	var body := SoldierBody.new()
	add_child(body)
	var health := Health.new()
	add_child(health)
	body.setup(Teams.LANTERN, health)
	await _slide_after()
	var state := BodyState.new()
	for i in 30:
		await get_tree().physics_frame
		state.copy_from(player.state)
		body.show_state(state, 1.0 / 60.0)
	var feet := state.at.y
	var highest := 0.0
	var foot_ahead := 0.0
	for box: Hitbox in body.find_children("*", "Hitbox", true, false):
		var at := box.global_position - state.at
		highest = maxf(highest, box.global_position.y - feet)
		foot_ahead = maxf(foot_ahead, at.dot(player.slide.way))
	truth("the replay copy says sliding", state.sliding and state.slide > 0.9)
	check("others see the head low (highest hitbox)", highest, 0.8, 1.25, "m")
	check("and a leg stretched ahead", foot_ahead, 0.55, 1.1, "m")
	var puppet: Player = load("res://match/puppet.gd").make()
	add_child(puppet)
	await get_tree().process_frame
	puppet.pose(state, 1.0 / 60.0)
	check("the replay's eyes are low", puppet.camera.global_position.y - feet, 0.83, 0.9, "m")
	puppet.queue_free()
	body.queue_free()
	health.queue_free()
	await ticks(60)


# ---------------------------------------------------------------- trying to break it

func _range_starts() -> Array[Vector3]:
	var spawn: Vector3 = (main.map.get_node("PlayerSpawn") as Node3D).global_position
	var starts: Array[Vector3] = [spawn]
	for spot: Node3D in get_tree().get_nodes_in_group(&"perf_view"):
		starts.append(spot.global_position)
	starts.append_array([Vector3(-22.3, 0.05, 14.5), Vector3(3.9, 0.05, 2.4), Vector3(10.0, 0.05, -31.8), Vector3(-11.8, 0.05, -11.0)])
	return starts


func _enter_yard() -> void:
	main.map.queue_free()
	await get_tree().process_frame
	var yard: Node3D = (load("res://maps/drydock/drydock.tscn") as PackedScene).instantiate()
	main.add_child(yard)
	main.map = yard
	player.set_collision_mask_value(5, true)
	await ticks(30)


## A robot with busy hands. Every frame it is looked at.
func _fuzz(label: String, starts: Array[Vector3], floor_limit: float) -> void:
	var random := RandomNumberGenerator.new()
	random.seed = 77
	var seen := {"slides": 0, "fast": 0, "through": 0, "out": 0, "jump": 0.0, "stuck": 0, "gunless": 0, "frozen": 0}
	var ticks_run := 0
	var run := 0
	while seen.slides < WANTED and ticks_run < MOST_TICKS:
		var start := starts[run % starts.size()]
		await place_at(start, random.randf_range(-180.0, 180.0))
		player.health.reset()
		ticks_run += await _wild(random, floor_limit, seen)
		ticks_run += await _calm(seen, floor_limit)
		run += 1
		if run % 5 == 0:
			print("  %s: %d slides after %d runs" % [label, seen.slides, run])
	print("%s: %d slides in %d runs, %.0f s of play" % [label, seen.slides, run, ticks_run / 60.0])
	check("%s: random slides" % label, seen.slides, WANTED, 10000)
	check("%s: faster than a slide may be" % label, seen.fast, 0, 0)
	check("%s: through a wall" % label, seen.through, 0, 0)
	check("%s: out of the map" % label, seen.out, 0, 0)
	# Running flat out in a slide is 0.15 m a tick, and the eyes move too.
	check("%s: worst sideways or up view step" % label, seen.jump, 0.0, 0.25, "m in 1/60 s")
	check("%s: stuck low or in a slide" % label, seen.stuck, 0, 0)
	check("%s: left without a gun" % label, seen.gunless, 0, 0)
	check("%s: left unable to move" % label, seen.frozen, 0, 0)


## Some seconds of running about, sliding often, with every other key mixed in.
func _wild(random: RandomNumberGenerator, floor_limit: float, seen: Dictionary) -> int:
	var total := 0
	var view := player.camera.global_position
	var was_on := false
	# Set when the robot comes back to life, which moves it however near the old spot it lands.
	var reborn: Array[bool] = [false]
	var on_revived := func() -> void: reborn[0] = true
	player.revived.connect(on_revived)
	while total < 600:
		var buttons: Array = [&"sprint"] if random.randf() < 0.94 else []
		var extra := random.randf()
		# The crouch key goes down once the run has had time to get going.
		var crouch_at := random.randi_range(20, 40) if random.randf() < 0.6 else -1
		if extra < 0.08:
			buttons.append(&"jump")
		elif extra < 0.12:
			buttons.append(&"prone")
		elif extra < 0.22:
			buttons.append(&"fire")
		elif extra < 0.28:
			buttons.append(&"aim")
		elif extra < 0.34:
			buttons.append(&"reload")
		elif extra < 0.37:
			buttons.append(&"grenade")
		elif extra < 0.42:
			buttons.append(&"melee")
		elif extra < 0.45:
			buttons.append(&"weapon_2" if player.slot == 0 else &"weapon_1")
		player.yaw = wrapf(player.yaw + random.randf_range(-70.0, 70.0), -180.0, 180.0)
		# Mostly run where there is room to run; now and then straight at whatever is there.
		if random.randf() < 0.75:
			for attempt in 12:
				if _room_ahead() > 8.0:
					break
				player.yaw = random.randf_range(-180.0, 180.0)
		var stick := Vector2(random.randf_range(-0.3, 0.3), 1.0) if random.randf() < 0.9 else Vector2(random.randf_range(-1.0, 1.0), random.randf_range(-1.0, 1.0))
		var length := random.randi_range(3, 75)
		var space := player.get_world_3d().direct_space_state
		for i in length:
			# The crouch key is let go and pressed again, as a hand would.
			if i == crouch_at:
				buttons.append(&"crouch")
			elif i == crouch_at + 3 and random.randf() < 0.5:
				buttons.erase(&"crouch")
			if i == 0:
				player.catch_breath()
			hold(buttons, stick)
			# Its own grenades must not send it back to the start in the middle of a run.
			player.health.reset()
			var from := player.global_position
			await get_tree().physics_frame
			await get_tree().process_frame
			total += 1
			if player.slide.on:
				seen.slides += int(not was_on)
				if _speed() > player.slide.top + 0.05:
					seen.fast += 1
			was_on = player.slide.on
			var now := player.camera.global_position
			# Killed by its own grenade, the robot is set down somewhere else: that is not a walk.
			var moved_off: bool = reborn[0] or player.down or from.distance_to(player.global_position) > 1.0
			reborn[0] = false
			var step := now.distance_to(view) if not player.mantling and not moved_off else 0.0
			if step > 0.25:
				print("view step %.2f at " % step, from.snappedf(0.1), " level %.2f low %.2f slide %s dive %s air %s" % [player.level, player.slide.low, player.slide.on, player.diving, not player.on_ground])
			seen.jump = maxf(seen.jump, step)
			view = now
			if not player.mantling and not moved_off and from.distance_to(player.global_position) > 0.02:
				var query := PhysicsRayQueryParameters3D.create(from + Vector3.UP * 0.5, player.global_position + Vector3.UP * 0.5, 1)
				var met := space.intersect_ray(query)
				if not met.is_empty():
					seen.through += 1
					print("through a wall from ", from.snappedf(0.01), " to ", player.global_position.snappedf(0.01), " met ", (met.collider as Node).name,
							" at ", (met.position as Vector3).snappedf(0.01), " level %.2f slide %s dive %s air %s" % [player.level, player.slide.on, player.diving, not player.on_ground])
			if player.global_position.y < floor_limit:
				seen.out += 1
				print("out of the map near ", from.snappedf(0.1))
				break
		if player.global_position.y < floor_limit:
			break
	player.revived.disconnect(on_revived)
	return total


func _room_ahead() -> float:
	var from := player.global_position + Vector3.UP * 0.7
	var way := -Basis(Vector3.UP, deg_to_rad(player.yaw)).z
	var query := PhysicsRayQueryParameters3D.create(from, from + way * 12.0, 1)
	var found := player.get_world_3d().direct_space_state.intersect_ray(query)
	return 12.0 if found.is_empty() else from.distance_to(found.position)


## Hands off: it must come to rest standing with a gun up, and be able to walk away.
func _calm(seen: Dictionary, floor_limit: float) -> int:
	hold([])
	await ticks(100)
	if player.level > 1.5:
		hold([&"jump"])
		await ticks(2)
		hold([])
		await ticks(30)
	for button: StringName in [&"weapon_1"]:
		hold([button])
		await ticks(2)
	hold([])
	await ticks(260)
	var stood := player.level < 0.05 or not player._room_for(0.0)
	if player.slide.on or player.slide.low > 0.0 or not stood:
		seen.stuck += 1
		print("stuck low near ", player.global_position.snappedf(0.1), " level ", player.level, " slide ", player.slide.on)
	var holding: bool = player.weapon.state != Weapon.State.STOWED and player.viewmodel.get("_gun").visible
	if not holding:
		seen.gunless += 1
		print("no gun near ", player.global_position.snappedf(0.1), " state ", player.weapon.state)
	var from := player.global_position
	var moved := false
	for way: Vector2 in [Vector2(0, 1), Vector2(0, -1), Vector2(1, 0), Vector2(-1, 0)]:
		hold([], way)
		await ticks(20)
		if player.global_position.distance_to(from) > 0.25:
			moved = true
			break
	if not moved:
		seen.frozen += 1
		print("cannot move near ", from.snappedf(0.1))
	if player.global_position.y < floor_limit:
		seen.out += 1
	return 370


# ---------------------------------------------------------------- the test ground

func _build() -> void:
	_block(Vector3(80, -0.5, -20), Vector3(220, 1, 100))
	# A wall straight ahead, and one across the way at a slant.
	_block(Vector3(20, 1.5, -10.2), Vector3(6, 3, 0.6))
	_block(Vector3(40, 1.5, -9.0), Vector3(8, 3, 0.6), Vector3(0, 60, 0))
	# A roof 1.3 m up over a long passage.
	_block(Vector3(60, 1.8, -12.0), Vector3(4, 1.0, 9))
	# A stage 2 m high that ends 6 m ahead.
	_block(Vector3(80, 1.0, -0.0), Vector3(5, 2.0, 12))
	# Ramps of 12 degrees: one to slide down, one to slide up.
	_block(Vector3(100, 2.0, -3.0), Vector3(5, 0.5, 20), Vector3(-12, 0, 0))
	_block(Vector3(130, 0.6, -6.0), Vector3(5, 0.5, 16), Vector3(12, 0, 0))
	# Stairs going down from a landing.
	_block(Vector3(150, 0.9, 8.0), Vector3(4, 1.8, 10))
	for i in 6:
		_block(Vector3(150, (1.5 - i * 0.3) * 0.5, 2.85 - i * 0.3), Vector3(4, 1.5 - i * 0.3, 0.3))
	_block(Vector3(170, 0.075, -6.0), Vector3(4, 0.15, 0.3))


func _block(at: Vector3, size: Vector3, degrees: Vector3 = Vector3.ZERO) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.global_position = SITE + at
	body.rotation_degrees = degrees
