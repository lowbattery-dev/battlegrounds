extends Node
## Beats 4 and 5: three waves against the upper floor while the signal climbs (a ladder on the east
## side, one man for the cable), then the dark, the searchlight truck and the last of them.

const Truck := preload("res://story/levels/level3/truck.gd")
const Make := preload("res://story/levels/level3/make.gd")
const Room := preload("res://story/levels/level3/room.gd")
const UP := RelayStation.UP

## Where the desk is defended.
const DESK := Vector3(-1.75, UP, 3.7)
## The two ways in that can be left open: outside, then just inside.
const WAYS := {&"west": [Vector3(-11.8, 0.05, 1.5), Vector3(-8.2, 0.05, 1.6)],
		&"trench": [Vector3(-2.0, 0.05, 7.4), Vector3(-2.0, 0.05, 3.9)]}
const LADDER_BOTTOM := Vector3(7.25, 0.05, -3.1)
## Over the sill: up and inside, then the drop to the floor.
const LADDER_IN := Vector3(4.9, UP + 1.1, -3.1)
const PLUG_STAND := Vector3(-2.2, -1.62, 10.2)
## Far out of sight: where they come from.
const WEST_SPOTS := [Vector3(-30.0, 0.05, -4.0), Vector3(-30.5, 0.05, 4.0), Vector3(-28.0, 0.05, 8.6), Vector3(-31.0, 0.05, -10.0),
		Vector3(-24.0, 0.05, -12.5), Vector3(-29.0, 0.05, 1.0), Vector3(-26.0, 0.05, 6.0)]
const SOUTH_SPOTS := [Vector3(-24.0, 0.05, 16.8), Vector3(-16.0, 0.05, 17.2), Vector3(-9.0, 0.05, 18.0), Vector3(-28.0, 0.05, 8.0),
		Vector3(8.0, 0.05, 17.5), Vector3(-20.0, 0.05, 18.0), Vector3(14.0, 0.05, 17.0)]
const EAST_SPOTS := [Vector3(22.0, 0.05, -3.0), Vector3(24.5, 0.05, -6.0), Vector3(26.0, 0.05, 6.0), Vector3(20.0, 0.05, -10.0)]
const TRUCK_PATH := [Vector3(-27.0, 0.0, -11.5), Vector3(-17.0, 0.0, -13.0), Vector3(-9.0, 0.0, -14.0), Vector3(-3.5, 0.0, -15.6)]

var level: Mission
var truck: Truck
var _room: Room
var _groups: Array = []
var _climber: Sentry
var _ladder_up: bool = false
var _plug_man: Sentry
var _plug_out: bool = false
var _said := {}
var _started: float = 0.0
var _still_from := Vector3.ZERO
var _still: float = 0.0


func reset() -> void:
	_room = level.get(&"room")
	_groups.clear()
	_climber = null
	_ladder_up = false
	_plug_man = null
	_plug_out = false
	_said.clear()
	if truck:
		truck.queue_free()
		truck = null


## Say it once in this attempt.
func _once(id: StringName, urgent: bool = false) -> void:
	if not _said.has(id):
		_said[id] = true
		level.say(id, urgent)


func _open_ways() -> Array[StringName]:
	var out: Array[StringName] = []
	for way: StringName in WAYS:
		if level.memory.get("blocked", &"") != way:
			out.append(way)
	return out


## A wave: so many by the open ways, so many up the ladder.
func _wave(by_door: int, by_ladder: int) -> StoryGroup:
	var ways := _open_ways()
	var entries: Array = []
	var routes: Array = []
	for i in by_door:
		var way: StringName = ways[i % ways.size()]
		var spots: Array = WEST_SPOTS if way == &"west" else SOUTH_SPOTS
		entries.append({"at": spots[(i / ways.size()) % spots.size()], "facing": -90.0 if way == &"west" else 0.0})
		routes.append([WAYS[way][0], WAYS[way][1]])
	for i in by_ladder:
		entries.append({"at": EAST_SPOTS[i % EAST_SPOTS.size()], "facing": 90.0})
		routes.append([LADDER_BOTTOM])
	var made := level.group("wave", entries, false)
	# Orders are handed out as they come in, in the same order.
	made.set_meta(&"routes", routes)
	made.set_meta(&"ordered", 0)
	_groups.append(made)
	_started = level.clock
	return made


## Keep every man of every wave going where he was meant to.
func _herd() -> void:
	for each: StoryGroup in _groups:
		var routes: Array = each.get_meta(&"routes")
		var ordered: int = each.get_meta(&"ordered")
		while ordered < each.members.size() and ordered < routes.size():
			var fresh := each.members[ordered]
			fresh.set_meta(&"route", routes[ordered])
			fresh.set_meta(&"leg", 0)
			fresh.stays = false
			_give_torch(fresh)
			ordered += 1
		each.set_meta(&"ordered", ordered)
		for man in each.alive():
			if not man.has_meta(&"route") or man == _climber:
				continue
			var route: Array = man.get_meta(&"route")
			var leg: int = man.get_meta(&"leg")
			if leg >= route.size():
				continue
			var spot: Vector3 = route[leg]
			if man.global_position.distance_to(spot) < 1.5:
				if spot == LADDER_BOTTOM and _ladder_up:
					continue
				man.set_meta(&"leg", leg + 1)
				if leg + 1 >= route.size() and man != _plug_man:
					man.hunt(level.player)
			elif man.order != &"go" or man.at != spot:
				man.go(spot, true)


## A torch under the barrel: a small glare, and in the dark a shaft through the snow.
func _give_torch(man: Sentry) -> void:
	if man.body == null or man.has_meta(&"torch"):
		return
	var torch := Node3D.new()
	man.body.add_child(torch)
	torch.position = Vector3(0.1, 1.28, -0.6)
	Make.glint(torch, Vector3.ZERO, Color(1.0, 0.9, 0.7, 0.85), 0.3)
	if level.night.dim():
		Make.beam(torch, 7.0, 0.9, 0.55)
	man.set_meta(&"torch", torch)
	man.fell.connect(func(_hit: HitInfo) -> void: torch.queue_free(), CONNECT_ONE_SHOT)


# ---------------------------------------------------------------- the ladder and the cable

func _raise_ladder() -> void:
	_ladder_up = true
	_room.stand_ladder(true)
	Sfx.play_at(&"impact_wood", Vector3(6.1, UP + 1.2, -3.1))
	var push := level.hold_point(Vector3(5.55, UP + 1.45, -3.1), "push the ladder off", 0.7, 2.4)
	push.used.connect(func(_by: Fighter) -> void:
		_ladder_up = false
		_room.push_ladder()
		Sfx.play_at(&"impact_wood", Vector3(6.6, 1.0, -3.1))
		push.queue_free()
		if _climber and not _climber.down:
			_climber.mantling = false
			var hit := HitInfo.new()
			hit.damage = 500.0
			hit.shooter = level.player
			hit.position = _climber.global_position + Vector3.UP
			hit.direction = Vector3.RIGHT
			_climber.health.apply(hit)
			_climber = null
		for each: StoryGroup in _groups:
			for man in each.alive():
				if man.get_meta(&"route", []) == [LADDER_BOTTOM]:
					var way: StringName = _open_ways()[0]
					man.set_meta(&"route", [WAYS[way][0], WAYS[way][1]])
					man.set_meta(&"leg", 0))


## One man at a time climbs, over the sill and into the room.
func _climb() -> void:
	if _climber:
		if _climber.down:
			_climber = null
		elif _climber.mantling:
			if _climber._mantle_time > 2.0 and not _said.has(&"glass"):
				# Through the window, glass and all.
				_said[&"glass"] = true
				Hazards.blasted(get_tree(), Vector3(5.92, UP + 1.65, -3.1), 0.9, _climber)
		else:
			_climber.set_meta(&"leg", 1)
			_climber.face = Vector3.INF
			_climber.hunt(level.player)
			_climber = null
		return
	if not _ladder_up:
		return
	for each: StoryGroup in _groups:
		for man in each.alive():
			if man.get_meta(&"route", []) != [LADDER_BOTTOM] or int(man.get_meta(&"leg")) > 0:
				continue
			if man.global_position.distance_to(LADDER_BOTTOM) > 7.0:
				continue
			_once(&"l3_210", true)
			if man.global_position.distance_to(LADDER_BOTTOM) < 1.5:
				_climber = man
				man.stand(Vector3.INF, Vector3(0.0, UP + 1.5, -3.1))
				man.mantling = true
				man._mantle_from = Vector3(6.75, 0.05, -3.1)
				man._mantle_to = LADDER_IN
				man._mantle_time = 0.0
				man._mantle_length = 3.6
				return


## The man for the cable walks down into the trench and pulls it.
func _cable() -> void:
	if _plug_out or _plug_man == null or _plug_man.down:
		return
	if _plug_man.global_position.distance_to(PLUG_STAND) > 1.7:
		return
	_plug_out = true
	_plug_man.stand(Vector3.INF, Room.PLUG)
	_room.connected(false)
	Sfx.play_at(&"impact_metal", Room.PLUG)
	_once(&"l3_490", true)
	var reseat := level.hold_point(Room.PLUG + Vector3(0.15, 0.0, 0.0), "reseat the cable", 1.4, 2.6)
	reseat.used.connect(func(_by: Fighter) -> void:
		_plug_out = false
		_room.connected(true)
		Sfx.play_at(&"impact_metal", Room.PLUG)
		reseat.queue_free())


# ---------------------------------------------------------------- what can go wrong

func _watch_desk() -> void:
	var there := 0
	for each in level.groups:
		for man in each.alive():
			if man.global_position.distance_to(DESK) < 2.6 and absf(man.global_position.y - UP) < 1.2:
				there += 1
	if there >= 2:
		await level.fail("They reached the desk.")


func _watch_doors() -> void:
	for way: StringName in _open_ways():
		var inside: Vector3 = WAYS[way][1]
		for each: StoryGroup in _groups:
			for man in each.alive():
				if man.global_position.distance_to(inside) < 2.2:
					_once(&"l3_500" if way == &"west" else &"l3_510", true)


## Standing about or lying low while they come.
func _watch_hiding(delta: float) -> void:
	var player := level.player
	if player.global_position.distance_to(_still_from) > 2.5 or player.pressed(&"fire"):
		_still_from = player.global_position
		_still = 0.0
		return
	_still += delta
	if _still > 26.0:
		_still = -20.0
		level.say(&"l3_490")
		level.say(&"l3_500" if _open_ways().has(&"west") else &"l3_510")


## Nobody may hang about out of sight for ever: after a while the stragglers give it up.
func _sweep_up() -> void:
	var waited := level.clock - _started
	if waited < 70.0:
		return
	for each: StoryGroup in _groups:
		for man in each.alive():
			if man.global_position.distance_to(DESK) > 9.0 and man != _climber:
				if waited > 100.0 and not level._in_view(man.global_position):
					each.members.erase(man)
					man.queue_free()
				elif man != _plug_man:
					man.set_meta(&"leg", 99)
					man.hunt(level.player)


func _cleared() -> bool:
	return _groups.all(func(each: StoryGroup) -> bool: return each.cleared())


## Fight until this lot is down and the signal has reached "goal".
func _fight(goal: int, rate: float) -> void:
	var figure := float(_room.screen.percent)
	while not _cleared() or _room.screen.percent < goal:
		_herd()
		_climb()
		_cable()
		await _watch_desk()
		_watch_doors()
		_watch_hiding(0.2)
		_sweep_up()
		# Never back: whatever has raised the figure meanwhile stands.
		figure = maxf(figure, _room.screen.percent)
		if not _plug_out:
			figure = minf(figure + rate * 0.2 * (2.5 if _cleared() else 1.0), goal)
			_room.screen.percent = int(figure)
		_marks(_room.screen.percent)
		if _plug_out:
			level.objective_text = "Reseat the cable"
			level.objective_at = Room.PLUG
		else:
			level.objective_text = "Protect Pell. Signal %d%%" % _room.screen.percent
			level.objective_at = Room.SET_AT
		await level.seconds(0.2)


## The ships come home one at a time as the figure climbs.
func _marks(percent: int) -> void:
	if percent >= 20:
		_room.screen.drift(0, 0.55, 3.0)
	if percent >= 35:
		_room.screen.drift(0, 0.0, 3.0)
	if percent >= 50:
		_room.screen.drift(1, 0.0, 3.0)


# ---------------------------------------------------------------- beat 4: three waves

func waves() -> void:
	level.checkpoint()
	var done: int = level.memory.get("wave", 0)
	level.night.set_stage(&"night", 14.0)
	level.weapons_free(true)
	_station_friends()
	# Pell does not fight: he works.
	level.pell_works(true)
	level.objective("Protect Pell. Signal %d%%" % _room.screen.percent, Room.SET_AT)
	_still_from = level.player.global_position
	_still = 0.0
	if done < 1:
		level.say(&"l3_180")
		await level.seconds(2.0)
		_wave(6, 0)
		await _fight(20, 0.65)
		level.memory.wave = 1
		level.checkpoint()
	await level.say(&"l3_190")
	level.say(&"l3_200")
	await level.seconds(5.0)
	_raise_ladder()
	_wave(4, 3)
	var vesk := level.clock + 16.0
	while level.clock < vesk:
		_herd()
		_climb()
		await _watch_desk()
		_room.screen.percent = mini(20 + int((level.clock - (vesk - 16.0)) * 0.9), 34)
		level.objective_text = "Protect Pell. Signal %d%%" % _room.screen.percent
		await level.seconds(0.2)
	level.say(&"l3_220")
	var ruta: Companion = level.company[&"ruta"]
	ruta.look_at_person(level.player)
	await _fight(50, 0.75)
	level.say(&"l3_230")
	await level.seconds(4.0)
	ruta.look_at_person(null)
	# The third: smoke at the west, climbers at the east, and one for the cable.
	if not _ladder_up:
		_raise_ladder()
	var three := _wave(4, 3)
	_smoke()
	await level.until(func() -> bool:
		_herd()
		return not three.members.is_empty())
	_plug_man = three.members[0]
	three.get_meta(&"routes")[0] = [Vector3(-2.0, 0.05, 6.0), PLUG_STAND]
	_plug_man.set_meta(&"route", three.get_meta(&"routes")[0])
	_plug_man.set_meta(&"leg", 0)
	await _fight(68, 0.55)
	level.memory.wave = 3
	_room.stand_ladder(false)
	_ladder_up = false
	level.checkpoint()


func _smoke() -> void:
	var at := Vector3(-11.4, 0.4, 1.5) if _open_ways().has(&"west") else Vector3(-2.0, 0.4, 7.2)
	var until := level.clock + 16.0
	while level.clock < until:
		for i in 2:
			Fx.puff(at + Vector3(randf_range(-1.6, 1.6), 0.0, randf_range(-1.6, 1.6)), Vector3(0.4, 0.5, 0.0), 3.6, Color(0.56, 0.58, 0.62, 0.75))
		await level.seconds(0.35)


func _station_friends() -> void:
	var posts := {&"marrow": [Vector3(-5.6, UP + 0.02, -4.2), Vector3(-5.6, UP + 1.5, -12.0)],
			&"ruta": [Vector3(3.4, UP + 0.02, -4.2), Vector3(3.4, UP + 1.5, -12.0)],
			&"bas": [Vector3(-2.6, UP + 0.02, -3.0), Vector3(-8.6, 1.5, -4.3)]}
	for who: StringName in posts:
		level.company[who].go(posts[who][0], false, posts[who][1])
	level.company[&"pell"].face = Room.SET_AT


# ---------------------------------------------------------------- beat 5: dark

func dark() -> void:
	level.checkpoint()
	level.weapons_free(true)
	_station_friends()
	# Pell does not fight: he works.
	level.pell_works(true)
	level.night.set_stage(&"dark", 0.12)
	Sfx.play_at(&"explosion_far", Vector3(18.0, 2.0, -18.0))
	level.say(&"l3_240", true)
	truck = Truck.new()
	add_child(truck)
	truck.build(level.map, level.night.walls(), TRUCK_PATH[-1])
	level.night.add_material(truck.get_meta(&"material"))
	truck.switch_on(true)
	truck.drive(PackedVector3Array(TRUCK_PATH), 6.5)
	var dead := [false]
	truck.lamp_shot.connect(func() -> void: dead[0] = true)
	_groups.clear()
	var ways := _open_ways()
	var inside := level.group("inside", [{"at": Vector3(4.7, 0.05, -4.0), "facing": 90.0},
			{"at": Vector3(-8.7, 0.05, -1.8), "facing": -90.0}], false)
	await level.seconds(4.0)
	level.say(&"l3_250", true)
	level.objective("Shoot out the searchlight", truck.lamp)
	_wave(4, 0)
	var began := level.clock
	var second := false
	var fired := 0.0
	while not (second and dead[0] and _floor_clear()):
		_herd()
		for man in inside.alive():
			if man.order != &"hunt":
				_give_torch(man)
				man.hunt(level.player)
		await _watch_desk()
		_watch_doors()
		if not second and (level.clock - began > 14.0 or _cleared()):
			second = true
			_wave(2, 0)
		if not dead[0]:
			if level.clock - began > 35.0:
				truck.follows = level.player
				if level.clock > fired:
					fired = level.clock + 2.6
					level.stage.gunfire(truck.lamp.global_position + Vector3(0.0, 0.5, 0.6), level.player.global_position + Vector3.UP * 0.2, 10, 7.0)
		else:
			level.objective_text = "Clear the lower floor"
			level.objective_at = Vector3(-2.0, 1.2, 0.0)
		if _room.screen.percent < 70 and level.clock - began > 16.0:
			_room.screen.percent = 70
			level.say(&"l3_260")
		await level.seconds(0.2)
	if _room.screen.percent < 70:
		_room.screen.percent = 70
		level.say(&"l3_260")
	_room.screen.percent = 76
	for each in level.groups:
		each.command(&"fall_back", Vector3(-30.0, 0.05, -10.0), level.player)
	level.checkpoint()


## Nobody of theirs on the lower floor.
func _floor_clear() -> bool:
	for each in level.groups:
		if not each.waiting.is_empty():
			return false
		for man in each.alive():
			var at := man.global_position
			if at.y < 2.0 and at.x > -10.0 and at.x < 6.0 and absf(at.z) < 5.6:
				return false
	return true
