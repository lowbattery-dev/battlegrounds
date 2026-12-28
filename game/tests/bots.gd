extends TestDriver
## Tries the bots on a small proving ground and measures what they do.
## Run: godot --headless --fixed-fps 60 --path game -- --test=bots --part=smoke
## Parts: smoke, react, aim, fair, cover, soak, duel, cost, film and watch_bots (need a window and --out=).

## Where the proving ground stands. A real map (--map=drydock) stands at the origin instead.
var AT := Vector3(1000.0, 0.0, 1000.0)

var ground: BattleMap
var world: BotWorld
var bots: Array[Bot] = []
var _failed := 0
var _passed := 0
var _rng := RandomNumberGenerator.new()


func _run() -> void:
	_rng.seed = 11
	var part := "smoke"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--part="):
			part = argument.trim_prefix("--part=")
	await _build()
	await call("_" + part)
	print("\n%d passed, %d failed" % [_passed, _failed])


func finish(_code: int = 0) -> void:
	super(1 if _failed > 0 else 0)


func _build() -> void:
	# The player of the range takes no part.
	player.remove_from_group(&"fighters")
	player.collision_layer = 0
	player.frozen = true
	# And is put where no bullet can reach.
	player.global_position = Vector3(0.0, -500.0, 0.0)
	player.set_physics_process(false)
	player.set_process(false)
	# The range only slows the run down.
	main.map.queue_free()
	var which := _argument("map", "")
	if which == "":
		ground = ProvingGround.new()
		ground.position = AT
	else:
		AT = Vector3.ZERO
		ground = (load("res://maps/%s/%s.tscn" % [which, which]) as PackedScene).instantiate()
	main.add_child(ground)
	world = BotWorld.of(main)
	await ticks(2)
	world.use_map(ground)
	var began := Time.get_ticks_msec()
	await ticks(20)
	print("      %d covers, ready in %d ms" % [ground.covers.size(), Time.get_ticks_msec() - began])


func check(label: String, value: float, low: float, high: float, unit: String = "") -> void:
	var ok := value >= low and value <= high
	_passed += int(ok)
	_failed += int(not ok)
	print("%s  %-52s %8.3f %s  (want %.3f to %.3f)" % ["ok  " if ok else "FAIL", label, value, unit, low, high])


func spawn(team: int, level: int, at: Vector3, facing: float, guns: Array = [], habits: int = -1) -> Bot:
	var bot := Bot.create(team, BotPersona.pick_name(bots.map(func(b: Bot) -> String: return b.display_name), _rng), level, guns, habits, false)
	bot.rng.seed = _rng.randi()
	main.add_child(bot)
	bot.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(facing)), AT + at))
	bot.weapon.raise()
	bots.append(bot)
	return bot


func clear_bots() -> void:
	for bot in bots:
		bot.queue_free()
	bots.clear()
	for thing in get_tree().get_nodes_in_group(&"projectiles"):
		thing.queue_free()
	await ticks(2)


## Come back at the spawn furthest from the other side.
func respawn(bot: Bot) -> void:
	var best: BattleMap.Spawn = null
	var best_score := -INF
	for point in ground.spawns:
		var near := 100.0
		var mates := 100.0
		for other in bots:
			if other != bot and not other.down:
				var far := other.global_position.distance_to(point.at.origin)
				if other.team == bot.team:
					mates = minf(mates, far)
				else:
					near = minf(near, far)
		var score := minf(near, 30.0) - mates * 0.2 + (8.0 if point.side == bot.team else 0.0) + _rng.randf() * 4.0
		if mates < 1.5:
			score -= 50.0
		if score > best_score:
			best_score = score
			best = point
	bot.revive(best.at)


func _smoke() -> void:
	print("covers: %d (%d low)" % [world.map.covers.size(), world.map.covers.filter(func(c: BattleMap.Cover) -> bool: return c.low).size()])
	var a := spawn(Teams.LANTERN, BotSkill.Level.VETERAN, Vector3(-27, 0.05, -2), -90.0)
	var b := spawn(Teams.CORVANE, BotSkill.Level.VETERAN, Vector3(27, 0.05, 2), 90.0)
	for second in 40:
		await ticks(60)
		for bot in [a, b]:
			var t: BotContact = bot.brain.target
			print("%2d %s %s at %s hp %.0f ammo %d shots %d mode %s job %s sees %s" % [second, bot.display_name, bot.weapon.data.id,
				(bot.global_position - AT).snapped(Vector3.ONE * 0.1), bot.health.current, bot.weapon.ammo, bot.state.shots,
				BotBrain.Mode.keys()[bot.brain.mode], BotJob.Kind.keys()[bot.brain.job.kind] if bot.brain.job else "-",
				t != null and t.visible])
		for bot in [a, b]:
			if bot.down:
				print("   %s fell" % bot.display_name)
				respawn(bot)


# ---------------------------------------------------------------- helpers for measuring

## A brain that only walks to and fro, to be shot at.
class Strafer extends BotBrain:
	var middle := Vector3.ZERO
	var across := Vector3.BACK
	var wide: float = 2.0
	var way: float = 1.0
	var left: float = 0.0

	func think(_gap: float) -> void:
		pass

	func act(delta: float) -> void:
		bot.wish = Vector3.ZERO
		if wide <= 0.0:
			return
		left -= delta
		var off := (bot.global_position - middle).dot(across)
		if left <= 0.0 or off * way > wide:
			way = -signf(off) if absf(off) > wide else -way
			left = bot.rng.randf_range(0.5, 1.3)
		bot.wish = across * way


## Turn a bot into something to shoot at: it cannot die and does nothing but strafe.
func dummy(bot: Bot, wide: float) -> Strafer:
	var brain := Strafer.new(bot)
	brain.middle = bot.global_position
	brain.wide = wide
	bot.brain = brain
	bot.health.maximum = 100000.0
	bot.health.current = 100000.0
	return brain


## Make a bot stand and watch one way until something happens.
func stand(bot: Bot, towards: Vector3) -> void:
	var job := BotJob.new()
	job.kind = BotJob.Kind.HOLD
	job.at = bot.global_position
	job.face = towards
	job.sweep = 0.0
	job.hold = 1000.0
	job.born = world.time
	bot.brain.job = job
	bot.brain._job_step = 2


## A wide empty floor with its own mesh, for measuring without anything in the way.
const FLAT := Vector3(0.0, 0.0, 200.0)

func _flat() -> void:
	var region := NavigationRegion3D.new()
	region.position = AT + FLAT
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(120.0, 1.0, 40.0)
	shape.shape = form
	shape.position.y = -0.5
	body.add_child(shape)
	region.add_child(body)
	main.add_child(region)
	var mesh := NavigationMesh.new()
	mesh.geometry_parsed_geometry_type = NavigationMesh.PARSED_GEOMETRY_STATIC_COLLIDERS
	mesh.agent_radius = 0.5
	var source := NavigationMeshSourceGeometryData3D.new()
	NavigationServer3D.parse_source_geometry_data(mesh, source, region)
	NavigationServer3D.bake_from_source_geometry_data(mesh, source)
	region.navigation_mesh = mesh
	world.map.covers.clear()
	await ticks(5)


func _argument(key: String, otherwise: String) -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--%s=" % key):
			return argument.trim_prefix("--%s=" % key)
	return otherwise


# ---------------------------------------------------------------- reaction

## Seconds from someone stepping into view until the watcher starts to turn to them.
func _react() -> void:
	await _flat()
	var want := [0.80, 0.60, 0.28, 0.20]
	for level in 4:
		var times: Array[float] = []
		for attempt in 24:
			var watcher := spawn(Teams.LANTERN, level, FLAT + Vector3(0, 0.05, 0), -90.0)
			stand(watcher, watcher.eyes() + Vector3.RIGHT * 10.0)
			await ticks(40)
			var side := 1.0 if attempt % 2 == 0 else -1.0
			var other := spawn(Teams.CORVANE, level, FLAT + Vector3(12.0 + _rng.randf() * 8.0, 0.05, side * 5.0), 90.0)
			dummy(other, 0.0)
			var began := watcher.yaw
			var count := 0
			while count < 120 and absf(angle_difference(deg_to_rad(began), deg_to_rad(watcher.yaw))) < deg_to_rad(1.5):
				await get_tree().physics_frame
				count += 1
			times.append(count / 60.0)
			await clear_bots()
		var sum := 0.0
		for t in times:
			sum += t
		check("%s reaction time (mean of %d)" % [BotSkill.NAMES[level], times.size()], sum / times.size(), want[level] - 0.07, want[level] + 0.12, "s")


# ---------------------------------------------------------------- aim

## Share of bullets that land on a strafing target.
func _aim() -> void:
	await _flat()
	var level := int(_argument("level", "1"))
	var at_twenty := [0.08, 0.15, 0.33, 0.45]
	var shares: Array[float] = []
	for distance: float in [8.0, 20.0, 40.0]:
		var shots := 0
		var hits := [0]
		var kill_times: Array[float] = []
		for round_index in 8:
			var shooter := spawn(Teams.LANTERN, level, FLAT + Vector3(-20, 0.05, 0), -90.0, [&"m4a1", &"m1911"], BotPersona.Temper.FLANKER)
			var target := spawn(Teams.CORVANE, level, FLAT + Vector3(-20 + distance, 0.05, 0), 90.0)
			dummy(target, 2.5)
			target.health.damaged.connect(func(_hit: HitInfo) -> void: hits[0] += 1)
			shooter.weapons[0].infinite_reserve = true
			for change in _argument("set", "").split(",", false):
				shooter.skill.set(change.get_slice(":", 0), float(change.get_slice(":", 1)))
			var before := shooter.state.shots
			var firing_since := -1
			var first_hit_count: int = hits[0]
			var killed := false
			for tick in 360:
				await get_tree().physics_frame
				if firing_since < 0 and shooter.state.shots > before:
					firing_since = tick
				if not killed and hits[0] - first_hit_count >= 3:
					killed = true
					kill_times.append((tick - firing_since) / 60.0)
			shots += shooter.state.shots - before
			await clear_bots()
		var share: float = float(hits[0]) / maxf(shots, 1.0)
		shares.append(share)
		var time_to_three := 0.0
		for t in kill_times:
			time_to_three += t / maxf(kill_times.size(), 1.0)
		print("      %s at %2.0f m: %d of %d shots hit (%.0f%%), three hits after %.2f s of firing, %d of 8 got there" % [
			BotSkill.NAMES[level], distance, hits[0], shots, share * 100.0, time_to_three, kill_times.size()])
	check("%s hit share at 20 m" % BotSkill.NAMES[level], shares[1], at_twenty[level] - 0.05, at_twenty[level] + 0.06)
	check("%s hits more at 8 m than at 20 m" % BotSkill.NAMES[level], float(shares[0] > shares[1]), 1, 1)


# ---------------------------------------------------------------- fair play

## No turning or shooting at someone never sensed; hearing them is enough to turn.
func _fair() -> void:
	# The other one is behind the house wall, or behind the watcher's back, and silent.
	var cases := [["behind a wall", Vector3(-10, 0.05, 2.5), Vector3(0, 0.05, 2.5), -90.0],
		["behind their back", Vector3(12, 0.05, -10), Vector3(2, 0.05, -10), -90.0]]
	for entry: Array in cases:
		var watcher := spawn(Teams.LANTERN, BotSkill.Level.ELITE, entry[1], entry[3])
		stand(watcher, watcher.eyes() + Vector3.RIGHT * 10.0)
		var other := spawn(Teams.CORVANE, BotSkill.Level.ELITE, entry[2], 90.0)
		dummy(other, 0.0)
		var turned := 0.0
		for i in 900:
			await get_tree().physics_frame
			turned = maxf(turned, absf(angle_difference(deg_to_rad(-90.0), deg_to_rad(watcher.yaw))))
		check("shots at someone %s" % entry[0], watcher.state.shots, 0, 0)
		check("degrees turned at someone %s" % entry[0], rad_to_deg(turned), 0, 2)
		var known := watcher.senses.contacts.values().filter(func(c: BotContact) -> bool: return c.known_at > -50.0)
		check("anything known of them", known.size(), 0, 0)
		if entry[0] == "behind their back":
			Events.shot_fired.emit(other, other.eyes(), 1.0)
			var began := 0.0
			while began < 2.0 and absf(angle_difference(deg_to_rad(-90.0), deg_to_rad(watcher.yaw))) < 0.5:
				await get_tree().physics_frame
				began += 1.0 / 60.0
			check("seconds to turn to a shot heard behind", began, 0.1, 0.8, "s")
		await clear_bots()


# ---------------------------------------------------------------- cover

## A bot short of ammunition reloads where the other side cannot see it.
func _cover() -> void:
	var reloads := 0
	var hidden := 0
	var reached := 0
	var rounds := 0
	for spot: Array in [[Vector3(-22, 0.05, -2), Vector3(-7, 0.05, 6)], [Vector3(22, 0.05, 3), Vector3(7, 0.05, 10)],
			[Vector3(-16, 0.05, 12), Vector3(-4, 0.05, 9)], [Vector3(-22, 0.05, -20), Vector3(0, 0.05, -20)],
			[Vector3(24, 0.05, -2), Vector3(10, 0.05, 2)], [Vector3(-12, 0.05, 17), Vector3(6, 0.05, 14)]]:
		var bot := spawn(Teams.LANTERN, BotSkill.Level.VETERAN, spot[0], -90.0, [&"m4a1", &"m1911"], BotPersona.Temper.FLANKER)
		var threat := spawn(Teams.CORVANE, BotSkill.Level.VETERAN, spot[1], 90.0)
		dummy(threat, 0.0)
		bot.aim_hand.look_at(threat.eyes())
		bot.senses.told(threat, threat.global_position, 0.5)
		bot.yaw = bot.aim_hand.angles_to(threat.eyes()).x
		bot.aim_hand.reset()
		bot.weapon.ammo = 9
		var was := Weapon.State.READY
		var started := -1000
		var went := false
		for i in 720:
			await get_tree().physics_frame
			went = went or bot.brain.mode == BotBrain.Mode.COVER
			if bot.weapon.state == Weapon.State.RELOADING and was != Weapon.State.RELOADING:
				started = i
			# Where they are in the middle of it is what counts.
			if bot.weapon.state == Weapon.State.RELOADING and i == started + 50:
				reloads += 1
				var blocked := not world.clear(threat.eyes(), bot.eyes() + Vector3.DOWN * 0.45)
				hidden += int(blocked)
				print("      reload at %s, mode %s, hidden %s" % [(bot.global_position - AT).snapped(Vector3.ONE * 0.1), BotBrain.Mode.keys()[bot.brain.mode], blocked])
			was = bot.weapon.state
		reached += int(went)
		rounds += 1
		await clear_bots()
	check("fights in which it went to cover", reached, 4, rounds)
	check("share of reloads made out of the enemy's sight", float(hidden) / maxf(reloads, 1.0), 0.65, 1.0)


# ---------------------------------------------------------------- a whole match

var _kills := {}
var _fell := {}


func _team_up(levels: Array, count: int) -> void:
	for team: int in [Teams.LANTERN, Teams.CORVANE]:
		for i in count:
			var spawn_point := ground.spawns.filter(func(s: BattleMap.Spawn) -> bool: return s.side == team)[i] as BattleMap.Spawn
			var bot := Bot.create(team, BotPersona.pick_name(bots.map(func(b: Bot) -> String: return b.display_name), _rng), levels[team - 1], [], BotPersona.temper_for(i))
			bot.rng.seed = _rng.randi()
			main.add_child(bot)
			bot.teleport(spawn_point.at)
			bot.weapon.raise()
			bots.append(bot)


## Fight for so many minutes, coming back 3 seconds after falling. Returns what was seen.
func _match(minutes: float) -> Dictionary:
	var seen := {"kills": [0, 0, 0], "stuck": 0, "idle": 0, "grenades": 0, "stabs": 0, "tick_ms": [], "snags": 0, "where": []}
	Events.fighter_died.connect(func(victim: Fighter, hit: HitInfo) -> void:
		var by := hit.shooter as Fighter
		if by and by != victim:
			seen.kills[by.team] += 1
			by.kills += 1)
	var down_for := {}
	var marks := {}
	var still := {}
	var snags := {}
	Bot.spent_usec = 0
	var last_usec := 0
	var total := int(minutes * 3600.0)
	var odd := Audit.new()
	Events.fighter_died.connect(odd.on_death)
	for tick in total:
		await get_tree().physics_frame
		odd.tick(bots)
		seen.tick_ms.append((Bot.spent_usec - last_usec) / 1000.0)
		last_usec = Bot.spent_usec
		for bot in bots:
			if bot.down:
				down_for[bot] = down_for.get(bot, 0) + 1
				if down_for[bot] >= 180:
					down_for[bot] = 0
					marks.erase(bot)
					still[bot] = 0
					respawn(bot)
		for bot in bots:
			if bot.mover.snags > snags.get(bot, 0):
				snags[bot] = bot.mover.snags
				if OS.get_cmdline_user_args().has("--where"):
					print("      snag %s %s to %s %s lvl %.0f wall %s" % [bot.display_name, (bot.global_position - AT).snapped(Vector3.ONE * 0.1), (bot.mover.goal - AT).snapped(Vector3.ONE * 0.1),
						BotBrain.Mode.keys()[bot.brain.mode], bot.level, bot.is_on_wall()])
		if tick % 120 != 0:
			continue
		# Every two seconds: has anyone who is walking somewhere failed to get on?
		for bot in bots:
			if bot.down:
				continue
			var before: Vector3 = marks.get(bot, Vector3.INF)
			marks[bot] = bot.global_position
			var moved := before == Vector3.INF or bot.global_position.distance_to(before) > 0.6
			var trying := bot.mover.moving and bot.wish != Vector3.ZERO
			still[bot] = 0 if moved or not trying else still.get(bot, 0) + 1
			# Eight seconds of trying to walk and getting nowhere.
			if still[bot] == 4:
				seen.stuck += 1
				seen.where.append("%s %s goal %s mode %s" % [bot.display_name, (bot.global_position - AT).snapped(Vector3.ONE * 0.1),
					(bot.mover.goal - AT).snapped(Vector3.ONE * 0.1), BotBrain.Mode.keys()[bot.brain.mode]])
			if bot.global_position.y < ground.floor_limit + 1.0 and not bot.down:
				seen.stuck += 1
	for bot in bots:
		seen.grenades += bot.state.throws
		seen.stabs += bot.state.stabs
		seen.snags += bot.mover.snags
	odd.report()
	return seen


func _soak() -> void:
	var minutes := float(_argument("minutes", "2"))
	var level := int(_argument("level", "2"))
	_rng.seed = int(_argument("seed", "11"))
	var size := int(_argument("size", "6"))
	_team_up([level, level], size)
	var seen := await _match(minutes)
	var table := bots.duplicate()
	table.sort_custom(func(a: Bot, b: Bot) -> bool: return a.kills > b.kills)
	for bot: Bot in table:
		print("      %-8s %s %-8s %-9s %2d kills %2d deaths" % [bot.display_name, "L" if bot.team == 1 else "C",
			BotPersona.Temper.keys()[bot.temper].to_lower(), bot.weapons[0].data.id, bot.kills, bot.deaths])
	for line: String in seen.where:
		print("      stuck: ", line)
	print("      kills %d and %d, %d grenades thrown, %d knife swings, %d snags shaken off" % [seen.kills[1], seen.kills[2], seen.grenades, seen.stabs, seen.snags])
	var total: int = seen.kills[1] + seen.kills[2]
	check("bots stuck for 8 seconds", seen.stuck, 0, 0)
	# Twelve on 60 x 45 m, back 3 s after falling, is a busy place.
	print("      %.1f kills a minute, both sides: a side reaches 50 in about %.1f minutes" % [total / minutes,
			50.0 * minutes / maxf(maxi(seen.kills[1], seen.kills[2]), 1.0)])
	check("kills a minute", total / minutes, 6.0, 60.0)
	check("share of the kills made by the best three", float(table[0].kills + table[1].kills + table[2].kills) / maxf(total, 1.0), 0.25, 0.62)
	_report_cost(seen.tick_ms)


func _report_cost(ticks_ms: Array) -> void:
	var sorted := ticks_ms.duplicate()
	sorted.sort()
	var sum := 0.0
	for t: float in sorted:
		sum += t
	var mean := sum / sorted.size()
	print("      %d bots, a tick: mean %.3f ms, 99th %.3f ms, worst %.3f ms; %.1f rays a tick" % [bots.size(), mean,
		sorted[int(sorted.size() * 0.99)], sorted[-1], float(world.rays_total) / maxf(world.time * 60.0, 1.0)])


# ---------------------------------------------------------------- what they cost

## Eleven bots in a fight, then the same bodies only walking, to show what the thinking adds.
func _cost() -> void:
	_team_up([2, 2], 6)
	bots.pop_back().queue_free()
	await ticks(2)
	Bot.think_usec = 0
	Bot.pose_usec = 0
	var fought := await _match(0.4)
	var n: int = fought.tick_ms.size()
	print("      of which thinking and steering %.3f ms a tick; posing the soldier bodies (each frame, apart) %.3f ms" % [
		Bot.think_usec / 1000.0 / n, Bot.pose_usec / 1000.0 / n])
	print("      with their brains:")
	_report_cost(fought.tick_ms)
	var mean := _mean(fought.tick_ms)
	for bot in bots:
		if bot.down:
			respawn(bot)
		var walker := Strafer.new(bot)
		walker.middle = bot.global_position
		walker.wide = 3.0
		bot.brain = walker
		bot.health.maximum = 100000.0
		bot.health.current = 100000.0
	var walked: Array = []
	var last := Bot.spent_usec
	for tick in 900:
		await get_tree().physics_frame
		walked.append((Bot.spent_usec - last) / 1000.0)
		last = Bot.spent_usec
	print("      only walking (the body every fighter has):")
	_report_cost(walked)
	check("11 bots, mean time a tick", mean, 0.0, 2.0, "ms")


func _mean(values: Array) -> float:
	var sum := 0.0
	for value: float in values:
		sum += value
	return sum / maxf(values.size(), 1.0)


# ---------------------------------------------------------------- skill against skill

## Six Elite against six Recruit: the better side should win clearly.
func _duel() -> void:
	var minutes := float(_argument("minutes", "2"))
	_team_up([BotSkill.Level.ELITE, BotSkill.Level.RECRUIT], 6)
	var seen := await _match(minutes)
	print("      Elite %d kills, Recruit %d" % [seen.kills[1], seen.kills[2]])
	check("Elite kills for each Recruit kill", float(seen.kills[1]) / maxf(seen.kills[2], 1.0), 1.8, 20.0)


# ---------------------------------------------------------------- film

## Two Veterans meet; frames are saved from above and from behind one's shoulder, four a second.
func _film() -> void:
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-55.0, 35.0, 0.0)
	sun.shadow_enabled = true
	var sky := WorldEnvironment.new()
	sky.environment = Environment.new()
	sky.environment.background_mode = Environment.BG_COLOR
	sky.environment.background_color = Color(0.6, 0.7, 0.8)
	sky.environment.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	sky.environment.ambient_light_color = Color(0.7, 0.72, 0.78)
	main.add_child(sun)
	main.add_child(sky)
	var camera := Camera3D.new()
	main.add_child(camera)
	camera.current = true
	for child in main.get_children():
		if child is CanvasLayer:
			child.visible = false
	_rng.seed = int(_argument("seed", "5"))
	var a := spawn(Teams.LANTERN, 2, Vector3(-22, 0.05, 9), -90.0, [&"m4a1", &"m1911"], BotPersona.Temper.FLANKER)
	var b := spawn(Teams.CORVANE, 2, Vector3(4, 0.05, 13), 90.0, [&"ak47", &"m1911"], BotPersona.Temper.FLANKER)
	var frames := int(_argument("frames", "48"))
	var lines := PackedVector3Array()
	for i in frames:
		for tick in 15:
			await get_tree().physics_frame
		var middle := (a.global_position + b.global_position) * 0.5
		camera.projection = Camera3D.PROJECTION_ORTHOGONAL
		camera.size = 18.0
		camera.look_at_from_position(middle + Vector3.UP * 40.0, middle, Vector3.FORWARD)
		await snap("top_%02d" % i)
		camera.projection = Camera3D.PROJECTION_PERSPECTIVE
		camera.fov = 75.0
		var view := a.view()
		var eye := a.body.global_position + Vector3.UP * 1.75
		camera.global_transform = Transform3D(view.basis, eye + view.basis.z * 1.7 + view.basis.x * 0.55)
		await snap("shoulder_%02d" % i)
		print("      %02d a %s hp %.0f %s shots %d crouch %.0f | b %s hp %.0f %s shots %d" % [i, BotBrain.Mode.keys()[a.brain.mode], a.health.current,
			a.weapon.state, a.state.shots, a.level, BotBrain.Mode.keys()[b.brain.mode], b.health.current, b.weapon.state, b.state.shots])
		for bot in [a, b]:
			if bot.down:
				respawn(bot)


# ---------------------------------------------------------------- watching them

## One bot after another seen from just behind, one picture a second, as sheets of film.
func _watch_bots() -> void:
	for child in main.get_children():
		if child is CanvasLayer:
			child.visible = false
	_rng.seed = int(_argument("seed", "5"))
	Settings.put(&"vsync", false)
	Settings.put(&"render_scale", 1.0)
	_team_up([1, 1], 5)
	var camera := Camera3D.new()
	camera.fov = 75.0
	main.add_child(camera)
	camera.current = true
	var seconds := int(_argument("seconds", "24"))
	for n in int(_argument("bots", "5")):
		var bot: Bot = bots[(n * 3) % bots.size()]
		var sheet := Image.create(1600, 225 * (seconds / 4), false, Image.FORMAT_RGB8)
		var back := Vector3.ZERO
		for second in seconds:
			for tick in 60:
				await get_tree().physics_frame
				for other in bots:
					if other.down and tick == 0:
						respawn(other)
				var ahead := -Basis(Vector3.UP, deg_to_rad(bot.yaw)).z
				back = ahead if back == Vector3.ZERO else back.slerp(ahead, 0.04).normalized()
				var head := bot.body.global_position + Vector3.UP * 1.7
				var from := head - back * 3.0 + Vector3.UP * 0.7
				var wall := camera.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(head, from, 1))
				camera.look_at_from_position(from if wall.is_empty() else head.lerp(wall.position, 0.85), head + back * 3.0, Vector3.UP)
			await RenderingServer.frame_post_draw
			var shot := get_viewport().get_texture().get_image()
			shot.convert(Image.FORMAT_RGB8)
			shot.resize(400, 225)
			sheet.blit_rect(shot, Rect2i(0, 0, 400, 225), Vector2i(400 * (second % 4), 225 * (second / 4)))
		sheet.save_jpg(out.path_join("watch_%d_%s.jpg" % [n, bot.display_name]), 0.85)


## Things a person would not do, counted while a match runs.
class Audit:
	extends RefCounted

	## What counts, and after how many ticks of it in a row.
	const AFTER := {"staring at a wall": 75, "running on the spot": 60, "bunched with a team mate": 90,
		"walking backwards outside a fight": 75, "standing in the open doing nothing": 300}
	var _runs := {}
	var times := {}
	var ticks := {}
	var own := 0
	var knives := 0
	var pistols := 0
	var deaths := 0

	func on_death(victim: Fighter, hit: HitInfo) -> void:
		deaths += 1
		own += int(hit.shooter == victim)
		knives += int(hit.weapon != null and hit.weapon.shot == WeaponData.Shot.BLADE)
		pistols += int(hit.weapon != null and hit.weapon.group == WeaponData.Group.PISTOL)

	func _mark(bot: Bot, what: String, now: bool) -> void:
		var key := [bot, what]
		var run: int = _runs.get(key, 0) + 1 if now else 0
		_runs[key] = run
		if run == AFTER[what]:
			times[what] = times.get(what, 0) + 1
			ticks[what] = ticks.get(what, 0) + AFTER[what]
			if OS.get_cmdline_user_args().has("--where"):
				print("      %s %s at %s mode %s job %s" % [bot.display_name, what, bot.global_position.snapped(Vector3.ONE * 0.1),
					BotBrain.Mode.keys()[bot.brain.mode], BotJob.Kind.keys()[bot.brain.job.kind] if bot.brain.job else "-"])
		elif run > AFTER[what]:
			ticks[what] += 1

	func tick(bots: Array) -> void:
		for bot: Bot in bots:
			var calm := not bot.down and bot.brain.mode != BotBrain.Mode.FIGHT and bot.brain.mode != BotBrain.Mode.COVER
			var going := Vector2(bot.velocity.x, bot.velocity.z).length()
			var stare := false
			if calm and Engine.get_physics_frames() % 6 == 0:
				var view := bot.view()
				var hit := bot.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(view.origin, view.origin - view.basis.z * 1.6, 1))
				_runs[[bot, "wall"]] = not hit.is_empty()
			stare = calm and _runs.get([bot, "wall"], false)
			_mark(bot, "staring at a wall", stare)
			_mark(bot, "running on the spot", not bot.down and bot.wish.length() > 0.5 and going < 0.6)
			var near := false
			for other: Bot in bots:
				if other != bot and not other.down and not bot.down and other.team == bot.team and other.global_position.distance_to(bot.global_position) < 1.2:
					near = true
			_mark(bot, "bunched with a team mate", near)
			var facing := -Basis(Vector3.UP, deg_to_rad(bot.yaw)).z
			_mark(bot, "walking backwards outside a fight", calm and going > 1.0 and facing.dot(bot.velocity.normalized()) < -0.3)
			_mark(bot, "standing in the open doing nothing", calm and going < 0.1 and bot.crouch < 0.5 and bot.brain.mode == BotBrain.Mode.ON_JOB)

	func report() -> void:
		for what: String in AFTER:
			print("      %-36s %3d times, %5.1f s in all" % [what, times.get(what, 0), ticks.get(what, 0) / 60.0])
		print("      deaths %d: %d by the knife, %d by a pistol, %d by their own hand" % [deaths, knives, pistols, own])
