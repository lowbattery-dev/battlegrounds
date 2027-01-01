extends Mission
## Level 1, Low Tide: the slip, the first check-in, the quiet way to the harbour office, the firefight
## over the dry dock, the fuel hut and the lamp. The script is docs/story/level1.md.

const Set := preload("res://story/levels/level1/set.gd")
const Walkable := preload("res://story/walkable.gd")
## Beside the player: x to their right, z behind. Tam walks on Marrow's right.
const PLACES := {&"marrow": Vector3(-1.6, 0.0, 0.6), &"ruta": Vector3(1.8, 0.0, 2.4),
		&"pell": Vector3(-1.0, 0.0, 3.4), &"bas": Vector3(0.8, 0.0, 4.4)}
const WAIT := {&"marrow": Vector3(-25.0, 0.05, -8.4), &"ruta": Vector3(-24.4, 0.05, -9.8),
		&"pell": Vector3(-25.8, 0.05, -10.2), &"bas": Vector3(-27.4, 0.05, -9.4)}
const OFFICE := Vector3(-3.0, 0.05, 15.0)
const OFFICE_DOOR := Vector3(-6.6, 0.05, 13.8)
const PAGE_HEADING := "A LETTER, STAMPED"
const PAGE := "TESSALY HARBOUR OFFICE\n\nYour report of a position error.\n\nNO FAULT FOUND.\n\nE.H."
## Where each friend stays while the player crosses the dock.
const HOLDS := {&"marrow": Vector3(-3.6, 0.05, 8.6), &"pell": Vector3(-9.0, 0.05, 8.3), &"bas": Vector3(4.6, 0.05, 9.7)}
## Their posts on the far side of the dock, and on the planks above it.
const LIP: Array[Vector3] = [Vector3(-6.5, 0.05, -11.3), Vector3(-2.9, 0.05, -10.6), Vector3(4.6, 0.05, -10.8), Vector3(8.4, 0.05, -10.4)]
const PLANKS: Array[Vector3] = [Vector3(-11.4, 2.55, -11.6), Vector3(-8.6, 2.55, -11.6)]
const TAILGATE: Array[Vector3] = [Vector3(5.6, 0.05, -13.6), Vector3(5.8, 0.05, -16.8), Vector3(7.0, 0.05, -15.2), Vector3(8.6, 0.05, -13.8)]
const AT_DOOR: Array[Vector3] = [Vector3(22.8, 0.05, -16.9), Vector3(25.5, 0.05, -16.9)]
## Seconds at the hut before one of them lights a flare.
const FLARE_AFTER := 90.0
## Gade's way from her hut to the lamp; the first step is through her own door.
const TO_LAMP: Array[Vector3] = [Vector3(24.1, 0.05, -16.6), Vector3(26.8, 0.05, -13.0), Vector3(28.0, 0.05, -8.0),
		Vector3(28.6, 0.05, -3.6), Vector3(29.2, 0.05, 1.2)]

var world_set: Set
var truck: Node3D
var gade: Companion
var _flare: Node3D
var _voice_at := {}


func briefing() -> PackedStringArray:
	return PackedStringArray(["TESSALY HARBOUR. 05:40.", "FIND THE HARBOUR MASTER, O. GADE.", "CHECK IN WITH THE DIRECTOR."])


func beats() -> Array[Callable]:
	return [_slip, _first_check_in, _net_sheds, _dock, _fuel_hut, _lamp]


func pages_total() -> int:
	return 1


func build() -> void:
	world_set = Set.new()
	add_child(world_set)
	map.region.navigation_mesh = Walkable.again(map, Set.IN_THE_WAY)
	screens = world_set.behind_nets
	player.set_collision_mask_value(Set.PLAYER_ONLY, true)
	player.health.damaged.connect(_on_hurt)
	world_set.horn_mark.struck.connect(_on_horn_shot)


## Where a line comes from when nobody in the company is saying it.
func _from(at: Vector3) -> Node3D:
	if not _voice_at.has(at):
		var spot := Node3D.new()
		add_child(spot)
		spot.position = at
		_voice_at[at] = spot
	return _voice_at[at]


# ---------------------------------------------------------------- putting things right

func set_scene(index: int) -> void:
	world_set.set_gate(index > 0, true)
	_reset_set(index)
	gade = company.get(&"gade")
	if gade and index < 5:
		company.erase(&"gade")
		gade.queue_free()
		gade = null
	var at: Vector3 = (checkpoint_state.get("at", player.global_transform) as Transform3D).origin
	for who: StringName in PLACES:
		var mate := friend(who)
		if index == 0:
			put(mate, WAIT[who], 180.0)
		elif index < 3:
			put(mate, WAIT[who], -90.0)
		else:
			put(mate, BotWorld.of(self).snap(at + PLACES[who]), 180.0 if index == 3 else -90.0)
	if index == 0:
		put(friend(&"marrow"), Vector3(-27.6, 0.05, -4.8), 180.0)
		player.teleport(Transform3D(Basis.IDENTITY, Set.START))


## The crane, its truck, the hut door and the lamp as they were at that beat.
func _reset_set(index: int) -> void:
	var dropped: bool = memory.get("dropped", false) or index >= 5
	truck = null
	if index >= 4 or memory.get("truck", false):
		truck = stage.truck(PackedVector3Array([Set.TRUCK]))
		truck.rotation.y = PI * 0.5
	world_set.load_of_chain.position = Set.TRUCK + Vector3.UP * 2.7 if dropped else Set.LOAD
	world_set.release.rotation.z = 0.9 if dropped else 0.0
	world_set.set_door(index >= 5, true)
	world_set.padlock.visible = index < 5
	world_set.light_lamp(0.0)
	world_set.set_pressure(0.0)
	_drop_flare()


func _walk_with_me() -> void:
	for who: StringName in PLACES:
		company[who].follow(player, PLACES[who])


func _kneel(them: bool) -> void:
	for who: StringName in PLACES:
		company[who].kneeling = them


# ---------------------------------------------------------------- beat 1: the slip

func _slip() -> void:
	checkpoint()
	objective("Climb the ladder", Vector3(-28.6, 0.3, Set.LEDGE_Z))
	for id: StringName in [&"l1_010", &"l1_020", &"l1_030", &"l1_040"]:
		say(id)
	prompt("%s  Walk" % InputSetup.key_name(&"move_forward"))
	await until(func() -> bool: return player.global_position.z < Set.SPRINT_Z)
	prompt("Hold %s  Sprint" % InputSetup.key_name(&"sprint"))
	await until(func() -> bool: return player.sprinting or player.global_position.z < Set.SPRINT_Z - 1.4)
	prompt("%s while sprinting  Dive at the chain" % InputSetup.key_name(&"crouch"))
	await until(func() -> bool: return player.global_position.z < Set.CHAIN_Z + 0.3)
	prompt("Stay low and crawl under")
	await until(func() -> bool: return player.global_position.z < Set.CHAIN_Z - 0.7)
	prompt("%s  Stand, then %s at the ladder" % [InputSetup.key_name(&"prone"), InputSetup.key_name(&"jump")])
	idle_line(&"l1_490", 20.0)
	await until(func() -> bool: return player.global_position.z < Set.LEDGE_Z - 1.0 and player.on_ground)
	prompt("")
	say(&"l1_050")
	say(&"l1_060")
	say(&"l1_070")
	say(&"l1_080")
	objective("Fix your position")
	await say(&"l1_090")
	await bearing(Set.TOWER, "the church tower")
	await bearing(Set.BEACON, "the green beacon")
	say(&"l1_100")
	await say(&"l1_110")
	screen.compass = false
	world_set.set_gate(true)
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
	_kneel(false)
	_walk_with_me()
	await _the_office()


func _past_the_guards() -> void:
	objective("Reach the harbour office", OFFICE)
	say(&"l1_200")
	say(&"l1_210")
	say(&"l1_220")
	# Two on a round out on the quay, and one smoking in the net shed's side door.
	var guards := group("sheds", [
		{"at": Vector3(-17.5, 0.05, 6.4), "facing": -90.0, "route": [Vector3(-17.5, 0.05, 6.4), Vector3(-10.0, 0.05, 6.4)]},
		{"at": Vector3(-11.0, 0.05, 5.4), "facing": 90.0, "route": [Vector3(-11.0, 0.05, 5.4), Vector3(-18.0, 0.05, 5.4)]},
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
	# These four come out of the ten at the dock.
	memory.shed_fight = true
	objective("Clear the sheds")
	await until(func() -> bool: return guards.cleared() and more.cleared())
	weapons_free(false)


func _the_office() -> void:
	objective("Find Gade", Set.DESK)
	var page := hold_point(Set.DESK + Vector3(0.22, 0.05, 0.18), "read the letter", 0.4)
	var read := when_used(page)
	await reached(OFFICE, false, 4.5)
	await say(&"l1_230")
	company[&"ruta"].point(Vector3(3.0, 0.5, 9.0))
	objective("Check in")
	await check_in()
	company[&"ruta"].pose = &""
	if read.call():
		await read_page(PAGE_HEADING, PAGE)
	await say(&"l1_240")
	await say(&"l1_250")
	await say(&"l1_260")


# ---------------------------------------------------------------- beat 4: across the dry dock

## The first shot out here counts: beat 4 is a fight.
func _dock() -> void:
	checkpoint()
	alarmed = false
	for who: StringName in HOLDS:
		company[who].go(HOLDS[who], true, Vector3(0.0, 1.5, -12.0))
		company[who].kneeling = true
	company[&"ruta"].follow(player, Vector3(1.8, 0.0, 2.6))
	objective("Cross the dry dock", Vector3(1.0, 0.0, -9.6))
	_send_home()
	var lip := _posts("far lip", LIP, maxi(memory.get("lip_down", 0), 2 if memory.get("shed_fight", false) else 0))
	var planks := _posts("crane walk", PLANKS, memory.get("planks_down", 0))
	say(&"l1_270")
	await until(func() -> bool: return alarmed or player.global_position.z < 9.4 or absf(player.global_position.x) > 12.0 and player.global_position.z < 14.0)
	_wake(lip, LIP)
	_wake(planks, PLANKS)
	raise_alarm(player.global_position)
	say(&"l1_280")
	say(&"l1_290")
	say(&"l1_300")
	say(&"l1_310")
	say(&"l1_320")
	objective("Cross the dry dock", Vector3(1.0, 0.0, -9.6))
	var tail: StoryGroup = null
	var pushed := false
	var still := 0.0
	var was := player.global_position
	while true:
		await seconds(0.25)
		_fight_lessons(lip)
		# Halfway: their truck comes down the north quay.
		if tail == null and (memory.get("truck", false) or player.global_position.z < 0.6 or lip.alive().size() + planks.alive().size() <= 2):
			tail = await _truck_arrives()
		if not memory.get("in_hull", false) and player.global_position.y < -0.6 and absf(player.global_position.x) < 9.0:
			memory.in_hull = true
			memory.lip_down = LIP.size() - lip.alive().size()
			memory.planks_down = PLANKS.size() - planks.alive().size()
			checkpoint()
		# Sit still long enough and they come to look.
		still = still + 0.25 if player.global_position.distance_to(was) < 2.0 else 0.0
		was = player.global_position
		if still >= 20.0 and not pushed:
			pushed = true
			for man in lip.alive():
				man.stays = false
				man.hunt(player)
		if tail != null and lip.cleared() and planks.cleared() and tail.cleared():
			break
	prompt("")
	weapons_free(false)
	company[&"ruta"].follow(player, PLACES[&"ruta"])


## Guards the player slipped past leave the yard, unseen, so the dock has its own ten.
func _send_home() -> void:
	for each in groups:
		each.waiting.clear()
		for man in each.alive():
			if not _in_view(man.global_position):
				each.members.erase(man)
				man.queue_free()


## Those of a set of posts who are not down yet.
func _posts(group_name: String, posts: Array[Vector3], down: int) -> StoryGroup:
	var people: Array = []
	for i in range(down, posts.size()):
		people.append({"at": posts[i], "facing": 180.0, "guns": [[&"ak74u", &"mp5k", &"famas", &"ak47"][i % 4], &"makarov"]})
	return group(group_name, people)


## Each keeps to his post and fights from it.
func _wake(made: StoryGroup, posts: Array[Vector3]) -> void:
	var first := posts.size() - made.members.size() - made.waiting.size()
	for i in made.members.size():
		var man := made.members[i]
		man.alert(player.global_position)
		man.stays = true
		man.go(posts[first + i])


func _fight_lessons(lip: StoryGroup) -> void:
	var words := ""
	if player.weapon.ammo <= 8:
		words = "%s  Reload" % InputSetup.key_name(&"reload")
	elif player.grenades > 0 and not memory.get("threw", false) and player.global_position.z < 9.0 and player.global_position.z > 2.0 and lip.alive().size() >= 2:
		words = "%s  Grenade, over to the crates" % InputSetup.key_name(&"grenade")
	if player.grenades < Fighter.GRENADES:
		memory.threw = true
	prompt(words)


## The truck drives in under the crane with the last four, and Vesk starts to talk.
func _truck_arrives() -> StoryGroup:
	var came: bool = memory.get("truck", false)
	memory.truck = true
	if truck == null:
		truck = stage.truck(PackedVector3Array([Vector3(31.0, 0.0, Set.TRUCK.z), Set.TRUCK]), 7.0)
	if not came:
		await seconds(4.6)
	var people: Array = []
	for i in TAILGATE.size() - (2 if memory.get("shed_fight", false) else 0):
		people.append({"at": TAILGATE[i], "facing": 90.0})
	var tail := group("truck", people, false)
	if not memory.get("horn_shot", false):
		var horn := _from(Set.HORN + Vector3.UP * 1.7)
		_speak(&"l1_330", false, horn)
		_speak(&"l1_340", false, horn)
		say(&"l1_350")
	return tail


func _on_horn_shot() -> void:
	if memory.get("horn_shot", false) or beat < 3:
		return
	memory.horn_shot = true
	voice.silence(&"loudspeaker")
	var at := Set.HORN + Vector3(0, 3.3, 0.3)
	for i in 6:
		Fx.puff(at, Vector3(randf() - 0.5, randf(), 1.0), 0.2, Color(1.0, 0.8, 0.4, 0.8))
	Sfx.play_at(&"ping_steel", at)


## Standing in the open while hit: Marrow says what to do about it.
func _on_hurt(_hit: HitInfo) -> void:
	if beat == 3 and not memory.get("told_cover", false) and player.crouch < 0.5:
		memory.told_cover = true
		say(&"l1_540")


# ---------------------------------------------------------------- beat 5: the fuel hut

func _fuel_hut() -> void:
	checkpoint()
	alarmed = false
	weapons_free(false)
	_walk_with_me()
	var men := _posts("hut door", AT_DOOR, 0)
	for man in men.members:
		man.face = Set.HUT_DOOR + Vector3.UP * 0.6
	var people: Array = []
	for i in TAILGATE.size():
		people.append({"at": TAILGATE[i] + Vector3(2.4, 0.0, -0.6), "facing": 90.0})
	var by_truck: StoryGroup = null
	if not memory.get("dropped", false):
		by_truck = group("by the truck", people)
	var hut := _from(Set.HUT_DOOR + Vector3(0, 1.4, -1.4))
	await _speak_and_wait(&"l1_360", hut)
	var released := [bool(memory.get("dropped", false))]
	if not released[0]:
		objective("Drop the load", Set.RELEASE)
		var hit := func() -> void: released[0] = true
		world_set.release_mark.struck.connect(hit, CONNECT_ONE_SHOT)
		say(&"l1_370")
		idle_line(&"l1_530", 25.0, 25.0)
		await until(func() -> bool: return released[0])
		await _drop_load(by_truck)
		memory.dropped = true
		checkpoint()
	await _cut_the_lock(men, by_truck)


func _speak_and_wait(id: StringName, from: Node3D) -> void:
	var line := _speak(id, false, from)
	await until(func() -> bool: return line.done)


## The chain comes down on the truck and on whoever is by it.
func _drop_load(by_truck: StoryGroup) -> void:
	world_set.release.rotation.z = 0.9
	Sfx.play_at(&"ping_steel", Set.RELEASE)
	raise_alarm(player.global_position)
	var load_at := world_set.load_of_chain
	var speed := 0.0
	var floor_y := 2.7
	# A Vector3 stores 32-bit numbers: compared with exactly 2.7 it never gets there.
	while load_at.position.y > floor_y + 0.001:
		speed += Fighter.GRAVITY / Engine.physics_ticks_per_second
		load_at.position.y = maxf(load_at.position.y - speed / Engine.physics_ticks_per_second, floor_y)
		await _take.tick
	Sfx.play_at(&"explosion_far", load_at.position)
	Sfx.play_at(&"land_metal", load_at.position)
	for i in 30:
		var at := Set.TRUCK + Vector3(randf_range(-3.0, 3.0), randf_range(0.2, 2.6), randf_range(-1.4, 1.4))
		Fx.puff(at, Vector3(at.x - Set.TRUCK.x, 0.6, at.z - Set.TRUCK.z).normalized(), randf_range(0.5, 1.3), Color(0.45, 0.4, 0.33, 0.7))
	stage.shake(clampf(1.0 - player.global_position.distance_to(Set.TRUCK) / 35.0, 0.2, 1.0) * 0.07, 0.8)
	var sink := create_tween()
	sink.tween_property(truck, ^"position:y", -0.14, 0.12)
	sink.tween_property(truck, ^"position:y", -0.08, 0.25)
	for each in groups:
		for man in each.alive():
			if man.global_position.distance_to(Set.TRUCK) < (11.0 if each == by_truck else 6.0):
				var blow := HitInfo.new()
				blow.damage = 500.0
				blow.shooter = player
				blow.direction = (man.global_position - Set.TRUCK).normalized()
				man.health.apply(blow)


## Hold F at the padlock. If they are given long enough, one of them brings a flare to the diesel.
func _cut_the_lock(men: StoryGroup, by_truck: StoryGroup) -> void:
	raise_alarm(player.global_position)
	objective("Cut the lock", Set.PADLOCK)
	say(&"l1_380")
	var lock := hold_point(Set.PADLOCK + Vector3(0, -0.05, 0.1), "cut the lock", 2.0)
	var cut := when_used(lock)
	idle_line(&"l1_530", 25.0, 25.0)
	var due := clock + FLARE_AFTER
	var bearer: Sentry = null
	while not cut.call():
		await seconds(0.1)
		if bearer == null and clock >= due:
			bearer = _light_flare(men, by_truck)
		elif bearer != null:
			if bearer.down:
				_drop_flare()
				bearer = null
				due = INF
				objective("Cut the lock", Set.PADLOCK)
			elif Vector2(bearer.global_position.x - Set.HUT_DOOR.x, bearer.global_position.z - Set.HUT_DOOR.z - 0.9).length() < 1.1:
				stage.fire(Set.HUT_DOOR + Vector3(0, 0, 0.4), 1.6)
				await fail("The diesel caught.")
	_drop_flare()
	world_set.padlock.visible = false
	Sfx.play_at(&"ping_steel", Set.PADLOCK)
	# Whoever is left has had enough.
	for each in groups:
		each.command(&"give_up", Vector3.INF, player)
	world_set.set_door(true)


## One of them still standing takes out a flare and walks it to the door.
func _light_flare(men: StoryGroup, by_truck: StoryGroup) -> Sentry:
	var left := men.alive()
	if by_truck:
		left.append_array(by_truck.alive())
	if left.is_empty():
		return null
	var man := left[0]
	man.tight = true
	man.stays = true
	man.go(Set.HUT_DOOR + Vector3(0, 0.05, 0.9), false)
	_flare = Node3D.new()
	man.add_child(_flare)
	_flare.position = Vector3(0.22, 1.05, -0.34)
	var stick := Set.Kit.loose(_flare, "flare")
	var light := OmniLight3D.new()
	light.light_color = Color("ff4630")
	light.omni_range = 7.0
	light.light_energy = 3.0
	light.position.y = 0.3
	_flare.add_child(light)
	var flame := MeshInstance3D.new()
	var ball := SphereMesh.new()
	ball.radius = 0.028
	ball.height = 0.09
	ball.material = Set.Kit.glow(Color("ff5a3a"), 8.0)
	flame.mesh = ball
	flame.position.y = 0.3
	stick.add_child(flame)
	objective("Stop the flare", man)
	return man


func _drop_flare() -> void:
	if is_instance_valid(_flare):
		_flare.queue_free()
	_flare = null


# ---------------------------------------------------------------- beat 6: the lamp

func _lamp() -> void:
	checkpoint()
	alarmed = false
	weapons_free(false)
	_walk_with_me()
	gade = friend(&"gade", Vector3(24.1, 0.05, -18.9), 180.0)
	gade.weapon.state = Weapon.State.STOWED
	if gade.body and gade.body.get(&"_gun"):
		gade.body._gun.visible = false
	gade.stand()
	await say(&"l1_390")
	await say(&"l1_400")
	objective("Follow Gade", gade)
	gade.lead(PackedVector3Array(TO_LAMP), player, 1)
	say(&"l1_410")
	say(&"l1_420")
	say(&"l1_430")
	await until(func() -> bool: return _at(gade, TO_LAMP[TO_LAMP.size() - 1], 2.0))
	await reached(TO_LAMP[TO_LAMP.size() - 1], false, 4.0)
	gade.stand(Vector3.INF, Set.LAMP + Vector3.UP * 1.4)
	await say(&"l1_440")
	say(&"l1_450")
	objective("Pump the lamp", Set.PUMP)
	var pumped := 0
	while pumped < 3:
		var handle := hold_point(Set.PUMP + Vector3(-0.12, 0.9, 0.1), "pump the oil", 0.8)
		await used(handle)
		handle.queue_free()
		pumped += 1
		_stroke(pumped / 3.0)
		await seconds(0.7)
	await seconds(1.5)
	await say(&"l1_460")
	say(&"l1_470")
	await say(&"l1_480")
	await seconds(1.0)


## One full stroke of the pump: the handle goes down and up, the needle climbs, the flame with it.
func _stroke(share: float) -> void:
	var handle := world_set.pump_handle
	var top := Set.PUMP.y + 0.92
	var move := create_tween()
	move.tween_property(handle, ^"position:y", top - 0.14, 0.3)
	move.tween_property(handle, ^"position:y", top, 0.35)
	var rise := create_tween()
	rise.tween_method(world_set.light_lamp, share - 1.0 / 3.0, share, 1.2)
	rise.parallel().tween_method(world_set.set_pressure, share - 1.0 / 3.0, share, 0.9)
	Sfx.play_at(&"mantle", Set.PUMP)
