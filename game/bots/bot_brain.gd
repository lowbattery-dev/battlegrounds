class_name BotBrain
extends RefCounted
## What a bot is doing and why. It thinks a few times a second to pick a mode, and every tick carries the
## mode out: where to walk, where to look, when to shoot, duck or throw.

## ON_JOB: doing what the director asked. HUNT: going after someone known. WATCH: holding an angle on
## where they were. FIGHT: in the open with them. COVER: from behind something. FLEE: from a grenade.
enum Mode { ON_JOB, HUNT, WATCH, FIGHT, COVER, FLEE }

## Seconds without sight or sound before someone stops being worth chasing.
const CHASE_FOR := 9.0
## Further than this from where the other side is thought to be, a bot runs.
const RUN_PAST := 30.0
## How near a noise or a team mate's word must be before it is worth going to.
const HEARD_CHASE := 13.0
## A slide's key is held this long, and there is no next one for a while.
const SLIDE_HELD := 0.6
const SLIDE_AGAIN := 4.0
## Further off the way it wants to go than this, in degrees, a walker turns before it steps.
const TURN_FIRST := 75.0
## A wall this close ahead is nothing to look at.
const WALL_NEAR := 2.5

var bot: Bot
var mode: Mode = Mode.ON_JOB
var target: BotContact
var fight: BotFight
var job: BotJob
var _job_step: int = 0
var _held: float = 0.0
var _watch_until: float = 0.0
## Cover to watch from, if there is some close by.
var _watch_spot := Vector3.INF
var _hunt_at := Vector3.ZERO
var _flee_from := Vector3.ZERO
var _scan: float = 0.0
var _think_gap: float = 0.1
var _heard_at: float = -100.0
var _breath_until: float = 0.0
var _slide_left: float = 0.0
var _wall_in: float = 0.0
## How far the eyes are turned aside from a wall, in degrees.
var _off_wall: float = 0.0


func _init(owner: Bot) -> void:
	bot = owner
	fight = BotFight.new(owner)


func reset() -> void:
	mode = Mode.ON_JOB
	target = null
	job = null
	_heard_at = -100.0
	_breath_until = 0.0
	_slide_left = 0.0
	_off_wall = 0.0
	fight.reset()


## The mover could not get there.
func gave_up() -> void:
	if mode == Mode.ON_JOB:
		job = null
	elif mode == Mode.HUNT:
		_watch(2.0)
	elif mode == Mode.COVER:
		fight.leave_cover()


# ---------------------------------------------------------------- a few times a second

func think(gap: float) -> void:
	_think_gap = gap
	var now := bot.world.time
	var best := bot.senses.pick(target.who if target else null)
	var danger := bot.grenade.danger()
	if danger == Vector3.INF and Streaks.current:
		danger = Streaks.current.danger_to(bot)
	if danger != Vector3.INF:
		_flee_from = danger
		mode = Mode.FLEE
		return
	if mode == Mode.FLEE:
		mode = Mode.ON_JOB
	if bot.grenade.throwing:
		return
	if best and best.ready(now):
		if best != target or mode != Mode.FIGHT and mode != Mode.COVER:
			_engage(best)
		bot.world.director(bot.team).report(bot, best)
		if mode == Mode.FIGHT and fight.should_back_off(best):
			mode = Mode.COVER
	elif mode == Mode.FIGHT:
		# The one they were fighting is gone for good: a breath before anything else.
		if target == null:
			fight.end()
			mode = Mode.ON_JOB
			_breath_until = now + bot.rng.randf_range(1.5, 3.5)
		else:
			_lost(best)
	elif mode == Mode.COVER:
		if target == null or not is_instance_valid(target.who) or target.who.down or target.age(now) > 6.0:
			_lost(best)
		elif best and best.ready(now):
			target = best
	elif best and best.age(now) < CHASE_FOR:
		_consider_clue(best, now)
	elif mode != Mode.ON_JOB and now > _watch_until:
		mode = Mode.ON_JOB
	if mode != Mode.FIGHT and target and bot.grenade.consider(target, gap):
		return
	if mode == Mode.FIGHT:
		bot.grenade.consider(target, gap)
	if mode != Mode.FIGHT and mode != Mode.COVER:
		_tidy_guns()


func _engage(seen: BotContact) -> void:
	var new_one := target == null or seen.who != target.who or mode != Mode.FIGHT and mode != Mode.COVER
	target = seen
	bot.aim_hand.acquire(BotSenses.point_of(seen.at, seen.level, 1))
	if new_one:
		fight.begin(seen)
	if mode == Mode.COVER and fight.has_cover():
		return
	mode = Mode.COVER if fight.wants_cover(seen) else Mode.FIGHT


## They have gone from sight.
func _lost(best: BotContact) -> void:
	var now := bot.world.time
	fight.end()
	if target and is_instance_valid(target.who) and not target.who.down and target.age(now) < CHASE_FOR:
		_consider_clue(target, now)
		return
	target = best
	mode = Mode.ON_JOB
	if best and best.age(now) < CHASE_FOR:
		_consider_clue(best, now)


## Someone heard, told of or lost from sight: go after them, or cover the angle.
func _consider_clue(seen: BotContact, now: float) -> void:
	# A noise takes as long to act on as a sight.
	if seen.known_at > _heard_at:
		if now - seen.known_at < bot.skill.reaction:
			return
		_heard_at = seen.known_at
	var fresh := target != seen or mode == Mode.ON_JOB
	target = seen
	var far := bot.global_position.distance_to(seen.at)
	var stays := bot.temper == BotPersona.Temper.SNIPER or bot.temper == BotPersona.Temper.HOLDER
	if seen.source != BotContact.Source.SEEN and seen.source != BotContact.Source.HURT and far > HEARD_CHASE:
		# Too far to go after on a noise or a word alone, or every shot would draw both sides to one spot.
		return
	if fresh and stays and far > 8.0:
		_watch(bot.rng.randf_range(3.0, 7.0))
	elif mode == Mode.WATCH and now < _watch_until:
		return
	elif mode != Mode.HUNT:
		# A careful one waits a moment first, to see whether they come back out.
		if fresh and seen.source == BotContact.Source.SEEN and bot.rng.randf() < 0.5 and bot.temper != BotPersona.Temper.RUSHER:
			_watch(bot.rng.randf_range(0.8, 2.0))
			return
		mode = Mode.HUNT
		_hunt_at = bot.world.snap(seen.at)
		if bot.temper == BotPersona.Temper.FLANKER and bot.rng.randf() < bot.skill.flank and far > 12.0:
			_hunt_at = bot.world.around(bot.global_position, _hunt_at, bot.rng)
	elif seen.at.distance_to(_hunt_at) > 4.0:
		_hunt_at = bot.world.snap(seen.at)


func _watch(seconds: float) -> void:
	mode = Mode.WATCH
	_watch_until = bot.world.time + seconds
	# Not out in the open, if there is anything to get behind.
	var spot: BattleMap.Cover = bot.world.pick_cover(bot, target.at, 6.0) if target else null
	_watch_spot = spot.at if spot else Vector3.INF


## Between fights: main gun back out, and topped up.
func _tidy_guns() -> void:
	var main: Weapon = bot.weapons[0]
	if bot.slot == 1 and main.data and (main.ammo > 0 or main.has_spare()):
		bot.tap(&"weapon_1")
		return
	var gun := bot.weapon
	if gun.ammo < gun.data.magazine * 0.55 and gun.has_spare() and gun.state == Weapon.State.READY:
		bot.tap(&"reload")


# ---------------------------------------------------------------- 60 times a second

func act(delta: float) -> void:
	bot.wish = Vector3.ZERO
	bot.urgent = false
	if bot.grenade.throwing:
		bot.mover.stop()
		bot.grenade.tick(delta)
		bot.urgent = true
		return
	if mode == Mode.ON_JOB and Streaks.current and Streaks.current.shoot_up(bot):
		return
	match mode:
		Mode.ON_JOB: _act_job(delta)
		Mode.HUNT: _act_hunt(delta)
		Mode.WATCH: _act_watch(delta)
		Mode.FIGHT: fight.act_open(delta, target)
		Mode.COVER: fight.act_cover(delta, target)
		Mode.FLEE: _act_flee(delta)


func _act_job(delta: float) -> void:
	# Just after a fight: stand, load and look about.
	if bot.world.time < _breath_until:
		bot.mover.stop()
		_look_about(delta, bot.world.director(bot.team).threat_point() + Vector3.UP * 1.4, 50.0)
		return
	var director := bot.world.director(bot.team)
	if job == null or director.stale(job):
		job = director.job(bot)
		_job_step = 0
		_held = 0.0
	if _job_step == 0 and (job.via == Vector3.INF or bot.global_position.distance_to(job.via) < 2.5):
		_job_step = 1
	var goal := job.via if _job_step == 0 else job.at
	if _job_step < 2:
		bot.mover.go_to(goal)
		if bot.mover.arrived(1.0) or not bot.mover.moving:
			_job_step += 1
		_travel(delta, goal)
		return
	# There. Hold it, watching the way they should come.
	bot.mover.stop()
	_held += delta
	if _held >= job.hold:
		job = null
		return
	if job.duck and _sees_over(job.face):
		bot.hold_button(&"crouch", true)
	if job.goal and (job.goal.kind == &"plant" or job.goal.kind == &"defuse"):
		bot.hold_button(&"interact", true)
	_look_about(delta, job.face, job.sweep)


## Walk or run the path, eyes where trouble is likely.
func _travel(delta: float, goal: Vector3) -> void:
	bot.wish = bot.mover.direction(delta)
	var now := bot.world.time
	var threat := bot.world.director(bot.team).threat_point()
	var to_goal := bot.global_position.distance_to(goal)
	var quiet := target == null or target.age(now) > 4.0 or bot.global_position.distance_to(target.at) > 30.0
	var careful := threat != Vector3.INF and bot.global_position.distance_to(threat) < 20.0 and bot.temper != BotPersona.Temper.RUSHER
	var reloading := bot.weapon.state == Weapon.State.RELOADING
	var far_off := threat == Vector3.INF or bot.global_position.distance_to(threat) > RUN_PAST or bot.temper == BotPersona.Temper.RUSHER
	var run := quiet and far_off and not careful and not reloading and to_goal > 5.0 and bot.wish != Vector3.ZERO and not bot.mover.jump
	var look_at := bot.mover.ahead(5.0) + Vector3.UP * 1.45
	if not run:
		if bot.mover.ahead(3.0).distance_to(bot.global_position) < 1.0:
			look_at = bot.global_position + bot.wish * 3.0 + Vector3.UP * 1.45
		# Aim where someone is expected, when that is not behind them.
		var corner: Vector3 = target.at + Vector3.UP * 1.3 if target and target.age(now) < CHASE_FOR else threat + Vector3.UP * 1.3
		if threat != Vector3.INF or target:
			var off := (corner - bot.global_position).normalized().dot(bot.wish)
			if off > 0.2 and bot.global_position.distance_to(corner) < 30.0:
				look_at = corner
	_scan += delta
	var to := bot.aim_hand.angles_to(look_at)
	if not bot.mover.jump and not run:
		# The head sweeps as they go.
		to.x += sin(_scan * 1.7 + bot.phase) * 24.0 + sin(_scan * 0.63) * 12.0
		to.y = clampf(to.y, -20.0, 20.0)
	bot.aim_hand.look_way(to.x, to.y)
	bot.hold_button(&"sprint", run)
	_slide_round(delta, run)
	if bot.mover.jump:
		bot.tap(&"jump")
	else:
		_turn_first()


## Nobody walks backwards to somewhere: the body comes round first, and the feet follow.
func _turn_first() -> void:
	if bot.wish == Vector3.ZERO:
		return
	var facing := -Basis(Vector3.UP, deg_to_rad(bot.yaw)).z
	var off := rad_to_deg(facing.angle_to(Vector3(bot.wish.x, 0.0, bot.wish.z)))
	if off <= TURN_FIRST:
		return
	bot.urgent = true
	bot.mover.turning()
	bot.hold_button(&"sprint", false)
	bot.wish *= clampf(1.0 - (off - TURN_FIRST) / 45.0, 0.1, 1.0)


## Turn towards a heading, but not into a wall right in front: then to the nearest open way.
func _look_open(delta: float, yaw: float, pitch: float) -> void:
	_wall_in -= delta
	if _wall_in <= 0.0:
		_wall_in = 0.3
		if _open(yaw):
			_off_wall = 0.0
		elif _off_wall == 0.0 or not _open(yaw + _off_wall):
			var side := 1.0 if bot.rng.randf() < 0.5 else -1.0
			for turn: float in [50.0, -50.0, 100.0, -100.0, 150.0, -150.0]:
				_off_wall = turn * side
				if _open(yaw + _off_wall):
					break
	bot.aim_hand.look_way(yaw + _off_wall, pitch)


## Would it still see that way from down on one knee? Waiting with one's nose against a crate is no watch.
func _sees_over(point: Vector3) -> bool:
	var eye := bot.global_position + Vector3.UP * 1.05
	return bot.world.clear(eye, eye + (point - eye).limit_length(WALL_NEAR))


func _open(yaw: float) -> bool:
	# From standing height: what one can stand up and look over is no wall.
	var eye := bot.global_position + Vector3.UP * 1.5
	return bot.world.clear(eye, eye - Basis(Vector3.UP, deg_to_rad(yaw)).z * WALL_NEAR)


## Now and then a good one comes round a corner on a slide.
func _slide_round(delta: float, running: bool) -> void:
	_slide_left -= delta
	if bot.can_slide and running and _slide_left <= -SLIDE_AGAIN and bot.skill.grade > 1.5 and bot.sprinting \
			and bot.mover.turns_within(3.5) and bot.rng.randf() < delta * (bot.skill.grade - 1.5) * 2.0:
		_slide_left = SLIDE_HELD
	if _slide_left > 0.0:
		bot.hold_button(&"crouch", true)


func _look_about(delta: float, towards: Vector3, wide: float) -> void:
	_scan += delta
	var to := bot.aim_hand.angles_to(towards)
	var swing := sin(_scan * 0.9 + bot.phase) * wide + sin(_scan * 2.3) * wide * 0.15
	_look_open(delta, to.x + swing, clampf(to.y, -15.0, 15.0))


func _act_hunt(delta: float) -> void:
	var now := bot.world.time
	if target == null or target.age(now) > CHASE_FOR + 4.0:
		mode = Mode.ON_JOB
		return
	bot.mover.go_to(_hunt_at)
	bot.wish = bot.mover.direction(delta)
	var far := bot.global_position.distance_to(target.at)
	if bot.mover.arrived(2.0) or not bot.mover.moving:
		# Nobody here any more.
		bot.senses.contacts.erase(target.who)
		target = null
		_watch(1.0)
		return
	var close := far < 18.0
	var run := not close and target.age(now) > 1.0 and bot.weapon.state != Weapon.State.RELOADING
	var look_at := target.at + Vector3.UP * 1.3 if close else bot.mover.ahead(6.0) + Vector3.UP * 1.45
	bot.aim_hand.look_at(look_at)
	bot.urgent = close
	bot.hold_button(&"sprint", run and not bot.mover.jump)
	if not close and not bot.mover.jump:
		_turn_first()
	if close and far < 14.0:
		bot.hold_button(&"aim", bot.trigger.wants_sights(far) and target.age(now) < 4.0)
	if bot.mover.jump:
		bot.tap(&"jump")


func _act_watch(delta: float) -> void:
	if target == null or bot.world.time > _watch_until:
		mode = Mode.ON_JOB
		return
	if _watch_spot != Vector3.INF and bot.global_position.distance_to(_watch_spot) > 0.6:
		bot.mover.go_to(_watch_spot)
		bot.wish = bot.mover.direction(delta)
	else:
		bot.mover.stop()
	var to := bot.aim_hand.angles_to(target.at + Vector3.UP * 1.25)
	_scan += delta
	_look_open(delta, to.x + sin(_scan * 1.3 + bot.phase) * 5.0, to.y)
	var far := bot.global_position.distance_to(target.at)
	bot.hold_button(&"aim", bot.trigger.wants_sights(far))
	# Down on one knee to wait.
	bot.hold_button(&"crouch", bot.skill.cover > 0.4 and bot.wish == Vector3.ZERO and _sees_over(target.at))


func _act_flee(delta: float) -> void:
	var away := bot.global_position - _flee_from
	away.y = 0.0
	away = away.normalized() if away.length() > 0.1 else Vector3.FORWARD
	var spot := bot.global_position + away * 8.0
	if not bot.mover.moving or bot.mover.goal.distance_to(_flee_from) < 7.0:
		bot.mover.go_to(bot.world.snap(spot))
	bot.wish = bot.mover.direction(delta)
	if bot.wish == Vector3.ZERO:
		bot.wish = away
	bot.aim_hand.look_at(bot.global_position + bot.wish * 4.0 + Vector3.UP * 1.4)
	bot.urgent = true
	bot.hold_button(&"sprint", true)
