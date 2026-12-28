class_name BotFight
extends RefCounted
## A fight with someone in sight: shooting, footwork, the knife and the pistol, and working from cover
## (duck, reload and heal, peek, shoot, move on).

const PATIENCE_HURT := 2
## Hit down to this in the open, they think of getting behind something.
const BACK_OFF_UNDER := 70.0

var bot: Bot
var cover: BattleMap.Cover
## Stepping out from the cover now, rather than behind it.
var peeking: bool = false
var _head: bool = false
var _phase_left: float = 0.0
var _peeks: int = 0
var _hurts: int = 0
var _tried_back: bool = false
## How long they have been in plain view of the other while meant to be hidden.
var _exposed: float = 0.0
var _health_was: float = 100.0
var _strafe: float = 0.0
var _strafe_left: float = 0.0
var _edge_in: float = 0.0
var _forward: float = 0.0
var _duck: bool = false
var _lie: bool = false


func _init(owner: Bot) -> void:
	bot = owner


func reset() -> void:
	leave_cover()
	_lie = false
	_duck = false
	_strafe_left = 0.0


## A new opponent.
func begin(seen: BotContact) -> void:
	_head = bot.rng.randf() < bot.skill.head
	_strafe_left = bot.rng.randf_range(0.1, 0.4)
	_strafe = 0.0
	_forward = 0.0
	_duck = false
	_tried_back = false
	if cover == null or not _guards(cover, seen.at):
		leave_cover()


func end() -> void:
	leave_cover()
	_duck = false


func has_cover() -> bool:
	return cover != null


func leave_cover() -> void:
	if cover:
		bot.world.release(cover, bot)
	cover = null
	peeking = false


## Get behind something, or stand and fight? Hurt, empty and careful bots look for cover.
func wants_cover(seen: BotContact) -> bool:
	var far := bot.global_position.distance_to(seen.at)
	if far < 7.0:
		return false
	var need := bot.health.current < 55.0 or bot.weapon.ammo < bot.weapon.data.magazine * 0.25
	var keen := bot.skill.cover * (0.35 if bot.temper == BotPersona.Temper.RUSHER else 0.85)
	if not need and bot.rng.randf() > keen:
		return false
	var reach := 6.0 if bot.temper == BotPersona.Temper.RUSHER else 10.0
	return _take_cover(seen.at, reach + (5.0 if need else 0.0), null)


## Badly hurt in the open: once a fight, the careful ones make for cover.
func should_back_off(seen: BotContact) -> bool:
	if _tried_back or bot.health.current > BACK_OFF_UNDER:
		return false
	_tried_back = true
	return bot.rng.randf() < bot.skill.cover and _take_cover(seen.at, 10.0, null)


func _take_cover(threat: Vector3, reach: float, not_this: BattleMap.Cover) -> bool:
	var found := bot.world.pick_cover(bot, threat, reach, not_this)
	if found == null:
		return false
	leave_cover()
	cover = found
	bot.world.claim(found, bot)
	peeking = false
	_peeks = 0
	_hurts = 0
	_phase_left = 0.3
	_health_was = bot.health.current
	return true


func _guards(spot: BattleMap.Cover, threat: Vector3) -> bool:
	var to := threat - spot.at
	to.y = 0.0
	return spot.faces.dot(to.normalized()) > 0.4


# ---------------------------------------------------------------- every tick

## A whole drum or gas bottle close beside them, far enough from oneself and in plain view, or INF.
func _drum_beside(who: Fighter) -> Vector3:
	if bot.skill.grade < 1.5:
		return Vector3.INF
	var drum := Hazards.target_near(bot.get_tree(), who.global_position + Vector3.UP * 0.5, 3.2)
	if drum == Vector3.INF or drum.distance_to(bot.global_position) < 7.5:
		return Vector3.INF
	# Short of its own steel, which would otherwise hide it.
	return drum if bot.world.clear(bot.eyes(), drum.move_toward(bot.eyes(), 0.45)) else Vector3.INF

## Aim and shoot at whoever is in sight. True while they are.
func _shoot(delta: float, seen: BotContact) -> bool:
	if seen == null or not is_instance_valid(seen.who) or seen.who.down:
		return false
	bot.urgent = true
	var now := bot.world.time
	if seen.visible:
		# Seen every moment, not just when they last thought about it.
		var who := seen.who
		var point := BotSenses.point_of(who.global_position, who.level, _point(seen.points))
		var moving := who.velocity
		# The skilled shoot the drum beside a man rather than the man.
		var drum := _drum_beside(who)
		if drum != Vector3.INF:
			point = drum
			moving = Vector3.ZERO
		var far := bot.eyes().distance_to(point)
		bot.aim_hand.track(point, moving, delta)
		if now >= seen.react_at and seen.noticed:
			if not _knife(far, point):
				_arm(far)
				bot.hold_button(&"aim", bot.trigger.wants_sights(far) and bot.weapon.state == Weapon.State.READY)
				bot.trigger.tick(delta, point, far)
		return true
	# Just gone: the sights stay on the spot.
	var spot := BotSenses.point_of(seen.at, seen.level, 1)
	bot.aim_hand.look_at(spot)
	var gap := now - seen.seen_at
	var far_gone := bot.eyes().distance_to(spot)
	bot.hold_button(&"aim", gap < 2.0 and bot.trigger.wants_sights(far_gone))
	if gap < 0.25 and bot.weapon.data.fire_mode == WeaponData.FireMode.AUTO and bot.weapon.ammo > 4 and bot.weapon.state == Weapon.State.READY:
		bot.hold_button(&"fire", bot.state.shots > 0 and bot.was_pressed(&"fire"))
	return false


## The part to shoot at: the head if that is the plan, otherwise the biggest thing showing.
func _point(shows: int) -> int:
	if _head and shows & 1:
		return 0
	for point: int in [1, 2, 0, 3]:
		if shows & (1 << point):
			return point
	return 1


func _knife(far: float, point: Vector3) -> bool:
	if far > 2.2 or bot.weapon.data.group == WeaponData.Group.SHOTGUN and bot.weapon.ammo > 0:
		return false
	if bot.aim_hand.off_by(point) < 25.0 and bot.melee_time < 0.0:
		bot.tap(&"melee")
	return true


## Dry in a fight: the pistol is quicker than a reload, if they are close.
func _arm(far: float) -> void:
	if bot.weapon.ammo > 0:
		return
	var other: Weapon = bot.weapons[1 - bot.slot]
	if cover and far > 12.0 and bot.global_position.distance_to(cover.at) < 8.0:
		# Down behind it, and load there.
		_duck_back()
		return
	if other.data and other.ammo > 0 and (far < 20.0 or not bot.weapon.has_spare()):
		bot.tap(&"weapon_2" if bot.slot == 0 else &"weapon_1")
	elif bot.weapon.has_spare():
		# Get behind something to load, if anything is near.
		if cover == null and far > 12.0 and _take_cover(bot.brain.target.at, 12.0, null):
			bot.brain.mode = BotBrain.Mode.COVER
			return
		bot.tap(&"reload")


## In the open: keep moving, never the same way for long.
func act_open(delta: float, seen: BotContact) -> void:
	bot.mover.stop()
	if not _shoot(delta, seen):
		return
	var to := seen.who.global_position - bot.global_position
	to.y = 0.0
	var far := to.length()
	var ahead := to / maxf(far, 0.01)
	_strafe_left -= delta
	if _strafe_left <= 0.0:
		_change_step(far, ahead)
	var side := ahead.cross(Vector3.UP)
	var wish := side * _strafe + ahead * _forward
	_edge_in -= delta
	if _edge_in <= 0.0 and wish != Vector3.ZERO and not bot.world.walkable(bot.global_position + wish.normalized() * 0.7):
		_strafe = -_strafe
		wish = side * _strafe
		if not bot.world.walkable(bot.global_position + wish.normalized() * 0.7):
			_strafe = 0.0
			wish = Vector3.ZERO
	if _edge_in <= 0.0:
		_edge_in = 0.1
	bot.wish = wish.limit_length(1.0)
	bot.hold_button(&"crouch", _duck)
	if _lie != (bot.level > 1.5 or bot.prone > 0.1):
		bot.tap(&"prone")


func _change_step(far: float, ahead: Vector3) -> void:
	_strafe_left = bot.rng.randf_range(0.3, 0.95)
	# Further off, a good shot steadies more and dances less.
	var moves := bot.rng.randf() < bot.skill.strafe * (0.55 if far > 15.0 else 1.0)
	_strafe = (-signf(_strafe) if _strafe != 0.0 else (1.0 if bot.rng.randf() < 0.5 else -1.0)) if moves else 0.0
	_forward = 0.0
	match bot.temper:
		BotPersona.Temper.RUSHER:
			_forward = 0.8 if far > 7.0 else 0.0
		BotPersona.Temper.FLANKER:
			_forward = 0.4 if far > 18.0 else 0.0
	if far < 4.0:
		_forward = -0.6
	if bot.weapon.data.group == WeaponData.Group.SHOTGUN and far > 8.0:
		_forward = 0.9
	var still := bot.temper == BotPersona.Temper.SNIPER
	if still and far > 15.0:
		_strafe = 0.0
	_duck = bot.rng.randf() < bot.skill.strafe * (0.6 if still else 0.22) and far > 8.0
	if not _lie and far > 22.0 and bot.rng.randf() < bot.skill.prone * 0.25 and bot.world.clear(bot.global_position + Vector3.UP * 0.4, bot.global_position + ahead * far + Vector3.UP):
		_lie = true
		_strafe_left = bot.rng.randf_range(1.5, 3.0)
	elif _lie and (far < 18.0 or bot.health.current < 60.0):
		_lie = false
	if _lie:
		_strafe = 0.0
		_forward = 0.0
		_duck = false


## From behind something.
func act_cover(delta: float, seen: BotContact) -> void:
	if cover == null:
		act_open(delta, seen)
		if bot.health.current < 50.0 and seen and bot.rng.randf() < delta * bot.skill.cover * 2.0:
			_take_cover(seen.at, 14.0, null)
		return
	if _lie:
		_lie = false
		bot.tap(&"prone")
	var shooting := _shoot(delta, seen)
	_count_hurts()
	var spot := cover.peek if peeking and not cover.low else cover.at
	var off := spot - bot.global_position
	var there := Vector2(off.x, off.z).length() < 0.5
	if there:
		bot.mover.stop()
	else:
		bot.mover.go_to(spot)
		bot.wish = bot.mover.direction(delta)
		# On the way there the walking can find that this place cannot be reached, and let go of it.
		if cover == null:
			return
		if bot.mover.jump:
			bot.tap(&"jump")
		if not shooting and bot.global_position.distance_to(cover.at) > 4.0:
			bot.aim_hand.look_at(bot.mover.ahead(5.0) + Vector3.UP * 1.4)
			bot.hold_button(&"sprint", true)
			return
	var hiding := not peeking
	if not shooting and seen:
		# Behind something tall one watches the edge one will come round, not the wall.
		if there and hiding and not cover.low and cover.peek.distance_to(cover.at) > 0.3:
			bot.aim_hand.look_at(cover.peek + (seen.at - cover.peek).limit_length(3.0) + Vector3.UP * 1.4)
		else:
			bot.aim_hand.look_at(seen.at + Vector3.UP * 1.3)
	# Low cover is ducked behind; the run to it is made upright.
	if cover.low and hiding and bot.global_position.distance_to(cover.at) < 1.6:
		bot.hold_button(&"crouch", true)
		bot.sprinting = false
	if there and hiding:
		_exposed = _exposed + delta if seen and seen.visible else 0.0
		if _exposed > 0.4 and (not cover.low or bot.crouch > 0.9):
			# This hides nothing from where they are now.
			_exposed = 0.0
			_take_cover(seen.at, 10.0, cover)
			return
		_reload_and_wait(delta, seen)
	elif peeking:
		_phase_left -= delta
		if _phase_left <= 0.0 or bot.weapon.ammo == 0 and (seen == null or bot.global_position.distance_to(seen.at) > 14.0):
			_duck_back()
	elif not there:
		_phase_left = maxf(_phase_left, 0.3)


func _reload_and_wait(delta: float, seen: BotContact) -> void:
	var gun := bot.weapon
	if gun.ammo < gun.data.magazine * 0.75 and gun.has_spare() and gun.state == Weapon.State.READY:
		bot.tap(&"reload")
	_phase_left -= delta
	var healing := bot.health.current < 70.0 and bot.skill.cover > 0.3
	if _phase_left > 0.0 or healing or gun.state == Weapon.State.RELOADING:
		return
	_peeks += 1
	if _peeks > 3 or _hurts >= PATIENCE_HURT or seen and not _guards(cover, seen.at):
		# Seen too often here: somewhere else.
		if not (seen and _take_cover(seen.at, 12.0, cover)):
			leave_cover()
		return
	peeking = true
	_phase_left = bot.rng.randf_range(1.0, 2.4)


func _duck_back() -> void:
	peeking = false
	_phase_left = bot.rng.randf_range(0.45, 1.3)


func _count_hurts() -> void:
	if bot.health.current < _health_was - 1.0:
		_hurts += 1
		if peeking and bot.health.current < 55.0 + bot.skill.cover * 25.0:
			_duck_back()
	_health_was = bot.health.current
