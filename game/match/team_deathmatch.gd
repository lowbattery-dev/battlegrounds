class_name TeamDeathmatch
extends Match
## Two teams; 100 points a kill; the first to the score limit, or ahead when the time runs out, wins.

## How long a place where someone fell stays worth looking at.
const HOT_SECONDS := 8.0
## How much of a side goes to look, against 1 for the rest of the map together.
const HOT_WEIGHT := 0.25

## The place worth a look, for each team.
var _hot: Dictionary[int, MatchGoal] = {}
var _fell_when: float = -100.0


func aim_words() -> String:
	return "First to %d" % setup.score_limit()


func _score_death(notice: KillNotice) -> void:
	scores[notice.killer.team] += MatchSetup.POINTS_PER_KILL
	var hot: MatchGoal = _hot.get(notice.killer.team)
	hot.at = notice.victim.global_position
	hot.weight = HOT_WEIGHT
	_fell_when = play_time


func _winner_if_over() -> int:
	var mine := scores[Teams.LANTERN]
	var theirs := scores[Teams.CORVANE]
	var limit := setup.score_limit()
	if mine < limit and theirs < limit and time_left() > 0.0:
		return -1
	if mine == theirs:
		return Teams.NONE
	return Teams.LANTERN if mine > theirs else Teams.CORVANE


## Each side hunts round the middle of the map, and where one of the other side last fell. The goals are
## handed over once and changed in place, so the bots are not all sent thinking again at every death.
func _give_goals() -> void:
	var middle := Vector3.ZERO
	for spawn in map.spawns:
		middle += spawn.at.origin / map.spawns.size()
	var places: Array[Vector3] = [middle]
	# The map's zones lie on different ways across it: a side that visits them all does not file into one.
	if not map.zones.is_empty():
		places.clear()
		for zone in map.zones:
			places.append(zone.at)
	for team: int in [Teams.LANTERN, Teams.CORVANE]:
		_hot[team] = _hunt(middle, 8.0, 0.0)
		var goals: Array[MatchGoal] = []
		for place in places:
			goals.append(_hunt(place, 9.0, 1.0 / places.size()))
		goals.append(_hot[team])
		BotSource.give_goals(map, team, goals)


func _physics_process(delta: float) -> void:
	super(delta)
	if play_time - _fell_when > HOT_SECONDS:
		for goal: MatchGoal in _hot.values():
			goal.weight = 0.0


func _hunt(at: Vector3, radius: float, weight: float) -> MatchGoal:
	var goal := MatchGoal.new()
	goal.kind = &"hunt"
	goal.at = at
	goal.radius = radius
	goal.weight = weight
	return goal
