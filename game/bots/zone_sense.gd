extends RefCounted
## How a bot plays Zone: most go in and get behind something there, coming from different sides; some keep
## watch from outside with a view of it; and before it moves, the quicker ones leave for the next one.

const Head := preload("res://bots/goal_brain.gd")

## Part of the team that goes inside.
const INSIDE_SHARE := 0.7
## A way round to one side, this far out from the middle of the zone.
const ROUND_OUT := 13.0

var mode: ZoneMode


func _init(of: ZoneMode) -> void:
	mode = of


## Fill in the bot's job. False leaves it to the usual share-out.
func plan(head: TeamDirector, bot: Bot, job: BotJob) -> bool:
	var team := head.members()
	var rank := team.find(bot)
	var zone := _zone_for(bot, rank)
	job.goal = head.goals[0] if not head.goals.is_empty() else null
	var far := bot.global_position.distance_to(zone.at)
	job.face = head.threat_point() + Vector3.UP * 1.2
	if rank < ceili(team.size() * INSIDE_SHARE):
		_inside(head, bot, job, zone)
	else:
		_outside(head, bot, job, zone)
	# Come at it from one side or the other, so a team does not file in by one door.
	if far > ROUND_OUT + 5.0 and rank % 3 != 0:
		var way := (bot.global_position - zone.at) * Vector3(1.0, 0.0, 1.0)
		var turned := way.normalized().rotated(Vector3.UP, deg_to_rad(65.0 if rank % 3 == 1 else -65.0))
		var via := head.world.snap(zone.at + turned * ROUND_OUT)
		if via.distance_to(job.at) > 4.0 and via.distance_to(bot.global_position) < far + 8.0:
			job.via = via
	return true


## The better ones leave early for the next one, every other one of them.
func _zone_for(bot: Bot, rank: int) -> BattleMap.Area:
	if mode.coming >= 0 and rank % 2 == 1 and mode.moves_in < 4.0 + bot.skill.grade * 2.0:
		return mode.map.zones[mode.coming]
	return mode.zone()


## A few times a second: those meant to be inside do not let anything draw them away.
func steer(head: TeamDirector) -> void:
	var team := head.members()
	for rank in team.size():
		var bot := team[rank]
		var brain := bot.brain as Head
		if brain == null:
			continue
		if rank >= ceili(team.size() * INSIDE_SHARE):
			brain.push = Vector3.INF
			continue
		var zone := _zone_for(bot, rank)
		brain.stay = zone.holds(bot.global_position)
		brain.push = bot.global_position if brain.stay else zone.at


func _inside(head: TeamDirector, bot: Bot, job: BotJob, zone: BattleMap.Area) -> void:
	job.kind = BotJob.Kind.HOLD
	job.hold = bot.rng.randf_range(3.0, 8.0)
	var cover := head.world.pick_cover(bot, head.threat_point(), maxf(zone.size.x, zone.size.z), null, zone.at)
	if cover and zone.holds(cover.at):
		job.at = cover.at
		job.duck = cover.low
		return
	job.at = _spot_in(head, bot, zone)
	job.duck = bot.rng.randf() < 0.3 * bot.skill.cover


## A place inside the box that feet can reach.
func _spot_in(head: TeamDirector, bot: Bot, zone: BattleMap.Area) -> Vector3:
	for attempt in 8:
		var off := Vector3(bot.rng.randf_range(-0.4, 0.4) * zone.size.x, 0.0, bot.rng.randf_range(-0.4, 0.4) * zone.size.z)
		var spot := head.world.snap(zone.at + off)
		if zone.holds(spot):
			return spot
	return head.world.snap(zone.at)


func _outside(head: TeamDirector, bot: Bot, job: BotJob, zone: BattleMap.Area) -> void:
	job.kind = BotJob.Kind.WATCH
	job.hold = bot.rng.randf_range(4.0, 9.0)
	var spot := head.world.lookout(bot, zone.at, false)
	if spot:
		job.at = spot.at
		job.duck = spot.low
		job.face = zone.at + Vector3.UP
		return
	var angle := bot.rng.randf() * TAU
	job.at = head.world.snap(zone.at + Vector3(cos(angle), 0.0, sin(angle)) * (maxf(zone.size.x, zone.size.z) * 0.5 + 4.0))
