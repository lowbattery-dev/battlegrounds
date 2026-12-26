class_name BotSenses
extends RefCounted
## Eyes and ears. Sight is a cone: how quickly someone is noticed depends on distance, how much of them
## shows, whether they move and how far to the side they are. Noises give a rough place. Everything ends
## up in "contacts", and that is all the rest of the bot may know about the other side.

const SIGHT_RANGE := 90.0
const FORGET_AFTER := 14.0
## Close enough to be felt even from behind.
const TOUCH := 1.3
## Heights of the points looked for, as a share of the body: head, chest, hips, legs.
const POINT_HEIGHTS := [0.91, 0.72, 0.5, 0.22]
## A target out of sight this long has to be noticed all over again.
const LOSE_AFTER := 0.5

var bot: Bot
var contacts: Dictionary[Fighter, BotContact] = {}


func _init(owner: Bot) -> void:
	bot = owner


func clear() -> void:
	contacts.clear()


func forget(who: Fighter) -> void:
	contacts.erase(who)
	if bot.brain.target and bot.brain.target.who == who:
		bot.brain.target = null


func contact(who: Fighter) -> BotContact:
	var found: BotContact = contacts.get(who)
	if found == null:
		found = BotContact.new()
		found.who = who
		contacts[who] = found
	return found


func is_enemy(other: Fighter) -> bool:
	return other != bot and not Teams.friends(bot, other)


## Where a body point of someone is, in a stance they were seen in.
static func point_of(feet: Vector3, stance: float, point: int) -> Vector3:
	var tall := lerpf(lerpf(Fighter.HEIGHTS[0], Fighter.HEIGHTS[1], clampf(stance, 0.0, 1.0)), Fighter.HEIGHTS[2], clampf(stance - 1.0, 0.0, 1.0))
	return feet + Vector3.UP * (tall * float(POINT_HEIGHTS[point]))


## Look around. "delta" is the time since the last look.
func look(delta: float, everyone: Array[Fighter]) -> void:
	var now := bot.world.time
	var eye := bot.view()
	var forward := -eye.basis.z
	for who: Fighter in contacts.keys():
		var seen := contacts[who]
		if who.down or seen.known_at > -50.0 and seen.age(now) > FORGET_AFTER:
			contacts.erase(who)
	for other in everyone:
		if other.down or not is_enemy(other):
			continue
		var to := other.eyes() - eye.origin
		var far := to.length()
		var flat_angle := rad_to_deg(Vector2(forward.x, forward.z).angle_to(Vector2(to.x, to.z)))
		var rise := rad_to_deg(asin(clampf(to.y / maxf(far, 0.01), -1.0, 1.0)) - asin(clampf(forward.y, -1.0, 1.0)))
		var in_view := far < SIGHT_RANGE and absf(flat_angle) <= bot.skill.view_half and absf(rise) <= 50.0
		if not in_view and far > TOUCH:
			if contacts.has(other):
				_lose(contacts[other], now, delta)
			continue
		_watch(contact(other), other, eye.origin, far, absf(flat_angle), delta, now)


func _watch(seen: BotContact, other: Fighter, eye: Vector3, far: float, off_centre: float, delta: float, now: float) -> void:
	# One ray a look, two for someone already in sight or just come into view.
	var rays := 2 if seen.visible or now - seen.seen_at > 1.0 else 1
	for i in rays:
		var point := seen.next_point
		seen.next_point = (point + 1) % 4
		var spot := point_of(other.global_position, other.level, point)
		if bot.world.clear(eye, spot):
			seen.points |= 1 << point
		else:
			seen.points &= ~(1 << point)
	if seen.points == 0:
		_lose(seen, now, delta)
		return
	if not seen.visible:
		seen.first_seen = now
	seen.visible = true
	_update_place(seen, other, now)
	if seen.noticed:
		return
	seen.awareness += delta * _rate(seen, other, far, off_centre, now)
	if seen.awareness < 1.0 and far > TOUCH:
		return
	seen.noticed = true
	var wait := bot.skill.reaction * bot.rng.randf_range(0.92, 1.08)
	# Someone who was there a moment ago is expected.
	if now - seen.seen_at < 2.5 and seen.react_at > 0.0:
		wait *= 0.4
	# Looks and thoughts come a tenth of a second apart, which would otherwise be added to the wait.
	seen.react_at = maxf(seen.first_seen + wait - Bot.THINK_SECONDS, now)


## Awareness gained each second.
func _rate(seen: BotContact, other: Fighter, far: float, off_centre: float, now: float) -> float:
	var shows := 0
	for i in 4:
		shows += (seen.points >> i) & 1
	var rate := bot.skill.notice * clampf(16.0 / maxf(far, 0.1), 0.25, 3.0)
	rate *= 0.35 + 0.65 * float(shows) / 4.0 if shows > 1 else 0.3
	rate *= lerpf(1.0, 0.4, smoothstep(20.0, bot.skill.view_half, off_centre))
	rate *= 1.0 + Vector2(other.velocity.x, other.velocity.z).length() * 0.25
	rate *= lerpf(lerpf(1.0, 0.7, other.crouch), 0.45, other.prone)
	if now - bot.world.last_shot(other) < 0.4:
		rate *= 3.0
	# Already listening or looking for someone here.
	if seen.age(now) < 4.0:
		rate *= 2.0
	return rate


func _update_place(seen: BotContact, other: Fighter, now: float) -> void:
	if other.global_position.distance_to(seen.still_at) > 2.0:
		seen.still_at = other.global_position
		seen.still_since = now
	seen.at = other.global_position
	seen.velocity = other.velocity
	seen.level = other.level
	seen.doubt = 0.0
	seen.source = BotContact.Source.SEEN
	seen.known_at = now
	seen.seen_at = now


func _lose(seen: BotContact, now: float, delta: float) -> void:
	seen.visible = false
	seen.points = 0
	seen.awareness = maxf(0.0, seen.awareness - delta * 0.6)
	if now - seen.seen_at > LOSE_AFTER:
		seen.noticed = false


## A noise someone made. "reach" is how far it carries in the open.
func hear(who: Fighter, at: Vector3, reach: float) -> void:
	if bot.down or who == null or not is_enemy(who):
		return
	var far := bot.global_position.distance_to(at)
	reach *= bot.skill.ears
	if far > reach:
		return
	# Walls muffle.
	if far > reach * 0.6 and not bot.world.clear(bot.eyes(), at + Vector3.UP):
		return
	var unsure := 0.3 + far * 0.1
	var angle := bot.rng.randf() * TAU
	var guess := at + Vector3(cos(angle), 0.0, sin(angle)) * unsure * bot.rng.randf()
	contact(who).learn(guess, unsure, BotContact.Source.HEARD, bot.world.time)


## Being hit says which way it came from, and no more.
func felt(hit: HitInfo) -> void:
	var by := hit.shooter as Fighter
	if by == null or not is_enemy(by) or by.down:
		return
	var back := Vector3(-hit.direction.x, 0.0, -hit.direction.z).normalized()
	contact(by).learn(bot.global_position + back * 14.0, 8.0, BotContact.Source.HURT, bot.world.time)


## A team mate's word for where someone is.
func told(who: Fighter, at: Vector3, unsure: float) -> void:
	if is_instance_valid(who) and not who.down and is_enemy(who):
		contact(who).learn(at, unsure, BotContact.Source.TOLD, bot.world.time)


## The one to deal with: those in sight first, near and ahead; otherwise the freshest and nearest memory.
func pick(current: Fighter) -> BotContact:
	var now := bot.world.time
	var best: BotContact = null
	var best_score := -INF
	for who in contacts:
		var seen := contacts[who]
		# Looked for and never found: nothing is known.
		if seen.known_at < -50.0:
			continue
		var far := bot.global_position.distance_to(seen.at)
		var score := -far
		if seen.visible and seen.noticed:
			score += 1000.0
			var to := seen.at - bot.global_position
			score -= absf(angle_difference(deg_to_rad(bot.yaw), atan2(-to.x, -to.z))) * 4.0
		else:
			score -= seen.age(now) * 4.0 + seen.doubt
		# Stick with someone rather than flick between two.
		if who == current:
			score += 6.0
		if score > best_score:
			best_score = score
			best = seen
	return best
