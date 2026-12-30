extends "res://tests/story.gd"
## Proof for mission 3: a robot plays Long Night in fast time.
## godot --headless --fixed-fps 60 --path game -- --test=story3 --part=quiet [--from=0] [--to=8]
## Parts: quiet, loud, die (dies at each checkpoint), ahead, dawdle, pictures (needs a window and --out=).

const Level := preload("res://story/levels/level3/level3.gd")
const Room := preload("res://story/levels/level3/room.gd")
const Last := preload("res://story/levels/level3/last.gd")
const SAVE3 := "user://story3_test.cfg"
const UP := RelayStation.UP
const ORDER: Array[StringName] = [&"l3_010", &"l3_050", &"l3_060", &"l3_090", &"l3_100", &"l3_130", &"l3_170", &"l3_180",
		&"l3_190", &"l3_220", &"l3_230", &"l3_240", &"l3_260", &"l3_270", &"l3_320", &"l3_330", &"l3_360", &"l3_400", &"l3_410",
		&"l3_420", &"l3_430", &"l3_460"]
## Where a checkpoint stands for each beat, for starting there.
const STARTS := [Vector3(-26.3, -1.05, 13.0), Vector3(-2.2, -1.6, 9.8), Vector3(-2.5, 3.5, -2.0), Vector3(-2.0, 3.5, 1.0),
		Vector3(-2.0, 3.5, 1.0), Vector3(-2.0, 3.5, 0.0), Vector3(4.7, 0.05, -3.2), Vector3(12.0, 0.05, 3.0)]

var _from := 0
var _to := 8
var _tough := true
var _block := 0


func _ready() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--out="):
			out = argument.trim_prefix("--out=")
			DirAccess.make_dir_recursive_absolute(out)
		elif argument.begins_with("--part="):
			_part = argument.trim_prefix("--part=")
		elif argument.begins_with("--from="):
			_from = int(argument.trim_prefix("--from="))
		elif argument.begins_with("--to="):
			_to = int(argument.trim_prefix("--to="))
		elif argument.begins_with("--block="):
			_block = int(argument.trim_prefix("--block="))
	seed(7)
	main.leave()
	await get_tree().process_frame
	DirAccess.remove_absolute(SAVE3)
	campaign = Campaign.new(SAVE3)
	if _from > 0:
		var memory := {}
		if _from >= 3:
			memory.blocked = &"west" if _block == 0 else &"trench"
		campaign.checkpoints[3] = {"beat": _from, "memory": memory, "at": Transform3D(Basis.IDENTITY, STARTS[_from])}
	await _start()
	await _run()
	print("\n%d passed, %d failed" % [_passed, _failed])
	finish(1 if _failed > 0 else 0)


func _start() -> void:
	mission = campaign.start(3, true)
	add_child(mission)
	player = mission.player
	player.scripted = true
	await until(func() -> bool: return mission.checkpoint_state.has("beat") and not mission.screen.briefing_up(), 15.0)
	mission.alarm.connect(func(_at: Vector3) -> void: print("      alarm with the player at %s" % player.global_position))


func beat_over(number: int, most: float = 60.0) -> bool:
	var done := await until(func() -> bool: return mission.beat > number or mission.over, most)
	print("      beat %d over at %.0f s of the mission, restarts %d, objective '%s'" % [number + 1, mission.clock, mission.restarts, mission.objective_text])
	return done


func alive_here() -> Array[Sentry]:
	var out_men: Array[Sentry] = []
	for each in mission.groups:
		out_men.append_array(each.alive())
	return out_men


func kill(man: Sentry) -> void:
	var hit := HitInfo.new()
	hit.damage = 500.0
	hit.shooter = player
	hit.position = man.global_position + Vector3.UP
	man.health.apply(hit)


func tough() -> void:
	if _tough:
		player.health.maximum = 100000.0
		player.health.current = 100000.0


func use_at(spot: Vector3, stand: Vector3) -> bool:
	player.teleport(Transform3D(Basis.IDENTITY, stand))
	await ticks(20)
	for i in 120:
		face(spot)
		await get_tree().physics_frame
		if player.usable != null:
			break
	if player.usable == null:
		print("      nothing to use at %s from %s" % [spot, stand])
		return false
	var words := player.usable.words
	for i in 240:
		face(spot)
		hold([&"interact"])
		await get_tree().physics_frame
		if i > 60 and player.using == null:
			break
	hold([])
	await ticks(3)
	print("      did: %s" % words)
	return true


func use_dial() -> void:
	await until(func() -> bool: return mission.radio_channel == 8, 90.0)
	# Look up, so that nothing on a table is taken for the dial.
	player.pitch = 80.0
	await until(func() -> bool: return player.usable != null, 10.0)
	await hold_use()


# ---------------------------------------------------------------- the beats

func play_trench() -> void:
	hold([&"crouch"])
	await ticks(30)
	for point: Vector3 in [Vector3(-22.0, -1.65, 13.0), Vector3(-14.0, -1.65, 13.0), Vector3(-11.5, -1.65, 12.0),
			Vector3(-7.0, -1.65, 12.0), Vector3(-2.3, -1.65, 12.0), Vector3(-2.0, -1.65, 9.9)]:
		await walk(point, [&"crouch"])
		await ticks(60)
	check("crawled the trench", player.global_position.distance_to(Level.TRENCH_FOOT) < 2.0, player.global_position)
	check("stayed low under the lids", player.level > 0.5 or player.global_position.z < 10.0, player.level)
	await use_dial()
	await wait_line(&"l3_050")
	check("beat 1 ends", await beat_over(0, 30.0), mission.beat)


func play_building_quiet() -> void:
	await until(func() -> bool: return mission.beat == 1 and mission.groups.size() == 3, 20.0)
	check("six of them inside", alive_here().size() == 6, alive_here().size())
	await wait_line(&"l3_090")
	check("nobody noticed while you waited", not mission.alarmed, mission.alarmed)
	await walk(Vector3(-2.0, -1.65, 9.2), [&"crouch"])
	await walk(Vector3(-2.0, 0.0, 6.3), [&"crouch"])
	await walk(Vector3(-2.0, 0.0, 4.2), [&"crouch"])
	# Silenced shots, the nearest first, from where the robot can see them.
	for spot: Vector3 in [Vector3(-2.2, 0.0, 3.6), Vector3(-4.8, 0.0, 3.5)]:
		await walk(spot, [&"crouch"])
	for man: Sentry in mission.groups[0].alive():
		await shoot(man)
	check("the three at the stove are down", mission.groups[0].alive().is_empty(), mission.groups[0].alive().size())
	await go(Vector3(-8.6, 0.0, -2.6), [&"crouch"])
	for man: Sentry in mission.groups[1].alive():
		await shoot(man)
	check("the man on the stairs is down", mission.groups[1].alive().is_empty(), mission.groups[1].alive().size())
	await go(Vector3(-9.0, 0.0, -4.35), [&"crouch"])
	await walk(Vector3(-3.4, UP, -4.35), [&"crouch"])
	await walk(Vector3(-2.4, UP, -4.2), [&"crouch"])
	for man: Sentry in mission.groups[2].alive():
		await shoot(man)
	check("the card players are down", mission.groups[2].alive().is_empty(), mission.groups[2].alive().size())
	check("quietly all the way", not mission.alarmed, mission.alarmed)
	await walk(Vector3(-2.5, UP, -2.0))
	check("beat 2 ends upstairs", await beat_over(1, 20.0), mission.beat)


func play_building_loud() -> void:
	await until(func() -> bool: return mission.beat == 1 and mission.groups.size() == 3, 20.0)
	tough()
	await walk(Vector3(-2.0, -1.65, 9.2))
	await walk(Vector3(-2.0, 0.0, 6.3))
	await walk(Vector3(-2.0, 0.0, 4.2))
	player.switch_to(0)
	await ticks(60)
	face(Vector3(-7.5, 1.0, 3.0))
	hold([&"fire"])
	await ticks(20)
	hold([])
	check("a loud shot raises the alarm", await until(func() -> bool: return mission.alarmed, 3.0))
	await ticks(120)
	for man in alive_here():
		kill(man)
		await ticks(30)
	await go(Vector3(-9.0, 0.0, -4.35))
	await walk(Vector3(-3.4, UP, -4.35))
	await walk(Vector3(-2.4, UP, -4.2))
	await walk(Vector3(-2.5, UP, -2.0))
	check("loud way also clears it", await beat_over(1, 20.0), mission.beat)


func play_ready() -> void:
	await until(func() -> bool: return mission.beat == 2, 10.0)
	await wait_line(&"l3_110")
	if _block == 0:
		await use_at(Level.WEST_DOOR, Vector3(-8.0, UP * 0.0 + 0.05, 1.5))
	else:
		await use_at(Level.TRENCH_DOOR, Vector3(-2.0, 0.05, 3.4))
	check("a door is blocked", mission.memory.get("blocked", &"") != &"", mission.memory.get("blocked"))
	await ticks(90)
	await use_at(Room.AMMO_AT, Vector3(-2.7, UP + 0.05, 0.6))
	await use_dial()
	await wait_line(&"l3_170")
	check("beat 3 ends", await beat_over(2, 30.0), mission.beat)


## Stand by the desk and pick them off one a second; do the ladder and the cable as asked.
func play_waves() -> void:
	await until(func() -> bool: return mission.beat == 3, 10.0)
	tough()
	var room: Room = mission.get(&"room")
	var kills := 0
	var most := 0
	var shut := false
	var pushed := false
	var reseated := false
	var next := 0.0
	var reached_in := 0
	var give_up := mission.clock + 420.0
	while mission.beat == 3 and mission.clock < give_up:
		most = maxi(most, alive_here().size())
		var siege: Node = mission.get(&"siege")
		if siege.get(&"_plug_out"):
			await ticks(90)
			for man in alive_here():
				if man.global_position.distance_to(Room.PLUG) < 4.0:
					kill(man)
			reseated = await use_at(Room.PLUG, Vector3(-2.0, -1.6, 10.6))
			player.teleport(Transform3D(Basis.IDENTITY, Vector3(-2.0, UP + 0.05, 1.0)))
		elif siege.get(&"_climber") != null and not pushed:
			await ticks(70)
			pushed = await use_at(Vector3(5.55, UP + 1.45, -3.1), Vector3(4.3, UP + 0.05, -3.1))
			player.teleport(Transform3D(Basis.IDENTITY, Vector3(-2.0, UP + 0.05, 1.0)))
		elif mission.clock > next:
			next = mission.clock + 3.0
			# The signal is hurried along, or this one beat takes three minutes of the owner's machine.
			room.screen.percent = mini(room.screen.percent + 5, 66)
			var men := alive_here()
			men.sort_custom(func(a: Sentry, b: Sentry) -> bool: return a.global_position.distance_to(player.global_position) < b.global_position.distance_to(player.global_position))
			# Leave the man for the cable to get there.
			if not siege.get(&"_plug_out"):
				men.erase(siege.get(&"_plug_man"))
			if not men.is_empty():
				for man in men:
					if man.global_position.x > -10.0 and man.global_position.x < 6.0 and absf(man.global_position.z) < 5.4:
						reached_in += 1
						break
				kill(men[0])
				kills += 1
		await ticks(12)
	check("three waves come", kills >= 16, "%d down, %d pushed off" % [kills, int(pushed)])
	check("never more than twelve fighting", most <= 7, most)
	check("the ladder was pushed off", pushed, pushed)
	check("the cable was reseated", reseated, reseated)
	check("some got inside", reached_in > 0, reached_in)
	check("signal climbed to 68", room.screen.percent >= 68, room.screen.percent)
	check("beat 4 ends", mission.beat == 4, mission.beat)


func play_dark() -> void:
	await until(func() -> bool: return mission.beat == 4, 10.0)
	tough()
	await wait_line(&"l3_250")
	var siege: Node = mission.get(&"siege")
	var truck: Node3D = siege.get(&"truck")
	await until(func() -> bool: return truck.call(&"arrived"), 20.0)
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(-1.0, UP + 0.05, -3.6)))
	await ticks(120)
	player.switch_to(0)
	await ticks(60)
	var lamp: Node3D = truck.get(&"lamp")
	for i in 40:
		if not truck.get(&"lit"):
			break
		face(lamp.global_position)
		hold([&"fire", &"aim"] if i % 2 == 0 else [&"aim"])
		await ticks(8)
	hold([])
	check("the searchlight can be shot out", not truck.get(&"lit"), truck.get(&"lit"))
	var next := 0.0
	while mission.beat == 4 and mission.clock < 2000.0:
		if mission.clock > next:
			next = mission.clock + 2.5
			var men := alive_here()
			if not men.is_empty():
				kill(men[0])
		await ticks(12)
	check("beat 5 ends", await beat_over(4, 60.0), mission.beat)


func play_out() -> void:
	await until(func() -> bool: return mission.beat == 5, 10.0)
	tough()
	await wait_line(&"l3_310")
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(4.4, 0.05, -2.8)))
	await wait_line(&"l3_320")
	check("the shell comes", await until(func() -> bool: return not mission.get(&"ruin").get(&"standing"), 15.0))
	check("beat 6 ends", await beat_over(5, 30.0), mission.beat)


func play_bas() -> void:
	await until(func() -> bool: return mission.beat == 6, 10.0)
	tough()
	var last: Node = mission.get(&"last")
	await wait_line(&"l3_330")
	var wounded: Node = last.get(&"wounded")
	var who: Companion = wounded.get(&"who")
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(3.2, 0.05, 1.8)))
	# Backwards to the east door and across to the hut, holding F, looking at him.
	# Round the crates that stand before the hut's door.
	var route := [Vector3(3.8, 0.05, -0.6), Vector3(4.6, 0.05, -3.2), Vector3(7.6, 0.05, -3.2), Vector3(8.8, 0.05, -2.4), Vector3(8.7, 0.05, 3.4), Vector3(10.1, 0.05, 2.85), Vector3(11.4, 0.05, 2.6), Vector3(13.4, 0.05, 2.5)]
	var at := 0
	for i in 60 * 40:
		if mission.memory.get("in_hut", false) or at >= route.size():
			break
		var off: Vector3 = route[at] - player.global_position
		if Vector2(off.x, off.z).length() < 0.5:
			at += 1
			continue
		face(who.global_position + Vector3.UP * 0.3)
		var local := Basis(Vector3.UP, deg_to_rad(player.yaw)).inverse() * Vector3(off.x, 0.0, off.z).normalized()
		hold([&"interact"], Vector2(local.x, -local.z))
		await get_tree().physics_frame
	hold([])
	check("Bas is dragged to the hut", await until(func() -> bool: return mission.memory.get("in_hut", false), 3.0), who.global_position)
	await wait_line(&"l3_350")
	player.teleport(Transform3D(Basis.IDENTITY, who.global_position + Vector3(-0.9, 0.0, 0.7)))
	await ticks(30)
	for i in 60 * 80:
		if wounded.get(&"dead"):
			break
		face(who.global_position + Vector3.UP * 0.3)
		hold([&"interact"] if i < 300 or i > 420 else [])
		await get_tree().physics_frame
	hold([])
	check("the dressing is pressed until he stops", wounded.get(&"dead"), mission.voice.heard.slice(-5))
	check("letting go is noticed", said(&"l3_520"), said(&"l3_520"))
	await wait_line(&"l3_400")
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(11.0, 0.05, 2.4)))
	var next := 0.0
	while mission.beat == 6 and mission.clock < 2000.0:
		if mission.clock > next:
			next = mission.clock + 6.0
			var men := alive_here()
			if not men.is_empty():
				kill(men[0])
		await ticks(12)
	check("beat 7 ends", await beat_over(6, 60.0), mission.beat)


func play_ours() -> void:
	await until(func() -> bool: return mission.beat == 7, 10.0)
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(-2.0, UP + 0.05, 2.2)))
	await ticks(20)
	for i in 200:
		face(Room.SET_AT + Vector3.UP * 0.25)
		await ticks(3)
		if said(&"l3_410"):
			break
	await wait_line(&"l3_460")
	check("the mission ends", await until(func() -> bool: return mission.over, 30.0), mission.beat)


func play_all(loud: bool) -> void:
	var list: Array[Callable] = [play_trench, play_building_loud if loud else play_building_quiet, play_ready, play_waves,
			play_dark, play_out, play_bas, play_ours]
	for i in range(_from, mini(_to, list.size())):
		await list[i].call()


func _part_quiet() -> void:
	tough()
	await play_all(false)
	if _from == 0 and _to >= 8:
		check("lines came in the script's order", in_order(ORDER) == "", in_order(ORDER))
		check("finishing opens level 4 and clears the checkpoint", campaign.unlocked >= 4 and not campaign.checkpoints.has(3), campaign.unlocked)


func _part_loud() -> void:
	await play_all(true)


func _part_die() -> void:
	for start in range(_from, mini(_to, 8)):
		if start > mission.beat:
			mission.checkpoint_state = {"beat": start, "memory": {"blocked": &"west"} if start >= 3 else {}, "at": Transform3D(Basis.IDENTITY, STARTS[start])}
			die()
			await until(func() -> bool: return not player.down and mission.beat == start, 8.0)
		await ticks(200)
		var saved: Transform3D = mission.checkpoint_state.at
		var before := mission.restarts
		die()
		await until(func() -> bool: return mission.restarts > before and not player.down, 6.0)
		await ticks(20)
		check("back at beat %d after dying" % (start + 1), mission.beat == start and not player.down and player.global_position.distance_to(saved.origin) < 1.6,
				"%d %s" % [mission.beat, player.global_position])
		check("one attempt running (beat %d)" % (start + 1), mission.get_children().filter(func(node: Node) -> bool: return node is Mission.Take).size() == 1)


func _part_ahead() -> void:
	await walk(Vector3(-22.0, -1.65, 13.0), [&"crouch"])
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(-8.0, 0.05, 9.0)))
	await wait_line(&"l3_470")
	check("up on the skyline is noticed and nothing breaks", said(&"l3_470") and not mission.over, mission.beat)


func _part_dawdle() -> void:
	_from = 2
	mission.checkpoint_state = {"beat": 2, "memory": {}, "at": Transform3D(Basis.IDENTITY, STARTS[2])}
	die()
	await until(func() -> bool: return mission.restarts == 1 and mission.beat == 2, 8.0)
	await ticks(60 * 75)
	check("says block something", said(&"l3_480"), mission.voice.heard.slice(-3))
	check("waits no longer: the first wave comes", mission.beat == 3, mission.beat)


## One shot at the head, a moment, again if need be: as quick as a practised hand.
func shoot(man: Sentry) -> void:
	if player.slot != 1:
		player.switch_to(1)
		await ticks(45)
	for i in 30:
		if man.down:
			break
		face(man.global_position + Vector3.UP * lerpf(1.62, 1.0, man.level))
		hold([&"fire", &"aim"] if i % 3 == 0 else [&"aim"])
		await ticks(5)
	hold([])


# ---------------------------------------------------------------- pictures (needs a window and --out=)

func jump(beat: int, memory: Dictionary = {}) -> void:
	var before := mission.restarts
	mission.checkpoint_state = {"beat": beat, "memory": memory, "at": Transform3D(Basis.IDENTITY, STARTS[beat])}
	die()
	await until(func() -> bool: return mission.restarts > before and not player.down, 8.0)
	mission.voice.stop_all()
	await ticks(50)


## Stand here, look there, take the picture.
func shot(name: String, at: Vector3, look: Vector3, crouched: bool = false, wait: int = 40) -> void:
	hold([&"crouch"] if crouched else [])
	player.teleport(Transform3D(Basis.IDENTITY, at))
	for i in wait:
		face(look)
		await get_tree().physics_frame
	await snap(name)


func _part_pictures() -> void:
	Settings.put(&"render_scale", 1.0)
	tough()
	var sets := OS.get_environment("SHOTS").split(",", false)
	var all := sets.is_empty()
	mission.screen.set(&"_card", PackedStringArray())
	await ticks(200)
	if all or "trench" in sets:
		await shot("01_trench_start", Vector3(-26.0, -1.1, 13.0), Vector3(-14.0, -1.0, 13.0), true)
		await shot("02_trench_gap", Vector3(-12.6, -1.65, 12.4), Vector3(-6.0, 0.4, 12.6), true, 90)
		await shot("03_trench_above", Vector3(-22.0, 0.05, 8.5), Vector3(-10.0, -0.5, 13.0))
	if all or "inside" in sets:
		await jump(1)
		tough()
		await shot("04_door_in", Vector3(-2.0, 0.05, 4.4), Vector3(-8.0, 0.8, 2.5), true)
	if all or "room" in sets:
		await jump(2)
		tough()
		await shot("05_desk", Vector3(-3.3, UP + 0.05, 1.4), Vector3(-1.4, UP + 1.0, 4.3), false, 60)
		await shot("06_screen", Vector3(-1.75, UP + 0.05, 3.2), Room.SET_AT + Vector3(0, 0.25, 0), false, 60)
		player.teleport(Transform3D(Basis.IDENTITY, Vector3(-2.0, UP + 0.05, 1.0)))
		await shot("07_table", Vector3(-2.6, UP + 0.05, 1.5), Room.AMMO_AT)
		await shot("08_m60", Vector3(0.2, UP + 0.05, -3.4), Room.M60_AT)
		mission.get(&"room").call(&"block", &"west", 0.0)
		await shot("09_stack", Vector3(-6.2, 0.05, 2.8), Vector3(-9.4, 1.1, 1.4))
		mission.get(&"room").call(&"block", &"trench", 0.0)
		await shot("10_shutter", Vector3(-2.6, 0.05, 2.2), Vector3(-2.0, 1.2, 5.2))
	if all or "night" in sets:
		await jump(3, {"blocked": &"trench"})
		tough()
		mission.get(&"night").call(&"set_stage", &"night")
		await ticks(60 * 8)
		await shot("11_window_wave", Vector3(-1.0, UP + 0.05, -3.9), Vector3(-9.0, 1.0, -14.0))
		await shot("12_west_door_wave", Vector3(-4.0, 0.05, 1.2), Vector3(-10.0, 1.2, 1.6))
		mission.get(&"siege").call(&"_raise_ladder")
		await shot("13_ladder", Vector3(13.0, 0.05, -7.0), Vector3(6.5, 2.4, -3.0))
		await shot("14_upper_night", Vector3(3.0, UP + 0.05, -1.0), Vector3(-5.0, UP + 1.2, 3.0))
	if all or "dark" in sets:
		await jump(4, {"blocked": &"trench", "wave": 3})
		tough()
		await ticks(60 * 9)
		await shot("15_searchlight", Vector3(1.6, UP + 0.05, -2.2), Vector3(-3.5, 2.9, -15.0))
		await shot("16_dark_room", Vector3(3.6, UP + 0.05, 2.6), Vector3(-4.0, UP + 0.8, -2.0))
		await shot("17_truck", Vector3(-10.0, 0.05, -9.0), Vector3(-3.5, 1.8, -15.6))
		var truck: Node3D = mission.get(&"siege").get(&"truck")
		if truck:
			truck.call(&"smash")
		await shot("18_truck_dead", Vector3(1.5, 0.05, -11.0), Vector3(-3.5, 2.2, -15.6))
	if all or "ruin" in sets:
		await jump(6, {"blocked": &"trench", "wave": 3})
		tough()
		await ticks(120)
		await shot("19_ruin", Vector3(-2.6, UP + 0.05, 1.0), Vector3(1.0, UP + 1.0, 4.8), false, 60)
		await shot("20_ruin_outside", Vector3(5.0, 0.05, 12.5), Vector3(0.6, UP + 1.2, 5.2))
		await shot("21_bas", Vector3(4.2, 0.05, 1.4), Vector3(2.5, 0.3, 3.0), false, 60)
	if all or "hut" in sets:
		await jump(6, {"blocked": &"trench", "wave": 3, "in_hut": true})
		tough()
		await ticks(120)
		await shot("22_hut", Vector3(11.0, 0.05, 1.3), Vector3(12.3, 0.2, 2.6), true, 60)
		await shot("23_hut_door", Vector3(12.8, 0.05, 2.4), Vector3(6.0, 1.3, 1.0))
	if all or "end" in sets:
		await jump(7, {"blocked": &"trench", "wave": 3, "in_hut": true, "bas_done": true})
		await shot("24_broken_screen", Vector3(-2.4, UP + 0.05, 2.7), Room.SET_AT + Vector3(0, 0.22, 0), false, 200)
		await shot("25_broken_room", Vector3(-4.6, UP + 0.05, 1.0), Vector3(1.2, UP + 1.2, 4.6), false, 30)


func _part_jumps() -> void:
	tough()
	for row: Array in [[6, {"blocked": &"trench", "wave": 3}], [7, {"blocked": &"trench", "wave": 3, "in_hut": true, "bas_done": true}]]:
		var began := Time.get_ticks_msec()
		await jump(row[0], row[1])
		check("set up beat %d" % (int(row[0]) + 1), mission.beat == row[0] and not player.down, "%d ms, beat %d, restarts %d" % [Time.get_ticks_msec() - began, mission.beat, mission.restarts])
		await ticks(120)


## How long the shell takes to cut the building.
func _part_ruin() -> void:
	tough()
	await jump(5, {"blocked": &"west", "wave": 3})
	var ruin: Node3D = load("res://story/levels/level3/ruin.gd").new()
	mission.add_child(ruin)
	var began := Time.get_ticks_msec()
	ruin.call(&"prepare", mission.map)
	ruin.call(&"apply", mission.get(&"night").call(&"walls"))
	check("the shell cuts the building quickly", Time.get_ticks_msec() - began < 1500, "%d ms" % (Time.get_ticks_msec() - began))
	ruin.call(&"restore")


## The picture for the story page: the searchlight on the station, the windows lit, men coming in.
func _part_card() -> void:
	tough()
	mission.screen.set(&"_card", PackedStringArray())
	await jump(3, {"blocked": &"trench"})
	var night: RefCounted = mission.get(&"night")
	night.call(&"set_stage", &"night")
	var siege: Node = mission.get(&"siege")
	var truck: Node3D = load("res://story/levels/level3/truck.gd").new()
	siege.add_child(truck)
	var at := Vector3(-13.0, 0.0, -13.4)
	truck.call(&"build", mission.map, night.call(&"walls"), at)
	night.call(&"add_material", truck.get_meta(&"material"))
	truck.position = at
	truck.set(&"aim", Vector3(-2.0, UP + 1.4, -5.0))
	truck.call(&"switch_on", true)
	# Men coming in under the beam, torches lit.
	var entries: Array = []
	for spot: Vector3 in [Vector3(-7.5, 0.05, -10.5), Vector3(-4.5, 0.05, -11.5), Vector3(-10.5, 0.05, -8.0), Vector3(-1.5, 0.05, -9.0)]:
		entries.append({"at": spot, "facing": 180.0})
	var men: StoryGroup = mission.group("card", entries, false)
	for man in men.alive():
		siege.call(&"_give_torch", man)
	await ticks(40)
	mission.screen.visible = false
	for layer: Node in mission.get_children():
		if layer is CanvasLayer:
			(layer as CanvasLayer).visible = false
	# A camera of its own: no hands or gun in the picture.
	var eye := Camera3D.new()
	eye.fov = 50.0
	eye.far = 600.0
	add_child(eye)
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(24.0, 0.05, 16.0)))
	var views := [[Vector3(-20.0, 1.9, -7.0), Vector3(-6.0, 2.8, -10.0)], [Vector3(-10.5, 1.3, -18.5), Vector3(-6.0, 3.2, -6.0)],
			[Vector3(-17.0, 3.2, -18.0), Vector3(-4.0, 2.6, -6.0)], [Vector3(-21.0, 4.8, -20.0), Vector3(-5.0, 2.6, -5.0)]]
	for n in views.size():
		eye.current = true
		eye.global_position = views[n][0]
		eye.look_at(views[n][1])
		await ticks(30)
		await snap("card_%d" % n)


## A man up the ladder, seen from outside and from the room.
func _part_climb() -> void:
	tough()
	mission.screen.set(&"_card", PackedStringArray())
	await jump(3, {"blocked": &"west", "wave": 0})
	var siege: Node = mission.get(&"siege")
	siege.call(&"_raise_ladder")
	siege.call(&"_wave", 0, 1)
	await until(func() -> bool: return siege.get(&"_climber") != null, 30.0)
	mission.screen.visible = false
	for layer: Node in mission.get_children():
		if layer is CanvasLayer:
			(layer as CanvasLayer).visible = false
	var eye := Camera3D.new()
	eye.fov = 60.0
	eye.far = 600.0
	add_child(eye)
	player.teleport(Transform3D(Basis.IDENTITY, Vector3(-6.0, UP + 0.05, -1.0)))
	for n in 6:
		var outside := n % 2 == 0
		eye.current = true
		eye.global_position = Vector3(10.5, 2.6, -5.6) if outside else Vector3(2.2, UP + 1.6, -1.8)
		eye.look_at(Vector3(6.2, 3.2, -3.1) if outside else Vector3(5.8, UP + 1.0, -3.1))
		await ticks(36)
		await snap("climb_%d" % n)
