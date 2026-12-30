extends Node
## Beats 6 to 8: the warning and the way out, the shell, Bas dragged to the stone hut, and the signal
## that is theirs until the marks start to move again.

const Wounded := preload("res://story/levels/level3/wounded.gd")
const Ruin := preload("res://story/levels/level3/ruin.gd")
const Make := preload("res://story/levels/level3/make.gd")
const Room := preload("res://story/levels/level3/room.gd")
const UP := RelayStation.UP

const EAST_DOOR := Vector3(4.7, 0.05, -3.2)
## Where Bas goes down, beside the far window, and where he is taken.
const FELL_AT := Vector3(2.5, 0.05, 2.9)
const IN_HUT := Vector3(12.3, 0.05, 2.5)
const HUT_DOOR := Vector3(10.3, 0.05, 2.4)
const DRAG_PACE := 0.34

var level: Mission
var wounded: Wounded
var _pistol: WeaponData
var _dragging: bool = false


func reset(index: int) -> void:
	_dragging = false
	_slow_player(false)
	if wounded:
		wounded.who.frozen = false
		wounded.queue_free()
		wounded = null
	if index < 6:
		level.ruin.restore()
	if index >= 6:
		if level.ruin.standing:
			_shell_lands()
		_down_bas()
		var marrow: Companion = level.company[&"marrow"]
		level.put(marrow, FELL_AT + Vector3(0.75, 0.0, 0.55), 60.0)
		marrow.kneeling = true
		marrow.face = FELL_AT + Vector3(0.0, 0.2, 0.0)
		level.put(level.company[&"pell"], Vector3(4.6, 0.05, -1.6), 180.0)
		level.put(level.company[&"ruta"], Vector3(7.4, 0.05, -4.6), -90.0)
	match index:
		5:
			for who: StringName in level.POSTS:
				level.put(level.company[who], level.POSTS[who][0], level.POSTS[who][1])
			level.put(level.company[&"pell"], level.PELL_AT, 180.0)
		6:
			if not level.memory.get("in_hut", false):
				wounded.lay(FELL_AT, Vector3(0.0, 0.0, -1.0))
			else:
				wounded.lay(IN_HUT, Vector3(0.0, 0.0, -1.0))
				level.put(level.company[&"marrow"], IN_HUT + Vector3(-0.8, 0.0, -0.5), -90.0)
		7:
			wounded.lay(IN_HUT, Vector3(0.0, 0.0, -1.0))
			wounded.dead = true
			level.put(level.company[&"marrow"], IN_HUT + Vector3(-0.8, 0.0, -0.5), -90.0)


func _down_bas() -> void:
	var bas: Companion = level.friend(&"bas", FELL_AT, 0.0)
	bas.kneeling = false
	wounded = Wounded.new()
	wounded.who = bas
	add_child(wounded)


func _shell_lands() -> void:
	level.ruin.apply(level.night.walls())
	var screen: Node3D = level.room.screen
	screen.rotation = Vector3(0.0, 0.09, 0.05)


# ---------------------------------------------------------------- beat 6: get them out

func get_out() -> void:
	level.checkpoint()
	level.weapons_free(true)
	level.pell_works(false)
	Sfx.play_at(&"explosion_far", Vector3(60.0, 0.0, -50.0))
	await level.seconds(1.6)
	level.say(&"l3_270")
	level.say(&"l3_280")
	level.source = "SRC: MAINLAND"
	level.objective("Get out. East door", EAST_DOOR + Vector3.UP * 1.2)
	level.say(&"l3_290")
	level.say(&"l3_300")
	level.say(&"l3_310")
	level.group("stair", [{"at": Vector3(7.0, 1.75, 3.0), "facing": 0.0}, {"at": Vector3(9.5, 0.05, -5.0), "facing": 90.0}], false)
	var marrow: Companion = level.company[&"marrow"]
	marrow.go(Vector3(2.9, 0.05, 3.9), false, Vector3(2.8, 1.5, 12.0))
	marrow.kneeling = false
	# Watching at the far window, her deaf side to the noise.
	marrow.posture(&"look_out")
	for row: Array in [[&"pell", Vector3(4.5, 0.05, -1.7)], [&"ruta", Vector3(5.0, 0.05, -4.3)], [&"bas", Vector3(3.6, 0.05, -2.4)]]:
		level.company[row[0]].go(row[1], true, Vector3(12.0, 1.4, -3.2))
		level.company[row[0]].kneeling = false
	var began := level.clock
	var closer := false
	while not (level.player.global_position.distance_to(EAST_DOOR) < 3.2 and level.player.global_position.y < 1.5):
		if not closer and level.clock - began > 28.0:
			closer = true
			level.stage.mortar(Vector3(8.0, 0.2, -13.0), 0.8)
		if level.clock - began > 48.0:
			await level.fail("The next one found the roof.")
		await level.seconds(0.1)
	level.say(&"l3_320", false, level.company[&"bas"])
	level.company[&"bas"].go(FELL_AT, true)
	await level.seconds(1.7)
	level.stage.mortar(Ruin.BLAST, 0.9)
	await level.seconds(0.95)
	_shell_lands()
	level.stage.ringing(5.5)
	level.stage.slow(1.4, 0.4)
	level.stage.shake(0.1, 1.6)
	level.voice.stop_all()
	for each in level.groups:
		for man in each.alive():
			var hit := HitInfo.new()
			hit.damage = 1000.0
			hit.shooter = level.player
			hit.position = man.global_position + Vector3.UP
			man.health.apply(hit)
	await level.seconds(1.0)
	_down_bas()
	wounded.lay(FELL_AT, Vector3(0.0, 0.0, -1.0))
	marrow.kneeling = true
	marrow.posture(&"")
	marrow.look_at_person(wounded.who)
	level.put(marrow, FELL_AT + Vector3(0.75, 0.0, 0.55), 60.0)
	marrow.face = FELL_AT + Vector3(0.0, 0.2, 0.0)
	await level.seconds(2.4)


# ---------------------------------------------------------------- beat 7: Bas

func bas() -> void:
	level.checkpoint()
	level.weapons_free(true)
	level.night.set_stage(&"storm", 8.0)
	var marrow: Companion = level.company[&"marrow"]
	if not level.memory.get("in_hut", false):
		await _drag(marrow)
		level.memory.in_hut = true
	if not level.memory.get("bas_done", false):
		await _wound(marrow)
		level.memory.bas_done = true
		level.checkpoint()
	await _hold_the_door(marrow)
	level.checkpoint()


func _drag(marrow: Companion) -> void:
	level.say(&"l3_330")
	level.objective("Drag Bas to the hut", HUT_DOOR + Vector3.UP * 1.2)
	while wounded.who.global_position.distance_to(IN_HUT) > 1.7:
		var player := level.player
		var away := wounded.shoulders() - player.global_position
		away.y = 0.0
		var near := away.length() < 2.0 and not player.down
		_dragging = near and player.pressed(&"interact")
		wounded.dragged = _dragging
		level.prompt("" if _dragging else "Hold %s  Drag him" % InputSetup.key_name(&"interact") if near else "")
		_slow_player(_dragging)
		if _dragging and away.length() > 0.66:
			var shoulders := player.global_position + away.normalized() * 0.66
			var at := shoulders + away.normalized() * 0.45
			at.y = _floor_under(player.global_position)
			wounded.lay(at, -away.normalized())
			if Engine.get_physics_frames() % 40 == 0:
				Sfx.play_at(&"crawl", at)
		level.objective_at = (HUT_DOOR if wounded.who.global_position.x < 10.6 else IN_HUT) + Vector3.UP * 1.2
		if marrow.global_position.distance_to(wounded.who.global_position) > 2.4:
			marrow.kneeling = false
			marrow.go(player.global_position + away.normalized() * -0.2 + Vector3(0.0, 0.0, -1.5), false, Vector3(30.0, 1.4, -6.0))
		# One tick: a wait of nothing would never let the frame end.
		await level.seconds(0.01)
	_dragging = false
	wounded.dragged = false
	_slow_player(false)
	level.prompt("")
	wounded.lay(IN_HUT, Vector3(0.0, 0.0, -1.0))
	marrow.go(IN_HUT + Vector3(-0.85, 0.0, -0.55), false, IN_HUT)
	marrow.kneeling = true


## The pistol only, at a crawl of a walk, while there is a man on the end of your arm.
func _slow_player(yes: bool) -> void:
	if level == null or level.player == null:
		return
	var player := level.player
	if yes and _pistol == null and player.weapons[1].data:
		_pistol = player.weapons[1].data
		var slow := _pistol.duplicate() as WeaponData
		slow.move_multiplier = DRAG_PACE
		player.give(1, slow)
		player.switch_to(1)
	elif yes and player.slot != 1:
		player.switch_to(1)
	elif not yes and _pistol:
		player.give(1, _pistol)
		_pistol = null


func _floor_under(at: Vector3) -> float:
	var found := level.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP, at + Vector3.DOWN * 2.0, 1))
	return (found.position as Vector3).y if found else at.y


## He talks you through the dressing. Then he cannot.
func _wound(marrow: Companion) -> void:
	# The others come into the hut: Pell to his side, Ruta to the door.
	level.company[&"pell"].go(IN_HUT + Vector3(-0.2, 0.0, 1.3), true, IN_HUT)
	level.company[&"ruta"].go(Vector3(11.0, 0.05, 1.3), true, Vector3(2.0, 1.4, 0.0))
	var lines := [&"l3_340", &"l3_350", &"l3_360", &"l3_370", &"l3_380", &"l3_390"]
	level.objective("Press on the wound", wounded.who.global_position + Vector3.UP * 0.5)
	level.say(lines[0])
	level.say(lines[1])
	# A place to kneel in: held, never finished.
	var thing := level.hold_point(wounded.who.global_position, "press the dressing", 600.0)
	thing.area = Vector3(3.6, 2.0, 3.6)
	thing.kneel = true
	var next := 2
	var scolded := 0.0
	var pressed := 0.0
	var was := false
	while next < lines.size() or level.voice.busy() or pressed < 9.0:
		if level.player.using == thing:
			was = true
			pressed += 0.05
			if next < lines.size() and not level.voice.busy():
				level.say(lines[next])
				next += 1
		elif was and level.clock > scolded:
			scolded = level.clock + 7.0
			was = false
			level.say(&"l3_520", true)
		await level.seconds(0.05)
	wounded.dead = true
	level.objective("")
	# The prompt stays a few seconds too long.
	await level.seconds(5.0)
	thing.enabled = false
	await level.say(&"l3_400")
	marrow.face = wounded.who.global_position


func _hold_the_door(marrow: Companion) -> void:
	level.weapons_free(true)
	level.player.give(0, level.player.weapons[0].data)
	level.objective("Hold the door", HUT_DOOR + Vector3.UP * 1.4)
	level.put(level.company[&"ruta"], Vector3(11.6, 0.05, 0.9), -20.0)
	level.company[&"pell"].go(Vector3(14.0, 0.05, 3.4), true, HUT_DOOR)
	level.company[&"pell"].kneeling = true
	marrow.kneeling = true
	var entries: Array = []
	for spot: Vector3 in [Vector3(29.0, 0.05, -9.0), Vector3(31.0, 0.05, -5.0), Vector3(24.0, 0.05, -13.0),
			Vector3(30.0, 0.05, 6.0), Vector3(16.0, 0.05, -20.0), Vector3(27.0, 0.05, -8.0)]:
		entries.append({"at": spot, "facing": 90.0})
	var six := level.group("track", entries, false)
	var began := level.clock
	while level.clock - began < 45.0 or not six.cleared():
		for man in six.alive():
			man.stays = false
			if level.clock - began > 25.0:
				man.hunt(level.player)
			elif man.order != &"go":
				man.go(Vector3(8.0, 0.05, -1.5), true)
		if level.clock - began > 80.0:
			for man in six.alive():
				man.give_up()
		await level.seconds(0.3)


# ---------------------------------------------------------------- beat 8: ours, and not

func ours() -> void:
	level.checkpoint()
	level.weapons_free(false)
	level.pell_works(true)
	level.night.set_stage(&"storm", 2.0)
	var screen: Node3D = level.room.screen
	screen.settle(1.0)
	screen.percent = 100
	level.objective("Look at the screen", Room.SET_AT)
	level.put(level.company[&"pell"], level.PELL_AT, 180.0)
	level.company[&"pell"].face = Room.SET_AT
	level.put(level.company[&"marrow"], Vector3(-3.6, UP + 0.02, 2.4), 130.0)
	level.company[&"marrow"].face = Room.SET_AT
	level.put(level.company[&"ruta"], Vector3(-0.3, UP + 0.02, 2.5), 160.0)
	level.company[&"ruta"].face = Room.SET_AT
	for who: StringName in [&"pell", &"marrow", &"ruta"]:
		level.company[who].kneeling = false
	await level.until(func() -> bool:
		var player := level.player
		var to := Room.SET_AT + Vector3.UP * 0.25 - player.eyes()
		return to.length() < 4.2 and player.global_position.y > UP - 0.5 and (-player.view().basis.z).dot(to.normalized()) > 0.86)
	screen.drift(-1, 0.0, 2.5)
	await level.seconds(2.8)
	await level.say(&"l3_410")
	await level.seconds(2.0)
	for i in 3:
		screen.drift(i, 1.0, 2.4)
		await level.seconds(1.5)
	await level.say(&"l3_420")
	# Five full seconds with nothing from Pell.
	await level.seconds(5.0)
	await level.say(&"l3_430")
	await level.say(&"l3_440")
	await level.say(&"l3_450")
	await level.seconds(1.2)
	await level.say(&"l3_460")
	level.objective_text = ""
	level.objective_at = null
	await level.seconds(3.5)
	level.stage.fade(1.0, 3.0)
	await level.seconds(3.2)
