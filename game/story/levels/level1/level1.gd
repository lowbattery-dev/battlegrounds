extends Mission
## Level 1, Low Tide, beats 1 to 3: the slip, the first check-in, and the quiet way to the harbour office.
## The script is docs/story/level1.md; beats 4 to 6 are not built yet.

const Slip := preload("res://story/levels/level1/slip.gd")
## Beside the player: x to their right, z behind. Tam walks on Marrow's right.
const PLACES := {&"marrow": Vector3(-1.6, 0.0, 0.6), &"ruta": Vector3(1.8, 0.0, 2.4),
		&"pell": Vector3(-1.0, 0.0, 3.4), &"bas": Vector3(0.8, 0.0, 4.4)}
const WAIT := {&"marrow": Vector3(-25.0, 0.05, -8.4), &"ruta": Vector3(-24.4, 0.05, -9.8),
		&"pell": Vector3(-25.8, 0.05, -10.2), &"bas": Vector3(-27.4, 0.05, -9.4)}
const OFFICE := Vector3(-3.0, 0.05, 15.0)
const OFFICE_DOOR := Vector3(-6.6, 0.05, 13.8)
const PAGE := "TESSALY HARBOUR OFFICE\n\nYour report of a position error.\n\nNO FAULT FOUND.\n\nE.H."

var gate: Node3D
var dock_gate: Node3D


func briefing() -> PackedStringArray:
	return PackedStringArray(["TESSALY HARBOUR. 05:40.", "FIND THE HARBOUR MASTER, O. GADE.", "CHECK IN WITH THE DIRECTOR."])


func beats() -> Array[Callable]:
	return [_slip, _first_check_in, _net_sheds]


func build() -> void:
	var props := Node3D.new()
	add_child(props)
	gate = Slip.build(stage, props)
	player.set_collision_mask_value(Slip.PLAYER_ONLY, true)


func set_scene(index: int) -> void:
	gate.position = Slip.GATE + (Vector3.UP * 3.4 if index > 0 else Vector3.ZERO)
	var marrow := friend(&"marrow")
	for who: StringName in PLACES:
		var mate := friend(who)
		put(mate, WAIT[who], 180.0 if index == 0 else -90.0)
	if index == 0:
		put(marrow, Vector3(-27.6, 0.05, -4.8), 180.0)
		player.teleport(Transform3D(Basis.IDENTITY, Slip.START))


func _walk_with_me() -> void:
	for who: StringName in PLACES:
		company[who].follow(player, PLACES[who])


# ---------------------------------------------------------------- beat 1: the slip

func _slip() -> void:
	checkpoint()
	objective("Climb the ladder", Vector3(-28.6, 0.3, Slip.LEDGE_Z))
	for id: StringName in [&"l1_010", &"l1_020", &"l1_030", &"l1_040"]:
		say(id)
	prompt("%s  Walk" % InputSetup.key_name(&"move_forward"))
	await until(func() -> bool: return player.global_position.z < Slip.SPRINT_Z)
	prompt("Hold %s  Sprint" % InputSetup.key_name(&"sprint"))
	await until(func() -> bool: return player.sprinting or player.global_position.z < Slip.SPRINT_Z - 1.4)
	prompt("%s while sprinting  Dive at the chain" % InputSetup.key_name(&"crouch"))
	await until(func() -> bool: return player.global_position.z < Slip.CHAIN_Z + 0.3)
	prompt("Stay low and crawl under")
	await until(func() -> bool: return player.global_position.z < Slip.CHAIN_Z - 0.7)
	prompt("%s  Stand, then %s at the ladder" % [InputSetup.key_name(&"prone"), InputSetup.key_name(&"jump")])
	idle_line(&"l1_490", 20.0)
	await until(func() -> bool: return player.global_position.z < Slip.LEDGE_Z - 1.0 and player.on_ground)
	prompt("")
	say(&"l1_050")
	say(&"l1_060")
	say(&"l1_070")
	say(&"l1_080")
	objective("Fix your position")
	await say(&"l1_090")
	await bearing(Slip.TOWER, "the church tower")
	await bearing(Slip.BEACON, "the green beacon")
	say(&"l1_100")
	await say(&"l1_110")
	screen.compass = false
	stage.open_door(gate)
	objective("Follow Marrow", company[&"marrow"])
	company[&"marrow"].go(WAIT[&"marrow"])
	await reached(WAIT[&"marrow"], false, 4.0)


# ---------------------------------------------------------------- beat 2: the first check-in

func _first_check_in() -> void:
	checkpoint()
	_walk_with_me()
	objective("Check in")
	for id: StringName in [&"l1_120", &"l1_130", &"l1_140", &"l1_150", &"l1_160"]:
		say(id)
	await say(&"l1_170")
	company[&"marrow"].kneeling = true
	company[&"marrow"].stand(company[&"marrow"].global_position)
	await check_in()
	await say(&"l1_180")
	await say(&"l1_190")
	company[&"marrow"].kneeling = false


# ---------------------------------------------------------------- beat 3: nets and office, quietly

func _net_sheds() -> void:
	checkpoint()
	for who: StringName in WAIT:
		company[who].go(WAIT[who], false, Vector3(-10.0, 1.4, 9.0))
		company[who].kneeling = true
	if not memory.get("at_office", false):
		await _past_the_guards()
		memory.at_office = true
		checkpoint()
	for who: StringName in PLACES:
		company[who].kneeling = false
	_walk_with_me()
	await _the_office()


func _past_the_guards() -> void:
	objective("Reach the harbour office", OFFICE)
	say(&"l1_200")
	say(&"l1_210")
	say(&"l1_220")
	var guards := group("sheds", [
		{"at": Vector3(-17.0, 0.05, 7.4), "facing": -90.0, "route": [Vector3(-17.0, 0.05, 7.4), Vector3(-10.0, 0.05, 7.4)]},
		{"at": Vector3(-11.0, 0.05, 6.8), "facing": 90.0, "route": [Vector3(-11.0, 0.05, 6.8), Vector3(-17.0, 0.05, 6.8)]},
		{"at": Vector3(-16.5, 0.05, 10.9), "facing": 0.0},
	])
	idle_line(&"l1_500", 30.0, 45.0)
	ahead_line(&"l1_510", Vector3(9.0, 0.0, 8.0), 4.0)
	while true:
		_lesson(guards)
		if alarmed:
			break
		if _at(player, OFFICE_DOOR, 2.0) or player.global_position.x > -5.8 and player.global_position.z > 10.0 and player.global_position.x < 8.0:
			prompt("")
			return
		await seconds(0.1)
	prompt("")
	await _fight_at_the_sheds(guards)


## Show the knife key behind a guard who has not seen you.
func _lesson(guards: StoryGroup) -> void:
	var words := ""
	for man in guards.alive():
		var to := man.global_position - player.global_position
		if to.length() < 3.0 and (-man.view().basis.z).dot(to.normalized()) > 0.3:
			words = "%s  Knife" % InputSetup.key_name(&"melee")
	prompt(words)


func _fight_at_the_sheds(guards: StoryGroup) -> void:
	say(&"l1_520", true)
	for who: Companion in company.values():
		who.kneeling = false
		who.hunt(player)
		who.stays = true
		who.follow(player, PLACES[who.cast_name])
	var more := group("crane end", [
		{"at": Vector3(-19.0, 0.05, -14.0)}, {"at": Vector3(-16.0, 0.05, -16.0)},
		{"at": Vector3(-4.0, 0.05, -15.0)}, {"at": Vector3(-1.0, 0.05, -17.0)},
	], false)
	more.command(&"attack", Vector3.INF, player)
	objective("Clear the sheds")
	await until(func() -> bool: return guards.cleared() and more.cleared())
	weapons_free(false)


func _the_office() -> void:
	objective("Find Gade", Slip.DESK)
	var page := hold_point(Slip.DESK, "read the letter", 0.4)
	var read := when_used(page)
	await reached(OFFICE, false, 4.5)
	await say(&"l1_230")
	company[&"ruta"].point(Vector3(3.0, 0.0, -2.0))
	objective("Check in")
	await check_in()
	company[&"ruta"].pose = &""
	if read.call():
		memory.page = true
		await read_page("A LETTER, STAMPED", PAGE)
	await say(&"l1_240")
	await say(&"l1_250")
	await say(&"l1_260")
