extends Mission
## Level 3, Long Night, on Relay as blue dusk turns to a snow storm: up the covered cable trench, the
## control building taken quietly or loudly, Pell at the set, three waves against the upper floor, the
## dark and the searchlight, the shell, Bas, and a signal that is theirs for a moment.
## The script is docs/story/level3.md.

const Night := preload("res://story/levels/level3/night.gd")
const Trench := preload("res://story/levels/level3/trench.gd")
const Watcher := preload("res://story/levels/level3/watcher.gd")
const Room := preload("res://story/levels/level3/room.gd")
const Siege := preload("res://story/levels/level3/siege.gd")
const Last := preload("res://story/levels/level3/last.gd")
const Ruin := preload("res://story/levels/level3/ruin.gd")
const Make := preload("res://story/levels/level3/make.gd")

const UP := RelayStation.UP
const START := Vector3(-26.3, -1.05, 13.0)
## The trench as a line, from the top of the west ramp to the foot of the steps to the south door.
const PATH := [Vector3(-28.5, 0.0, 13.0), Vector3(-25.0, -1.65, 13.0), Vector3(-14.0, -1.65, 13.0),
		Vector3(-12.0, -1.65, 12.0), Vector3(-2.0, -1.65, 12.0), Vector3(-2.0, -1.65, 9.6)]
const TRENCH_FOOT := Vector3(-2.0, -1.65, 9.8)
const WEST_DOOR := Vector3(-9.3, 1.2, 1.5)
const TRENCH_DOOR := Vector3(-2.0, 1.2, 4.9)
const PELL_AT := Vector3(-1.6, UP + 0.02, 3.3)
## Upstairs, away from the desk: where each friend stands while Pell works.
const POSTS := {&"marrow": [Vector3(-5.6, UP + 0.02, -2.6), 20.0], &"ruta": [Vector3(1.4, UP + 0.02, -3.9), 0.0],
		&"bas": [Vector3(-3.0, UP + 0.02, -0.5), 100.0]}
## How dark it is at the start of each beat.
const HOURS: Array[StringName] = [&"dusk", &"dusk", &"blue", &"night", &"night", &"dark", &"storm", &"storm"]

var night: Night
var room: Room
var siege: Siege
var last: Last
var ruin: Ruin
## Things of one beat only, thrown away when a beat is set up again.
var _temp: Array[Node] = []
var _lids: Node3D
var _skyline_said: bool = false
var _guns_offered: bool = false
## The flames that still burn when the lamps are out: stove, valve racks, the lantern in the hut.
var _fires: Array[OmniLight3D] = []


func map_index() -> int:
	return 2


func briefing() -> PackedStringArray:
	return PackedStringArray(["CHAIN CONTROL, THE RIDGE. 17:00.", "GIVE PELL FOUR MINUTES.", "TAKE THE SIGNAL BACK."])


func beats() -> Array[Callable]:
	return [_trench, _building, _making_ready, siege.waves, siege.dark, last.get_out, last.bas, last.ours]


func build() -> void:
	night = Night.new(map)
	_lids = Trench.build(self, night.walls())
	# Under the lids the sky hardly reaches.
	night.shade(AABB(Vector3(-24.5, -1.9, 10.8), Vector3(21.0, 1.9, 3.4)), 0.3, 0.8)
	night.shade(AABB(Vector3(-3.1, -1.9, 9.4), Vector3(2.2, 1.9, 1.8)), 0.3, 0.8)
	room = Room.new()
	add_child(room)
	room.build(map, night.walls())
	siege = Siege.new()
	siege.level = self
	add_child(siege)
	last = Last.new()
	last.level = self
	add_child(last)
	player.set_collision_mask_value(Make.PLAYER_ONLY, true)
	# The shell's damage is worked out now, behind the loading card.
	ruin = Ruin.new()
	add_child(ruin)
	ruin.prepare(map)
	for row: Array in [[Vector3(-7.5, 0.8, 3.6), Color("ff8a30"), 7.0, 1.5], [Vector3(11.25, 0.75, 1.15), Color("ffa24a"), 6.0, 1.3],
			[Vector3(3.9, 1.3, 0.4), Color("ff7a28"), 5.5, 0.9], [Vector3(-5.6, UP + 0.6, 0.9), Color("ff8a34"), 5.0, 0.55]]:
		# The level's own, so that a restart does not throw them away.
		var flame := OmniLight3D.new()
		flame.position = row[0]
		flame.light_color = row[1]
		flame.omni_range = row[2]
		add_child(flame)
		flame.set_meta(&"strength", row[3])
		_fires.append(flame)


func set_scene(index: int) -> void:
	for thing in _temp:
		if is_instance_valid(thing):
			thing.queue_free()
	_temp.clear()
	_skyline_said = false
	_guns_offered = false
	night.set_stage(HOURS[index])
	room.block(memory.get("blocked", &""))
	room.connected(true)
	room.stand_ladder(false)
	room.screen.percent = [0, 0, 0, 20, 68, 85, 100, 100][index]
	room.screen.settle(1.0)
	for gun: Node3D in room.guns.values():
		gun.visible = true
	room.screen.rotation = Vector3.ZERO
	# Glass and drums as they were.
	Hazards.reset(map)
	for who: StringName in [&"marrow", &"ruta", &"pell", &"bas"]:
		if who == &"bas" and index >= 6:
			continue
		var mate := friend(who)
		mate.low = false
		mate.face = Vector3.INF
		mate.visible = true
		mate._has_gun = true
		mate.look_at_person(null)
		mate.posture(&"")
	# The friends are in the world by now, so the later beats can place them.
	siege.reset()
	last.reset(index)
	match index:
		0:
			player.teleport(Transform3D(Basis(Vector3.UP, -PI * 0.5), START))
			for who: StringName in _along(PATH, 2.3):
				var spot: Vector3 = _along(PATH, 2.3)[who]
				put(company[who], spot, -90.0)
				company[who].low = true
		1:
			var spots := {&"marrow": Vector3(-2.0, -1.62, 10.3), &"ruta": Vector3(-2.3, -1.62, 11.7),
					&"pell": Vector3(-3.8, -1.62, 12.0), &"bas": Vector3(-5.3, -1.62, 12.0)}
			for who: StringName in spots:
				put(company[who], spots[who], 0.0)
				company[who].low = true
		2, 3, 4:
			for who: StringName in POSTS:
				put(company[who], POSTS[who][0], POSTS[who][1])
			put(company[&"pell"], PELL_AT, 180.0)
			company[&"pell"].face = room.SET_AT
			offer_guns()
			pell_works(true)
	if index >= 1:
		player.switch_to(1 if index == 1 else 0)


## Spots along the trench for the four of them, the player being "at" metres along it.
func _along(path: Array, at: float) -> Dictionary:
	var out := {}
	var ahead := {&"marrow": 2.8, &"ruta": -1.5, &"pell": -2.7, &"bas": -3.9}
	for who: StringName in ahead:
		out[who] = _point(path, maxf(at + float(ahead[who]), 0.2 + 0.3 * out.size()))
	return out


func _point(path: Array, at: float) -> Vector3:
	var left := at
	for i in path.size() - 1:
		var long: float = (path[i + 1] as Vector3).distance_to(path[i])
		if left <= long or i == path.size() - 2:
			return (path[i] as Vector3).lerp(path[i + 1], clampf(left / long, 0.0, 1.0))
		left -= long
	return path[-1]


## How far along the trench a place is.
func _travelled(point: Vector3) -> float:
	var best := 0.0
	var near := 1.0e9
	var before := 0.0
	for i in PATH.size() - 1:
		var from: Vector3 = PATH[i]
		var to: Vector3 = PATH[i + 1]
		var spot := Geometry3D.get_closest_point_to_segment(point, from, to)
		var off := Vector2(point.x - spot.x, point.z - spot.z).length()
		if off < near:
			near = off
			best = before + from.distance_to(spot)
		before += from.distance_to(to)
	return best


func keep(thing: Node) -> Node:
	_temp.append(thing)
	return thing


func kneel_at(who: StringName, spot: Vector3, look: Vector3 = Vector3.INF) -> void:
	company[who].go(spot, false, look)
	company[who].kneeling = true


# ---------------------------------------------------------------- beat 1: the trench

func _trench() -> void:
	checkpoint()
	objective("Follow the trench", TRENCH_FOOT)
	for row: Array in [[Vector3(-23.2, 0.05, 11.35), Vector3(-15.0, 0.05, 11.35)],
			[Vector3(-4.2, 0.05, 13.55), Vector3(-12.2, 0.05, 13.55)], [Vector3(0.1, 0.05, 10.9), Vector3(0.1, 0.05, 7.2)]]:
		_watcher(row[0], row[1])
	say(&"l3_010")
	say(&"l3_020")
	if player.level < 0.5:
		prompt("%s  Crouch" % InputSetup.key_name(&"crouch"))
	var said := false
	var order := 0.0
	while true:
		var at := _travelled(player.global_position)
		if player.level > 0.5:
			prompt("")
		if not said and at > 9.0:
			said = true
			say(&"l3_030")
			say(&"l3_040")
		_watch_skyline()
		if clock >= order:
			order = clock + 0.25
			var spots := _along(PATH, at)
			for who: StringName in spots:
				var mate: Companion = company[who]
				# Never backwards past the player: they wait where they are.
				if _travelled(spots[who]) >= _travelled(mate.global_position) - 0.4 and mate.global_position.distance_to(spots[who]) > 0.8:
					mate.go(spots[who], who == &"marrow" and at > _travelled(mate.global_position) - 1.0, TRENCH_FOOT + Vector3.UP * 1.2)
		if at > _travelled(TRENCH_FOOT) - 2.2 and player.global_position.distance_to(TRENCH_FOOT) < 3.4:
			break
		await seconds(0.05)
	prompt("")
	if not said:
		say(&"l3_030")
		say(&"l3_040")
	while voice.busy():
		await seconds(0.2)
	objective("Check in")
	await check_in()
	await say(&"l3_050")


func _watcher(from: Vector3, to: Vector3) -> void:
	var man := StoryBot.make(Watcher, Teams.CORVANE, "Sentry", difficulty, [&"ak74u", &"makarov"]) as Sentry
	man.mission = self
	add_child(man)
	man.teleport(Transform3D(Basis.IDENTITY, from))
	man.stand()
	man.patrol(PackedVector3Array([to, from]))
	keep(man)


## Out of the trench, or ahead of the sergeant: once is enough.
func _watch_skyline() -> void:
	if _skyline_said:
		return
	var up := player.global_position.y > -0.5 and player.global_position.x > -24.0
	if up or _travelled(player.global_position) > _travelled(company[&"marrow"].global_position) + 1.5:
		_skyline_said = true
		say(&"l3_470", true)


# ---------------------------------------------------------------- beat 2: the building

func _building() -> void:
	checkpoint()
	player.switch_to(1)
	var stove := group("stove", [
		{"at": Vector3(-7.1, 0.05, 3.1), "facing": 128.0},
		{"at": Vector3(-8.5, 0.05, 2.5), "facing": -172.0},
		{"at": Vector3(-6.8, 0.05, 4.5), "facing": 75.0},
	])
	var stair := group("stair", [{"at": Vector3(-6.1, 1.75, -4.35), "facing": 90.0}])
	var cards := group("cards", [
		{"at": Vector3(-2.65, UP + 0.05, 0.5), "facing": 90.0},
		{"at": Vector3(-5.75, UP + 0.05, -0.35), "facing": -135.0},
	])
	objective("Clear the building", Vector3(-4.0, 1.4, 2.0))
	for id: StringName in [&"l3_060", &"l3_070", &"l3_080", &"l3_090"]:
		say(id)
	for who: StringName in company:
		company[who].low = true
	var began := clock
	var loud := false
	var called := false
	var downstairs := false
	while not (stove.cleared() and stair.cleared() and cards.cleared()):
		_lesson([stove, stair, cards])
		if not loud and alarmed:
			loud = true
			for man in cards.alive():
				man.go(Vector3(-2.5, UP + 0.05, -4.2), true, Vector3(-8.0, 1.6, -4.35))
			for who: StringName in company:
				company[who].low = false
		if not called and not alarmed and not (stove.cleared() and stair.cleared()) and clock - began > 45.0 and not cards.alive().is_empty():
			# The card players argue, and one comes down to look.
			called = true
			cards.alive()[0].go(Vector3(-9.1, 0.05, -4.35), false, Vector3(-4.0, 1.4, 2.0))
		if not downstairs and stove.cleared() and stair.cleared():
			downstairs = true
			objective("Clear the upper floor", Vector3(-3.0, UP + 1.0, 0.0))
		await seconds(0.1)
	prompt("")
	weapons_free(false)
	objective("Go upstairs", Vector3(-2.5, UP + 1.0, -2.0))
	for who: StringName in POSTS:
		company[who].low = false
		company[who].go(POSTS[who][0], false, Vector3(-2.0, UP + 1.4, 3.0))
	company[&"pell"].low = false
	company[&"pell"].go(PELL_AT, false, room.SET_AT)
	await until(func() -> bool: return player.global_position.y > UP - 0.3 and player.global_position.x > -3.6)


## Show the knife key behind a man who has not seen you.
func _lesson(groups_here: Array) -> void:
	var words := ""
	for each: StoryGroup in groups_here:
		for man in each.alive():
			if man.alerted:
				continue
			var to := man.global_position - player.global_position
			if to.length() < 2.6 and (-man.view().basis.z).dot(to.normalized()) > 0.3:
				words = "%s  Knife" % InputSetup.key_name(&"melee")
	prompt(words)


# ---------------------------------------------------------------- beat 3: making ready

func offer_guns() -> void:
	if _guns_offered:
		return
	_guns_offered = true
	_offer_gun(&"m14", "take the M14", Room.M14_AT)
	_offer_gun(&"m60", "take the M60", Room.M60_AT)


func _offer_gun(id: StringName, words: String, at: Vector3) -> void:
	var thing := hold_point(at, words, 0.3, 1.8)
	thing.used.connect(func(_by: Fighter) -> void:
		player.give(0, Arsenal.data(id))
		player.switch_to(0)
		(room.guns[id] as Node3D).visible = false
		thing.enabled = false)


func _fill_ammo() -> void:
	for slot in 2:
		player.give(slot, player.weapons[slot].data)
	player.grenades = Fighter.GRENADES


func _making_ready() -> void:
	checkpoint()
	# The sentries outside walk off round the far end.
	for thing in _temp:
		if is_instance_valid(thing) and thing is Sentry:
			(thing as Sentry).go(Vector3(27.0, 0.05, 17.0))
			get_tree().create_timer(16.0, false).timeout.connect(thing.queue_free)
	offer_guns()
	room.screen.percent = 0
	company[&"pell"].go(PELL_AT, false, room.SET_AT)
	company[&"pell"].face = room.SET_AT
	pell_works(true)
	await say(&"l3_100")
	say(&"l3_110")
	objective("Block a way in")
	var west := hold_point(WEST_DOOR, "shove the crates across the west door", 1.2, 2.6)
	var south := hold_point(TRENCH_DOOR, "drop the shutter on the trench door", 1.2, 2.6)
	idle_line(&"l3_480", 24.0)
	var which: int = await any_of([when_used(west), when_used(south), when_after(45.0)])
	west.enabled = false
	south.enabled = false
	_idle.clear()
	if which == 2:
		# Too slow: they come with both ways open.
		memory.blocked = &""
		return
	memory.blocked = &"west" if which == 0 else &"trench"
	room.block(memory.blocked, 1.4)
	Sfx.play_at(&"land_metal", WEST_DOOR if which == 0 else TRENCH_DOOR)
	say(&"l3_120")
	_torches()
	objective("Take ammunition", Room.AMMO_AT)
	var ammo := hold_point(Room.AMMO_AT, "take ammunition", 0.8, 2.2)
	await used(ammo)
	ammo.enabled = false
	_fill_ammo()
	company[&"bas"].go(Vector3(-3.3, UP + 0.02, 0.0), false, player.eyes())
	await say(&"l3_130")
	await say(&"l3_140")
	await say(&"l3_150")
	await say(&"l3_160")
	objective("Check in")
	# The dial turns to eight, and Ruta watches.
	company[&"ruta"].look_at_person(player)
	await check_in()
	await say(&"l3_170")
	company[&"ruta"].look_at_person(null)


## Torches far up the track: take a bearing if you like.
func _torches() -> void:
	var at := Vector3(27.0, 1.2, -17.0)
	for i in 4:
		var torch := Make.glint(self, at + Vector3(i * 1.7, 0.2 * (i % 2), i * -0.9), Color(1.0, 0.86, 0.6), 0.55)
		keep(torch)
	var thing := hold_point(at, "take a bearing on the torches", 1.2, 600.0)
	thing.used.connect(func(_by: Fighter) -> void:
		screen.compass = true
		screen.bearings.append(screen.heading_to(at))
		thing.enabled = false
		get_tree().create_timer(4.0, false).timeout.connect(func() -> void:
			if is_instance_valid(screen):
				screen.compass = false))


## Through a floor of this building a silenced pistol or a blade is not heard.
func _on_shot(shooter: Node, origin: Vector3, loudness: float) -> void:
	if shooter != player:
		return
	var data := player.weapon.data
	if not (data.shot == WeaponData.Shot.BLADE or Attachments.is_silenced(data)):
		super(shooter, origin, loudness)
		return
	shots += 1
	for each in groups:
		for man in each.alive():
			if man.global_position.distance_to(origin) < 5.0 and absf(man.global_position.y - player.global_position.y) < 2.2:
				man.notice(0.55, origin)


## The flames flicker; with the lamps on they are not needed.
func _process(_delta: float) -> void:
	var dark := night != null and night.dim()
	for i in _fires.size():
		var flame := _fires[i]
		flame.visible = dark
		flame.light_energy = float(flame.get_meta(&"strength")) * (1.0 + 0.09 * sin(clock * 13.0 + i * 2.0) + 0.06 * sin(clock * 31.0 + i))


## Pell at the set: empty hands working it, and no shooting. Otherwise a soldier with his rifle again.
func pell_works(on: bool) -> void:
	var pell: Companion = company[&"pell"]
	pell._has_gun = not on
	pell.tight = on
	pell.posture(&"work_table" if on else &"")
