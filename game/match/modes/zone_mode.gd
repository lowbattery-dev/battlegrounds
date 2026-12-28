class_name ZoneMode
extends ObjectiveMatch
## Zone: one marked place that moves every minute between the map's four. While only your side stands in it
## your team earns a point a second; while both do, nobody does. The next place is shown ten seconds early.

const Border := preload("res://match/modes/zone_border.gd")
const Sense := preload("res://bots/zone_sense.gd")

const MOVE_EVERY := 60.0
const SHOWN_EARLY := 10.0
## Personal points for each second held, and on top for a kill in or into the zone.
const HELD_POINTS := 10
const NEAR_KILL := 50
## People come back near the zone but never this close to its middle.
const KEEP_OFF := 10.0
## How much a metre nearer the zone is worth when choosing a spawn.
const NEARNESS := 0.06
## How often the bots are reminded where they belong.
const STEER_EVERY := 0.25
## A team that lost the zone hears about it again only after this long.
const TOLD_AGAIN := 8.0

var current: int = 0
## The next zone once it is shown, or -1.
var coming: int = -1
var moves_in: float = MOVE_EVERY
## The team alone inside, or Teams.NONE.
var holder: int = Teams.NONE
var contested: bool = false
## How many of each team stand inside, by Teams number.
var inside: Array[int] = [0, 0, 0]

var border := Border.new()
var _banked: Array[float] = [0.0, 0.0, 0.0]
var _paid := 0.0
var _last_holder: int = Teams.NONE
var _steer_in := 0.0
var _told_contested := -100.0
var _goals: Dictionary[int, MatchGoal] = {}


func _ready() -> void:
	super()
	current = _rng.randi() % maxi(map.zones.size(), 1)
	add_child(border)
	border.lay(map, zone())
	for team: int in [Teams.LANTERN, Teams.CORVANE]:
		var head := director_of(team)
		if head:
			head.planner = Sense.new(self)
	fit_heads()
	_give_goals()


func zone() -> BattleMap.Area:
	return map.zones[current]


func aim_words() -> String:
	return "First to %d" % setup.score_limit()


func job_words() -> String:
	return "Hold the zone: stand in it with no enemy there"


func _give_goals() -> void:
	if map == null or map.zones.is_empty():
		return
	for team: int in [Teams.LANTERN, Teams.CORVANE]:
		var goal := MatchGoal.new()
		goal.kind = &"hold"
		goal.at = zone().at
		goal.radius = minf(zone().size.x, zone().size.z) * 0.5
		goal.weight = 1.0
		_goals[team] = goal
		var goals: Array[MatchGoal] = [goal]
		BotSource.give_goals(map, team, goals)


func _physics_process(delta: float) -> void:
	super(delta)
	if phase == Phase.PLAYING:
		_tick_zone(delta)
		_steer_bots(delta)


func _steer_bots(delta: float) -> void:
	_steer_in -= delta
	if _steer_in > 0.0:
		return
	_steer_in = STEER_EVERY
	for team: int in [Teams.LANTERN, Teams.CORVANE]:
		var head := director_of(team)
		if head and head.planner:
			head.planner.call(&"steer", head)


func _tick_zone(delta: float) -> void:
	_tick_move(delta)
	_count_inside()
	var ours := inside[Teams.LANTERN]
	var theirs := inside[Teams.CORVANE]
	var was_contested := contested
	contested = ours > 0 and theirs > 0
	holder = Teams.NONE if contested or ours + theirs == 0 else (Teams.LANTERN if ours > 0 else Teams.CORVANE)
	_tell(was_contested)
	if holder == Teams.NONE:
		_paid = 0.0
		return
	_banked[holder] += delta
	if _banked[holder] >= 1.0:
		_banked[holder] -= 1.0
		scores[holder] += 1
	_paid += delta
	if _paid >= 1.0:
		_paid -= 1.0
		for who in alive(holder):
			if zone().holds(who.global_position):
				who.score += HELD_POINTS
	_check_over()


func _tick_move(delta: float) -> void:
	moves_in -= delta
	if coming < 0 and moves_in <= SHOWN_EARLY and map.zones.size() > 1:
		coming = _next_zone()
		say(&"zone_soon")
		_bots_think_again()
	if moves_in > 0.0:
		return
	moves_in += MOVE_EVERY
	if coming >= 0:
		current = coming
		coming = -1
		_last_holder = Teams.NONE
		holder = Teams.NONE
		border.lay(map, zone())
		_give_goals()
		say(&"zone_new", true)


## Never the same place twice running.
func _next_zone() -> int:
	var pick := _rng.randi() % (map.zones.size() - 1)
	return pick if pick < current else pick + 1


func _count_inside() -> void:
	inside = [0, 0, 0]
	for who in fighters:
		if not who.down and zone().holds(who.global_position):
			inside[who.team] += 1
	border.show_state(holder, contested, player.team)


func _tell(was_contested: bool) -> void:
	if contested and not was_contested and play_time - _told_contested > TOLD_AGAIN:
		_told_contested = play_time
		say(&"zone_contested")
	if holder == Teams.NONE or holder == _last_holder:
		return
	if holder == player.team:
		say(&"zone_ours")
	elif _last_holder == player.team:
		say(&"zone_lost", true)
	_last_holder = holder


func _bots_think_again() -> void:
	for team: int in [Teams.LANTERN, Teams.CORVANE]:
		var head := director_of(team)
		if head:
			head.set_goals(head.goals)


func _score_death(notice: KillNotice) -> void:
	var killer := notice.killer
	var here := zone()
	if not (here.holds(killer.global_position) or here.holds(notice.victim.global_position)):
		return
	var defending := here.holds(killer.global_position) and holder == killer.team
	award(killer, NEAR_KILL, "Zone defender" if defending else "Zone kill")


func _winner_if_over() -> int:
	var mine := scores[Teams.LANTERN]
	var theirs := scores[Teams.CORVANE]
	var limit := setup.score_limit()
	if mine < limit and theirs < limit and time_left() > 0.0:
		return -1
	if mine == theirs:
		return Teams.NONE
	return Teams.LANTERN if mine > theirs else Teams.CORVANE


func bring_back(entry: MatchCard) -> void:
	entry.back_at = -1.0
	var who := entry.fighter
	who.revive(_near_spawn(who))
	who.streak = 0
	if who == player:
		_arm_player()
		died_to = null
		player_back.emit()


## A good spawn not far from the zone and never inside it.
func _near_spawn(who: Fighter) -> Transform3D:
	var space := map.get_world_3d().direct_space_state
	var here := zone()
	var ranked: Array = []
	for i in map.spawns.size():
		var spot := map.spawns[i].at.origin
		if spot.distance_to(here.at) < KEEP_OFF or here.holds(spot) or spawner._taken(i, spot, who, fighters):
			continue
		ranked.append([spawner.score(i, who, fighters) - spot.distance_to(here.at) * NEARNESS, i])
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for entry: Array in ranked:
		if not spawner.seen(space, map.spawns[entry[1]].at.origin, who, fighters):
			spawner._claimed[entry[1]] = spawner.clock + Spawner.CLAIM_SECONDS
			return spawner._facing_open(space, map.spawns[entry[1]].at)
	return spawner.pick(who, fighters)


func marks() -> Array[Mark]:
	var found: Array[Mark] = []
	var mine := player.team
	var here := Mark.new()
	here.at = zone().at + Vector3.UP * 1.7
	here.letter = "Z"
	if contested:
		here.verb = "Contested"
		here.tint = HudStyle.AMBER
		here.alarm = true
	elif holder == mine:
		here.verb = "Hold"
		here.tint = Teams.OWN_COLOR
	else:
		here.verb = "Capture"
		here.tint = Teams.ENEMY_COLOR if holder != Teams.NONE else HudStyle.WHITE
		here.alarm = holder != Teams.NONE
	found.append(here)
	if coming >= 0:
		var next := Mark.new()
		next.at = map.zones[coming].at + Vector3.UP * 1.7
		next.letter = "Z"
		next.verb = "Next %d" % ceili(moves_in)
		next.tint = Color(HudStyle.DIM, 0.75)
		found.append(next)
	return found
