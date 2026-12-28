class_name TeamDirector
extends RefCounted
## One side's shared head. It turns what the match wants (MatchGoals) into a job for each bot, by
## different routes, passes sightings round the team, and sends someone after whoever just killed a mate.

const JOB_LASTS := 40.0
const APART := 3.5

var team: int
var world: BotWorld
## Set by the match. With none, the team hunts.
var goals: Array[MatchGoal] = []
## A mode that knows better than the usual share-out (zone_sense.gd, bomb_sense.gd).
var planner: RefCounted
## Sightings on their way to team mates: [arrives, to, who, at, unsure].
var _radio: Array = []
var _reported := {}
var _jobs: Dictionary[Bot, BotJob] = {}
var _trades: Dictionary[Bot, Vector3] = {}
var _threat := Vector3.INF
var _threat_until: float = 0.0
var _side: int = 0


func _init(for_team: int, in_world: BotWorld) -> void:
	team = for_team
	world = in_world


## The match says what matters now. Everyone takes a fresh job.
func set_goals(new_goals: Array[MatchGoal]) -> void:
	goals = new_goals
	_jobs.clear()


func members() -> Array[Bot]:
	var found: Array[Bot] = []
	for who in world.fighters:
		var bot := who as Bot
		if bot and bot.team == team and not bot.down:
			found.append(bot)
	return found


## Where the other side was last known to be, or where they start.
func threat_point() -> Vector3:
	if _threat != Vector3.INF and world.time < _threat_until:
		return _threat
	return world.ground_of(Teams.other(team))


func report(bot: Bot, seen: BotContact) -> void:
	_threat = seen.at
	_threat_until = world.time + 12.0
	if bot.skill.teamwork < 0.2 or world.time < _reported.get(seen.who, 0.0):
		return
	_reported[seen.who] = world.time + 1.5
	var arrives := world.time + lerpf(1.8, 0.5, bot.skill.teamwork)
	for mate in members():
		if mate != bot and mate.global_position.distance_to(bot.global_position) < 45.0:
			_radio.append([arrives, mate, seen.who, seen.at, 2.0 + (1.0 - bot.skill.teamwork) * 3.0])


func tick() -> void:
	while not _radio.is_empty() and world.time >= _radio[0][0]:
		var word: Array = _radio.pop_front()
		if is_instance_valid(word[1]) and is_instance_valid(word[2]):
			(word[1] as Bot).senses.told(word[2], word[3], word[4])


func forget(who: Fighter) -> void:
	if who is Bot:
		_jobs.erase(who)
		_trades.erase(who)
	_reported.erase(who)
	_radio = _radio.filter(func(word: Array) -> bool: return word[1] != who and word[2] != who)


## A team mate fell: the nearest who works with others goes to answer it.
func mate_fell(victim: Fighter) -> void:
	if victim is Bot:
		_jobs.erase(victim)
	var nearest: Bot = null
	var best := 22.0
	for mate in members():
		var far := mate.global_position.distance_to(victim.global_position)
		if mate != victim and far < best and mate.temper != BotPersona.Temper.SNIPER and mate.rng.randf() < mate.skill.teamwork:
			best = far
			nearest = mate
	if nearest:
		_trades[nearest] = victim.global_position
		_jobs.erase(nearest)


## Is this job over?
func stale(job: BotJob) -> bool:
	return world.time - job.born > JOB_LASTS or job.goal != null and not goals.has(job.goal)


## Do they have the numbers on their side? Then everyone pushes.
func _ahead_in_numbers() -> bool:
	var ours := 0
	var theirs := 0
	for who in world.fighters:
		if not who.down:
			ours += int(who.team == team)
			theirs += int(who.team != team)
	return ours - theirs >= 2


func job(bot: Bot) -> BotJob:
	var fresh := BotJob.new()
	fresh.born = world.time
	_jobs[bot] = fresh
	if planner and planner.call(&"plan", self, bot, fresh):
		return fresh
	var trade: Vector3 = _trades.get(bot, Vector3.INF)
	if trade != Vector3.INF:
		_trades.erase(bot)
		fresh.kind = BotJob.Kind.TRADE
		fresh.at = world.snap(trade)
		fresh.face = threat_point()
		fresh.hold = 1.0
		return fresh
	fresh.goal = _goal_for(bot)
	var centre := fresh.goal.at if fresh.goal else _hunting_ground(bot)
	var radius := fresh.goal.radius if fresh.goal else 10.0
	fresh.face = threat_point()
	match fresh.goal.kind if fresh.goal else &"hunt":
		&"hold", &"guard":
			_hold_job(bot, fresh, centre, radius)
		&"plant", &"defuse":
			fresh.at = world.snap(centre)
			fresh.hold = 6.0
		_:
			_attack_job(bot, fresh, centre, radius)
	return fresh


## Goals get bots in proportion to their weight.
func _goal_for(bot: Bot) -> MatchGoal:
	var best: MatchGoal = null
	var most := -INF
	var total := 0.0
	for goal in goals:
		total += goal.weight
	for goal in goals:
		var taken := 0
		for other: Bot in _jobs:
			taken += int(other != bot and is_instance_valid(other) and _jobs[other].goal == goal)
		var wanting := goal.weight / maxf(total, 0.01) * members().size() - taken
		if wanting > most:
			most = wanting
			best = goal
	return best


func _hunting_ground(bot: Bot) -> Vector3:
	var roll := bot.rng.randf()
	if _threat != Vector3.INF and world.time < _threat_until and roll < 0.3:
		return _threat
	if roll < 0.5:
		return world.ground_of(Teams.other(team))
	return world.some_place(bot.rng)


func _attack_job(bot: Bot, fresh: BotJob, centre: Vector3, radius: float) -> void:
	var temper := bot.temper
	var numbers := _ahead_in_numbers()
	if (temper == BotPersona.Temper.SNIPER or temper == BotPersona.Temper.HOLDER) and not numbers and bot.rng.randf() < 0.75:
		var spot := world.lookout(bot, centre, temper == BotPersona.Temper.SNIPER)
		if spot:
			fresh.kind = BotJob.Kind.WATCH if temper == BotPersona.Temper.SNIPER else BotJob.Kind.HOLD
			fresh.at = spot.at
			fresh.duck = spot.low
			fresh.face = spot.at + spot.faces * 12.0 + Vector3.UP
			fresh.hold = bot.rng.randf_range(6.0, 16.0 if temper == BotPersona.Temper.SNIPER else 10.0)
			return
	fresh.kind = BotJob.Kind.ATTACK
	fresh.at = _place_near(bot, centre, radius)
	# Arriving, the careful ones get behind something and watch from there. Nobody stands about in
	# the open: a short look round, and on.
	fresh.hold = bot.rng.randf_range(1.5, 3.5)
	if temper != BotPersona.Temper.RUSHER and not numbers:
		var check := world.pick_cover(bot, threat_point(), 9.0, null, fresh.at)
		if check:
			fresh.at = check.at
			fresh.duck = check.low
			fresh.hold = bot.rng.randf_range(6.0, 16.0)
	var mate := _mate_to_follow(bot)
	if mate and temper == BotPersona.Temper.RUSHER and bot.rng.randf() < bot.skill.teamwork * 0.5:
		fresh.kind = BotJob.Kind.ESCORT
		fresh.at = _place_near(bot, mate.brain.job.at, 4.0)
		fresh.via = mate.brain.job.via
		return
	var wide := temper == BotPersona.Temper.FLANKER and bot.rng.randf() < bot.skill.flank
	if wide:
		fresh.kind = BotJob.Kind.FLANK
	# Left, middle and right in turn, so a team does not file in one behind another.
	_side = (_side + 1) % 3
	var side := float(_side - 1) * (1.6 if wide else 1.0)
	if wide and side == 0.0:
		side = 1.6 if bot.rng.randf() < 0.5 else -1.6
	if side != 0.0 and not numbers and bot.global_position.distance_to(fresh.at) > 14.0:
		var line := fresh.at - bot.global_position
		var across := line.cross(Vector3.UP).normalized()
		var via := world.snap(bot.global_position + line * 0.5 + across * side * bot.rng.randf_range(6.0, 11.0))
		if via.distance_to(fresh.at) > 4.0:
			fresh.via = via


func _mate_to_follow(bot: Bot) -> Bot:
	for mate in members():
		if mate != bot and mate.brain.job and mate.brain.job.kind == BotJob.Kind.ATTACK \
				and mate.global_position.distance_to(bot.global_position) < 10.0:
			return mate
	return null


func _hold_job(bot: Bot, fresh: BotJob, centre: Vector3, radius: float) -> void:
	fresh.kind = BotJob.Kind.HOLD
	fresh.at = _place_near(bot, centre, radius)
	fresh.hold = bot.rng.randf_range(6.0, 14.0)
	var threat := threat_point()
	var spot := world.pick_cover(bot, threat, radius + 3.0, null, centre)
	if spot:
		fresh.at = spot.at
		fresh.duck = spot.low
	else:
		fresh.hold *= 0.3
	fresh.face = threat + Vector3.UP


## A spot near the middle that nobody else is heading for.
func _place_near(bot: Bot, centre: Vector3, radius: float) -> Vector3:
	var spot := world.snap(centre)
	for attempt in 8:
		var angle := bot.rng.randf() * TAU
		var try := world.snap(centre + Vector3(cos(angle), 0.0, sin(angle)) * radius * sqrt(bot.rng.randf()))
		var free := true
		for other: Bot in _jobs:
			if other != bot and is_instance_valid(other) and _jobs[other].at.distance_to(try) < APART:
				free = false
		if free:
			return try
		spot = try
	return spot
