extends TestDriver
## Proof for the killstreaks, in parts. It starts in a Short match on Drydock, 6 a side.
## Run: godot --headless --fixed-fps 60 --path game -- --test=streaks [--part=rules|hurt|bots]
## Pictures: godot --fixed-fps 60 --path game -- --test=streaks --part=film --what=mortar --out=folder
## Films of: mortar, firewall, gunhawk, crash, supply, sentry, scuttler, overwatch, sweep, hand, map, lobby.

var _game: Match
var _keeper: Streaks
var _passed := 0
var _failed := 0


func _run() -> void:
	_game = main.game
	_keeper = _game.streaks
	var part := _option("part", "rules")
	await call(&"_part_" + part)
	print("\n%d passed, %d failed" % [_passed, _failed])


func finish(_code: int = 0) -> void:
	super(1 if _failed > 0 else 0)


func check(label: String, ok: bool, seen: Variant = "") -> void:
	_passed += int(ok)
	_failed += int(not ok)
	print("%s  %-60s %s" % ["ok  " if ok else "FAIL", label, seen])


func _option(name_: String, otherwise: String) -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--%s=" % name_):
			return argument.trim_prefix("--%s=" % name_)
	return otherwise


## Get past the countdown, and have everyone else stand still where they are put.
func _begin(still: bool = true) -> void:
	_game.countdown = 0.05
	await ticks(20)
	if still:
		for who in _game.fighters:
			if who != player:
				who.frozen = true


func _others(team: int) -> Array[Fighter]:
	var found: Array[Fighter] = []
	for who in _game.fighters:
		if who != player and who.team == team:
			found.append(who)
	return found


func _stand(who: Fighter, where: Vector3, facing: float = 0.0) -> void:
	who.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(facing)), where))


func _seconds(time: float) -> void:
	await ticks(roundi(time * 60.0))


# ---------------------------------------------------------------- pictures

var _clock := 0.0


## Take pictures at these seconds after now, as name_0.jpg, name_1.jpg ...
func _film(label: String, times: Array) -> void:
	var done := 0.0
	for i in times.size():
		var wait := maxi(roundi((float(times[i]) - done) * 60.0), 1)
		await ticks(wait)
		done += wait / 60.0
		await _picture("%s_%02d" % [label, i])


func _picture(label: String) -> void:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	image.save_jpg(out.path_join(label + ".jpg"), 0.9)


func _part_film() -> void:
	Settings.put(&"render_scale", 1.0)
	var what := _option("what", "mortar")
	await _begin()
	# The yard is emptied: everyone waits indoors at the far end unless the film wants them.
	var i := 0
	for who in _game.fighters:
		if who != player:
			_stand(who, Vector3(27.0 - (i % 3) * 1.5, 0.1, 17.0 + (i / 3) * 1.2), 90.0)
			i += 1
	player.health.maximum = 100000.0
	player.health.current = 100000.0
	await call(&"_film_" + what)


func _film_mortar() -> void:
	await place_at(Vector3(-19.0, 0.1, -15.0), -90.0, 6.0)
	_keeper.launch(&"mortar", player, PackedVector3Array([Vector3(-3.0, 0.0, -15.0), Vector3(5.0, 0.0, -17.0), Vector3(-6.0, 0.0, -13.0)]))
	await _film("mortar", [2.95, 3.0, 3.12, 3.26, 3.5, 3.75, 4.1, 4.5, 5.0, 5.6, 6.5, 8.0])


func _film_firewall() -> void:
	await place_at(Vector3(-23.0, 0.1, -16.5), -90.0, 7.0)
	_keeper.launch(&"firewall", player, PackedVector3Array([Vector3(0.0, 0.0, -16.0)]), Vector3(1.0, 0.0, 0.0))
	await _film("firewall", [3.2, 3.6, 3.95, 4.2, 4.5, 4.75, 5.0, 5.35, 6.0, 7.5, 12.0, 15.5])


func _film_gunhawk() -> void:
	await place_at(Vector3(-14.0, 0.1, -16.0), -90.0, 22.0)
	_stand(_others(Teams.CORVANE)[0], Vector3(2.0, 0.1, -14.0), 90.0)
	_others(Teams.CORVANE)[0].health.maximum = 100000.0
	_others(Teams.CORVANE)[0].health.current = 100000.0
	_keeper.launch(&"gunhawk", player)
	var ship: Gunship = _keeper.things(&"gunhawk")[0]
	for k in 10:
		await _seconds(1.3)
		_face(ship.at.origin)
		await _picture("gunhawk_%02d" % k)
	# And a long lens on it, for the machine itself.
	for k in 4:
		await _seconds(2.1)
		_face(ship.at.origin)
		player.camera.fov = 22.0
		player.viewmodel.visible = false
		await _picture("heli_%02d" % k)


## Turn the player's eyes on a place.
func _face(at: Vector3) -> void:
	var way := at - player.eyes()
	player.yaw = rad_to_deg(atan2(-way.x, -way.z))
	player.pitch = clampf(rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length())), -80.0, 80.0)


func _film_crash() -> void:
	await place_at(Vector3(-14.0, 0.1, -16.0), -90.0, 30.0)
	_keeper.launch(&"gunhawk", player)
	var ship: Gunship = _keeper.things(&"gunhawk")[0]
	await _seconds(9.0)
	var hit := HitInfo.new()
	hit.damage = 1000.0
	hit.position = ship.at.origin
	hit.weapon = Arsenal.data(&"strela3")
	hit.shooter = _others(Teams.CORVANE)[0]
	ship.health.apply(hit)
	for k in 10:
		await _seconds(0.45)
		_face(ship.at.origin)
		await _picture("crash_%02d" % k)


func _film_hand() -> void:
	await place_at(Vector3(-19.0, 0.1, -15.0), -90.0, 0.0)
	for id: StringName in [&"sweep", &"mortar"]:
		player.kit.streaks.assign([id])
		_keeper.give(player, id)
		_keeper.call_up.ask(id)
		await _film("hand_%s" % id, [0.1, 0.25, 0.5, 0.9])
		_keeper.call_up.break_off()
		await _seconds(0.8)


func _film_map() -> void:
	await place_at(Vector3(-19.0, 0.1, -15.0), -90.0, 0.0)
	player.kit.streaks.assign([&"mortar", &"firewall", &"sweep"])
	_keeper.give(player, &"mortar")
	_keeper.give(player, &"sweep")
	await _picture("hud_0")
	_keeper.call_up.ask(&"mortar")
	await _seconds(1.4)
	_keeper.call_up.picker.spot = Vector2(-3.0, -15.0)
	_keeper.call_up.picker.mark()
	_keeper.call_up.picker.spot = Vector2(8.0, -16.0)
	_keeper.call_up.picker.mark()
	_keeper.call_up.picker.spot = Vector2(14.0, -4.0)
	await _picture("map_mortar")
	_keeper.call_up.break_off()
	_keeper.give(player, &"firewall")
	await _seconds(0.8)
	_keeper.call_up.ask(&"firewall")
	await _seconds(1.4)
	_keeper.call_up.picker.spot = Vector2(3.0, -14.0)
	_keeper.call_up.picker.mark()
	_keeper.call_up.picker.spot = Vector2(12.0, -10.0)
	await _picture("map_fire")


# ---------------------------------------------------------------- earning and calling

func _part_rules() -> void:
	await _begin()
	var earned: Array[StringName] = []
	_keeper.earned.connect(func(id: StringName) -> void: earned.append(id))
	check("ten rewards, each with a picture and a name", StreakList.IDS.size() == 10 and StreakList.IDS.all(func(id: StringName) -> bool: return StreakList.icon(id) != null), StreakList.IDS.size())
	for id in StreakList.IDS:
		_keeper.ready_to_call.clear()
		_keeper.runs.clear()
		player.kit.streaks.assign([id])
		var cost := StreakList.cost(player, id)
		for i in cost - 1:
			_keeper.count_kill(player)
		var early := _keeper.held(player).has(id)
		_keeper.count_kill(player)
		check("%s earned at %d kills, not before" % [StreakList.title(id), cost], not early and _keeper.held(player).has(id), cost)
	player.kit.perks = [&"head_start", &"", &""]
	check("Head Start takes one kill off", StreakList.cost(player, &"mortar") == 5, StreakList.cost(player, &"mortar"))
	player.kit.perks = [&"", &"", &""]
	# Through real deaths: the run restarts, what is earned stays.
	_keeper.ready_to_call.clear()
	_keeper.runs.clear()
	player.kit.streaks.assign([&"sweep", &"mortar", &"gunhawk"])
	var foes := _others(Teams.CORVANE)
	for i in 3:
		_kill(foes[i], player)
	check("three real kills give Sweep", _keeper.held(player).has(&"sweep"), _keeper.runs.get(player, 0))
	_kill(player, foes[3])
	check("dying keeps what is earned", _keeper.held(player).has(&"sweep"), _keeper.held(player))
	check("dying starts the count again", _keeper.runs.get(player, 0) == 0, _keeper.runs.get(player, 0))
	await _seconds(6.0)
	if player.down:
		_game.skip_replay()
		await _seconds(2.0)
	check("player is back", not player.down)
	# A reward's kill counts for the score, not for the next reward.
	var score := player.score
	var before: int = _keeper.runs.get(player, 0)
	foes[4].revive(foes[4].global_transform)
	await _seconds(2.2)
	var hit := HitInfo.new()
	hit.damage = 5000.0
	hit.shooter = player
	hit.weapon = StreakList.weapon(&"mortar")
	foes[4].health.apply(hit)
	check("a reward's kill adds score", player.score == score + 100, player.score - score)
	check("and does not count towards the next", _keeper.runs.get(player, 0) == before, _keeper.runs.get(player, 0))
	check("the kill feed names it", _game._last_kill.weapon_words() == "Mortar Run", _game._last_kill.weapon_words())
	# Calling one, and breaking it off.
	player.health.reset()
	await place_at(Vector3(-19.0, 0.1, -15.0), -90.0)
	_keeper.give(player, &"sweep")
	check("a call starts", _keeper.call_up.ask(&"sweep"))
	await _seconds(0.5)
	check("the gun is down while calling", player.weapon.state == Weapon.State.STOWED, player.weapon.state)
	_keeper.call_up.break_off()
	await _seconds(1.0)
	check("broken off, it is kept", _keeper.held(player).has(&"sweep") and _keeper.things(&"sweep").is_empty())
	check("and the gun comes back", player.weapon.state == Weapon.State.READY, player.weapon.state)
	_keeper.call_up.ask(&"sweep")
	await _seconds(1.5)
	check("called: it is spent and in the air", not _keeper.held(player).has(&"sweep") and _keeper.things(&"sweep").size() == 1)
	_keeper.give(player, &"mortar")
	_keeper.call_up.ask(&"mortar")
	await _seconds(1.5)
	check("Mortar Run opens the map", _keeper.call_up.picker.visible)
	for spot: Vector2 in [Vector2(10.0, -15.0), Vector2(14.0, -15.0), Vector2(18.0, -15.0)]:
		_keeper.call_up.picker.spot = spot
		_keeper.call_up.picker.mark()
	await ticks(3)
	check("three clicks call it", not _keeper.call_up.picker.visible and _keeper.things(&"mortar").size() == 1 and not player.scripted == false, _keeper.things(&"mortar").size())
	check("the sweep marks the other side on the map", _game.play_time - _game.card(foes[0]).heard_at < 3.5, _game.play_time - _game.card(foes[0]).heard_at)
	_keeper.give(player, &"static")
	_keeper.launch(&"static", player)
	check("Static jams their maps and their sweeps", _keeper.jammed(Teams.CORVANE) and not _keeper.jammed(Teams.LANTERN))
	_keeper.clear_field()
	_keeper.launch(&"static", player)
	_keeper.launch(&"high_sweep", player)
	check("High Sweep shows which way they face", _keeper.sees_facing(Teams.LANTERN))
	# Room in the air: one helicopter, two others.
	_keeper.clear_field()
	for id: StringName in [&"gunhawk", &"gunhawk", &"sweep", &"sweep", &"sweep"]:
		_keeper.launch(id, player)
	check("one helicopter at once, the next waits", _keeper.things(&"gunhawk").size() == 1 and _keeper.waiting.any(func(e: Array) -> bool: return e[0] == &"gunhawk"))
	check("two others at once, the next waits", _keeper.things(&"sweep").size() == 2, _keeper.things(&"sweep").size())
	_keeper.clear_field()
	await ticks(5)
	check("the sky can be cleared", _keeper.things(&"gunhawk").is_empty() and _keeper.waiting.is_empty())


func _kill(who: Fighter, by: Fighter) -> void:
	if who.down:
		who.revive(who.global_transform)
	var hit := HitInfo.new()
	hit.damage = 5000.0
	hit.shooter = by
	hit.weapon = Arsenal.data(&"m4a1")
	hit.position = who.global_position + Vector3.UP
	who.health.apply(hit)


# ---------------------------------------------------------------- harm

## Stand someone up, whole and old enough to be hurt.
func _fresh(who: Fighter, where: Vector3) -> Fighter:
	if who.down:
		who.revive(Transform3D(Basis.IDENTITY, where))
		who.frozen = true
	_stand(who, where)
	who.health.reset()
	_keeper._back_at.erase(who)
	return who


func _roofed(at: Vector3) -> bool:
	return not player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * 1.9, at + Vector3.UP * 25.0, 1)).is_empty()


func _indoors() -> Vector3:
	for x in range(-14, 16, 2):
		for z in range(12, 22, 2):
			var at := Vector3(x, 0.1, z)
			if [Vector3.ZERO, Vector3(1.6, 0, 0), Vector3(-1.6, 0, 0), Vector3(0, 0, 1.6), Vector3(0, 0, -1.6)].all(func(off: Vector3) -> bool: return _roofed(at + off)):
				return at
	return Vector3.ZERO


## A stretch of open ground with nothing overhead, so that what is tested is the reward and not a crane's load.
func _arena() -> Vector3:
	if _ground_for_tests == Vector3.INF:
		_ground_for_tests = _open_ground()
	return _ground_for_tests


var _ground_for_tests := Vector3.INF


func _open_ground() -> Vector3:
	for z: float in [-15.0, -16.0, -17.0, -14.0, -18.0, -19.0]:
		for x in range(-12, 16, 2):
			var clear := true
			for dx: float in [-6.0, -3.0, 0.0, 3.0, 6.0]:
				for dz: float in [-2.0, 0.0, 2.0]:
					var at := Vector3(x + dx, 0.1, z + dz)
					clear = clear and _keeper.ground(at).y < 0.3 and not _roofed(at)
			if clear:
				return Vector3(x, 0.1, z)
	return Vector3(0.0, 0.1, -15.0)


func _part_hurt() -> void:
	await _begin()
	var foes := _others(Teams.CORVANE)
	var friend := _others(Teams.LANTERN)[0]
	await place_at(Vector3(-24.0, 0.1, -15.0), -90.0)
	var arena := _arena()
	print("      open ground for the tests at %v" % arena)
	var inside := _indoors()
	check("found a roofed place", inside != Vector3.ZERO, inside)

	var open := _fresh(foes[0], arena)
	var far := _fresh(foes[1], arena + Vector3(24.0 if arena.x < 0.0 else -24.0, 0.0, 0.0))
	var hidden := _fresh(foes[2], inside)
	var mate := _fresh(friend, arena + Vector3(1.0, 0.0, -1.0))
	var had := [open.deaths, far.deaths, mate.deaths]
	_keeper.launch(&"mortar", player, PackedVector3Array([arena, arena, arena]))
	await _seconds(10.0)
	# The dead are back on their feet by now, so deaths are counted.
	check("shells kill in the open", open.deaths > had[0], open.deaths - had[0])
	check("and not far off", far.deaths == had[1], far.deaths - had[1])
	check("and they do not hurt their own side", mate.deaths == had[2], mate.deaths - had[2])
	_fresh(hidden, inside)
	await ticks(10)
	var over := _keeper.ground(inside) + Vector3.UP * 0.25
	Blast.go_off(over, StreakList.weapon(&"mortar"), player, player.get_world_3d())
	check("a roof protects from a shell that lands on it", over.y > 2.0 and not hidden.down and hidden.health.current == 100.0, "%.0f, roof %.1f m" % [hidden.health.current, over.y])

	var burnt := _fresh(foes[0], arena + Vector3(2.0, 0.0, 0.0))
	var beside := _fresh(foes[1], arena + Vector3(2.0, 0.0, 4.8))
	_fresh(foes[2], inside)
	had = [burnt.deaths, beside.deaths, foes[2].deaths]
	_keeper.launch(&"firewall", player, PackedVector3Array([arena]), Vector3(1.0, 0.0, 0.0))
	await _seconds(9.0)
	check("who stands in the fire burns", burnt.deaths > had[0], burnt.deaths - had[0])
	check("who stands beside it does not", beside.deaths == had[1], beside.deaths - had[1])
	check("nor who is under a roof", foes[2].deaths == had[2], foes[2].deaths - had[2])

	var shielded := foes[3]
	_fresh(shielded, arena)
	_keeper._back_at[shielded] = _keeper.clock()
	var hit := HitInfo.new()
	hit.damage = 50.0
	hit.shooter = player
	hit.weapon = StreakList.weapon(&"firewall")
	shielded.health.apply(hit)
	check("nothing from the sky hurts anyone just come back", shielded.health.current == 100.0, shielded.health.current)

	_keeper.clear_field()
	player.health.maximum = 100000.0
	player.health.current = 100000.0
	await _helicopter_checks(foes, inside)
	await _sentry_checks(foes)
	await _supply_checks(foes)
	await _machines_checks(foes)


func _helicopter_checks(foes: Array[Fighter], inside: Vector3) -> void:
	for i in foes.size():
		_fresh(foes[i], inside + Vector3(i * 0.4, 0.0, 0.0))
	var target := _fresh(foes[0], _arena())
	_keeper.launch(&"gunhawk", player)
	var ship: Gunship = _keeper.things(&"gunhawk")[0]
	var waited := 0.0
	while not target.down and waited < 30.0:
		await _seconds(1.0)
		waited += 1.0
	check("the Gunhawk finds and kills someone in the open", target.down, "%.0f s" % waited)
	check("and leaves those indoors alone", foes.slice(1).all(func(who: Fighter) -> bool: return not who.down))
	var friendly := HitInfo.new()
	friendly.damage = 500.0
	friendly.shooter = player
	friendly.weapon = Arsenal.data(&"rpg7")
	check("its own side cannot hurt it", ship.health.apply(friendly) == Health.Result.NONE and ship.health.current == AirHealth.HULL)
	var bullets := 0
	while not ship.health.dead and bullets < 400:
		var shot := HitInfo.new()
		shot.damage = 30.0
		shot.shooter = foes[1]
		shot.weapon = Arsenal.data(&"m4a1")
		shot.position = ship.at.origin
		ship.health.apply(shot)
		bullets += 1
	check("about 250 rifle bullets bring it down", ship.health.dead and bullets >= 200 and bullets <= 300, bullets)
	await _seconds(7.0)
	check("it spins down and is gone", ship.gone < INF and _keeper.things(&"gunhawk").is_empty())
	# A missile off the shoulder, locked on.
	_keeper.clear_field()
	_keeper.launch(&"gunhawk", foes[1])
	ship = _keeper.things(&"gunhawk")[0]
	await _seconds(9.0)
	player.health.maximum = 100000.0
	player.health.current = 100000.0
	player.give(0, Arsenal.data(&"strela3"))
	await place_at(Vector3(-6.0, 0.1, -16.0), -90.0)
	var fired := false
	for k in 900:
		var way := ship._craft.global_position - player.eyes()
		player.yaw = rad_to_deg(atan2(-way.x, -way.z))
		player.pitch = rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length()))
		var locked := player.weapon.lock_progress >= 1.0
		hold([&"aim", &"fire"] if locked and not fired else [&"aim"])
		if player.weapon.ammo == 0:
			fired = true
		await ticks(1)
		if ship.health.dead:
			break
	hold([])
	check("a Strela locks on and brings it down", fired and ship.health.dead, "ammo %d, hull %d" % [player.weapon.ammo, ship.health.current])
	await _seconds(7.0)
	_keeper.launch(&"gunhawk", foes[1])
	ship = _keeper.things(&"gunhawk")[0]
	await _seconds(6.0)
	var rockets := 0
	while not ship.health.dead and rockets < 4:
		var rocket := HitInfo.new()
		rocket.damage = 150.0
		rocket.shooter = player
		rocket.weapon = Arsenal.data(&"rpg7")
		rocket.position = ship.at.origin
		ship.health.apply(rocket)
		ship.health.apply(rocket)
		rockets += 1
		await _seconds(0.3)
	check("two rockets bring it down", ship.health.dead and rockets == 2, rockets)
	await _seconds(7.0)


func _sentry_checks(foes: Array[Fighter]) -> void:
	_keeper.clear_field()
	for i in foes.size():
		_fresh(foes[i], _indoors() + Vector3(i * 0.4, 0.0, 0.0))
	var post := _arena() * Vector3(1.0, 0.0, 1.0)
	_keeper.launch(&"sentry", player, PackedVector3Array([post + Vector3(-3.0, 0.0, 0.0)]), Vector3(1.0, 0.0, 0.0))
	var gun: StreakSentry = _keeper.things(&"sentry")[0]
	var behind := _fresh(foes[0], post + Vector3(-9.0, 0.1, 0.0))
	await _seconds(3.0)
	check("the sentry does not see behind itself", not behind.down and behind.health.current == 100.0, behind.health.current)
	var ahead := _fresh(foes[1], post + Vector3(3.0, 0.1, 0.0))
	await _seconds(4.0)
	var lens := player.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(gun.spot + Vector3.UP * 0.78, ahead.global_position + Vector3.UP, 1))
	check("the sentry guards what is in front of it", ahead.down, "health %.0f, machines see %s, in the way %s, post %v" % [ahead.health.current,
			Gear.shows_to_machines(ahead), lens.collider.get_path() if lens else "nothing", gun.spot])
	var shot := HitInfo.new()
	shot.damage = 40.0
	shot.shooter = player
	shot.weapon = Arsenal.data(&"m4a1")
	check("its owner's side cannot damage it", gun.health.apply(shot) == Health.Result.NONE)
	shot.shooter = foes[2]
	for i in 6:
		gun.health.apply(shot)
	check("it can be shot to pieces", gun.health.dead, gun.health.current)
	await _seconds(7.0)
	check("and then it is gone", _keeper.things(&"sentry").is_empty())
	_keeper.launch(&"sentry", player, PackedVector3Array([post + Vector3(-3.0, 0.0, 0.0)]), Vector3(1.0, 0.0, 0.0))
	gun = _keeper.things(&"sentry")[0]
	var knifer := _fresh(foes[0], post + Vector3(-4.3, 0.1, 0.0))
	_stand(knifer, post + Vector3(-4.3, 0.1, 0.0), -90.0)
	knifer.frozen = false
	knifer.scripted = true
	knifer.set_physics_process(true)
	var cut := HitInfo.new()
	cut.damage = 150.0
	cut.kind = &"knife"
	cut.shooter = knifer
	gun.health.apply(cut)
	check("a knife in its back ends it", gun.health.dead)
	await _seconds(7.0)


func _supply_checks(foes: Array[Fighter]) -> void:
	_keeper.clear_field()
	for i in foes.size():
		_fresh(foes[i], _indoors() + Vector3(i * 0.4, 0.0, 0.0))
	player.health.reset()
	player.give(0, Arsenal.data(&"m4a1"))
	await place_at(Vector3(-19.0, 0.1, -15.0), -90.0)
	_keeper.launch(&"supply", player, PackedVector3Array(), Vector3(1.0, 0.0, 0.0))
	var waited := 0.0
	while _keeper.things(&"crate").is_empty() and waited < 25.0:
		await _seconds(1.0)
		waited += 1.0
	check("the smoke marker brings a helicopter and a crate", not _keeper.things(&"crate").is_empty(), "%.0f s" % waited)
	await _seconds(7.0)
	var crate: SupplyCrate = _keeper.things(&"crate")[0]
	check("the crate comes down near the smoke", crate.at.origin.y < 0.4 and crate.at.origin.distance_to(Vector3(-8.0, 0.0, -15.0)) < 8.0, crate.at.origin)
	await place_at(crate.at.origin + Vector3(-1.4, 0.1, 0.0), -90.0, -35.0)
	player.weapon.reserve = 0
	_keeper.ready_to_call.clear()
	seed(3)
	hold([&"interact"])
	await _seconds(2.0)
	hold([])
	check("holding F takes it", crate.gone < INF, "%d rounds, %s" % [player.weapon.reserve, _keeper.held(player)])
	check("and there is something in it", player.weapon.reserve > 0 or not _keeper.held(player).is_empty())
	# Another, and this one an enemy reaches first.
	_keeper.add(&"crate", SupplyCrate.new(_keeper, player, _arena() + Vector3.UP * 8.0, _arena()))
	await _seconds(3.0)
	var thief := _fresh(foes[0], _arena() + Vector3(-1.0, 0.0, 0.0))
	await _seconds(2.5)
	var left := _keeper.things(&"crate")
	check("the other side can steal it", left.is_empty(), "thief %.1f m off, down %s" % [thief.global_position.distance_to(_arena()), thief.down] if not left.is_empty() else "taken")
	thief.health.reset()


func _machines_checks(foes: Array[Fighter]) -> void:
	_keeper.clear_field()
	for i in foes.size():
		_fresh(foes[i], _indoors() + Vector3(i * 0.4, 0.0, 0.0))
	player.health.reset()
	await place_at(Vector3(-19.0, 0.1, -15.0), -90.0)
	_keeper.launch(&"scuttler", player)
	var car: Scuttler = _keeper.things(&"scuttler")[0]
	await ticks(30)
	check("the Scuttler takes the player's eyes", _keeper.away() and not player.camera.current and player.scripted,
			"away %s, down %s, camera %s, phase %d" % [_keeper.away(), player.down, player.camera.current, _game.phase])
	var from := car.at.origin
	car.test_stick = Vector2(0.0, 1.0)
	await _seconds(1.5)
	check("and it drives", car.at.origin.distance_to(from) > 6.0, car.at.origin.distance_to(from))
	var victim := _fresh(foes[0], car.at.origin + Vector3(1.5, 0.0, 0.0))
	car.test_stick = Vector2.ZERO
	await ticks(10)
	car.test_fire = true
	await ticks(20)
	check("fire blows it up", victim.down, victim.health.current)
	check("and the eyes come back", not _keeper.away() and player.camera.current and player.rig.visible)

	await _seconds(2.5)
	await place_at(Vector3(-22.0, 0.1, -15.0), -90.0)
	var below := _fresh(foes[1], _arena())
	_keeper.launch(&"overwatch", player)
	var ship: Gunship = _keeper.things(&"overwatch")[0]
	var waited := 0.0
	while not _keeper.away() and waited < 20.0:
		await _seconds(0.5)
		waited += 0.5
	check("Overwatch puts the player at the door gun", _keeper.away(), "%.1f s" % waited)
	ship.test_look = below.global_position + Vector3.UP
	ship.test_fire = true
	var held := 0.0
	while not below.down and held < 6.0:
		ship.test_look = below.global_position + Vector3.UP
		await _seconds(0.25)
		held += 0.25
	check("and the gun kills below", below.down, "%.2f s" % held)
	ship.test_fire = false
	await _seconds(36.0 - held)
	check("after 35 s the player is back on the ground", not _keeper.away() and player.camera.current)


# ---------------------------------------------------------------- a match with bots using everything

func _part_bots() -> void:
	_game.countdown = 0.05
	await ticks(20)
	player.health.maximum = 100000.0
	player.health.current = 100000.0
	var called := {}
	_keeper.announce.connect(func(event: StringName) -> void:
		var id := String(event).trim_prefix("ours_").trim_prefix("theirs_")
		called[id] = int(called.get(id, 0)) + 1)
	var deaths := {}
	_game.killed.connect(func(notice: KillNotice) -> void:
		if notice.how == &"streak":
			deaths[notice.weapon.display_name] = int(deaths.get(notice.weapon.display_name, 0)) + 1)
	var order := StreakList.IDS.duplicate()
	var next := 0
	var costly := 0.0
	var slowest := 0.0
	var began := Time.get_ticks_msec()
	for second in 80:
		if second % 4 == 0 and next < order.size() * 1:
			var i := 0
			for who in _game.fighters:
				if who != player and not who.down and (i + second / 4) % 5 == 0:
					_keeper.give(who, order[next % order.size()])
					next += 1
					break
				i += 1
		await _seconds(1.0)
		if Time.get_ticks_msec() - began > 240000:
			break
	for id: String in called:
		print("      %s called %d times" % [id, called[id]])
	print("      kills by rewards: %s" % [deaths])
	check("bots call what they are given", called.size() >= 8, called.keys())
	check("and rewards kill", not deaths.is_empty(), deaths)
	_game.finish(Teams.LANTERN)
	await _seconds(6.0)
	check("after the end nothing waits to come", _keeper.waiting.is_empty(), _keeper.waiting.size())
	check("and the player has their own eyes", not _keeper.away(), Engine.time_scale)
	main.call(&"leave")
	await ticks(30)
	check("leaving the match leaves nothing behind", Streaks.current == null and get_tree().get_nodes_in_group(&"aircraft").is_empty()
			and get_tree().root.find_children("*", "Node3D", true, false).filter(func(n: Node) -> bool: return n is StreakThing or n is Flames).is_empty())


func _film_lobby() -> void:
	await _seconds(1.0)
	main._hud.menu.press_armoury()
	await _seconds(1.5)
	await _picture("lobby_kit")
	var pages: Array = main.find_children("*", "Control", true, false).filter(func(n: Node) -> bool:
		return n.get_script() != null and (n.get_script() as Script).resource_path.ends_with("kit_page.gd") and (n as Control).is_visible_in_tree())
	pages[0].call(&"_press", &"streaks")
	await _seconds(1.0)
	await _picture("lobby_streaks")


func _film_sentry() -> void:
	await place_at(Vector3(-20.0, 0.1, -15.0), -90.0, -12.0)
	player.kit.streaks.assign([&"sentry"])
	_keeper.give(player, &"sentry")
	_keeper.call_up.ask(&"sentry")
	await _seconds(2.5)
	await _picture("sentry_00")
	player.pitch = -22.0
	await ticks(5)
	await _picture("sentry_01")
	var foe := _others(Teams.CORVANE)[0]
	foe.health.maximum = 100000.0
	foe.health.current = 100000.0
	_stand(foe, Vector3(-8.0, 0.1, -15.5), 90.0)
	player.pitch = -6.0
	await _film("shoot", [0.4, 0.75, 1.0, 1.4])
	# Close up, from the side.
	await place_at(Vector3(-18.4, 0.1, -13.4), -42.0, -30.0)
	await _picture("sentry_close")


func _film_supply() -> void:
	await place_at(Vector3(-20.0, 0.1, -15.0), -90.0, 2.0)
	player.kit.streaks.assign([&"supply"])
	_keeper.give(player, &"supply")
	_keeper.call_up.ask(&"supply")
	await _film("supply", [1.6, 2.2, 4.0])
	while _keeper.things(&"crate").is_empty():
		await _seconds(0.25)
	var crate: SupplyCrate = _keeper.things(&"crate")[0]
	for k in 4:
		await _seconds(1.1)
		_face(crate.at.origin + Vector3.UP * 1.5)
		await _picture("crate_%02d" % k)
	await _seconds(3.0)
	await place_at(crate.at.origin + Vector3(-2.1, 0.1, 0.9), -67.0, -28.0)
	await _picture("crate_close")


func _film_scuttler() -> void:
	await place_at(Vector3(-20.0, 0.1, -15.0), -90.0, -35.0)
	_keeper.launch(&"scuttler", player)
	var car: Scuttler = _keeper.things(&"scuttler")[0]
	await _seconds(0.6)
	await _picture("car_00")
	car.test_stick = Vector2(0.0, 1.0)
	await _film("car", [0.5, 1.0, 1.4])
	car.test_stick = Vector2.ZERO
	# The car itself, seen from beside it.
	await _seconds(0.5)
	var eyes := Camera3D.new()
	add_child(eyes)
	eyes.fov = 40.0
	eyes.global_position = car.at.origin + Vector3(-1.1, 0.65, 1.0)
	eyes.look_at(car.at.origin + Vector3.UP * 0.15)
	eyes.current = true
	await ticks(3)
	await _picture("car_near")
	eyes.queue_free()


func _film_overwatch() -> void:
	await place_at(Vector3(-22.0, 0.1, -15.0), -90.0, 10.0)
	for i in 3:
		var foe := _others(Teams.CORVANE)[i]
		_stand(foe, Vector3(-2.0 + i * 3.0, 0.1, -15.0 - i), 90.0)
	_keeper.launch(&"overwatch", player)
	var ship: Gunship = _keeper.things(&"overwatch")[0]
	while not _keeper.away():
		await _seconds(0.25)
	await _seconds(1.0)
	ship.test_look = Vector3(0.0, 0.5, -15.0)
	await ticks(4)
	await _picture("over_00")
	ship.test_fire = true
	await _film("over", [0.15, 0.5, 1.2, 3.0])


## A picture from a lens of its own, for looking at a thing closely.
func _look_at(from: Vector3, at: Vector3, angle: float, label: String) -> void:
	var lens := Camera3D.new()
	add_child(lens)
	lens.fov = angle
	lens.global_position = from
	lens.look_at(at)
	lens.current = true
	player.rig.visible = false
	await ticks(4)
	await _picture(label)
	lens.queue_free()
	player.rig.visible = true
	player.camera.current = true


func _film_rest() -> void:
	await place_at(Vector3(-20.0, 0.1, -15.0), -90.0, -12.0)
	_keeper.launch(&"sentry", player, PackedVector3Array([Vector3(-13.0, 0.0, -15.0)]), Vector3(1.0, 0.0, 0.3))
	await _seconds(1.5)
	await _look_at(Vector3(-13.9, 1.35, -13.6), Vector3(-12.9, 0.65, -15.0), 45.0, "sentry_near")
	_keeper.clear_field()
	await _film_scuttler()
	_keeper.clear_field()
	await _seconds(0.5)
	await _film_supply()
	_keeper.clear_field()
	await _seconds(0.5)
	await _film_overwatch()
	_keeper.clear_field()
	await _seconds(0.5)
	await _film_crash()


## A kill replay with the helicopter overhead and shells falling: the past must show them.
func _film_replay() -> void:
	var killer := _others(Teams.CORVANE)[0]
	await place_at(Vector3(-10.0, 0.1, -15.0), 90.0, 10.0)
	_stand(killer, Vector3(-19.0, 0.1, -15.0), -90.0)
	killer.pitch = 20.0
	_keeper.launch(&"gunhawk", player)
	var ship: Gunship = _keeper.things(&"gunhawk")[0]
	await _seconds(9.0)
	_keeper.launch(&"firewall", player, PackedVector3Array([Vector3(0.0, 0.0, -15.0)]), Vector3(1.0, 0.0, 0.0))
	await _seconds(4.6)
	var way := ship.at.origin - killer.eyes()
	killer.yaw = rad_to_deg(atan2(-way.x, -way.z))
	killer.pitch = clampf(rad_to_deg(atan2(way.y, Vector2(way.x, way.z).length())), -60.0, 60.0)
	await _seconds(2.0)
	player.health.maximum = 100.0
	player.health.current = 100.0
	_kill(player, killer)
	await _seconds(1.6)
	for k in 4:
		await _seconds(0.7)
		await _picture("replay_%02d" % k)
	print("      replay playing %s, at %.1f, helicopter %s" % [_game.replay.playing, _game.replay.time, ship.body.visible])


## What the biggest moment costs: the same view, quiet, and then with shells, fire and helicopter at once.
func _part_cost() -> void:
	Settings.put(&"render_scale", 1.0)
	await _begin()
	var i := 0
	for who in _game.fighters:
		if who != player:
			_stand(who, Vector3(27.0 - (i % 3) * 1.5, 0.1, 17.0 + (i / 3) * 1.2), 90.0)
			i += 1
	player.health.maximum = 100000.0
	player.health.current = 100000.0
	await place_at(Vector3(-20.0, 0.1, -15.0), -90.0, 10.0)
	await _seconds(2.0)
	var quiet := await _frames(5.0)
	_keeper.launch(&"gunhawk", player)
	await _seconds(9.0)
	var flying := await _frames(4.0)
	_keeper.launch(&"sweep", player)
	_keeper.launch(&"mortar", player, PackedVector3Array([Vector3(-4.0, 0.0, -15.0), Vector3(4.0, 0.0, -17.0), Vector3(-6.0, 0.0, -13.0)]))
	var first := await _frames(0.5)
	await _seconds(2.0)
	_keeper.launch(&"firewall", player, PackedVector3Array([Vector3(0.0, 0.0, -15.0)]), Vector3(1.0, 0.0, 0.0))
	await _seconds(1.0)
	var worst := await _frames(9.0)
	_keeper.clear_field()
	for row: Array in [["quiet", quiet], ["helicopter", flying], ["first half second of a call", first], ["mortar, fire, helicopter, sweep at once", worst]]:
		var times: PackedFloat32Array = row[1]
		times.sort()
		var sum := 0.0
		for t in times:
			sum += t
		print("      %-42s mean %.1f ms, 95%% %.1f, worst %.1f" % [row[0], sum / times.size(), times[int(times.size() * 0.95)], times[-1]])


## Milliseconds each frame took, over this long.
func _frames(seconds: float) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	var last := Time.get_ticks_usec()
	for k in roundi(seconds * 60.0):
		await RenderingServer.frame_post_draw
		var now := Time.get_ticks_usec()
		out.append((now - last) / 1000.0)
		last = now
	return out
