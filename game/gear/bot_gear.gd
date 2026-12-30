class_name BotGear
extends RefCounted
## How a bot uses its equipment and answers yours: flash before a doorway, smoke before a push, a mine by
## its post, charges set off under your feet, gadgets shot out, a friend helped up, and what being blinded,
## stunned or gassed does to it. It works the same controls as the player, after the brain has decided.
## The better the bot, the more often and the better.

const THINK := 0.35
const SHORT := 0.34

var bot: Bot
var _think_in: float = 0.0
var _throw := {}
var _place := {}
var _next_throw: float = 6.0
var _next_place: float = 4.0
var _rolled: bool = false
var _noticed := {}
var _shoot_at: Gadget
var _away := Vector2.INF
var _away_left: float = 0.0
var _wild_left: float = 0.0
var _wild := Vector2.ZERO
var _was := Vector2.ZERO


func _init(owner: Bot) -> void:
	bot = owner


## What a bot brings to a match, by how good it is.
func _roll_kit() -> void:
	_rolled = true
	var kit := bot.kit
	if not bot.get_parent() is Match or kit.tactical != &"" or kit.gadget != &"" or kit.perks.any(func(perk: StringName) -> bool: return perk != &""):
		return
	var rng := bot.rng
	var grade := bot.skill.grade
	kit = kit.copy()
	var roll := rng.randf()
	kit.lethal = &"frag" if roll < 0.62 or grade < 0.8 else (&"sticky" if roll < 0.9 else &"axe")
	if rng.randf() < 0.4 + grade * 0.2:
		kit.tactical = Gear.TACTICAL[rng.randi() % Gear.TACTICAL.size()]
	if rng.randf() < grade * 0.3:
		kit.gadget = Gear.GADGETS.keys()[rng.randi() % Gear.GADGETS.size()]
	if rng.randf() < grade * 0.4:
		for i in 3:
			var group: Array = Gear.PERK_GROUPS[i].filter(func(perk: StringName) -> bool: return perk not in Gear.WAITING)
			kit.perks[i] = group[rng.randi() % group.size()]
	bot.kit = kit
	bot.gear.refill()
	for i in 2:
		bot.give(i, bot.weapons[i].data)


func tick(delta: float) -> void:
	if not _rolled:
		_roll_kit()
	if bot.frozen or bot.world == null:
		return
	var effects := bot.gear.effects
	if effects.blind() > 0.25:
		_blinded(delta)
		return
	if effects.daze() > 0.0:
		_dazed()
	_was = Vector2(bot.yaw, bot.pitch)
	if bot.gear.last_stand:
		return
	_think_in -= delta
	if _think_in <= 0.0:
		_think_in = THINK * bot.rng.randf_range(0.8, 1.2)
		_think()
	if not _throw.is_empty():
		_do_throw(delta)
	elif not _place.is_empty():
		_do_place(delta)
	elif is_instance_valid(_shoot_at):
		_do_shoot(delta)
	_answer(delta)


## Turn the whole hand, at this bot's own pace. True once there.
func _turn(to: Vector2, delta: float) -> bool:
	var step := deg_to_rad(bot.skill.turn_speed * 0.8 * delta)
	var hand := bot.aim_hand
	hand.yaw = rad_to_deg(rotate_toward(deg_to_rad(hand.yaw), deg_to_rad(to.x), step))
	hand.pitch = rad_to_deg(rotate_toward(deg_to_rad(hand.pitch), deg_to_rad(to.y), step))
	bot.yaw = hand.yaw
	bot.pitch = hand.pitch
	return absf(wrapf(hand.yaw - to.x, -180.0, 180.0)) < 4.0 and absf(hand.pitch - to.y) < 4.0


func _quiet_trigger() -> void:
	for button: StringName in [&"fire", &"aim", &"sprint"]:
		bot.hold_button(button, false)


# ---------------------------------------------------------------- what to do next

func _think() -> void:
	if not _throw.is_empty() or not _place.is_empty() or bot.hands_busy():
		return
	var target := bot.brain.target
	if target and (not is_instance_valid(target.who) or target.who.down):
		target = null
	_look_for_gadgets()
	_watch_charges()
	var now := bot.world.time
	if bot.brain.mode == BotBrain.Mode.FIGHT or bot.brain.mode == BotBrain.Mode.FLEE:
		return
	if now >= _next_throw and bot.gear.tacticals > 0:
		_plan_throw(target, now)
	if now >= _next_place and bot.gear.gadgets > 0 and _throw.is_empty():
		_plan_place(target, now)


func _plan_throw(target: BotContact, now: float) -> void:
	if bot.rng.randf() > 0.12 + bot.skill.grade * 0.2:
		return
	var at := Vector3.INF
	var far := bot.global_position.distance_to(target.at) if target else 0.0
	var fresh := target != null and target.age(now) < 4.0
	match bot.kit.tactical:
		&"flash", &"stun":
			if fresh and not target.visible and far > 7.0 and far < 24.0:
				at = target.at
		&"gas":
			if fresh and now - target.still_since > 1.5 and far > 8.0 and far < 28.0:
				at = target.at
		&"smoke":
			if fresh and (far > 16.0 or bot.health.current < 60.0):
				at = bot.global_position.lerp(target.at, 0.5 if far < 30.0 else 0.35)
		&"decoy":
			if not fresh:
				var way := bot.world.director(bot.team).threat_point() - bot.global_position
				at = bot.global_position + way.limit_length(16.0)
	if at != Vector3.INF and throw_at(at):
		_next_throw = now + bot.rng.randf_range(7.0, 14.0)


## Start a throw of the tactical towards a place, if there is a clear arc to it.
func throw_at(at: Vector3, button: StringName = &"tactical") -> bool:
	var found := bot.grenade.solve(at)
	if found.is_empty():
		return false
	_throw = {"look": found.look, "button": button, "wait": 0.0, "from": bot.state.throws}
	return true


func _do_throw(delta: float) -> void:
	_throw.wait += delta
	_quiet_trigger()
	var lined := _turn(_throw.look, delta)
	var button: StringName = _throw.button
	if bot.state.throws > int(_throw.from) or float(_throw.wait) > 2.5:
		_throw = {}
		return
	if bot.cook_time < 0.0:
		if lined and not bot.was_pressed(button):
			bot.hold_button(button, true)
	else:
		# Let go once the pin is out and the eyes are on the place.
		bot.hold_button(button, not lined or bot.cook_time < SHORT)


func _plan_place(target: BotContact, now: float) -> void:
	if target and target.age(now) < 4.0 or not bot.on_ground:
		return
	var job := bot.brain.job
	var keen := 0.01 + bot.skill.teamwork * 0.12
	if not bot.mover.moving:
		keen *= 3.0
	if bot.kit.gadget == &"charge":
		for site in bot.world.map.sites if bot.world.map else []:
			if site.at.distance_to(bot.global_position) < 6.0:
				keen = 0.8
	if bot.kit.gadget == &"beacon":
		keen *= 3.0
	if bot.rng.randf() > keen:
		return
	var face: Vector3 = job.face if job else bot.world.director(bot.team).threat_point()
	place_now(rad_to_deg(atan2(bot.global_position.x - face.x, bot.global_position.z - face.z)))
	_next_place = now + bot.rng.randf_range(8.0, 16.0)


## Kneel and put the gadget down, facing this way (degrees).
func place_now(facing: float) -> void:
	_place = {"look": Vector2(facing, -48.0), "held": 0.0, "wait": 0.0}


func _do_place(delta: float) -> void:
	_quiet_trigger()
	bot.script_move = Vector2.ZERO
	_place.wait += delta
	if not _turn(_place.look, delta) and float(_place.wait) < 1.2:
		return
	_place.held += delta
	if float(_place.held) < SHORT:
		bot.hold_button(&"gadget", true)
	elif float(_place.held) > SHORT + FighterGear.PLACE_SECONDS:
		_place = {}


## A charge is set off when someone it knows of stands near it.
func _watch_charges() -> void:
	if bot.kit.gadget != &"charge":
		return
	for charge in Gadget.of_owner(bot, &"charge"):
		for who in bot.senses.contacts:
			var seen := bot.senses.contacts[who]
			if seen.age(bot.world.time) < 1.0 and seen.at.distance_to(charge.global_position) < 4.0 \
					and bot.global_position.distance_to(charge.global_position) > 5.0:
				bot.gear.press()
				return


## Enemy gadgets in view get noticed, sooner by the good and the tinkerers, and shot.
func _look_for_gadgets() -> void:
	if is_instance_valid(_shoot_at):
		return
	var eye := bot.view()
	for gadget: Gadget in bot.get_tree().get_nodes_in_group(Gadget.GROUP):
		if not gadget.is_enemy(bot):
			continue
		var to := gadget.global_position + Vector3.UP * 0.1 - eye.origin
		var far := to.length()
		if far > 18.0 or far < 2.0 or (-eye.basis.z).dot(to / far) < 0.45 or not bot.world.clear(eye.origin, gadget.global_position + Vector3.UP * 0.1):
			continue
		if not _noticed.has(gadget.get_instance_id()):
			var keen := 1.0 if bot.has_perk(&"tinkerer") else bot.skill.grade * 0.16
			if bot.rng.randf() > keen:
				continue
			_noticed[gadget.get_instance_id()] = true
		_shoot_at = gadget
		return


func _do_shoot(delta: float) -> void:
	var target := bot.brain.target
	var at := _shoot_at.global_position + Vector3.UP * 0.05
	if (target and target.visible) or not bot.world.clear(bot.eyes(), at) or bot.weapon.ammo == 0:
		_shoot_at = null
		return
	bot.script_move = Vector2.ZERO
	bot.hold_button(&"sprint", false)
	bot.hold_button(&"aim", true)
	var to := bot.aim_hand.angles_to(at)
	_turn(to, delta)
	var lined := bot.aim_hand.off_by(at) < rad_to_deg(atan(0.08 / bot.eyes().distance_to(at))) + 0.3
	bot.hold_button(&"fire", lined and not bot.was_pressed(&"fire"))


# ---------------------------------------------------------------- answering yours

func _answer(delta: float) -> void:
	_away_left -= delta
	for thing in bot.get_tree().get_nodes_in_group(&"projectiles"):
		var thrown := thing as Thrown
		if thrown == null or thrown.id != &"flash" or thrown.fuse > 0.7 or _noticed.has(thrown.get_instance_id()):
			continue
		if thrown.shooter == bot or (is_instance_valid(thrown.shooter) and Teams.friends(bot, thrown.shooter as Fighter)):
			continue
		_noticed[thrown.get_instance_id()] = true
		# The good ones see it coming and turn their faces away.
		if bot.rng.randf() < bot.skill.grade * 0.22 and bot.world.clear(bot.eyes(), thrown.global_position):
			var to := bot.aim_hand.angles_to(thrown.global_position)
			_away = Vector2(wrapf(to.x + 180.0, -180.0, 180.0), -10.0)
			_away_left = 0.9
	if _away_left > 0.0:
		_quiet_trigger()
		_turn(_away, delta)
	if bot.gear.effects.choke_now() > 0.0:
		_leave_gas()
	_help_up(delta)


func _leave_gas() -> void:
	for cloud in GearCloud.live:
		if cloud.kind == &"gas" and cloud.thickness(bot.eyes()) > 0.0:
			var out := bot.global_position - cloud.global_position
			out.y = 0.0
			bot.wish = out.normalized() if out.length() > 0.1 else Vector3.FORWARD
			bot._steer()
			return


func _help_up(delta: float) -> void:
	if bot.brain.target and bot.brain.target.visible:
		return
	for mate in bot.world.fighters:
		if mate == bot or mate.down or not mate.gear.last_stand or not Teams.friends(bot, mate):
			continue
		var gap := mate.global_position - bot.global_position
		if gap.length() > 8.0 or not bot.world.clear(bot.eyes(), mate.global_position + Vector3.UP * 0.4):
			continue
		_quiet_trigger()
		var to := bot.aim_hand.angles_to(mate.global_position + Vector3.UP * 0.4)
		_turn(to, delta)
		if gap.length() > 1.4:
			bot.wish = gap.normalized()
			bot._steer()
		else:
			bot.script_move = Vector2.ZERO
			bot.hold_button(&"interact", true)
		return


## Nothing to see but white: they forget what was in front of them, stumble and fire at guesses.
func _blinded(delta: float) -> void:
	_throw = {}
	_place = {}
	_shoot_at = null
	bot.senses.clear()
	bot.brain.target = null
	bot.brain.fight.end()
	bot.brain.mode = BotBrain.Mode.ON_JOB
	_wild_left -= delta
	if _wild_left <= 0.0:
		_wild_left = bot.rng.randf_range(0.25, 0.7)
		_wild = Vector2(bot.yaw + bot.rng.randf_range(-55.0, 55.0), bot.rng.randf_range(-12.0, 18.0))
	bot.script_buttons.clear()
	_turn(_wild, delta * 0.35)
	bot.script_move = Vector2(sin(_wild.x * 3.0), -0.3) * 0.45
	# A frightened finger: the worse the bot, the more it sprays.
	bot.hold_button(&"fire", _wild_left < 0.5 - bot.skill.grade * 0.13)


func _dazed() -> void:
	var share := bot.gear.effects.turn_share()
	bot.yaw = rad_to_deg(lerp_angle(deg_to_rad(_was.x), deg_to_rad(bot.yaw), share))
	bot.pitch = lerpf(_was.y, bot.pitch, share)
	bot.aim_hand.yaw = bot.yaw
	bot.aim_hand.pitch = bot.pitch
