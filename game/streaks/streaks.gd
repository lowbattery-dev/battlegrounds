class_name Streaks
extends Node3D
## The killstreaks of one match: who has earned what, what has been called, and what is in the air.
## Kills in one life count towards the three rewards in a fighter's kit; what is earned stays until used,
## the count starts again at death, and kills made by rewards count for the score only.

## News for the team's announcer, such as &"theirs_gunhawk".
signal announce(event: StringName)
signal earned(id: StringName)

## Nothing from the sky hurts anybody this soon after they have come back.
const SHIELD := 2.0
const ROOFS := 8.0
## How many helicopters, and how many other things, can be in the air at once. Later calls wait.
const MOST_HELICOPTERS := 1
const MOST_OTHERS := 2
const HELICOPTERS: Array[StringName] = [&"supply", &"gunhawk", &"overwatch"]
const OTHERS: Array[StringName] = [&"sweep", &"high_sweep", &"firewall", &"mortar"]
const SWEEP_SECONDS := {&"sweep": 25.0, &"high_sweep": 45.0}
const SWEEP_EVERY := 3.0
const STATIC_SECONDS := 30.0

## The one of the match being played, or null.
static var current: Streaks

var game: Match
## Per fighter: kills in this life that count, and what is earned and not yet used.
var runs: Dictionary[Fighter, int] = {}
var ready_to_call: Dictionary[Fighter, Array] = {}
## Until when each team sweeps, sees facings, and has snow for a map. By Teams number.
var sweep_until: Array[float] = [0.0, 0.0, 0.0]
var high_until: Array[float] = [0.0, 0.0, 0.0]
var jam_until: Array[float] = [0.0, 0.0, 0.0]
## The player's handset, tablet and map (streak_call.gd).
var call_up: StreakCall
var bots: BotStreaks
## Calls waiting for room in the air: [id, caller, spots, way].
var waiting: Array[Array] = []

var _air: Array[Array] = []
var _sweep_in: Array[float] = [0.0, 0.0, 0.0]
var _back_at: Dictionary[Fighter, float] = {}


func _init(of: Match) -> void:
	game = of
	name = "Streaks"


func _ready() -> void:
	current = self
	game.killed.connect(_on_killed)
	Events.fighter_spawned.connect(_on_spawned)
	call_up = StreakCall.new(self)
	add_child(call_up)
	bots = BotStreaks.new(self)


func _exit_tree() -> void:
	if current == self:
		current = null


# ---------------------------------------------------------------- earning

## The three rewards this fighter has chosen.
func picks(who: Fighter) -> Array[StringName]:
	return who.kit.streaks if who == game.player else bots.picks(who)


func held(who: Fighter) -> Array:
	return ready_to_call.get(who, [])


func _on_killed(notice: KillNotice) -> void:
	runs[notice.victim] = 0
	var by := notice.killer
	if by == null or notice.how == &"streak":
		return
	count_kill(by)


func count_kill(by: Fighter) -> void:
	runs[by] = runs.get(by, 0) + 1
	for id in picks(by):
		if runs[by] == StreakList.cost(by, id):
			give(by, id)


## Hand this fighter a reward to call when they like.
func give(who: Fighter, id: StringName) -> void:
	var has: Array = ready_to_call.get_or_add(who, [])
	if has.has(id):
		return
	has.append(id)
	if who == game.player:
		earned.emit(id)
	else:
		bots.got(who)


func _on_spawned(who: Fighter) -> void:
	_back_at[who] = clock()


## Just come back: nothing from the sky may touch them yet.
func shielded(who: Fighter) -> bool:
	return clock() - _back_at.get(who, -100.0) < SHIELD


## For core/health.gd: a reward's harm that is not to be counted.
static func spares(hit: HitInfo, who: Fighter) -> bool:
	return current != null and who != null and hit.weapon != null and hit.weapon.has_meta(&"streak") \
			and (current.shielded(who) or not current.fighting())


# ---------------------------------------------------------------- calling

## Spend a reward. spots are where it was asked for (mortar, fire, crate), way the direction of a strip.
func launch(id: StringName, who: Fighter, spots: PackedVector3Array = PackedVector3Array(), way := Vector3.ZERO) -> void:
	var has: Array = ready_to_call.get(who, [])
	has.erase(id)
	waiting.append([id, who, spots, way])
	_start_waiting()


## Room in the air for this one now?
func room_for(id: StringName) -> bool:
	var kinds: Array[StringName] = HELICOPTERS if id in HELICOPTERS else OTHERS
	if id not in HELICOPTERS and id not in OTHERS:
		return true
	var up := 0
	for entry in _air:
		up += int(entry[0] in kinds and is_instance_valid(entry[1]) and (entry[1] as StreakThing).flying())
	return up < (MOST_HELICOPTERS if id in HELICOPTERS else MOST_OTHERS)


func _start_waiting() -> void:
	var i := 0
	while i < waiting.size():
		var entry := waiting[i]
		if not is_instance_valid(entry[1]):
			waiting.remove_at(i)
		elif room_for(entry[0]):
			waiting.remove_at(i)
			_start(entry[0], entry[1], entry[2], entry[3])
		else:
			i += 1


func _start(id: StringName, who: Fighter, spots: PackedVector3Array, way: Vector3) -> void:
	announce.emit(StringName(("ours_" if who.team == game.player.team else "theirs_") + id))
	var thing: StreakThing = null
	match id:
		&"sweep", &"high_sweep":
			var until := play_clock() + float(SWEEP_SECONDS[id])
			sweep_until[who.team] = maxf(sweep_until[who.team], until)
			if id == &"high_sweep":
				high_until[who.team] = until
			thing = SweepPlane.new(self, who, SWEEP_SECONDS[id])
		&"static":
			jam_until[Teams.other(who.team)] = play_clock() + STATIC_SECONDS
		&"mortar":
			thing = MortarRun.new(self, who, spots)
		&"firewall":
			thing = Firewall.new(self, who, spots[0], way)
		&"gunhawk", &"overwatch":
			thing = Gunship.new(self, who, id == &"overwatch")
		&"supply":
			thing = SupplyMarker.new(self, who, way)
			# The helicopter it sends for takes the place in the air, not the marker.
			id = &"marker"
		&"sentry":
			var ahead := Vector3(-sin(deg_to_rad(who.yaw)), 0.0, -cos(deg_to_rad(who.yaw)))
			var spot := spots[0] if not spots.is_empty() else who.global_position
			thing = StreakSentry.new(self, who, spot, way if way.length() > 0.1 else ahead)
		&"scuttler":
			thing = Scuttler.new(self, who)
	if thing:
		add(id, thing)


## The other side's things that can hurt the player, for the marks at the screen's edge.
func threats() -> Array[StreakThing]:
	var found: Array[StreakThing] = []
	for entry in _air:
		if is_instance_valid(entry[1]):
			var thing: StreakThing = entry[1]
			if thing.gone == INF and thing.team != game.player.team and thing.threatens():
				thing.set_meta(&"reward", entry[0])
				found.append(thing)
	return found


## Put a thing into the world and remember what it is.
func add(id: StringName, thing: StreakThing) -> void:
	add_child(thing)
	_air = _air.filter(func(entry: Array) -> bool: return is_instance_valid(entry[1]))
	_air.append([id, thing])


## Everything of this kind still about.
func things(id: StringName) -> Array[StreakThing]:
	var found: Array[StreakThing] = []
	for entry in _air:
		if entry[0] == id and is_instance_valid(entry[1]) and (entry[1] as StreakThing).gone == INF:
			found.append(entry[1])
	return found


## Take everything out of the sky: the end of a match or of a round. What is earned stays.
func clear_field() -> void:
	waiting.clear()
	call_up.break_off()
	for entry in _air:
		if is_instance_valid(entry[1]):
			(entry[1] as StreakThing).retire()
	sweep_until = [0.0, 0.0, 0.0]
	high_until = [0.0, 0.0, 0.0]
	jam_until = [0.0, 0.0, 0.0]


# ---------------------------------------------------------------- what others ask

## Where the fire or shells are that this one should get away from, or INF.
func danger_to(who: Fighter) -> Vector3:
	for entry in _air:
		if not is_instance_valid(entry[1]) or (entry[1] as StreakThing).gone < INF:
			continue
		var run := entry[1] as MortarRun
		if run and run.team != who.team:
			for spot in run.spots:
				if Vector2(spot.x - who.global_position.x, spot.z - who.global_position.z).length() < MortarRun.SPREAD + 2.0 and run.threatens():
					return Vector3(spot.x, who.global_position.y, spot.z)
		var fire := entry[1] as Firewall
		if fire and fire.threatens():
			var off := who.global_position - fire.centre
			var across := fire.way.cross(Vector3.UP)
			if absf(off.dot(fire.way)) < Firewall.LENGTH * 0.5 + 2.0 and absf(off.dot(across)) < Firewall.WIDTH * 0.5 + 2.0:
				return fire.centre + fire.way * off.dot(fire.way) + across * (-1.0 if off.dot(across) > 0.0 else 1.0)
	return Vector3.INF


## A good bot with nothing better to do puts a burst into the other side's helicopter.
func shoot_up(bot: Bot) -> bool:
	if bot.skill.grade < 1.2 or fmod(clock() + bot.phase, 7.0) > 2.2 or bot.weapon.ammo <= 0:
		return false
	for entry in _air:
		if not is_instance_valid(entry[1]):
			continue
		var ship := entry[1] as Helicopter
		if ship == null or ship.gone < INF or ship.team == bot.team or ship.flight == Helicopter.Flight.FALLING:
			continue
		var point := ship.at * Vector3(0.0, 1.5, 0.0)
		var way := point - bot.eyes()
		if way.length() > 60.0 or not bot.world.clear(bot.eyes(), point):
			continue
		bot.mover.stop()
		bot.aim_hand.look_at(point)
		bot.urgent = true
		if (-bot.view().basis.z).angle_to(way.normalized()) < 0.06:
			bot.hold_button(&"fire", true)
		return true
	return false


## The middle of the map, at ground height.
func centre() -> Vector3:
	var rect := game.map.plan_rect
	return Vector3(rect.get_center().x, 0.0, rect.get_center().y)


## The roof, deck or ground under this place. The look starts above the roofs but under the sky, and
## goes on past narrow things (crane beams, pipes, rails), so that fire and shells do not hang on them.
func ground(at: Vector3) -> Vector3:
	var space := get_world_3d().direct_space_state
	var from := ROOFS
	for attempt in 4:
		var found := space.intersect_ray(PhysicsRayQueryParameters3D.create(Vector3(at.x, from, at.z), Vector3(at.x, -12.0, at.z), 1))
		if found.is_empty():
			break
		var spot: Vector3 = found.position
		if spot.y < 0.6 or _broad(space, spot):
			return spot
		from = spot.y - 0.35
	return Vector3(at.x, 0.0, at.z)


## Is there floor at this height on at least three sides of the spot?
func _broad(space: PhysicsDirectSpaceState3D, spot: Vector3) -> bool:
	var sides := 0
	for off: Vector3 in [Vector3(1.0, 0.0, 0.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0), Vector3(0.0, 0.0, -1.0)]:
		var found := space.intersect_ray(PhysicsRayQueryParameters3D.create(spot + off + Vector3.UP * 0.6, spot + off + Vector3.DOWN * 0.5, 1))
		sides += int(not found.is_empty())
	return sides >= 3


## Behind the loading cover: one of every model and effect, so the first call does not freeze.
func rehearse(camera: Camera3D, into: Node3D) -> void:
	var ahead := -camera.global_basis.z
	var across := camera.global_basis.x
	var i := 0
	for name: StringName in StreakModels.ALL:
		var model := StreakModels.make(name)
		into.add_child(model)
		model.scale = Vector3.ONE * 0.1
		model.global_position = camera.global_position + ahead * 4.0 + across * (i - 4) * 0.3
		i += 1
	var disc := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.material = ShaderMaterial.new()
	(quad.material as ShaderMaterial).shader = preload("res://streaks/rotor.gdshader")
	disc.mesh = quad
	into.add_child(disc)
	disc.global_position = camera.global_position + ahead * 2.0
	for name: StringName in StreakSound.ALL:
		StreakSound.stream(name)
	for id in StreakList.IDS:
		StreakList.icon(id)

## The fight is on: rewards can be called and controlled.
func fighting() -> bool:
	return game.phase == Match.Phase.PLAYING


## Things in the air still move while the end fades, but harm nobody then.
func running() -> bool:
	return game.phase == Match.Phase.PLAYING or game.phase == Match.Phase.ENDING


## Seconds of the match's own recording.
func clock() -> float:
	return game.recorder.clock


func play_clock() -> float:
	return game.play_time


func replaying() -> bool:
	return game.replay.playing


## The moment being looked at: now, or the past in a kill replay.
func shown_time() -> float:
	return game.replay.time if game.replay.playing else game.recorder.clock


func jammed(team: int) -> bool:
	return play_clock() < jam_until[team]


func sweeping(team: int) -> bool:
	return play_clock() < sweep_until[team] and not jammed(team)


func sees_facing(team: int) -> bool:
	return play_clock() < high_until[team] and not jammed(team)


## Is the player looking through something else's eyes (the little car, the helicopter's gun)?
func away() -> bool:
	return call_up.away != null


## Everyone of this team's enemies a machine can see.
func enemies_of(team: int) -> Array[Fighter]:
	var found: Array[Fighter] = []
	for who in game.fighters:
		if not who.down and who.team != team:
			found.append(who)
	return found


func _physics_process(delta: float) -> void:
	if game.phase >= Match.Phase.ENDING:
		if not waiting.is_empty() or away():
			call_up.break_off()
			waiting.clear()
		return
	if not fighting():
		return
	_start_waiting()
	bots.tick(delta)
	for team: int in [Teams.LANTERN, Teams.CORVANE]:
		if not sweeping(team):
			_sweep_in[team] = 0.0
			continue
		_sweep_in[team] -= delta
		if _sweep_in[team] <= 0.0:
			_sweep_in[team] = SWEEP_EVERY
			_mark(team)


## One pass of the sweep: every enemy it can see goes on the team's map and into its bots' heads.
func _mark(team: int) -> void:
	for who in enemies_of(team):
		if not Gear.shows_to_machines(who):
			continue
		if game.player.team == team:
			var card := game.card(who)
			card.heard_at = play_clock()
			card.heard_from = who.global_position
		for mate in game.fighters:
			if mate.team == team and mate is Bot:
				(mate as Bot).senses.told(who, who.global_position, 1.5)
