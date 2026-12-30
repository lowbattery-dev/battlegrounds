extends "res://tests/story.gd"
## Proof for mission 2: a robot plays it from the briefing to the end in fast time.
## godot --headless --fixed-fps 60 --path game -- --test=story2 --part=quiet
## Parts: quiet (the whole mission, about three minutes), door, cabin and end (the same from the chain, the cabin
## and the charges on, each under a minute or so), loud, die (dies at every checkpoint), late (misses the countdown
## and the grenade), and
## views (needs a window, --out= and --views=name:x,y,z,yaw,pitch[,prone];... [--beat=n]).

const Level := preload("res://story/levels/level2/level2.gd")
const Yard := preload("res://story/levels/level2/yard.gd")
const SAVE_2 := "user://story2_test.cfg"
const LINES_2: Array[StringName] = [&"l2_010", &"l2_050", &"l2_060", &"l2_080", &"l2_100", &"l2_110", &"l2_130",
		&"l2_140", &"l2_150", &"l2_180", &"l2_220", &"l2_230", &"l2_250", &"l2_260", &"l2_290", &"l2_300",
		&"l2_320", &"l2_330", &"l2_350", &"l2_400"]

var _views := PackedStringArray()
var _beat := 0


func _ready() -> void:
	_part = "quiet"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
			DirAccess.make_dir_recursive_absolute(out)
		elif argument.begins_with("--part="):
			_part = argument.trim_prefix("--part=")
		elif argument.begins_with("--views="):
			_views = argument.trim_prefix("--views=").split(";", false)
			_part = "views"
		elif argument.begins_with("--beat="):
			_beat = int(argument.trim_prefix("--beat="))
	seed(7)
	main.leave()
	await get_tree().process_frame
	DirAccess.remove_absolute(SAVE_2)
	campaign = Campaign.new(SAVE_2)
	if _beat > 0:
		campaign.checkpoints[2] = {"beat": _beat, "memory": {}, "at": Transform3D(Basis.IDENTITY, Vector3(1.4, 0.05, 1.0))}
	await _start_2()
	await _run()
	print("\n%d passed, %d failed" % [_passed, _failed])
	finish(1 if _failed > 0 else 0)


func _start_2() -> void:
	print("      start at %d s" % (Time.get_ticks_msec() / 1000))
	mission = campaign.start(2, true)
	mission.show_briefing = false
	add_child(mission)
	player = mission.player
	player.scripted = true
	player.fell.connect(func(hit: HitInfo) -> void:
		print("      FELL at %s to %s, %s, beat %d" % [player.global_position, hit.shooter.name if hit.shooter else "nobody", hit.damage, mission.beat]))
	await until(func() -> bool: return mission.checkpoint_state.has("beat") and mission.get(&"_take") != null, 15.0)
	await ticks(5)


## With the seconds of real time and of the game, to see where a run spends itself.
func check(label: String, ok: bool, seen: Variant = "") -> void:
	super(label, ok, seen)
	print("      at %d s, game %d s" % [Time.get_ticks_msec() / 1000, mission.clock])


func safe() -> void:
	player.health.maximum = 100000.0
	player.health.current = 100000.0


func man_alive() -> Array[Sentry]:
	var all: Array[Sentry] = []
	for each in mission.groups:
		for man in each.alive():
			if not man.surrendered:
				all.append(man)
	return all


## The robot does not hunt round corners: it finishes each in turn.
func kill_all(most: float = 60.0) -> int:
	var died := 0
	for i in int(most * 3.0):
		var left := man_alive()
		var waiting := mission.groups.any(func(each: StoryGroup) -> bool: return not each.waiting.is_empty())
		if left.is_empty() and not waiting:
			break
		if not left.is_empty():
			var hit := HitInfo.new()
			hit.damage = 500.0
			hit.shooter = player
			left[0].health.apply(hit)
			died += 1
		await ticks(20)
	return died


func stance(key: StringName) -> void:
	hold([key])
	await ticks(3)
	hold([])
	await ticks(20)


## Wait until no patrol man is near this stretch of lane.
func patrol_clear(z: float, x: float) -> void:
	await until(func() -> bool: return man_alive().all(func(man: Sentry) -> bool:
		return absf(man.global_position.z - z) > 2.5 or man.global_position.x < x - 7.0 or man.global_position.x > x + 12.0), 60.0)


func offered(at: Vector3, most: float = 30.0) -> bool:
	return await until(func() -> bool:
		face(at)
		return player.usable != null, most)


func use_at(at: Vector3, most: float = 30.0) -> void:
	await offered(at, most)
	await hold_use()


# ---------------------------------------------------------------- the beats

func play_crawl() -> void:
	await walk(Vector3(-12.5, 0.0, -18.9))
	await walk(Vector3(-8.75, 0.0, -18.6))
	await stance(&"prone")
	await walk(Vector3(-8.75, 0.0, -16.6))
	check("lies under the van", player.prone > 0.9 and absf(player.global_position.z + 16.6) < 0.5, player.global_position)
	await patrol_clear(-13.9, -9.0)
	await walk(Vector3(-8.75, 0.0, -14.2))
	await stance(&"prone")
	await walk(Vector3(-14.8, 0.0, -9.5), [&"crouch"])
	await stance(&"prone")
	await walk(Vector3(-14.8, 0.0, -7.2))
	await patrol_clear(-4.5, -14.8)
	await walk(Vector3(-14.8, 0.0, -5.0))
	await stance(&"prone")
	await walk(Vector3(-13.3, 0.0, -0.3), [&"crouch"])
	check("nobody raised the alarm", not mission.alarmed, mission.alarmed)


func play_door() -> void:
	await until(func() -> bool: return mission.beat == 1, 20.0)
	safe()
	await walk(Vector3(-13.2, 0.0, 1.2))
	await use_at(Yard.LOCK)
	check("the chain is cut", await until(func() -> bool: return mission.yard.door_open, 4.0))
	await ticks(150)
	safe()
	await walk(Vector3(-13.0, 1.2, 3.2))
	check("in through the van's doors", player.global_position.z > 2.6 and player.global_position.y > 0.9, player.global_position)
	await walk(Vector3(-12.8, 0.0, 6.6))
	await walk(Vector3(-5.0, 0.0, 5.9))
	await until(func() -> bool: return mission.yard.rolled, 60.0)
	await ticks(200)
	await kill_all()
	check("the wagon has rolled", mission.yard.rolled)
	await go(Vector3(1.4, 0.0, 0.9))


func play_cabin() -> void:
	await until(func() -> bool: return mission.beat == 2, 20.0)
	safe()
	await go(Vector3(0.3, 2.85, -1.9))
	check("up the stair to the levers", player.global_position.y > 2.5, player.global_position)
	await until(func() -> bool: return man_alive().size() >= 6, 30.0)
	for i in 6:
		var left := man_alive()
		if left.is_empty() or &"l2_140" in mission.voice.heard or left.size() <= 3:
			break
		var hit := HitInfo.new()
		hit.damage = 500.0
		hit.shooter = player
		left[0].health.apply(hit)
		await ticks(20)
	await wait_line(&"l2_140")
	var marrow: Companion = mission.company[&"marrow"]
	if _part == "late":
		await wait_line(&"l2_150")
		check("Bas pulls her if Orrin does not", not marrow.down)
	else:
		await use_at(marrow.global_position + Vector3.UP * 1.2, 4.0)
		await wait_line(&"l2_150")
	await wait_line(&"l2_170")
	await kill_all()
	await until(func() -> bool: return mission.radio_channel == 8 and player.usable != null, 40.0)
	await hold_use()
	await wait_line(&"l2_220")


func play_charges() -> void:
	await until(func() -> bool: return mission.beat == 3, 20.0)
	safe()
	await go(Vector3(0.6, 0.0, -4.9))
	await wait_line(&"l2_250")
	await ticks(60)
	await go(Vector3(4.2, 0.0, -13.9))
	await use_at(mission.CHARGE_6 + Vector3(0.0, -0.1, 0.25))
	await go(Vector3(13.8, 0.0, -13.9))
	await use_at(mission.CHARGE_7 + Vector3(0.0, -0.1, 0.25))
	await go(Vector3(19.0, 0.0, -13.1))
	await use_at(mission.SHEET + Vector3(0.0, -0.15, 0.1), 5.0)
	check("a sheet taken", mission.memory.get("sheet", false))


func play_run() -> void:
	await until(func() -> bool: return mission.beat == 4, 20.0)
	safe()
	var began := mission.clock
	# Back through the cabin, and through the van that was chained.
	await go(Vector3(-2.7, 0.0, -5.4))
	await go(Vector3(1.4, 0.0, 0.9))
	await go(Vector3(-13.0, 0.0, -0.3))
	await walk(Vector3(-13.0, 1.2, 3.2))
	await walk(Vector3(-13.0, 0.0, 6.6))
	check("through the van to the south side", player.global_position.z > 6.0, player.global_position)
	await go(Vector3(Yard.PARKED.x, 0.0, 5.4))
	await stance(&"prone")
	await walk(Vector3(Yard.PARKED.x, 0.0, 9.9))
	check("under the standing wagon", player.global_position.z > 9.4, player.global_position)
	await stance(&"prone")
	await go(Level.CULVERT)
	await until(func() -> bool: return mission.beat == 5, 20.0)
	check("out inside forty-five seconds", mission.beat == 5 and mission.clock - began < 45.0, snappedf(mission.clock - began, 0.1))


func play_embankment() -> void:
	await until(func() -> bool: return mission.radio_channel == 8 and player.usable != null, 60.0)
	await hold_use()
	await wait_line(&"l2_400")
	check("level ends after the last line", await until(func() -> bool: return mission.over, 30.0), mission.beat)


# ---------------------------------------------------------------- the parts

func _part_quiet() -> void:
	await play_crawl()
	await play_door()
	await play_cabin()
	await play_charges()
	await play_run()
	await play_embankment()
	check("lines came in the script's order", in_order(LINES_2) == "", in_order(LINES_2))
	check("finishing opens level 3", campaign.unlocked == 3 and not campaign.checkpoints.has(2), campaign.unlocked)


## Start again from the checkpoint of a beat, standing at "at".
func from_beat(beat: int, at: Vector3, memory: Dictionary = {}) -> void:
	var before := mission.restarts
	mission.checkpoint_state = {"beat": beat, "memory": memory, "at": Transform3D(Basis.IDENTITY, at)}
	die()
	await until(func() -> bool: return mission.restarts > before and not player.down, 8.0)


## From the chained door on, to try the lanes by themselves.
func _part_door() -> void:
	await from_beat(1, Vector3(-13.3, 0.05, -0.3), {"unseen": true})
	await play_door()


func _part_cabin() -> void:
	await from_beat(2, Vector3(1.4, 0.05, 0.9))
	await play_cabin()
	check("and on to the charges", await until(func() -> bool: return mission.beat == 3, 20.0), mission.beat)


func _part_end() -> void:
	await from_beat(3, Vector3(1.4, 2.85, -1.9))
	await play_charges()
	await play_run()
	await play_embankment()
	check("finishing opens level 3", campaign.unlocked == 3 and not campaign.checkpoints.has(2), campaign.unlocked)


func _part_fresh() -> void:
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(-13.3, 0.05, -0.3)))
	mission.memory.unseen = true
	await ticks(30)
	await play_door()


func _part_loud() -> void:
	safe()
	face(Vector3(-10.0, 1.0, -13.9))
	await ticks(30)
	hold([&"fire"])
	await ticks(20)
	hold([])
	check("a loud shot raises the alarm", await until(func() -> bool: return mission.alarmed, 3.0))
	await kill_all()
	await walk(Vector3(-13.3, 0.0, -0.4))
	await play_door()
	check("loud way: the first pair comes", &"l2_090" in mission.voice.heard)
	await play_cabin()
	await play_charges()


func _part_late() -> void:
	mission.checkpoint_state = {"beat": 2, "memory": {}, "at": Transform3D(Basis.IDENTITY, Vector3(1.4, 0.05, 1.0))}
	die()
	await until(func() -> bool: return mission.restarts == 1 and not player.down, 8.0)
	await play_cabin()
	mission.checkpoint_state = {"beat": 4, "memory": {}, "at": Transform3D(Basis.IDENTITY, Vector3(14.0, 0.05, -12.0))}
	die()
	await until(func() -> bool: return mission.restarts == 2 and not player.down, 8.0)
	safe()
	check("running out of time sends him back", await until(func() -> bool: return mission.restarts == 3, 60.0), mission.restarts)
	await until(func() -> bool: return not player.down and mission.stage.time_left() > 40.0, 8.0)
	check("and the count starts again", mission.beat == 4 and mission.stage.time_left() > 40.0, mission.stage.time_left())


func _part_die() -> void:
	await walk(Vector3(-14.0, 0.0, -19.0))
	for beat in [0, 1, 2, 3, 4, 5]:
		var at: Vector3 = [mission.START, Vector3(-13.3, 0.05, -0.3), Vector3(1.4, 0.05, 0.9), Vector3(0.6, 0.05, -4.9),
				Vector3(14.0, 0.05, -13.0), mission.CULVERT][beat]
		mission.checkpoint_state = {"beat": beat, "memory": {}, "at": Transform3D(Basis.IDENTITY, at)}
		die()
		await until(func() -> bool: return mission.restarts > beat and not player.down, 8.0)
		await ticks(120)
		var before := mission.restarts
		die()
		await until(func() -> bool: return mission.restarts > before and not player.down, 8.0)
		await ticks(60)
		check("starts again at beat %d" % (beat + 1), mission.beat == beat and not player.down
				and mission.get_children().filter(func(node: Node) -> bool: return node is Mission.Take).size() == 1
				and mission.company.size() == 4 and mission.alive_count() <= Mission.MOST_ALIVE, "%d %d" % [mission.beat, mission.alive_count()])


func _part_views() -> void:
	Settings.put(&"render_scale", 1.0)
	await ticks(60)
	for view in _views:
		var parts := view.split(":")
		var n := parts[1].split_floats(",")
		player.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(n[3])), Vector3(n[0], n[1], n[2])))
		player.pitch = n[4]
		if n.size() > 5 and n[5] > 0.0:
			await stance(&"prone")
		# A view whose name starts with "boom" sets the tank cars off first.
		if parts[0].begins_with("boom"):
			mission.props.tanks_go(Yard.TANK_6, Yard.TANK_7)
		await ticks(int(n[6]) if n.size() > 6 else 40)
		player.pitch = n[4]
		player.yaw = n[3]
		await ticks(2)
		await snap(parts[0])
