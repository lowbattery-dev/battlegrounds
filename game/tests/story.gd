extends TestDriver
## Proof for the story engine: a robot plays level 1 beats 1 to 3 in fast time.
## godot --headless --fixed-fps 60 --path game -- --test=story --part=quiet
## Parts: quiet, loud, die (dies at each checkpoint), ahead, dawdle, pictures (needs a window and --out=).

const Slip := preload("res://story/levels/level1/slip.gd")
const SAVE := "user://story_test.cfg"
## The order the lines must be heard in on a quiet run.
const QUIET_LINES: Array[StringName] = [&"l1_010", &"l1_050", &"l1_090", &"l1_110", &"l1_120", &"l1_180",
		&"l1_190", &"l1_200", &"l1_230", &"l1_240", &"l1_260"]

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
	await get_tree().process_frame
	DirAccess.remove_absolute(SAVE)
	campaign = Campaign.new(SAVE)
	if _part == "loud":
		# Straight to the net sheds, from their checkpoint.
		campaign.checkpoints[1] = {"beat": 2, "memory": {}, "at": Transform3D(Basis.IDENTITY, Vector3(-25.2, 0.05, -9.2))}
	await _start()
	await _run()
	print("\n%d passed, %d failed" % [_passed, _failed])
	finish(1 if _failed > 0 else 0)


func _start() -> void:
	mission = campaign.start(1, true)
	add_child(mission)
	player = mission.player
	player.scripted = true
	await until(func() -> bool: return mission.checkpoint_state.has("beat") and not mission.screen.briefing_up(), 15.0)


func check(label: String, ok: bool, seen: Variant = "") -> void:
	_passed += int(ok)
	_failed += int(not ok)
	print("%s  %-52s %s" % ["ok  " if ok else "FAIL", label, seen])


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
	await walk(Vector3(-28.6, 0, -0.2))
	hold([&"prone"])
	await ticks(30)
	await walk(Vector3(-28.6, 0, -1.4))
	for i in 240:
		face(Vector3(-28.6, player.eyes().y, -9.0))
		hold([&"jump"] if i % 20 < 10 else [], Vector2(0, 1))
		await get_tree().physics_frame
		if player.global_position.z < Slip.LEDGE_Z - 1.1:
			break
	hold([])
	await ticks(60)
	check("over the chain and the ladder", player.global_position.z < Slip.LEDGE_Z - 0.9, player.global_position)
	await wait_line(&"l1_090")
	await until(func() -> bool: return player.usable != null or mission.screen.compass, 20.0)
	for spot: Vector3 in [Slip.TOWER, Slip.BEACON]:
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
	await walk(Vector3(-24.3, 0, -8.8), [&"crouch"])
	await walk(Vector3(-24.3, 0, 13.6), [&"crouch"])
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
	check("nothing left behind (%s)" % where, mission.get_children().filter(func(node: Node) -> bool: return node is Sentry).size() <= 3 and mission.company.size() == 4)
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
	check("lines came in the script's order", in_order(QUIET_LINES) == "", in_order(QUIET_LINES))
	check("objectives in order", mission.objectives == ["Climb the ladder", "Fix your position", "Follow Marrow", "Check in",
			"Reach the harbour office", "Find Gade", "Check in"], mission.objectives)
	check("finishing opens level 2 and clears the checkpoint", campaign.unlocked == 2 and not campaign.checkpoints.has(1), campaign.unlocked)
	check("the save reads back", Campaign.new(SAVE).unlocked == 2)


func _part_loud() -> void:
	await play_sheds_loud()
	await play_office()
	check("loud way also finishes", mission.over, mission.voice.heard.size())


func _part_die() -> void:
	await walk(Vector3(-28.6, 0, 5.0))
	await die_and_return("slip")
	check("the gate is shut again", mission.get(&"gate").position.y < 2.0, mission.get(&"gate").position)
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
	for spot: Vector3 in [Slip.TOWER, Slip.BEACON]:
		player.teleport(Transform3D(Basis.IDENTITY, Slip.TOP))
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
	player.teleport(Transform3D(Basis.IDENTITY, Slip.TOP))
	# Past the lesson's marks in turn.
	for z: float in [4.0, 2.0, 0.0, -4.6]:
		player.teleport(Transform3D(Basis.IDENTITY, Vector3(-28.6, 0.05, z)))
		await ticks(20)
	await until(func() -> bool:
		face(Slip.TOWER)
		return mission.screen.compass and player.usable != null, 60.0)
	await ticks(20)
