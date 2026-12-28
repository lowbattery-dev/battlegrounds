class_name BotGrenade
extends RefCounted
## Throwing grenades at people who stay put, by working out the real flight, and getting clear of theirs.

const STEP := 0.08
const BETWEEN := 9.0

var bot: Bot
## The throw being made: where to look, and how long to hold it.
var throwing: bool = false
var look := Vector2.ZERO
var _hold_for: float = 0.0
var _wait: float = 0.0
var _next_at: float = 4.0
var _thrown_before: int = 0
var _danger_seen := {}


func _init(owner: Bot) -> void:
	bot = owner


func reset() -> void:
	throwing = false
	_next_at = bot.world.time + bot.rng.randf_range(3.0, 8.0) if bot.world else 4.0
	_danger_seen.clear()


## Is this a good moment? Starts the throw if so. "delta" is the time since last asked.
func consider(seen: BotContact, delta: float) -> bool:
	var now := bot.world.time
	if throwing or now < _next_at or bot.grenades <= 0 or bot.hands_busy() or seen == null:
		return false
	if seen.age(now) > 4.0 or now - seen.still_since < 1.8 or seen.doubt > 3.0:
		return false
	if bot.rng.randf() > bot.skill.grenade * delta * (0.5 if seen.visible else 1.0):
		return false
	var far := bot.global_position.distance_to(seen.at)
	if far < 9.0 or far > 34.0:
		return false
	for other in bot.world.fighters:
		if Teams.friends(bot, other) and not other.down and other.global_position.distance_to(seen.at) < 6.5:
			return false
	_next_at = now + 1.0
	var found := solve(seen.at)
	if found.is_empty():
		return false
	look = found.look
	_hold_for = clampf((Fighter.FRAG.shot_fuse - found.time - 0.6) * bot.skill.cook, 0.0, 2.2)
	throwing = true
	_wait = 0.0
	_thrown_before = bot.state.throws
	_next_at = now + BETWEEN * bot.rng.randf_range(0.8, 1.6)
	return true


## One tick of the throw: turn, pull the pin, hold, let go.
func tick(delta: float) -> void:
	_wait += delta
	bot.aim_hand.look_way(look.x, look.y)
	var lined_up := absf(wrapf(bot.aim_hand.yaw - look.x, -180.0, 180.0)) < 3.0 and absf(bot.aim_hand.pitch - look.y) < 3.0
	if bot.state.throws > _thrown_before:
		throwing = false
	elif bot.cook_time < 0.0:
		if lined_up and not bot.hands_busy():
			bot.tap(&"grenade")
		elif _wait > 1.8:
			# Something got in the way of the arm.
			throwing = false
	elif bot.cook_time < _hold_for or not lined_up and bot.cook_time < 2.4:
		bot.hold_button(&"grenade", true)


## Where to look so that a grenade lands on a place: {look: yaw and pitch, time: in the air}, or nothing.
func solve(target: Vector3) -> Dictionary:
	var data: WeaponData = Fighter.FRAG
	var to := target - bot.eyes()
	var yaw := rad_to_deg(atan2(-to.x, -to.z))
	# It bounces and rolls on a little, so aim to land just short.
	var want := Vector2(to.x, to.z).length() - 1.2
	var floor_y := target.y + 0.1
	var best := {}
	var nearest := 2.5
	var pitch := -6.0
	while pitch <= 46.0:
		var landing := _flight(data, yaw, pitch, floor_y)
		if not landing.is_empty():
			var off: float = absf(Vector2(landing.at.x - bot.global_position.x, landing.at.z - bot.global_position.z).length() - want)
			if off < nearest and landing.time < 3.0 and _open_arc(landing.arc):
				nearest = off
				best = {"look": Vector2(yaw, pitch), "time": landing.time}
		pitch += 4.0
	return best


func _flight(data: WeaponData, yaw: float, pitch: float, floor_y: float) -> Dictionary:
	var basis := Basis.from_euler(Vector3(deg_to_rad(pitch), deg_to_rad(yaw), 0.0))
	var way := (-basis.z + Vector3.UP * 0.12).normalized()
	var at := bot.eyes() + way * 0.4
	var speed := way * data.shot_speed
	var arc := PackedVector3Array([bot.eyes(), at])
	var time := 0.0
	while time < 3.2:
		time += STEP
		speed.y -= Projectile.GRAVITY * data.shot_drop * STEP
		at += speed * STEP
		arc.append(at)
		if speed.y < 0.0 and at.y <= floor_y:
			return {"at": at, "time": time, "arc": arc}
	return {}


## Nothing in the way of the arc, above all nothing close that would drop it at the thrower's feet.
func _open_arc(arc: PackedVector3Array) -> bool:
	var i := 0
	while i < arc.size() - 2:
		var next := mini(i + 3, arc.size() - 2)
		if not bot.world.clear(arc[i], arc[next]):
			return false
		# Close to the hand the grenade must clear an edge by its own size, or it drops back.
		if i < 6 and not bot.world.clear(arc[i] + Vector3.DOWN * 0.15, arc[next] + Vector3.DOWN * 0.15):
			return false
		i = next
	return true


## A live grenade close by that they have noticed: where it is, or INF.
func danger() -> Vector3:
	for thing: Projectile in bot.get_tree().get_nodes_in_group(&"projectiles"):
		if thing.data.shot != WeaponData.Shot.FRAG and thing.data.shot != WeaponData.Shot.GRENADE:
			continue
		var at := thing.global_position
		var far := at.distance_to(bot.global_position)
		if far > thing.data.blast_radius + 2.0:
			continue
		if not _danger_seen.has(thing):
			# Some are missed, and seeing one takes a moment. Nobody forgets where their own one went.
			var spotted: bool = thing.shooter == bot or bot.rng.randf() < 0.25 + bot.skill.grade * 0.22 and (far < 3.0 or bot.world.clear(bot.eyes(), at + Vector3.UP * 0.2))
			_danger_seen[thing] = bot.world.time + bot.skill.reaction if spotted else INF
		if bot.world.time >= _danger_seen[thing]:
			return at
	# A leaking drum or a lit gas bottle is as good as a grenade, to those who have learnt what it means.
	if bot.skill.grade > 0.5:
		return Hazards.danger(bot.get_tree(), bot.global_position, 6.5)
	return Vector3.INF
