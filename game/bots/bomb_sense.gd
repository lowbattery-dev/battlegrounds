extends RefCounted
## How a bot plays Bomb. Attackers agree on a site: one carries, others go ahead and beside, one goes the
## long way, one watches the other side; once it is armed they keep watch from a little way off. Defenders
## split over the sites, move when the other side shows itself, and come back to defuse, one working while
## the rest cover.

const Head := preload("res://bots/goal_brain.gd")

## A sighting this near a site, this recent, draws the other defenders over.
const DRAWN_WITHIN := 13.0
const WALK := 4.2
## The attackers stop being careful with this little left.
const HURRY := 40.0

var mode: BombMode
## The defender who will defuse, and each bot's place in the team, dealt once a round.
var defuser: Bot
var _rank := {}
var _round := -1
## The site the defenders were last drawn to, or -1.
var _drawn := -1
## One smoke or flash goes in ahead of the charge each round.
var _screened := false


func _init(of: BombMode) -> void:
	mode = of


func _rank_of(head: TeamDirector, bot: Bot) -> int:
	if mode.round_number != _round:
		_round = mode.round_number
		_rank.clear()
		_drawn = -1
		_screened = false
		defuser = null
	if not _rank.has(bot):
		_rank[bot] = head.members().find(bot)
	return _rank[bot]


func plan(head: TeamDirector, bot: Bot, job: BotJob) -> bool:
	var rank := _rank_of(head, bot)
	if head.goals.size() < 2:
		return false
	job.goal = head.goals[0]
	job.face = head.threat_point() + Vector3.UP * 1.3
	if head.team == mode.attackers:
		_attack(head, bot, job, rank)
	else:
		_defend(head, bot, job, rank)
	return true


# ---------------------------------------------------------------- attacking

func _attack(head: TeamDirector, bot: Bot, job: BotJob, rank: int) -> void:
	var charge := mode.charge
	if mode.round_state == BombMode.Round.PLANTED:
		_guard(head, bot, job, charge.position, 5.0, 14.0)
		return
	var site := mode.map.sites[mode.target_site]
	if charge.state == BombMode.Charge.State.DROPPED:
		if bot == _nearest(head, charge.position):
			job.kind = BotJob.Kind.ATTACK
			job.at = head.world.snap(charge.position)
			job.hold = 0.5
		else:
			_guard(head, bot, job, charge.position, 2.0, 10.0)
		return
	if charge.carrier == bot:
		job.goal = head.goals[1]
		job.kind = BotJob.Kind.ATTACK
		job.at = plant_spot(head, site)
		job.hold = 9.0
		if rank % 2 == 1:
			_go_round(head, bot, job, site.at, 1.0)
		return
	job.kind = BotJob.Kind.ATTACK
	job.hold = bot.rng.randf_range(2.0, 6.0)
	if mode.time_left() < HURRY:
		job.at = _beside_it(head, bot, site.at, 2.0, 5.0)
		return
	match rank % 5:
		3:
			# The long way round.
			job.kind = BotJob.Kind.FLANK
			job.at = _beside_it(head, bot, site.at, 3.0, 8.0)
			_go_round(head, bot, job, site.at, -1.0)
		4:
			var other := mode.map.sites[(mode.target_site + 1) % mode.map.sites.size()]
			_guard(head, bot, job, other.at, 9.0, 20.0)
			job.hold = bot.rng.randf_range(8.0, 15.0)
		_:
			# Ahead of the carrier and beside him.
			var spot := head.world.pick_cover(bot, head.world.ground_of(mode.end_of(mode.defenders())), 9.0, null, site.at)
			job.at = spot.at if spot else _beside_it(head, bot, site.at, 3.0, 7.0)
			job.duck = spot != null and spot.low


## Behind cover inside the site if there is some, else its middle.
func plant_spot(head: TeamDirector, site: BattleMap.Area) -> Vector3:
	var threat := head.world.ground_of(mode.end_of(mode.defenders()))
	for cover in mode.map.covers:
		var off := cover.at - site.at
		if absf(off.x) < site.size.x * 0.4 and absf(off.z) < site.size.z * 0.4 and absf(off.y) < 1.0 \
				and cover.faces.dot((threat - cover.at).normalized()) > 0.5:
			return cover.at
	return head.world.snap(site.at)


# ---------------------------------------------------------------- defending

func _defend(head: TeamDirector, bot: Bot, job: BotJob, rank: int) -> void:
	var charge := mode.charge
	if mode.round_state == BombMode.Round.PLANTED:
		if bot == _pick_defuser(head):
			job.goal = head.goals[1]
			job.kind = BotJob.Kind.ATTACK
			job.at = _defuse_spot(head, charge.position)
			job.hold = 9.0
		else:
			_guard(head, bot, job, charge.position, 4.0, 13.0)
			job.hold = bot.rng.randf_range(2.0, 5.0)
		return
	var sites := mode.map.sites
	var post := rank % sites.size()
	# The first at each site stays; the rest go where the other side has shown itself.
	if _drawn >= 0 and rank >= sites.size() and bot.skill.teamwork > 0.2:
		post = _drawn
	var area := sites[post]
	var from := head.world.ground_of(mode.end_of(mode.attackers))
	job.kind = BotJob.Kind.HOLD
	job.hold = bot.rng.randf_range(6.0, 14.0)
	if charge.state == BombMode.Charge.State.DROPPED and rank % 2 == 0 and head.world.clear(bot.eyes(), charge.position + Vector3.UP * 0.3):
		_guard(head, bot, job, charge.position, 5.0, 14.0)
		return
	# In the middle, one who goes looking early.
	if rank == 4:
		job.kind = BotJob.Kind.ATTACK
		job.at = _beside_it(head, bot, sites[0].at.lerp(sites[sites.size() - 1].at, 0.5).lerp(from, 0.35), 0.0, 6.0)
		job.face = from + Vector3.UP * 1.3
		return
	var spot := head.world.pick_cover(bot, from, 11.0, null, area.at)
	if spot:
		job.at = spot.at
		job.duck = spot.low
	else:
		job.at = _beside_it(head, bot, area.at, 2.0, 8.0)
	job.face = job.at + (from - job.at).normalized() * 12.0 + Vector3.UP * 1.3


## The nearest defender to the charge, kept until they fall.
func _pick_defuser(head: TeamDirector) -> Bot:
	if not is_instance_valid(defuser) or defuser.down:
		defuser = _nearest(head, mode.charge.position)
	return defuser


func _defuse_spot(head: TeamDirector, at: Vector3) -> Vector3:
	return head.world.snap(at + Vector3(0.55, 0.0, 0.3))


# ---------------------------------------------------------------- both

## Watch over a place from cover a little way off, never on top of it.
func _guard(head: TeamDirector, bot: Bot, job: BotJob, at: Vector3, near: float, far: float) -> void:
	job.kind = BotJob.Kind.HOLD
	job.hold = bot.rng.randf_range(4.0, 10.0)
	job.face = at + Vector3.UP * 0.6
	for attempt in 2:
		var spot := head.world.lookout(bot, at, false) if attempt == 0 else head.world.pick_cover(bot, at, far, null, at)
		if spot and spot.at.distance_to(at) >= near and spot.at.distance_to(at) <= far + 4.0:
			job.at = spot.at
			job.duck = spot.low
			return
	job.at = _beside_it(head, bot, at, near, far)


func _beside_it(head: TeamDirector, bot: Bot, at: Vector3, near: float, far: float) -> Vector3:
	var angle := bot.rng.randf() * TAU
	return head.world.snap(at + Vector3(cos(angle), 0.0, sin(angle)) * bot.rng.randf_range(near, far))


## A way round to one side, when there is time and distance for it.
func _go_round(head: TeamDirector, bot: Bot, job: BotJob, at: Vector3, side: float) -> void:
	var line := at - bot.global_position
	if line.length() < 18.0 or mode.time_left() < 70.0:
		return
	var across := line.cross(Vector3.UP).normalized()
	var via := head.world.snap(bot.global_position + line * 0.55 + across * side * bot.rng.randf_range(7.0, 12.0))
	if via.distance_to(job.at) > 5.0:
		job.via = via


func _nearest(head: TeamDirector, at: Vector3) -> Bot:
	var best: Bot = null
	var near := INF
	for bot in head.members():
		var far := bot.global_position.distance_to(at)
		if far < near:
			near = far
			best = bot
	return best


# ---------------------------------------------------------------- a few times a second

## Keep those with work to do at it, and notice where the other side has shown up.
func steer(head: TeamDirector) -> void:
	var charge := mode.charge
	if head.team == mode.defenders():
		_listen(head)
	elif mode.round_state == BombMode.Round.LIVE:
		_follow(head)
		_screen(head)
	for bot in head.members():
		var brain := bot.brain as Head
		if brain == null:
			continue
		var push := Vector3.INF
		var all_out := false
		if head.team == mode.attackers and mode.round_state == BombMode.Round.LIVE:
			if charge.carrier == bot:
				push = plant_spot(head, mode.map.sites[mode.target_site])
				all_out = mode.time_left() < 25.0
				# Already in the other site with nobody about: plant there.
				for i in mode.map.sites.size():
					if i != mode.target_site and mode.map.sites[i].holds(bot.global_position) and brain.target == null:
						mode.target_site = i
						head.set_goals(head.goals)
			elif charge.state == BombMode.Charge.State.DROPPED and bot == _nearest(head, charge.position):
				push = charge.position
		elif head.team == mode.defenders() and mode.round_state == BombMode.Round.PLANTED:
			if bot == _pick_defuser(head):
				push = _defuse_spot(head, charge.position)
				var needed := bot.global_position.distance_to(charge.position) / WALK + BombMode.DEFUSE_SECONDS
				all_out = mode.fuse_left < needed + 6.0
			elif bot.global_position.distance_to(charge.position) > 16.0:
				push = charge.position
		brain.push = push
		# Nearly done, or no time left to stop: finish the job under fire.
		brain.all_out = all_out or bot.using != null and bot.using.progress > 0.6 and bot.skill.grade > 1.0


## When you carry it, your team goes where you are going.
func _follow(head: TeamDirector) -> void:
	var carrier := mode.charge.carrier
	if carrier != mode.player:
		return
	var wanted := mode.map.sites[mode.target_site].at.distance_to(carrier.global_position)
	for i in mode.map.sites.size():
		if mode.map.sites[i].at.distance_to(carrier.global_position) < wanted - 9.0:
			mode.target_site = i
			head.set_goals(head.goals)
			return


## Somebody near the site with a smoke or a flash throws it in before the carrier gets there.
func _screen(head: TeamDirector) -> void:
	if _screened:
		return
	var site := mode.map.sites[mode.target_site]
	for bot in head.members():
		var far := bot.global_position.distance_to(site.at)
		if bot != mode.charge.carrier and bot.skill.grade >= 1.0 and far > 7.0 and far < 19.0 and bot.gear.tacticals > 0 \
				and bot.kit.tactical in [&"smoke", &"flash"] and bot.gear.bot_hands and bot.gear.bot_hands.throw_at(site.at + Vector3.UP * 0.3):
			_screened = true
			return


## Enemies seen near one site draw the spare defenders to it.
func _listen(head: TeamDirector) -> void:
	if mode.round_state != BombMode.Round.LIVE or head._threat == Vector3.INF or head.world.time > head._threat_until:
		return
	for i in mode.map.sites.size():
		if i != _drawn and head._threat.distance_to(mode.map.sites[i].at) < DRAWN_WITHIN:
			_drawn = i
			head.set_goals(head.goals)
			return
