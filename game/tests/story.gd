extends TestDriver
## Proof for the story engine: a robot plays level 1 in fast time.
## godot --headless --fixed-fps 60 --path game -- --test=story --part=quiet
## Parts: quiet (beats 1 to 3 by stealth), fight (the dock), end (hut and lamp), loud (the sheds by force),
## die (dies at each checkpoint), flare (lets them light it), ahead, dawdle, pictures (needs a window and --out=).
## Several may be named with commas.

const Set := preload("res://story/levels/level1/set.gd")
const SAVE := "user://story_test.cfg"
## The order the lines must be heard in on a quiet run.
const QUIET_LINES: Array[StringName] = [&"l1_010", &"l1_050", &"l1_090", &"l1_110", &"l1_120", &"l1_180",
		&"l1_190", &"l1_200", &"l1_230", &"l1_240", &"l1_260", &"l1_270", &"l1_280", &"l1_320", &"l1_330", &"l1_360",
		&"l1_370", &"l1_380", &"l1_390", &"l1_410", &"l1_440", &"l1_450", &"l1_460", &"l1_480"]

## Part name to its checkpoint: beat, memory, where the player stands.
const FROM := {"loud": [2, {}, Vector3(-25.2, 0.05, -9.2)], "fight": [3, {"at_office": true}, Vector3(-3.0, 0.05, 13.6)],
		"end": [4, {"truck": true}, Vector3(1.0, 0.05, -9.6)]}

var mission: Mission
var campaign: Campaign
var _passed := 0
var _failed := 0
var _part := "quiet"


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
			DirAccess.make_dir_recursive_absolute(out)
		elif argument.begins_with("--part="):
			_part = argument.trim_prefix("--part=")
	seed(7)
	main.leave()
	# Several parts may be named, with commas: each gets a fresh mission.
	for part in _part.split(","):
		_part = part
		print("--- ", part)
		await get_tree().process_frame
		DirAccess.remove_absolute(SAVE)
		campaign = Campaign.new(SAVE)
		# Straight to where the part begins, from that checkpoint.
		if FROM.has(_part):
			var from: Array = FROM[_part]
			campaign.checkpoints[1] = {"beat": from[0], "memory": from[1].duplicate(), "at": Transform3D(Basis.IDENTITY, from[2])}
		await _start()
		await _run()
		hold([])
		mission.queue_free()
		await get_tree().process_frame
	print("\n%d passed, %d failed" % [_passed, _failed])
	finish(1 if _failed > 0 else 0)


func _start() -> void:
	mission = campaign.start(1, true)
	add_child(mission)
	player = mission.player
	player.scripted = true
	# The robot need not hear each word out.
	mission.voice.hurry = 0.3
	await until(func() -> bool: return mission.checkpoint_state.has("beat") and not mission.screen.briefing_up(), 15.0)


func check(label: String, ok: bool, seen: Variant = "") -> void:
	_passed += int(ok)
	_failed += int(not ok)
	print("%s  %-52s %s  (%.0f s of game, %.0f s real)" % ["ok  " if ok else "FAIL", label, seen, mission.clock, Time.get_ticks_msec() / 1000.0])


func until(condition: Callable, most: float = 30.0) -> bool:
	for i in int(most * 60.0):
		if condition.call():
			return true
		await get_tree().physics_frame
	return false


func said(id: StringName) -> bool:
	return id in mission.voice.heard


func wait_line(id: StringName) -> void:
	if not await until(func() -> bool: return said(id), 90.0):
		check("line %s is heard" % id, false, mission.voice.heard.slice(-4))


func face(point: Vector3) -> void:
	var off := point - player.eyes()
	player.yaw = rad_to_deg(atan2(-off.x, -off.z))
	player.pitch = rad_to_deg(atan2(off.y, Vector2(off.x, off.z).length()))


## Walk there by the paths bots use, which know the doors and what is in the way.
func go(point: Vector3, buttons: Array = []) -> void:
	var path := BotWorld.of(mission).path(player.global_position, point)
	for at in path.slice(1):
		await walk(at, buttons, 15.0)
	if path.size() < 2:
		print("      no path from %s to %s" % [player.global_position, point])
		await walk(point, buttons, 15.0)



## Walk in a straight line to a point.
func walk(point: Vector3, buttons: Array = [], most: float = 20.0) -> bool:
	for i in int(most * 60.0):
		var off := point - player.global_position
		if Vector2(off.x, off.z).length() < 0.45:
			hold([])
			return true
		face(Vector3(point.x, player.eyes().y, point.z))
		hold(buttons, Vector2(0.0, 1.0))
		await get_tree().physics_frame
	hold([])
	print("      stuck at %s going to %s" % [player.global_position, point])
	return false


func hold_use(most: float = 3.0) -> void:
	var was := mission.screen.bearings.size()
	for i in int(most * 60.0):
		hold([&"interact"])
		await get_tree().physics_frame
		if player.using == null and i > 90 or mission.screen.bearings.size() > was:
			break
	hold([])
	await ticks(5)


func shoot(man: Sentry) -> void:
	player.switch_to(1)
	await ticks(60)
	for i in 14:
		if man.down:
			break
		face(man.global_position + Vector3.UP * lerpf(1.62, 1.0, man.level))
		hold([&"fire", &"aim"] if i % 2 == 0 else [&"aim"])
		await ticks(10)
	hold([])


# ---------------------------------------------------------------- playing the beats

func play_slip() -> void:
	await walk(Vector3(-28.6, 0, 5.0))
	await walk(Vector3(-28.6, 0, 3.2), [&"sprint"])
	hold([&"sprint", &"crouch"], Vector2(0, 1))
	await ticks(3)
	hold([], Vector2.ZERO)
	await ticks(60)
	hold([&"prone"])
	await ticks(30)
	await walk(Vector3(-28.6, 0, -1.4))
	for i in 240:
		face(Vector3(-28.6, player.eyes().y, -9.0))
		hold([&"jump"] if i % 20 < 10 else [], Vector2(0, 1))
		await get_tree().physics_frame
		if player.global_position.z < Set.LEDGE_Z - 1.1:
			break
	hold([])
	await ticks(60)
	check("over the chain and the ladder", player.global_position.z < Set.LEDGE_Z - 0.9, player.global_position)
	await wait_line(&"l1_090")
	await until(func() -> bool: return player.usable != null or mission.screen.compass, 20.0)
	for spot: Vector3 in [Set.TOWER, Set.BEACON]:
		await until(func() -> bool:
			face(spot)
			return player.usable != null, 15.0)
		await hold_use()
	check("two bearings taken", mission.screen.bearings.size() == 2, mission.screen.bearings)
	await wait_line(&"l1_110")
	await ticks(200)
	await walk(Vector3(-28.4, 0, -8.8))
	await walk(Vector3(-25.2, 0, -9.2))


func play_check_in() -> void:
	await until(func() -> bool: return mission.radio_channel == 8 and player.usable != null, 90.0)
	check("the dial shows eight and F is offered", mission.radio_channel == 8 and player.usable != null, mission.radio_channel)
	await hold_use()
	await wait_line(&"l1_190")


func play_sheds_quiet() -> void:
	var at_beat := mission.beat
	await until(func() -> bool: return mission.beat == 2 and not mission.groups.is_empty(), 60.0)
	check("three guards are out", mission.groups.size() == 1 and mission.groups[0].alive().size() == 3, at_beat)
	mission.alarm.connect(func(_at: Vector3) -> void: print("      alarm with the player at %s, guards at %s" % [player.global_position, mission.groups[0].alive().map(func(man: Sentry) -> Vector3: return man.global_position)]))
	# The robot is put down past the crates of the west yard, which it cannot walk round by itself.
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(-24.6, 0.05, 13.6)))
	await ticks(60)
	# Round the back of the nets and in at the shed's side door, low and silent.
	for point: Vector3 in [Vector3(-24.8, 0, 13.8), Vector3(-19, 0, 15.9), Vector3(-15.5, 0, 18.7), Vector3(-12.5, 0, 18.7),
			Vector3(-9.5, 0, 14), Vector3(-4.5, 0, 13.8), Vector3(-3.0, 0, 14.6)]:
		await go(point, [&"crouch"])
	check("nobody raised the alarm", not mission.alarmed, mission.alarmed)


func play_sheds_loud() -> void:
	await until(func() -> bool: return mission.beat == 2 and not mission.groups.is_empty(), 60.0)
	player.health.maximum = 100000.0
	player.health.current = 100000.0
	face(Vector3(-10, 1.0, 7.4))
	await ticks(60)
	hold([&"fire"])
	await ticks(20)
	hold([])
	check("a loud shot raises the alarm", await until(func() -> bool: return mission.alarmed, 3.0))
	await wait_line(&"l1_520")
	var died := 0
	for i in 40:
		var left: Array[Sentry] = []
		for each in mission.groups:
			left.append_array(each.alive())
		if left.is_empty():
			break
		# The robot does not hunt round corners: it finishes each in turn.
		var hit := HitInfo.new()
		hit.damage = 500.0
		hit.shooter = player
		left[0].health.apply(hit)
		died += 1
		await ticks(20)
	check("seven come, never more than twelve fighting", died >= 6 and mission.alive_count() <= Mission.MOST_ALIVE, died)


func play_office() -> void:
	await go(Vector3(-4.5, 0, 13.8), [&"crouch"])
	await go(Vector3(-3.0, 0, 13.6), [&"crouch"])
	await wait_line(&"l1_230")
	await until(func() -> bool: return mission.radio_channel == 8 and player.usable != null, 40.0)
	await hold_use()
	await wait_line(&"l1_260")
	check("the office leads on to the dock", await until(func() -> bool: return mission.beat == 3, 30.0), mission.beat)


func armour() -> void:
	player.health.maximum = 100000.0
	player.health.current = 100000.0


## Down every one of them that is out, one at a time, as the robot cannot hunt round corners.
func finish_off(most: float = 60.0) -> int:
	var died := 0
	for i in int(most * 3.0):
		var left: Array[Sentry] = []
		for each in mission.groups:
			left.append_array(each.alive().filter(func(man: Sentry) -> bool: return not man.surrendered))
		if left.is_empty() and mission.groups.all(func(g: StoryGroup) -> bool: return g.waiting.is_empty()):
			break
		if not left.is_empty():
			var hit := HitInfo.new()
			hit.damage = 500.0
			hit.shooter = player
			left[0].health.apply(hit)
			died += 1
		await ticks(20)
	return died


## Look at a thing and fire the gun in hand at it until "done", at most a few rounds.
func shoot_at(spot: Vector3, done: Callable) -> bool:
	player.switch_to(0)
	await ticks(50)
	for i in 30:
		if done.call():
			break
		face(spot)
		hold([&"fire", &"aim"] if i % 3 == 0 else [&"aim"])
		await ticks(6)
	hold([])
	return done.call()


func post(of: String) -> StoryGroup:
	for each in mission.groups:
		if each.name == of:
			return each
	return StoryGroup.new()


func play_dock() -> void:
	armour()
	var began := mission.clock
	await go(Vector3(0.9, 0, 11.0))
	await go(Vector3(1.0, 0, 8.6))
	check("stepping out starts the fight", await until(func() -> bool: return mission.alarmed, 10.0))
	await until(func() -> bool: return mission.alive_count() >= 9, 5.0)
	check("four (two after a fight) on the far lip, two on the planks", post("far lip").alive().size() in [2, 4] and post("crane walk").alive().size() == 2, [post("far lip").alive().size(), post("crane walk").alive().size()])
	await ticks(60 * 6)
	armour()
	var high: Array = post("crane walk").alive().map(func(man: Sentry) -> float: return snappedf(man.global_position.y, 0.1))
	check("the two up top stay up there", high.all(func(y: float) -> bool: return y > 2.0), high)
	await go(Vector3(-0.5, 0, -1.0))
	await ticks(30)
	armour()
	check("their truck comes halfway", await until(func() -> bool: return mission.get(&"truck") != null and mission.memory.get("truck", false), 12.0), player.global_position)
	await wait_line(&"l1_330")
	await until(func() -> bool: return mission.alive_count() >= 9, 10.0)
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(10.6, 0.05, -7.6)))
	await ticks(10)
	armour()
	check("a shot stops the loudspeaker", await shoot_at(Set.HORN + Vector3(0, 3.3, 0.14), func() -> bool: return mission.memory.get("horn_shot", false)), mission.voice.heard.slice(-3))
	check("four more off the truck", post("truck").spawned + post("truck").waiting.size() in [2, 4], post("truck").spawned)
	var died := await finish_off()
	check("never more than twelve fighting", died >= 4 and mission.alive_count() <= Mission.MOST_ALIVE, died)
	# The robot cannot climb out of the dry dock by itself.
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(1.0, 0.05, -9.6)))
	check("the fuel hut comes next", await until(func() -> bool: return mission.beat == 4, 20.0), mission.beat)
	print("      dock took %.0f s of game" % (mission.clock - began))


func play_hut() -> void:
	armour()
	await wait_line(&"l1_370")
	await until(func() -> bool: return mission.alive_count() >= 9, 10.0)
	check("two at the door and four by the truck", mission.groups.size() == 2 and mission.groups[0].alive().size() + mission.groups[1].alive().size() == 6)
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(1.0, 0.05, -8.6)))
	await ticks(10)
	armour()
	check("a shot on the yellow release drops the load", await shoot_at(Set.RELEASE, func() -> bool: return mission.memory.get("dropped", false) or mission.world_set.release.rotation.z > 0.5))
	await until(func() -> bool: return mission.memory.get("dropped", false), 6.0)
	await finish_off()
	await go(Set.PADLOCK * Vector3(1, 0, 1) + Vector3(-0.1, 0, 1.3))
	await until(func() -> bool:
		face(Set.PADLOCK)
		return player.usable != null, 8.0)
	await hold_use(3.0)
	check("the lock is cut and the lamp beat starts", await until(func() -> bool: return mission.beat == 5, 10.0), mission.beat)


func play_lamp() -> void:
	armour()
	await wait_line(&"l1_390")
	await wait_line(&"l1_410")
	var gade: Companion = mission.company.get(&"gade")
	for point: Vector3 in [Vector3(26.6, 0, -13.0), Vector3(28.6, 0, -4.0), Vector3(29.2, 0, 2.4)]:
		await go(point)
		await ticks(90)
	check("Gade walks to the lamp", await until(func() -> bool: return gade.global_position.distance_to(Vector3(29.2, 0, 1.2)) < 2.5, 40.0), gade.global_position)
	await wait_line(&"l1_450")
	for i in 3:
		await until(func() -> bool:
			face(Set.PUMP + Vector3(-0.12, 0.9, 0.1))
			return player.usable != null, 12.0)
		await hold_use(2.0)
		await ticks(50)
	check("three strokes light the lamp", await until(func() -> bool: return mission.world_set.lamp_light.light_energy > 2.5, 5.0), mission.world_set.lamp_light.light_energy)
	await wait_line(&"l1_480")
	check("level ends after the last line", await until(func() -> bool: return mission.over, 30.0), mission.beat)


func in_order(ids: Array[StringName]) -> String:
	var at := -1
	for id in ids:
		var next := mission.voice.heard.find(id)
		if next <= at:
			return String(id)
		at = next
	return ""


func die() -> void:
	var hit := HitInfo.new()
	hit.damage = 100000.0
	player.health.apply(hit)


## Die, and wait to be on your feet at the checkpoint again.
func die_and_return(where: String) -> void:
	var saved: Transform3D = mission.checkpoint_state.at
	var beat := mission.beat
	var before := mission.restarts
	var began := Engine.get_physics_frames()
	die()
	await until(func() -> bool: return mission.restarts > before and not player.down, 6.0)
	var took := (Engine.get_physics_frames() - began) / 60.0
	check("back within three seconds (%s)" % where, not player.down and took <= 3.0, took)
	await ticks(10)
	check("same beat, at the checkpoint (%s)" % where, mission.beat == beat and player.global_position.distance_to(saved.origin) < 1.0, "%d %s" % [mission.beat, player.global_position])
	var men := mission.get_children().filter(func(node: Node) -> bool: return node is Sentry and not node.is_queued_for_deletion()).size()
	check("nothing left behind (%s)" % where, men <= 7 and mission.company.size() <= 5, "%d men, %d friends" % [men, mission.company.size()])
	check("one attempt running (%s)" % where, mission.get_children().filter(func(node: Node) -> bool: return node is Mission.Take).size() == 1)


# ---------------------------------------------------------------- the parts

func _run() -> void:
	var began := Time.get_ticks_msec()
	await call(&"_part_" + _part)
	print("      %.0f s real" % ((Time.get_ticks_msec() - began) / 1000.0))


func _part_quiet() -> void:
	await play_slip()
	await play_check_in()
	await play_sheds_quiet()
	await play_office()
	lines_in_order("l1_010", "l1_260")
	check("objectives in order", mission.objectives.slice(0, 7) == ["Climb the ladder", "Fix your position", "Follow Marrow", "Check in",
			"Reach the harbour office", "Find Gade", "Check in"], mission.objectives)


func _part_fight() -> void:
	await play_dock()
	lines_in_order("l1_270", "l1_330")


func _part_end() -> void:
	await play_hut()
	await play_lamp()
	lines_in_order("l1_360", "l1_480")
	check("objectives in order", mission.objectives == ["Drop the load", "Cut the lock", "Follow Gade", "Pump the lamp"], mission.objectives)
	check("finishing opens level 2 and clears the checkpoint", campaign.unlocked == 2 and not campaign.checkpoints.has(1), campaign.unlocked)
	check("the save reads back, with how it went", Campaign.new(SAVE).unlocked == 2 and Campaign.new(SAVE).done.has(1), Campaign.new(SAVE).done)


func lines_in_order(first: String, last: String) -> void:
	var ids: Array[StringName] = []
	ids.assign(QUIET_LINES.filter(func(id: StringName) -> bool: return String(id) >= first and String(id) <= last))
	check("lines came in the script's order", in_order(ids) == "", in_order(ids))


func _part_loud() -> void:
	await play_sheds_loud()
	await play_office()


## Wait at the lock until the flare is carried to the door.
func _part_flare() -> void:
	mission.checkpoint_state = {"beat": 4, "memory": {"truck": true, "dropped": true}, "at": Transform3D(Basis.IDENTITY, Vector3(14.0, 0.05, -15.0))}
	die()
	await until(func() -> bool: return mission.restarts == 1 and not player.down, 6.0)
	await wait_line(&"l1_380")
	armour()
	# The friends would have shot them long before: here they are meant to last.
	for each in mission.groups:
		for man in each.alive():
			man.health.maximum = 100000.0
			man.health.current = 100000.0
	check("after 90 s one of them brings a flare", await until(func() -> bool: return mission.objective_text == "Stop the flare", 120.0), mission.objective_text)
	check("letting it reach the door fails, and starts again", await until(func() -> bool: return mission.restarts == 2 and not player.down, 40.0), mission.restarts)
	armour()
	check("back at the hut beat", mission.beat == 4, mission.beat)


func _part_die() -> void:
	await walk(Vector3(-28.6, 0, 5.0))
	await die_and_return("slip")
	check("the gate is shut again", mission.world_set.get(&"_gate_open") < 0.05, mission.world_set.get(&"_gate_open"))
	# On to each later checkpoint in turn, without replaying what leads there.
	mission.checkpoint_state = {"beat": 1, "memory": {}, "at": Transform3D(Basis.IDENTITY, Vector3(-25.2, 0.05, -9.2))}
	die()
	await until(func() -> bool: return mission.restarts == 2 and not player.down, 6.0)
	await ticks(90)
	await die_and_return("check-in, half said")
	mission.checkpoint_state = {"beat": 2, "memory": {}, "at": mission.checkpoint_state.at}
	die()
	await until(func() -> bool: return mission.restarts == 4 and not player.down, 6.0)
	await ticks(90)
	await die_and_return("guards out")
	await ticks(30)
	check("three guards again, not six", mission.find_children("*", "CharacterBody3D", false, false).filter(func(node: Node) -> bool: return node is Sentry).size() == 3)
	mission.checkpoint_state = {"beat": 2, "memory": {"at_office": true}, "at": Transform3D(Basis.IDENTITY, Vector3(-4.5, 0.05, 13.8))}
	die()
	await until(func() -> bool: return mission.restarts == 6 and not player.down, 6.0)
	await ticks(60)
	check("the guards stay gone after the office checkpoint", mission.groups.is_empty(), mission.groups.size())
	await play_office()
	await ticks(90)
	for beat: int in [3, 4, 5]:
		var memory := {} if beat == 3 else {"truck": true, "dropped": beat == 5}
		var at := Vector3(1.0, 0.05, 11.0) if beat == 3 else (Vector3(1.0, 0.05, -9.6) if beat == 4 else Vector3(23.0, 0.05, -16.0))
		mission.checkpoint_state = {"beat": beat, "memory": memory, "at": Transform3D(Basis.IDENTITY, at)}
		var before := mission.restarts
		die()
		await until(func() -> bool: return mission.restarts > before and not player.down, 6.0)
		await ticks(120)
		await die_and_return("beat %d" % (beat + 1))
		await ticks(60)
		var takes := mission.get_children().filter(func(node: Node) -> bool: return node is Mission.Take).size()
		check("beat %d runs once, friends close by" % (beat + 1), takes == 1 and mission.company.values().all(func(who: Companion) -> bool:
				return who.global_position.distance_to(player.global_position) < 14.0 or who.cast_name == &"gade"), takes)


func _part_ahead() -> void:
	await play_slip()
	await play_check_in()
	await until(func() -> bool: return mission.beat == 2 and not mission.groups.is_empty(), 60.0)
	player.health.maximum = 100000.0
	player.health.current = 100000.0
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(9, 0.05, 8)))
	await wait_line(&"l1_510")
	check("running ahead is noticed and nothing breaks", said(&"l1_510") and not mission.over, mission.beat)


func _part_dawdle() -> void:
	await walk(Vector3(-28.6, 0, -0.2), [], 3.0)
	await ticks(60 * 25)
	check("nothing moves on while you wait", mission.beat == 0 and not said(&"l1_050"), mission.voice.heard)
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(-28.6, 0.05, 5.0)))
	await play_slip()
	await ticks(60 * 40)
	check("the check-in waits", mission.beat == 1 and mission.radio_channel == 8, mission.beat)
	get_tree().paused = true
	var heard := mission.voice.heard.size()
	for i in 120:
		await get_tree().process_frame
	check("pause holds everything", mission.voice.heard.size() == heard and mission.beat == 1)
	get_tree().paused = false
	await play_check_in()
	await until(func() -> bool: return mission.beat == 2, 30.0)
	await ticks(60 * 45)
	check("says that waiting is fine", said(&"l1_500"), mission.voice.heard.slice(-3))


func _part_pictures() -> void:
	await ticks(1)
	mission.screen.set(&"_card", mission.briefing())
	mission.screen.set(&"_card_time", 9.0)
	await ticks(3)
	await snap("1_briefing")
	mission.screen.set(&"_card", PackedStringArray())
	await ticks(90)
	await snap("2_slip_subtitle")
	await walk(Vector3(-28.6, 0, 5.0))
	await play_to_compass()
	await snap("3_compass")
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(-25.2, 0.05, -9.2)))
	mission.screen.compass = false
	await until(func() -> bool: return mission.beat == 0, 2.0)
	for spot: Vector3 in [Set.TOWER, Set.BEACON]:
		player.teleport(Transform3D(Basis.IDENTITY, Set.TOP))
		await until(func() -> bool:
			face(spot)
			return player.usable != null, 30.0)
		await hold_use()
	await wait_line(&"l1_110")
	await ticks(200)
	face(Vector3(-25, 1.2, -8.6))
	await ticks(20)
	await snap("4_marker")
	await walk(Vector3(-28.4, 0, -8.8))
	await walk(Vector3(-25.2, 0, -9.2))
	await until(func() -> bool: return mission.radio_channel == 8 and player.usable != null, 90.0)
	face(Vector3(-25, 1.2, -9.5))
	await ticks(20)
	await snap("5_check_in")
	await hold_use()
	await until(func() -> bool: return mission.beat == 2, 30.0)
	await ticks(200)
	face(Vector3(-14, 1.2, 8.0))
	await ticks(20)
	await snap("6_guards")
	mission.screen.open_page("A LETTER, STAMPED", mission.get(&"PAGE"))
	await ticks(5)
	await snap("7_page")


func play_to_compass() -> void:
	player.teleport(Transform3D(Basis.IDENTITY, Set.TOP))
	# Past the lesson's marks in turn.
	for z: float in [4.0, 2.0, 0.0, -4.6]:
		player.teleport(Transform3D(Basis.IDENTITY, Vector3(-28.6, 0.05, z)))
		await ticks(20)
	await until(func() -> bool:
		face(Set.TOWER)
		return mission.screen.compass and player.usable != null, 60.0)
	await ticks(20)
