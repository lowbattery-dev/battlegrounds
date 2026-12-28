extends TestDriver
## Proof for Team Deathmatch, in parts that each take under a minute. It starts in a Short match, 6 a side.
## Run: godot --headless --fixed-fps 60 --path game -- --test=match --part=full
## Parts: full, rules, spawns, recorder, leave, zone, bomb, rounds. --stand-in uses the simple bots whatever else is there.

## Stop the full match here, so the part stays under a minute on a busy machine.
const FULL_MOST_MS := 400000
const DRAWS := 4000

var _game: Match
var _passed := 0
var _failed := 0


func _run() -> void:
	_game = main.game
	var part := "full"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--part="):
			part = argument.trim_prefix("--part=")
	await call(&"_part_" + part)
	print("\n%d passed, %d failed" % [_passed, _failed])


func finish(_code: int = 0) -> void:
	super(1 if _failed > 0 else 0)


func check(label: String, ok: bool, seen: Variant = "") -> void:
	_passed += int(ok)
	_failed += int(not ok)
	print("%s  %-58s %s" % ["ok  " if ok else "FAIL", label, seen])


# ---------------------------------------------------------------- a whole match

func _part_full() -> void:
	var started := Time.get_ticks_msec()
	var brain := RunnerBrain.new(_game.map, 2, 11)
	var notices: Array[KillNotice] = []
	_game.killed.connect(func(notice: KillNotice) -> void: notices.append(notice))
	check("opens in the countdown", _game.phase == Match.Phase.COUNTDOWN, _game.phase)
	check("six a side", _team(Teams.LANTERN).size() == 6 and _team(Teams.CORVANE).size() == 6, _game.fighters.size())
	var from := player.global_position
	var yaw := player.yaw
	hold([&"fire", &"sprint"], Vector2(0, 1))
	player.look(Vector2(30, 0))
	await ticks(120)
	check("countdown: cannot walk or shoot", player.global_position.distance_to(from) < 0.05 and player.state.shots == 0, player.global_position.distance_to(from))
	check("countdown: can look", absf(wrapf(player.yaw - yaw, -180.0, 180.0)) > 20.0, player.yaw - yaw)
	check("countdown: gun lowered", player.weapon.state == Weapon.State.STOWED, player.weapon.state)
	hold([])
	await ticks(200)
	check("play begins after five seconds", _game.phase == Match.Phase.PLAYING and _game.play_time < 0.5, _game.play_time)
	var replays := 0
	var watching := false
	var slowest_back := 0.0
	var fell_at := -1.0
	while _game.phase != Match.Phase.RESULT and Time.get_ticks_msec() - started < FULL_MOST_MS:
		player.script_buttons.clear()
		player.script_move = Vector2.ZERO
		if not player.down and not player.frozen:
			brain.think(player, 1.0 / 60.0)
		if player.down and fell_at < 0.0:
			fell_at = _game.play_time
		elif not player.down and fell_at >= 0.0:
			slowest_back = maxf(slowest_back, _game.play_time - fell_at)
			fell_at = -1.0
		if _game.replay.playing and not watching:
			replays += 1
		watching = _game.replay.playing
		await get_tree().physics_frame
		if Engine.get_physics_frames() % 1200 == 0:
			print("      %.0f s of play, %s, %.0f s real" % [_game.play_time, _game.scores, (Time.get_ticks_msec() - started) / 1000.0])
	check("reaches the end screen", _game.phase == Match.Phase.RESULT, "%.0f s of play in %.0f s" % [_game.play_time, (Time.get_ticks_msec() - started) / 1000.0])
	check("end screen is up", main.match_hud.end_screen.visible)
	check("time runs at its own pace again", Engine.time_scale == 1.0, Engine.time_scale)
	check("kill replays played", replays > 0, "%d, longest wait to respawn %.1f s" % [replays, slowest_back])
	_totals(notices)


func _totals(notices: Array[KillNotice]) -> void:
	var limit := _game.setup.score_limit()
	for team: int in [Teams.LANTERN, Teams.CORVANE]:
		var kills := 0
		for who in _team(team):
			kills += who.kills
		var told := notices.filter(func(n: KillNotice) -> bool: return n.killer != null and n.killer.team == team).size()
		check("%s: score is 100 a kill" % Teams.NAMES[team], _game.scores[team] == kills * 100 and kills == told, "%d from %d kills" % [_game.scores[team], kills])
	var deaths := 0
	var kills := 0
	var nobodys := 0
	for who in _game.fighters:
		deaths += who.deaths
		kills += who.kills
		var mine := notices.filter(func(n: KillNotice) -> bool: return n.killer == who).size()
		var own := notices.filter(func(n: KillNotice) -> bool: return n.victim == who).size()
		if mine != who.kills or own != who.deaths or who.score != who.kills * 100 + who.assists * Match.ASSIST_POINTS:
			check("%s's line adds up" % who.display_name, false, [who.kills, mine, who.deaths, own, who.score])
	for notice in notices:
		nobodys += int(notice.killer == null)
	check("every death is a kill or an accident", deaths == kills + nobodys, "%d deaths, %d kills, %d accidents" % [deaths, kills, nobodys])
	var top := maxi(_game.scores[Teams.LANTERN], _game.scores[Teams.CORVANE])
	check("ends at the limit or on time", top >= limit or _game.time_left() <= 0.0, "%d of %d, %.0f s left" % [top, limit, _game.time_left()])
	var expected := Teams.LANTERN if _game.scores[Teams.LANTERN] > _game.scores[Teams.CORVANE] else Teams.CORVANE
	check("the higher score wins", _game.winner == expected or _game.scores[1] == _game.scores[2], [_game.winner, _game.scores])


func _team(team: int) -> Array[Fighter]:
	return _game.fighters.filter(func(who: Fighter) -> bool: return who.team == team)


# ---------------------------------------------------------------- the rules

## Start play at once, with everyone standing still until told otherwise.
func _still() -> void:
	_game.countdown = 0.0
	await ticks(5)
	for who in _game.fighters:
		who.frozen = who != player
		who.health.regenerates = false
	await ticks(40)


func _hurt(victim: Fighter, by: Fighter, amount: float, zone: StringName = &"chest") -> Health.Result:
	var hit := HitInfo.new()
	hit.damage = amount
	hit.zone = zone
	hit.shooter = by
	hit.weapon = by.weapon.data if by else null
	return victim.health.apply(hit)


func _part_rules() -> void:
	var notices: Array[KillNotice] = []
	_game.killed.connect(func(notice: KillNotice) -> void: notices.append(notice))
	var popups: Array = []
	Events.score_popup.connect(func(points: int, reason: String) -> void: popups.append([points, reason]))
	await _still()
	var friends := _team(player.team)
	var foes := _team(Teams.other(player.team))
	friends.erase(player)

	var before := friends[0].health.current
	_hurt(friends[0], player, 500.0)
	check("friendly fire does nothing", friends[0].health.current == before and not friends[0].down, friends[0].health.current)

	_hurt(foes[0], friends[0], 45.0)
	_hurt(foes[0], friends[1], 39.0)
	_hurt(foes[0], player, 100.0, &"head")
	check("the kill goes to who finished it", player.kills == 1 and foes[0].deaths == 1 and _game.scores[player.team] == 100, [player.kills, _game.scores])
	check("40 or more damage is an assist", friends[0].assists == 1 and friends[0].score == Match.ASSIST_POINTS, friends[0].assists)
	check("less is not", friends[1].assists == 0, friends[1].assists)
	check("headshot and first blood are said", popups.size() == 1 and popups[0][0] == 100 and "First blood" in popups[0][1] and "Headshot" in popups[0][1], popups)

	_hurt(foes[1], player, 200.0)
	check("two quick kills are a double", "Double kill" in popups[-1][1], popups[-1][1])
	check("streak counts", player.streak == 2, player.streak)

	_hurt(player, foes[2], 200.0)
	check("killed: card says who and with what", _game.died_to != null and _game.died_to.killer == foes[2] and _game.died_to.weapon_words() == foes[2].weapon.data.display_name, _game.died_to.weapon_words())
	check("death ends the streak", player.streak == 0)
	await ticks(60)
	check("still down after one second", player.down)
	await ticks(60)
	check("kill cam starts", _game.replay.playing, _game.replay.time)
	check("dead player is not brought back under it", player.down)
	await ticks(30)
	_game.skip_replay()
	check("skipping stops it", not _game.replay.playing)
	await ticks(40)
	check("back after three seconds", not player.down, _game.play_time)
	_hurt(foes[2], player, 200.0)
	check("revenge is said", "Revenge" in popups[-1][1], popups[-1][1])

	var frag := HitInfo.new()
	frag.damage = 500.0
	frag.shooter = player
	frag.weapon = Fighter.FRAG
	var score: int = _game.scores[player.team]
	var kills := player.kills
	player.health.apply(frag)
	check("your own grenade scores for nobody", _game.scores[player.team] == score and player.kills == kills and notices[-1].killer == null, _game.scores)
	await ticks(200)
	check("no kill cam for that, back on time", not player.down)
	_hurt(friends[2], foes[3], 200.0)
	await ticks(250)

	_armoury()
	await _everyone_back()
	await _clock_runs_out()


func _armoury() -> void:
	player.weapon.ammo = 7
	var held := player.weapons[0].data.id
	_game.armoury_opened()
	player.give(0, Arsenal.data(&"ak74u"))
	Loadout.choose(Arsenal.data(&"ak74u"))
	_game.armoury_closed()
	check("armoury: the gun in hand stays", player.weapons[0].data.id == held, player.weapons[0].data.id)
	_hurt(player, _team(Teams.other(player.team))[0], 200.0)


## Kill everyone over and over and see that each comes back whole.
func _everyone_back() -> void:
	await ticks(60 * 7)
	check("armoury: the new gun comes with the next life", player.weapons[0].data.id == &"ak74u", player.weapons[0].data.id)
	var bad: PackedStringArray = []
	for round_number in 5:
		for who in _game.fighters:
			if not who.down:
				_hurt(who, null, 1000.0)
		await ticks(80)
		_game.skip_replay()
		await ticks(60 * 5)
		for who in _game.fighters:
			var whole := not who.down and who.health.current == who.health.maximum and who.collision_layer == 2
			var armed := who.weapon.data != null and who.weapon.ammo > 0 and who.weapon.is_out()
			var bodied: bool = who == player or who.find_children("*", "SoldierBody", true, false).any(
					func(body: Node) -> bool: return (body as Node3D).visible)
			if not (whole and armed and bodied):
				bad.append("%s %s %s %s" % [who.display_name, whole, armed, bodied])
		var closest := INF
		for a in _game.fighters:
			for b in _game.fighters:
				if a != b:
					closest = minf(closest, a.global_position.distance_to(b.global_position))
		if closest < 0.7:
			bad.append("two on one spot: %.2f" % closest)
	check("everyone back with a body and a gun, apart", bad.is_empty(), bad)


func _clock_runs_out() -> void:
	var mine: int = _game.scores[player.team]
	var theirs: int = _game.scores[Teams.other(player.team)]
	_game.play_time = _game.setup.seconds() - 0.5
	await ticks(60)
	var expected := Teams.NONE if mine == theirs else (player.team if mine > theirs else Teams.other(player.team))
	check("time running out ends it", _game.phase == Match.Phase.ENDING and _game.winner == expected, [_game.phase, _game.winner])
	var total: int = _game.scores[1] + _game.scores[2]
	_hurt(_team(player.team)[1], _team(Teams.other(player.team))[0], 500.0)
	check("no points after the end", _game.scores[1] + _game.scores[2] == total)
	await ticks(60 * 12)
	check("then the result", _game.phase == Match.Phase.RESULT and Engine.time_scale == 1.0, _game.phase)


# ---------------------------------------------------------------- where people come back

func _part_spawns() -> void:
	await _still()
	seed(3)
	var navigation := _game.map.region.get_navigation_map()
	var space := _game.map.get_world_3d().direct_space_state
	var in_sight := 0
	var could_not := 0
	var crowded := 0
	var wrong_side_near_enemy := 0
	var started := Time.get_ticks_usec()
	var spent := 0
	for draw in DRAWS:
		# A new scene every few draws: everyone somewhere else on the walkable ground.
		if draw % 4 == 0:
			for who in _game.fighters:
				who.global_position = NavigationServer3D.map_get_random_point(navigation, 1, true) - Vector3.UP * 0.2
		_game.spawner.forget_claims()
		var who := _game.fighters[draw % _game.fighters.size()]
		var clock := Time.get_ticks_usec()
		var at := _game.spawner.pick(who, _game.fighters).origin
		spent += Time.get_ticks_usec() - clock
		for other in _game.fighters:
			if other != who and other.global_position.distance_to(at) < 1.0:
				crowded += 1
		if _game.spawner.seen(space, at, who, _game.fighters):
			in_sight += 1
			var hidden := _game.map.spawns.any(func(spawn: BattleMap.Spawn) -> bool:
				return not _game.spawner.seen(space, spawn.at.origin, who, _game.fighters))
			could_not += int(not hidden)
		for other in _game.fighters:
			if not Teams.friends(who, other) and other.global_position.distance_to(at) < 5.0:
				wrong_side_near_enemy += 1
				break
	check("in an enemy's sight under 1 in 100", in_sight - could_not < DRAWS / 100, "%d of %d seen; %d of those had no hidden spot" % [in_sight, DRAWS, could_not])
	print("      %.1f %% of draws had enemies watching every free spot" % (100.0 * could_not / DRAWS))
	check("never on top of someone", crowded == 0, crowded)
	check("within 5 m of an enemy under 2 in 100", wrong_side_near_enemy < DRAWS / 50, wrong_side_near_enemy)
	print("      %.2f ms a choice (%.0f s for the part)" % [spent / 1000.0 / DRAWS, (Time.get_ticks_usec() - started) / 1e6])
	# Sides swap by themselves: push one team into the other's end.
	var side := player.team
	var theirs := _game.map.spawns.filter(func(spawn: BattleMap.Spawn) -> bool: return spawn.side == side)
	var n := 0
	for who in _game.fighters:
		if who.team != side:
			who.global_position = (theirs[n] as BattleMap.Spawn).at.origin
			n += 1
		else:
			who.global_position = Vector3(0.0, -100.0, 0.0)
			who.down = true
	_game.spawner.forget_claims()
	var away := 0
	for i in 100:
		var spot := _game.spawner.pick(player, _game.fighters)
		var nearest := INF
		for who in _game.fighters:
			if who.team != side:
				nearest = minf(nearest, who.global_position.distance_to(spot.origin))
		away += int(nearest > 15.0)
		_game.spawner.forget_claims()
	check("pushed out of their end, a team comes back elsewhere", away >= 99, away)
	# Twelve at once never share a spot.
	for who in _game.fighters:
		who.down = true
	var spots: Array[Vector3] = []
	for who in _game.fighters:
		who.down = false
		spots.append(_game.spawner.pick(who, _game.fighters).origin)
		who.global_position = spots[-1]
	var closest := INF
	for i in spots.size():
		for j in i:
			closest = minf(closest, spots[i].distance_to(spots[j]))
	check("twelve at once, all apart", closest > 1.0, "%.1f m" % closest)


# ---------------------------------------------------------------- the recording

func _part_recorder() -> void:
	await _still()
	var recorder := _game.recorder
	var who := _game.fighters[1]
	var other := _game.fighters[2]
	var marks: Array = []
	# Twenty seconds: longer than the recording holds.
	for i in 60 * 20:
		who.global_position = Vector3(-10.0 + i * 0.01, 0.02, 12.0)
		if i == 900:
			Events.shot_fired.emit(who, who.eyes(), 1.0)
		await get_tree().physics_frame
		if i % 100 == 99:
			marks.append([recorder.clock, who.state.at])
	check("holds twelve seconds", absf(recorder.newest() - recorder.oldest() - Recorder.SECONDS) < 0.1, recorder.newest() - recorder.oldest())
	check("has wrapped round", recorder.written > Recorder.FRAMES, recorder.written)
	var seen := BodyState.new()
	var worst := 0.0
	var checked := 0
	for mark: Array in marks:
		if mark[0] > recorder.oldest() and mark[0] < recorder.newest():
			recorder.sample(1, mark[0], seen)
			worst = maxf(worst, seen.at.distance_to(mark[1]))
			checked += 1
	check("reads back where they were", checked > 5 and worst < 0.02, "%.4f m over %d moments" % [worst, checked])
	recorder.sample(1, 0.0, seen)
	check("too early gives the oldest held", seen.at.distance_to(recorder.state_of(1, recorder.written - Recorder.FRAMES).at) < 0.001)
	var order := true
	for i in range(recorder.written - Recorder.FRAMES + 1, recorder.written):
		order = order and recorder.frame_times[i % Recorder.FRAMES] > recorder.frame_times[(i - 1) % Recorder.FRAMES]
	check("frames stay in order across the seam", order)
	for i in Recorder.SHOTS + 40:
		Events.shot_fired.emit(other, other.eyes(), 1.0)
	check("shot list wraps", recorder.shots_written > Recorder.SHOTS and recorder.shot_by[(recorder.shots_written - 1) % Recorder.SHOTS] == 2, recorder.shots_written)
	var objects := Performance.get_monitor(Performance.OBJECT_COUNT)
	var memory := OS.get_static_memory_usage()
	var clock := Time.get_ticks_usec()
	for i in 1200:
		recorder._physics_process(1.0 / 60.0)
	var cost := (Time.get_ticks_usec() - clock) / 1200.0
	check("recording makes no new objects", Performance.get_monitor(Performance.OBJECT_COUNT) == objects, Performance.get_monitor(Performance.OBJECT_COUNT) - objects)
	check("nor takes more memory", OS.get_static_memory_usage() - memory < 4096, OS.get_static_memory_usage() - memory)
	print("      %.1f us a tick to record 12; about %d KB set aside" % [cost, recorder.room() / 1024])
	_game.replay.play(1, recorder.newest() - 3.0, recorder.newest())
	await ticks(20)
	check("replay hides the living", not player.visible and _game.replay.playing)
	await ticks(200)
	_game.replay.stop()
	check("and shows them again", player.visible and player.camera.current)


# ---------------------------------------------------------------- in and out

func _part_leave() -> void:
	var setup := _game.setup.copy()
	var counts: Array = []
	for i in 6:
		main.game.countdown = 0.0
		# A fight with grenades in the air, then away in the middle of it.
		await ticks(100)
		main.player.scripted = true
		main.player.script_buttons = {&"grenade": true}
		await ticks(30)
		main.player.script_buttons = {}
		var victim: Fighter = main.game.fighters[1]
		_hurt(victim, main.game.fighters[-1], 500.0)
		await ticks(10)
		main.open_start_screen()
		await ticks(20)
		counts.append([Performance.get_monitor(Performance.OBJECT_NODE_COUNT), Performance.get_monitor(Performance.OBJECT_ORPHAN_NODE_COUNT),
				Events.fighter_died.get_connections().size(), Events.shot_fired.get_connections().size(),
				Performance.get_monitor(Performance.OBJECT_COUNT)])
		await main.start_match(setup)
	print("      nodes, orphans, listeners (died, shots), objects after each leave:")
	for row: Array in counts:
		print("      ", row)
	check("no nodes left behind", counts[-1][0] <= counts[1][0] and counts[-1][1] <= counts[1][1], [counts[1], counts[-1]])
	check("no listeners left behind", counts[-1][2] == counts[1][2] and counts[-1][3] == counts[1][3], counts[-1])
	check("objects do not pile up", counts[-1][4] - counts[1][4] < 200, counts[-1][4] - counts[1][4])
	check("and a sixth match runs", main.game.phase == Match.Phase.COUNTDOWN and main.game.fighters.size() == 12, main.game.phase)


# ---------------------------------------------------------------- pictures

## Every screen of a match and the way into it. Run without --headless, with --out=<folder>.
func _part_pictures() -> void:
	Settings.put(&"render_scale", 1.0)
	await ticks(100)
	await snap("01_intro")
	await _still()
	var friends := _team(player.team)
	var foes := _team(Teams.other(player.team))
	friends.erase(player)
	# A few kills for the feed and the score, one of them far off and in the head.
	_hurt(foes[1], friends[1], 200.0)
	_hurt(friends[2], foes[2], 200.0)
	_hurt(foes[3], player, 200.0, &"head")
	var view := _open_view()
	_stand(player, view, 0.0, 0.0, false)
	_stand(friends[0], view, 5.0, -1.2, true)
	_stand(friends[3], view, 8.0, 1.8, false)
	_stand(foes[0], view, 15.0, -0.5, true)
	Events.shot_fired.emit(foes[0], foes[0].eyes(), 1.0)
	await ticks(25)
	await snap("02_play")
	main.match_hud.scoreboard.forced = true
	await ticks(5)
	await snap("03_scoreboard")
	main.match_hud.scoreboard.forced = false
	# Long enough that the replay does not reach back into the countdown.
	await ticks(200)
	_hurt(player, foes[0], 200.0)
	await ticks(40)
	await snap("04_killed")
	await ticks(100)
	await snap("05_killcam")
	await ticks(250)
	_stand(player, view, 0.0, 0.0, false)
	main._hud.menu.pause()
	await ticks(20)
	await snap("06_pause")
	main._hud.menu.close()
	await ticks(10)
	_stand(foes[0], view, 8.0, 0.0, true)
	_hurt(foes[0], player, 200.0)
	await ticks(20)
	_game.play_time = _game.setup.seconds()
	await ticks(20)
	await snap("07_victory")
	while _game.phase == Match.Phase.ENDING:
		await ticks(5)
	await ticks(60)
	await snap("08_final_kill")
	while _game.phase != Match.Phase.RESULT:
		await ticks(5)
	await ticks(60)
	await snap("09_result")
	main.open_start_screen()
	await ticks(60)
	await snap("10_start")
	main.start_screen.show_page(1)
	await ticks(30)
	await snap("11_setup")
	main.start_screen.show_page(2)
	await ticks(90)
	await snap("12_armoury")


## Somewhere open to line people up: the start of the longest clear run from a spawn of the player's side.
func _open_view() -> Transform3D:
	var space := _game.map.get_world_3d().direct_space_state
	var best := Transform3D.IDENTITY
	var longest := 0.0
	for spawn in _game.map.spawns:
		if spawn.side != player.team:
			continue
		for turn in 16:
			var facing := Basis(Vector3.UP, TAU * turn / 16.0)
			var from := spawn.at.origin + Vector3.UP * 1.0
			var clear := 40.0
			for side: float in [-1.6, 0.0, 1.6]:
				var start := from + facing.x * side
				var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(start, start - facing.z * 40.0, 1))
				if not hit.is_empty():
					clear = minf(clear, start.distance_to(hit.position))
			if clear > longest:
				longest = clear
				best = Transform3D(facing, spawn.at.origin)
	return best


## Stand someone "ahead" metres along the view and "across" to the side, facing back or away.
func _stand(who: Fighter, view: Transform3D, ahead: float, across: float, towards: bool) -> void:
	var at := view * Vector3(across, 0.02, -ahead)
	var facing := view.basis.rotated(Vector3.UP, PI) if towards else view.basis
	who.teleport(Transform3D(facing, at))
# ---------------------------------------------------------------- what it costs

## Frame time and 2D draw calls with the match's display on and off. Run without --headless.
func _part_cost() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	await _still()
	var sums := {true: 0.0, false: 0.0}
	var calls := {true: 0, false: 0}
	for turn in 8:
		var shown := turn % 2 == 0
		main.match_hud.visible = shown
		main.match_hud.process_mode = Node.PROCESS_MODE_INHERIT if shown else Node.PROCESS_MODE_DISABLED
		await ticks(20)
		var clock := Time.get_ticks_usec()
		for i in 60:
			await RenderingServer.frame_post_draw
		sums[shown] += (Time.get_ticks_usec() - clock) / 60000.0 / 4.0
		calls[shown] = get_viewport().get_render_info(Viewport.RENDER_INFO_TYPE_CANVAS, Viewport.RENDER_INFO_DRAW_CALLS_IN_FRAME)
	print("frame with the match display %.2f ms, without %.2f ms; 2D draw calls %d and %d" % [sums[true], sums[false], calls[true], calls[false]])
	var clock := Time.get_ticks_usec()
	for i in 600:
		_game._physics_process(0.0)
		_game.recorder._physics_process(0.0)
	print("match and recorder: %.1f us a tick" % ((Time.get_ticks_usec() - clock) / 600.0))


# ---------------------------------------------------------------- the other modes

## Leave whatever is on and start a Short match of this mode, six a side, the player on Lantern.
func _switch(mode: int) -> void:
	var setup := _game.setup.copy()
	setup.mode = mode
	await main.start_match(setup)
	_game = main.game
	player = main.player
	player.scripted = true
	player.equip(Kit.new())


## Everyone out of the way, at their own end.
func _clear_away() -> void:
	for who in _game.fighters:
		if not who.down:
			_game.spawner.forget_claims()
			who.teleport(_game.spawner.opening(who.team))


func _put(who: Fighter, at: Vector3) -> void:
	who.teleport(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.05))


## Play to the end of the match, the player steered by the simple brain.
func _play_out(most_ms: int, each: Callable = Callable()) -> void:
	var started := Time.get_ticks_msec()
	var brain := RunnerBrain.new(_game.map, 2, 11)
	while _game.phase != Match.Phase.RESULT and Time.get_ticks_msec() - started < most_ms:
		player.script_buttons.clear()
		player.script_move = Vector2.ZERO
		if not player.down and not player.frozen:
			brain.think(player, 1.0 / 60.0)
		if each.is_valid():
			each.call()
		await get_tree().physics_frame


func _part_zone() -> void:
	await _switch(MatchSetup.Mode.ZONE)
	var mode := _game as ZoneMode
	var popups: Array = []
	Events.score_popup.connect(func(points: int, reason: String) -> void: popups.append([points, reason]))
	await _still()
	mode.moves_in = 1000.0
	_clear_away()
	var friends := _team(player.team)
	var foes := _team(Teams.other(player.team))
	friends.erase(player)
	var them := Teams.other(player.team)
	await ticks(10)
	check("zone: nobody inside, nobody scores", mode.scores[1] == 0 and mode.scores[2] == 0 and mode.holder == Teams.NONE, mode.scores)
	_put(player, mode.zone().at)
	await ticks(185)
	check("zone: alone inside, a point a second", mode.scores[player.team] == 3 and mode.holder == player.team, mode.scores)
	check("zone: ten a second to who holds it", player.score == 30, player.score)
	_put(foes[0], mode.zone().at + Vector3(1.2, 0.0, 0.0))
	await ticks(180)
	check("zone: both inside, nobody scores", mode.contested and mode.scores[player.team] == 3 and mode.scores[them] == 0, mode.scores)
	check("zone: marker warns", mode.marks()[0].alarm and mode.marks()[0].verb == "Contested", mode.marks()[0].verb)
	_hurt(foes[0], player, 500.0)
	check("zone: 50 more for a kill there", popups.any(func(p: Array) -> bool: return p[0] == 50), popups)
	_put(player, _game.spawner.opening(player.team).origin)
	_put(foes[1], mode.zone().at)
	await ticks(125)
	check("zone: theirs when only they are in it", mode.scores[them] == 2, mode.scores)
	_put(foes[1], _game.spawner.opening(them).origin)
	mode.moves_in = 10.3
	await ticks(30)
	var next := mode.coming
	check("zone: next one shown 10 s early", next >= 0 and next != mode.current and mode.marks().size() == 2, [mode.current, next])
	await ticks(610)
	check("zone: it moves to the one shown", mode.current == next and mode.coming < 0 and mode.moves_in > 58.0, [mode.current, mode.moves_in])
	var repeats := 0
	var seen := {}
	for i in 40:
		var was := mode.current
		mode.moves_in = 0.001
		await ticks(3)
		repeats += int(was == mode.current)
		seen[mode.current] = true
	check("zone: never the same twice, all four come", repeats == 0 and seen.size() == mode.map.zones.size(), [repeats, seen.keys()])
	mode.moves_in = 1000.0
	var inside := 0
	var far := 0.0
	for i in 60:
		var who := friends[i % friends.size()]
		_game.spawner.forget_claims()
		var at := mode._near_spawn(who).origin
		inside += int(mode.zone().holds(at))
		far += at.distance_to(mode.zone().at) / 60.0
		who.global_position = at
	check("zone: come back near it, never inside", inside == 0 and far < 38.0, "%.1f m on average, %d inside" % [far, inside])
	_clear_away()
	_game.scores[player.team] = _game.setup.score_limit() - 1
	_put(player, mode.zone().at)
	await ticks(70)
	check("zone: ends at the points", mode.phase == Match.Phase.ENDING and mode.winner == player.team, [mode.phase, mode.scores])
	await _switch(MatchSetup.Mode.ZONE)
	mode = _game as ZoneMode
	await _still()
	_game.scores[them] = 7
	_game.play_time = _game.setup.seconds() - 0.3
	await ticks(40)
	check("zone: ends on time, more points wins", mode.phase == Match.Phase.ENDING and mode.winner == them, [mode.phase, mode.winner])
	await _zone_match()


## A whole Short match of Zone with six a side.
func _zone_match() -> void:
	await _switch(MatchSetup.Mode.ZONE)
	var mode := _game as ZoneMode
	_game.countdown = 0.0
	var held := [0, 0, 0, 0]
	var probe := [0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0, 0.0]
	await _play_out(420000, func() -> void:
		if mode.phase != Match.Phase.PLAYING:
			return
		held[3 if mode.contested else mode.holder] += 1
		if Engine.get_physics_frames() % 30 == 0:
			for who in mode.fighters:
				var bot := who as Bot
				if bot and not bot.down:
					probe[bot.brain.mode] += 1.0
					probe[6] += 1.0
					probe[7] += float(mode.zone().holds(bot.global_position))
					probe[8] += bot.global_position.distance_to(mode.zone().at))
	print("      modes job/hunt/watch/fight/cover/flee ", probe.slice(0, 6).map(func(v: float) -> int: return int(v * 100 / probe[6])), " inside %.0f %%, %.1f m off" % [probe[7] * 100 / probe[6], probe[8] / probe[6]])
	var total: int = maxi(held[0] + held[1] + held[2] + held[3], 1)
	print("      held by nobody %d %%, Lantern %d %%, Corvane %d %%, both %d %%" % [held[0] * 100 / total, held[1] * 100 / total, held[2] * 100 / total, held[3] * 100 / total])
	var kills := 0
	for who in mode.fighters:
		kills += who.kills
	check("zone match: reaches the end", mode.phase == Match.Phase.RESULT, "%.0f s of play, %s, %d kills" % [mode.play_time, mode.scores, kills])
	check("zone match: somebody holds it", (held[1] + held[2]) * 100 / total >= 35, (held[1] + held[2]) * 100 / total)
	check("zone match: both sides score", mode.scores[1] > 10 and mode.scores[2] > 10, mode.scores)
