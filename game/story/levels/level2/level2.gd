extends Mission
## Level 2, Cut the Line: the rail depot at noon, on Switchyard. The script is docs/story/level2.md.
## Under the wagons past the patrol, the chained van and the fight in the lanes, then the signal cabin,
## the two tank cars, the run for the culvert and the boy by it.

const Yard := preload("res://story/levels/level2/yard.gd")
const Holdfast := preload("res://story/levels/level2/holdfast.gd")
const Patrolman := preload("res://story/levels/level2/patrolman.gd")
const Props := preload("res://story/levels/level2/props.gd")

const START := Vector3(-19.6, 0.05, -19.2)
const START_WAIT := {&"marrow": Vector3(-18.0, 0.05, -19.4), &"ruta": Vector3(-21.4, 0.05, -18.8),
		&"pell": Vector3(-23.0, 0.05, -19.6), &"bas": Vector3(-25.2, 0.05, -18.8)}
## Where each friend lies under the two wagons of the crawl (x only; the player takes the middle).
const UNDER_VAN := {&"marrow": -7.6, &"ruta": -10.0, &"pell": -10.9, &"bas": -6.8}
const UNDER_FLAT := {&"marrow": -13.3, &"ruta": -16.3, &"pell": -17.3, &"bas": -12.4}
const VAN_Z := -16.5
const FLAT_Z := -7.2
## Where they wait while the chain is cut, in the lee of the van.
const DOOR_WAIT := {&"marrow": Vector3(-11.6, 0.05, -0.2), &"ruta": Vector3(-14.9, 0.05, 0.3),
		&"pell": Vector3(-16.6, 0.05, -0.6), &"bas": Vector3(-10.4, 0.05, -1.4)}
## Beside the player in a fight: x to their right, z behind.
const PLACES := {&"marrow": Vector3(-1.6, 0.0, 0.8), &"ruta": Vector3(1.7, 0.0, 2.0),
		&"pell": Vector3(-1.0, 0.0, 3.4), &"bas": Vector3(0.8, 0.0, 4.4)}
const RAMP_FOOT := Vector3(-13.3, 0.05, -0.1)
const CABIN_DOOR := Vector3(1.4, 0.05, 0.9)
const HORN := Vector3(6.4, 5.4, -5.0)
## Where each stands on the cabin's operating floor, and which way (degrees, 0 is north).
const UPSTAIRS := {&"marrow": [Vector3(-1.3, 2.85, -1.1), 180.0], &"ruta": [Vector3(3.1, 2.85, -1.0), -130.0],
		&"pell": [Vector3(-2.6, 2.85, -2.4), 90.0], &"bas": [Vector3(1.7, 2.85, -2.7), 0.0]}
## The lee of the cabin, out of sight of the north siding's near end.
const LEE := {&"bas": [Vector3(0.6, 0.05, -5.7), 0.0], &"marrow": [Vector3(-1.1, 0.05, -5.9), -40.0],
		&"ruta": [Vector3(2.4, 0.05, -5.9), 50.0], &"pell": [Vector3(-2.4, 0.05, -5.6), -60.0]}
const CHARGE_6 := Vector3(4.15, 1.72, -15.43)
const CHARGE_7 := Vector3(13.85, 1.72, -15.43)
const ROLLS := Vector3(19.7, 0.0, -14.35)
const SHEET := Vector3(19.35, 0.93, -13.83)
const CRATE := Vector3(0.55, 0.0, -6.65)
## The Stakeout on the cabin's north wall.
const SHOTGUN := Vector3(-1.9, 3.5, -4.47)
## Out of the yard: the culvert under the south fence, and the boy beside it.
const CULVERT := Vector3(-24.3, 0.05, 20.2)
const BOY := Vector3(-22.9, 0.05, 20.35)
## The patrol's round: west along the north lane, down past the water tower, back along the middle one.
const ROUND: Array[Vector3] = [Vector3(-2.0, 0.05, -13.9), Vector3(-14.0, 0.05, -13.9), Vector3(-26.3, 0.05, -12.0),
		Vector3(-23.0, 0.05, -4.4), Vector3(-14.0, 0.05, -4.3), Vector3(-6.0, 0.05, -4.6), Vector3(-3.0, 0.05, -11.0)]

var yard: Yard
var props: Props

var _horn: Node3D
var _patrol: StoryGroup
var _sheet_hold: Usable


func map_index() -> int:
	return 1


func briefing() -> PackedStringArray:
	return PackedStringArray(["RAIL DEPOT. 11:50.", "CORVANE'S DIESEL LEAVES AT ONE.", "BURN TANK CARS SIX AND SEVEN."])


func beats() -> Array[Callable]:
	return [_under_the_wagons, _the_wagon_door, _the_cabin, _the_charges, _forty_five_seconds, _the_embankment]


## The mission's own guns: an MP5K and the silenced pistol.
func _arm() -> void:
	super()
	player.give(0, Arsenal.data(&"mp5k"))


func build() -> void:
	yard = Yard.new(map)
	add_child(yard)
	props = Props.new(self, map)
	add_child(props)
	_horn = Node3D.new()
	add_child(_horn)
	_horn.position = HORN


func set_scene(index: int) -> void:
	yard.reset(index >= 2, index >= 2)
	props.reset()
	_patrol = null
	if index >= 4:
		props.charge(CHARGE_6)
		props.charge(CHARGE_7)
	props.rolls(ROLLS, 0.0)
	props.crate(CRATE)
	if memory.get("shotgun", false):
		player.give(0, Arsenal.data(&"stakeout"))
	if not memory.get("sheet", false):
		props.sheet(SHEET, 0.0)
	for who: StringName in START_WAIT:
		var mate := friend(who)
		mate.order = &"stand"
		match index:
			0: put(mate, START_WAIT[who], -90.0)
			1: put(mate, DOOR_WAIT[who], 180.0)
			2: put(mate, CABIN_DOOR + PLACES[who] * Vector3(1.0, 0.0, -0.4), 0.0)
			3: put(mate, UPSTAIRS[who][0], UPSTAIRS[who][1])
			4: put(mate, LEE[who][0] + Vector3(6.0, 0.0, -6.0), -90.0)
			_: put(mate, CULVERT + Vector3(1.6, 0.0, -2.6) + PLACES[who] * Vector3(1.0, 0.0, -0.5), 180.0)
	if index == 0:
		player.teleport(Transform3D(Basis(Vector3.UP, -PI * 0.5), START))


func _walk_with_me() -> void:
	for who: StringName in PLACES:
		company[who].lying = false
		company[who].kneeling = false
		company[who].follow(player, PLACES[who])


# ---------------------------------------------------------------- beat 1: under the wagons

func _under_the_wagons() -> void:
	checkpoint()
	_patrol = _the_patrol(4)
	for id: StringName in [&"l2_010", &"l2_020", &"l2_030", &"l2_040", &"l2_050"]:
		say(id)
	objective("Crawl to the wagon door", Yard.LOCK)
	for who: StringName in UNDER_VAN:
		company[who].go(Vector3(UNDER_VAN[who], 0.05, -18.7), false, Vector3(UNDER_VAN[who], 0.5, -10.0))
		company[who].kneeling = true
	var stage_of := {&"said": false, &"crawl": 0, &"warned": false}
	while not alarmed:
		_bring_the_squad(stage_of)
		_watch_boots(stage_of)
		if player.global_position.z > -2.6 and _at(player, RAMP_FOOT, 3.0):
			break
		await seconds(0.1)
	prompt("")
	if alarmed:
		await _caught()
	memory.unseen = not alarmed


## Friends go under each wagon as the player gets to it, and out again after him.
func _bring_the_squad(state: Dictionary) -> void:
	var at := player.global_position
	match int(state.crawl):
		0:
			if at.x > -13.0 and at.z < -17.0:
				prompt("%s  Lie flat and crawl under" % InputSetup.key_name(&"prone"))
				say(&"l2_060")
				say(&"l2_070")
				_crawl_to(UNDER_VAN, VAN_Z)
				state.crawl = 1
			elif at.z > -15.0:
				state.crawl = 1
		1:
			if player.prone > 0.5:
				prompt("")
			if at.z > -14.6:
				_crawl_to(UNDER_VAN, -14.2)
				state.crawl = 2
		2:
			if _squad_near_z(-14.2, 0.7) or at.z > -10.0:
				for who: StringName in UNDER_FLAT:
					company[who].lying = false
					company[who].go(Vector3(UNDER_FLAT[who], 0.05, -9.4), false, Vector3(UNDER_FLAT[who], 0.5, 0.0))
				state.crawl = 3
		3:
			if at.z > -9.6:
				_crawl_to(UNDER_FLAT, FLAT_Z)
				state.crawl = 4
		4:
			if at.z > -5.0:
				_crawl_to(UNDER_FLAT, -5.0)
				state.crawl = 5
		5:
			if _squad_near_z(-5.0, 0.7) or at.z > -1.5:
				for who: StringName in DOOR_WAIT:
					company[who].lying = false
					company[who].go(DOOR_WAIT[who], false, Yard.LOCK)
					company[who].kneeling = true
				state.crawl = 6


func _crawl_to(spots: Dictionary, z: float) -> void:
	for who: StringName in spots:
		company[who].kneeling = false
		company[who].crawl(PackedVector3Array([Vector3(spots[who], 0.05, z)]))


func _squad_near_z(z: float, within: float) -> bool:
	return company.values().all(func(who: Companion) -> bool: return absf(who.global_position.z - z) < within)


## Lying still while boots pass: Marrow says so once when a pair of them stops near.
func _watch_boots(state: Dictionary) -> void:
	if state.warned or player.prone < 0.9:
		return
	for man in _patrol.alive():
		if man.global_position.distance_to(player.global_position) < 3.5:
			say(&"l2_410")
			state.warned = true
			return


func _caught() -> void:
	weapons_free(true)
	_walk_with_me()
	objective("Clear the patrol")
	await cleared(_patrol)
	weapons_free(false)
	objective("Crawl to the wagon door", Yard.LOCK)
	for who: StringName in DOOR_WAIT:
		company[who].go(DOOR_WAIT[who], false, Yard.LOCK)
	await reached(RAMP_FOOT, false, 3.0)


## Four on a round, a few paces apart.
func _the_patrol(count: int) -> StoryGroup:
	var made := group("patrol", [])
	for i in count:
		var from := Vector3(-1.0 + i * 2.1, 0.05, -13.9)
		var route: Array[Vector3] = [from]
		route.append_array(ROUND.slice(1))
		route.append(ROUND[0])
		var man := _enemy(Patrolman, made, from, 90.0)
		man.patrol(PackedVector3Array(route))
	return made


## The patrol walks off east and is gone once nobody can see it go.
func _send_away(who: StoryGroup) -> void:
	for man in who.alive():
		man.set(&"leaving", true)
		man.go(Vector3(26.0, 0.05, -12.0))


func _drop_unseen(who: StoryGroup) -> void:
	for man in who.alive():
		if man.global_position.distance_to(player.global_position) > 12.0 and not _in_view(man.global_position):
			who.members.erase(man)
			man.queue_free()


## An enemy of the level's own kind, added to a group by hand.
func _enemy(kind: GDScript, into: StoryGroup, at: Vector3, facing: float) -> Sentry:
	var man := StoryBot.make(kind, Teams.CORVANE, "Guard", difficulty, [&"ak74u", &"makarov"]) as Sentry
	man.mission = self
	add_child(man)
	man.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(facing)), at))
	into.members.append(man)
	into.spawned += 1
	if alarmed:
		man.alert(player.global_position)
	return man


## A man who keeps to his spot: under a wagon (lying) or up on a roof.
func _holdfast(into: StoryGroup, at: Vector3, facing: float, lying: bool = false) -> void:
	var man := _enemy(Holdfast, into, at, facing)
	man.lying = lying
	if lying:
		# Flat from the first instant: standing, he would not fit under the floor he is under.
		man._lie_down = true
		man.level = 2.0
		man._fit_body()


# ---------------------------------------------------------------- beat 2: the wagon door

func _the_wagon_door() -> void:
	checkpoint()
	var unseen: bool = memory.get("unseen", false)
	if _patrol and not alarmed:
		_send_away(_patrol)
	# Two men wait inside the van; behind a shut door, so none of them appears from nothing.
	var facing := 180.0 if unseen else 0.0
	var inside := group("van", [{"at": Vector3(-15.4, 1.2, 3.5), "facing": facing}, {"at": Vector3(-10.4, 1.2, 3.3), "facing": facing + 30.0}])
	say(&"l2_080")
	objective("Cut the chain", Yard.LOCK)
	var lock := hold_point(Yard.LOCK + Vector3(0.0, 0.0, -0.25), "cut the chain", 1.6, 2.6)
	var cut := when_used(lock)
	while not cut.call() and not (player.global_position.z > 2.4 and absf(player.global_position.x - Yard.CAR.x) < 5.0):
		if _patrol:
			_drop_unseen(_patrol)
		await seconds(0.2)
	lock.queue_free()
	yard.open_the_door()
	_walk_with_me()
	objective("Reach the signal cabin", CABIN_DOOR)
	var under := group("under", [])
	_holdfast(under, Vector3(11.0, 0.08, 3.6), 90.0, true)
	if not unseen:
		# They heard the chain go: a breath while the doors run, then they shoot.
		await seconds(1.7)
		raise_alarm(Yard.LOCK)
	await _until_the_lanes(inside)
	var pairs := _lane_pairs(unseen)
	await _until_the_shunt(pairs)
	var more := group("north end", [{"at": Vector3(20.0, 0.05, -4.2), "facing": 90.0}, {"at": Vector3(23.0, 0.05, -3.2), "facing": 90.0},
			{"at": Vector3(24.0, 0.05, -12.0), "facing": 90.0}, {"at": Vector3(22.0, 0.05, -13.6), "facing": 90.0},
			{"at": Vector3(12.0, 0.05, -12.8), "facing": 90.0}], false)
	more.command(&"attack", Vector3.INF, player)
	await say_when_free(&"l2_110")
	say(&"l2_120")
	ahead_line(&"l2_450", CABIN_DOOR, 4.0)
	while not _by_the_cabin():
		if _patrol:
			_drop_unseen(_patrol)
		await seconds(0.1)
	objective_at = null


## The fight begins when a shot or a shout gives it away, or when the player is through the van.
func _until_the_lanes(inside: StoryGroup) -> void:
	while not (alarmed or player.global_position.z > 4.2 or inside.cleared()):
		await seconds(0.1)
	weapons_free(true)
	if not inside.cleared() and player.global_position.z > 4.2:
		raise_alarm(player.global_position)


## Pairs from both ends of the south lane; the first never comes if the patrol saw nothing.
func _lane_pairs(unseen: bool) -> Array[StoryGroup]:
	var made: Array[StoryGroup] = []
	if not unseen:
		var west := group("west pair", [{"at": Vector3(-26.0, 0.05, 5.8), "facing": -90.0}, {"at": Vector3(-27.0, 0.05, 4.4), "facing": -90.0}], false)
		west.command(&"attack", Vector3.INF, player)
		made.append(west)
		say(&"l2_090", true)
	var east := group("east pair", [{"at": Vector3(24.5, 0.05, 5.8), "facing": 90.0}, {"at": Vector3(26.0, 0.05, 4.4), "facing": 90.0}], false)
	east.command(&"attack", Vector3.INF, player)
	made.append(east)
	say(&"l2_100", false, _horn)
	return made


## The wagon is shunted once the player is out past the van, or the pairs are dealt with.
func _until_the_shunt(pairs: Array[StoryGroup]) -> void:
	var due := when_after(45.0)
	while not (player.global_position.x > -8.0 and player.global_position.z > 1.6 or pairs.all(func(each: StoryGroup) -> bool: return each.cleared()) or due.call()):
		await seconds(0.1)
	var folk: Array = [player]
	folk.append_array(company.values())
	await until(func() -> bool: return yard.path_is_clear(folk))
	yard.shunt()


func _by_the_cabin() -> bool:
	var at := player.global_position
	return absf(at.x) < 10.0 and at.z < 1.4 and at.z > -5.2


# ---------------------------------------------------------------- beat 3: the cabin, and the ear

func _the_cabin() -> void:
	checkpoint()
	await _hold_the_cabin()
	objective("Check in")
	await check_in()
	await say(&"l2_180")
	company[&"ruta"].go(Vector3(0.4, 2.85, -1.9), false, player.eyes())
	await seconds(0.6)
	for id: StringName in [&"l2_190", &"l2_200", &"l2_210"]:
		company[&"ruta"].face = player.eyes()
		await say(id)
	company[&"marrow"].face = company[&"ruta"].eyes()
	await say(&"l2_220")


## Optional: the shotgun that hangs in the cabin, instead of the MP5K. Nobody is told to take it.
func _offer_the_shotgun() -> void:
	if memory.get("shotgun", false):
		return
	var gun := props.shotgun(SHOTGUN)
	var peg := hold_point(SHOTGUN + Vector3(0.0, 0.0, 0.2), "take the Stakeout", 0.6, 2.0)
	peg.used.connect(func(_by: Fighter) -> void:
		memory.shotgun = true
		player.give(0, Arsenal.data(&"stakeout"))
		gun.queue_free()
		peg.queue_free(), CONNECT_ONE_SHOT)


func _hold_the_cabin() -> void:
	_offer_the_shotgun()
	objective("Hold the cabin", Yard.STAIR_FOOT + Vector3.UP * 1.2)
	say(&"l2_130")
	for who: StringName in UPSTAIRS:
		company[who].lying = false
		company[who].go(UPSTAIRS[who][0], true, UPSTAIRS[who][0] + Basis(Vector3.UP, deg_to_rad(UPSTAIRS[who][1])) * Vector3(0.0, 0.3, -6.0))
	weapons_free(true)
	alarmed = true
	idle_line(&"l2_420", 20.0, 40.0)
	_lead_upstairs()
	await any_of([func() -> bool: return player.global_position.y > 2.3, when_after(14.0)])
	var north := group("north", [{"at": Vector3(-9.0, 0.05, -12.0)}, {"at": Vector3(9.0, 0.05, -12.8), "facing": 90.0},
			{"at": Vector3(-24.0, 0.05, -12.5)}, {"at": Vector3(21.0, 0.05, -12.0), "facing": 90.0}], false)
	var south := group("south", [{"at": Vector3(-7.0, 0.05, 6.4)}, {"at": Vector3(8.0, 0.05, 6.4)},
			{"at": Vector3(22.0, 0.05, 6.0), "facing": 90.0}, {"at": Vector3(-24.0, 0.05, 5.0)}], false)
	north.command(&"attack", Vector3.INF, player)
	south.command(&"attack", Vector3.INF, player)
	# Ruta crosses the lane to watch the engine shed end, and comes back.
	company[&"ruta"].go(Vector3(7.5, 0.05, -11.6), true, Vector3(20.0, 1.4, -13.0))
	var left := func() -> int: return north.alive().size() + north.waiting.size() + south.alive().size() + south.waiting.size()
	var due := when_after(40.0)
	await until(func() -> bool: return left.call() <= 4 or due.call())
	company[&"ruta"].go(Vector3(3.1, 2.85, -1.0), true, Vector3(10.0, 3.6, 2.0))
	await _windows_go()
	await _the_grenade()
	await until(func() -> bool: return north.cleared() and south.cleared())
	weapons_free(false)


## The marker shows the way up: the stair at the east end, its landing, then the windows.
func _lead_upstairs() -> void:
	var next := 0
	while next < 2:
		var at := player.global_position
		if at.y > 2.3 and at.x < 3.9:
			next = 2
		elif at.y > 1.6 or _at(player, Yard.STAIR_FOOT, 1.6):
			next = 1
		objective_at = [Yard.STAIR_FOOT + Vector3.UP * 1.2, Yard.STAIR_TOP + Vector3.UP * 1.2, Vector3(0.0, 3.4, -1.6)][next]
		await _take.tick


## Fire from the south lane shatters the long windows.
func _windows_go() -> void:
	for i in 4:
		var pane := Vector3(-2.8 + i * 1.87, 4.35, 0.42)
		stage.gunfire(pane + Vector3(1.5 - i, -3.0, 7.0), pane, 4)
		await seconds(0.18)
		Hazards.blasted(get_tree(), pane, 0.8, null)
	stage.shake(0.02, 0.5)


## A grenade at Marrow's left: she does not hear the shout, and Orrin pulls her down.
func _the_grenade() -> void:
	var marrow: Companion = company[&"marrow"]
	marrow.go(UPSTAIRS[&"marrow"][0], true, Vector3(-1.3, 3.4, 8.0))
	await seconds(0.3)
	var left := marrow.global_basis * Vector3.LEFT
	var rest := marrow.global_position + left * 0.75 + Vector3(0.0, 0.04, 0.0)
	var frag := props.grenade(Vector3(-0.2, 3.6, 3.0), Vector3(0.3, 4.4, 0.3), rest)
	stage.slow(4.5, 0.28)
	say(&"l2_140", true)
	var pull := hold_point(marrow.global_position + Vector3.UP * 1.2, "pull her down", 0.35, 6.0)
	pull.area = Vector3(9.0, 4.0, 9.0)
	var pulled := when_used(pull)
	var late := when_after(1.35)
	await until(func() -> bool: return pulled.call() or late.call())
	pull.queue_free()
	var by_player: bool = pulled.call()
	if not by_player:
		company[&"bas"].go(marrow.global_position - left * 0.7, true, marrow.eyes())
	# Down and behind the heavy frame's end, away from it.
	var from := marrow.global_position
	var to := from - left * 1.25 + Vector3(0.0, 0.0, -0.35)
	marrow.order = &"stand"
	marrow.kneeling = true
	Sfx.play_at(&"body_fall", from, 2.0)
	var began := clock
	while clock - began < 0.3:
		marrow.global_position = from.lerp(to, (clock - began) / 0.3)
		await _take.tick
	await seconds(0.25)
	var at := frag.global_position
	frag.queue_free()
	Fx.explosion(at, 2.6, &"frag")
	Sfx.play_at(&"explosion", at, 2.0)
	stage.shake(0.07, 0.8)
	stage.ringing(1.3)
	await seconds(0.7)
	if by_player:
		await _a_long_look(marrow)
	await say(&"l2_150")
	await say(&"l2_160")
	await say(&"l2_170")
	marrow.kneeling = false


## Orrin looks at her and she at him for a moment longer than either wants.
func _a_long_look(marrow: Companion) -> void:
	marrow.face = player.eyes()
	var began := clock
	while clock - began < 1.8:
		var off := marrow.eyes() - player.eyes()
		var turn := 1.0 - exp(-get_physics_process_delta_time() * 5.0)
		player.yaw = rad_to_deg(lerp_angle(deg_to_rad(player.yaw), atan2(-off.x, -off.z), turn))
		player.pitch = lerpf(player.pitch, rad_to_deg(atan2(off.y, Vector2(off.x, off.z).length())), turn)
		marrow.face = player.eyes()
		await _take.tick


# ---------------------------------------------------------------- beat 4: the loaf and the charges

func _the_charges() -> void:
	checkpoint()
	await _the_loaf()
	say(&"l2_250")
	company[&"ruta"].follow(player, Vector3(1.8, 0.0, 0.4))
	company[&"marrow"].follow(player, Vector3(-1.8, 0.0, 0.4))
	company[&"pell"].follow(player, Vector3(-0.8, 0.0, 3.0))
	company[&"bas"].follow(player, Vector3(1.0, 0.0, 3.6))
	checkpoint()
	weapons_free(true)
	alarmed = true
	var charged := {"six": false, "seven": false}
	var six := hold_point(CHARGE_6 + Vector3(0.0, -0.1, 0.25), "plant the charge", 1.4, 2.6)
	var seven := hold_point(CHARGE_7 + Vector3(0.0, -0.1, 0.25), "plant the charge", 1.4, 2.6)
	var done_6 := when_used(six)
	var done_7 := when_used(seven)
	_offer_the_sheet()
	_notice_the_van()
	objective("Plant on tank car 6", CHARGE_6)
	var first := group("siding", [{"at": Vector3(27.0, 0.05, -19.6), "facing": 90.0}, {"at": Vector3(24.0, 0.05, -12.4), "facing": 90.0},
			{"at": Vector3(21.0, 0.05, -19.4), "facing": 90.0}, {"at": Vector3(26.5, 0.05, -8.6), "facing": 90.0}], false)
	first.command(&"attack", Vector3.INF, player)
	_holdfast(first, Vector3(-8.6, 3.98, -16.3), -100.0)
	say_when_free(&"l2_280")
	idle_line(&"l2_430", 25.0, 40.0)
	var second: StoryGroup
	while not (charged.six and charged.seven):
		for pair: Array in [["six", done_6, CHARGE_6, six], ["seven", done_7, CHARGE_7, seven]]:
			if charged[pair[0]] or not pair[1].call():
				continue
			charged[pair[0]] = true
			pair[3].queue_free()
			props.charge(pair[2])
			if second == null:
				second = _over_the_tops()
				objective("Plant on tank car 7" if pair[0] == "six" else "Plant on tank car 6", CHARGE_7 if pair[0] == "six" else CHARGE_6)
		await _take.tick
	stage.fade(0.0, 0.1)


## Optional, and unmarked: a sheet of the chart paper. It stays on offer through the run for the fence,
## for whoever plants the last charge first and looks at the van after.
func _offer_the_sheet() -> void:
	if memory.get("sheet", false) or (is_instance_valid(_sheet_hold) and not _sheet_hold.is_queued_for_deletion()):
		return
	_sheet_hold = hold_point(SHEET + Vector3(0.0, -0.15, 0.1), "take a sheet", 0.7, 2.2)
	_sheet_hold.used.connect(func(_by: Fighter) -> void:
		memory.sheet = true
		_sheet_hold.queue_free()
		props.take_sheet()
		say(&"l2_440"), CONNECT_ONE_SHOT)


## Pell sees the van of rolls while there is still time to talk about it.
func _notice_the_van() -> void:
	while player.global_position.distance_to(ROLLS) > 8.5:
		await _take.tick
	say(&"l2_260")
	say(&"l2_270")


## Ten quiet seconds: Bas breaks the loaf over an ammunition crate.
func _the_loaf() -> void:
	var spot: Vector3 = LEE[&"bas"][0]
	for who: StringName in LEE:
		company[who].lying = false
		company[who].go(LEE[who][0], false, CRATE + Vector3.UP * 0.6)
	objective("Regroup behind the cabin", spot)
	await reached(spot + Vector3(0.0, 0.0, -0.8), false, 3.6)
	var bas: Companion = company[&"bas"]
	bas.face = CRATE + Vector3.UP * 0.6
	bas.kneeling = true
	var halves := props.loaf(CRATE + Vector3(0.0, props.CRATE_TOP + 0.06, 0.0), 0.35)
	await say(&"l2_230")
	props.tear(halves)
	bas.face = player.eyes()
	await say(&"l2_240")
	bas.kneeling = false
	halves[0].visible = false


## The second group comes from behind, two of them over the wagon roofs.
func _over_the_tops() -> StoryGroup:
	var made := group("tops", [{"at": Vector3(-26.0, 0.05, -12.0)}, {"at": Vector3(-26.0, 0.05, -4.0)}, {"at": Vector3(-20.0, 0.05, -12.0)}], false)
	made.command(&"attack", Vector3.INF, player)
	_holdfast(made, Vector3(-21.0, 3.98, -16.2), -100.0)
	_holdfast(made, Vector3(-6.4, 3.98, -16.4), -110.0)
	return made



# ---------------------------------------------------------------- beat 5: forty-five seconds

func _forty_five_seconds() -> void:
	checkpoint()
	stage.countdown(45.0, "Get out")
	objective("Get out", Vector3(1.4, 1.2, 0.9))
	say(&"l2_290", true)
	say(&"l2_300")
	say(&"l2_310", false, _horn)
	_offer_the_sheet()
	_walk_with_me()
	weapons_free(true)
	alarmed = true
	var stand := group("fence", [{"at": Vector3(-9.0, 0.05, 6.4)}, {"at": Vector3(-23.0, 0.05, 12.0)}], false)
	stand.command(&"attack", Vector3.INF, player)
	var fled := group("running", [{"at": Vector3(2.0, 0.05, 6.2)}, {"at": Vector3(5.0, 0.05, 5.6)},
			{"at": Vector3(-2.0, 0.05, -11.0)}, {"at": Vector3(8.0, 0.05, -12.0)}], false)
	for man in fled.alive():
		man.tight = true
		man.stays = true
		man.order = &"go"
		man.at = Vector3(27.0, 0.05, man.global_position.z)
		man.run = true
	idle_line(&"l2_460", 8.0)
	var waypoints: Array = [Vector3(1.4, 1.2, 0.9), Vector3(-13.0, 1.6, 4.6), Yard.PARKED + Vector3(0.0, 0.8, 1.7), CULVERT + Vector3.UP]
	var warned := false
	while not _at(player, CULVERT, 3.2):
		var at := player.global_position
		# The marker leads on as each part of the way is behind.
		var next := 3
		if at.z < 0.0 and at.x > -10.0:
			next = 0
		elif at.z < 3.4 and at.x > -16.0:
			next = 1
		elif at.z < 7.6:
			next = 2
		objective_at = waypoints[next]
		var under := next == 2 and at.z > 4.4 and at.x < Yard.PARKED.x + 4.0
		if under != (key_prompt != ""):
			prompt("%s  Lie flat and crawl under" % InputSetup.key_name(&"prone") if under and player.prone < 0.5 else "")
		if not warned and stage.time_left() < 16.0:
			warned = true
			say(&"l2_460", true)
		if stage.time_left() <= 0.0:
			stage.stop_countdown()
			props.tanks_go(Yard.TANK_6, Yard.TANK_7)
			await fail("The fuel went up with you in the yard.")
		await _take.tick
	stage.stop_countdown()
	for man in fled.alive():
		man.queue_free()
	await say(&"l2_320", true)


# ---------------------------------------------------------------- beat 6: the embankment

func _the_embankment() -> void:
	checkpoint()
	objective("")
	weapons_free(false)
	# The rest of them are running or burnt out of it: those out of sight go, any in view give up.
	for each in groups:
		each.waiting.clear()
		for man in each.alive():
			if _in_view(man.global_position):
				man.give_up()
			else:
				man.queue_free()
		each.members.clear()
	alarmed = false
	var boy := group("boy", [{"at": BOY, "facing": 0.0, "guns": [&"makarov"]}], true).members[0]
	boy.give_up()
	boy.kneeling = true
	boy.face = BOY + Vector3(-1.0, 1.4, -4.0)
	var spots := {&"bas": BOY + Vector3(-0.95, 0.0, -0.35), &"marrow": CULVERT + Vector3(0.6, 0.0, -2.6),
			&"ruta": CULVERT + Vector3(3.4, 0.0, -2.2), &"pell": CULVERT + Vector3(-1.8, 0.0, -1.6)}
	for who: StringName in spots:
		company[who].lying = false
		company[who].go(spots[who], false, BOY + Vector3.UP)
	stage.slow(3.2, 0.35)
	props.tanks_go(Yard.TANK_6, Yard.TANK_7)
	stage.ringing(1.0)
	await seconds(3.0)
	player.weapon.state = Weapon.State.STOWED
	company[&"bas"].kneeling = true
	await say(&"l2_330")
	var halves := props.loaf(BOY + Vector3(-0.45, 0.72, -0.3), 1.9)
	props.tear(halves)
	await say(&"l2_340")
	halves[0].visible = false
	objective("Check in")
	await check_in()
	await say(&"l2_350")
	await say(&"l2_360")
	company[&"marrow"].face = player.eyes()
	await say(&"l2_370")
	company[&"pell"].face = company[&"marrow"].eyes()
	await say(&"l2_380")
	await say(&"l2_390")
	await say(&"l2_400")
	await seconds(1.5)
