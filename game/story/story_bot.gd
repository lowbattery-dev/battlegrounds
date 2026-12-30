class_name StoryBot
extends Bot
## A person in the story: a Bot that is given plain orders (stand, go, follow, lead, walk a round, hunt,
## give up) and fights with the ordinary bot brain when weapons are free.

signal arrived_there

## stand, go, follow, lead, patrol, crawl, hunt or give_up.
var order: StringName = &"stand"
var cast_name: StringName = &""
var mission: Mission
var at := Vector3.ZERO
## Where to look while standing, or INF to look ahead.
var face := Vector3.INF
var route: PackedVector3Array = PackedVector3Array()
var leader: Fighter
## Place beside the one followed: x to their right, z behind.
var slot_off := Vector3(1.6, 0.0, 1.6)
## Do not open fire or look for anyone.
var tight: bool = false
## Stay near the order; never chase.
var stays: bool = true
var run: bool = false
var kneeling: bool = false
## Lie flat, and stay flat until false again.
var lying: bool = false
## "" , point or hands_up. A stand-in: the arm bones are turned by hand until the body has real poses.
var pose: StringName = &""
var point_at := Vector3.ZERO
var surrendered: bool = false
var _leg: int = 0
var _pause: float = 0.0
var _posed: bool = false


## A new story person. "guns" empty means bot's choice.
static func make(kind: GDScript, team_id: int, who: String, level: int, guns: Array, look: int = -1) -> StoryBot:
	var bot: StoryBot = kind.new()
	bot.rng.randomize()
	bot.team = team_id
	bot.display_name = who
	bot.name = "Story_%s_%d" % [who.validate_node_name(), Time.get_ticks_usec() % 100000]
	bot.skill = BotSkill.make(level, null)
	bot.temper = BotPersona.Temper.HOLDER
	for gun: Variant in guns:
		bot._loadout.append(gun if gun is WeaponData else Arsenal.data(gun))
	if bot._loadout.size() < 2:
		bot._loadout.append_array(BotPersona.guns_for(bot.temper, bot.rng).slice(bot._loadout.size()))
	# The body picks its head from a running count; hold it at this person's number.
	var counted: int = SoldierBody._made[team_id]
	if look >= 0:
		SoldierBody._made[team_id] = look
	bot._assemble()
	bot.brain = StoryBrain.new(bot)
	bot._made_look = [look, counted]
	return bot


var _made_look: Array = [-1, 0]


func _ready() -> void:
	super()
	if _made_look[0] >= 0:
		SoldierBody._made[team] = _made_look[1] + 1


# ---------------------------------------------------------------- orders

func stand(where: Vector3 = Vector3.INF, look: Vector3 = Vector3.INF) -> void:
	lying = false
	order = &"stand" if where == Vector3.INF else &"go"
	at = where
	face = look


func go(where: Vector3, fast: bool = false, look: Vector3 = Vector3.INF) -> void:
	order = &"go"
	at = where
	face = look
	run = fast


func follow(who: Fighter, off: Vector3 = Vector3(1.6, 0.0, 1.6)) -> void:
	order = &"follow"
	leader = who
	slot_off = off


## Walk these points, waiting and looking back whenever the one led falls behind.
func lead(points: PackedVector3Array, who: Fighter) -> void:
	order = &"lead"
	route = points
	leader = who
	_leg = 0


func patrol(points: PackedVector3Array) -> void:
	order = &"patrol"
	route = points
	_leg = 0


## Flat on the ground, straight from point to point: under wagons, where the walking mesh has no ground.
func crawl(points: PackedVector3Array) -> void:
	order = &"crawl"
	route = points
	lying = true
	_leg = 0


func hunt(who: Fighter) -> void:
	order = &"hunt"
	leader = who
	stays = false


func point(where: Vector3) -> void:
	pose = &"point"
	point_at = where
	face = where


func give_up() -> void:
	order = &"give_up"
	surrendered = true
	tight = true
	pose = &"hands_up"
	# Nobody can hurt a man with his hands up.
	team = Teams.LANTERN


func teleport(to: Transform3D) -> void:
	super(to)
	face = Vector3.INF


# ---------------------------------------------------------------- every tick

func _think(delta: float) -> void:
	script_buttons.clear()
	script_move = Vector2.ZERO
	if frozen or not world.is_inside_tree():
		return
	_think_in -= delta
	_since_think += delta
	if _think_in <= 0.0 and world.thinks < BotWorld.THINKS and world.rays < BotWorld.SIGHT_RAYS:
		world.thinks += 1
		_think_in = maxf(_think_in + THINK_SECONDS, 0.0)
		var gap := minf(_since_think, 0.4)
		_since_think = 0.0
		decide(gap)
	brain.act(delta)
	aim_hand.tick(delta, urgent)
	_steer()


## A few times a second: what to think about.
func decide(gap: float) -> void:
	if tight:
		brain.mode = BotBrain.Mode.ON_JOB
		return
	senses.look(gap, world.fighters)
	brain.think(gap)


## Between fights, every tick.
func carry_out(delta: float) -> void:
	if order == &"give_up":
		mover.stop()
		weapon.state = Weapon.State.STOWED
		_turn(mission.player.eyes() if mission and mission.player else at, delta)
		return
	var goal := Vector3.INF
	var straight := Vector3.ZERO
	var hurry := run
	var pace := 1.0
	match order:
		&"go":
			goal = at
			if global_position.distance_to(at) < 0.9:
				order = &"stand"
				goal = Vector3.INF
				arrived_there.emit()
		&"follow":
			if is_instance_valid(leader):
				var spot := leader.global_position + Basis(Vector3.UP, deg_to_rad(leader.yaw)) * slot_off
				var far := global_position.distance_to(spot)
				# A little slack, or they would shuffle with every step taken.
				if far > 2.2 or mover.moving and far > 0.9:
					goal = world.snap(spot)
				hurry = far > 6.0
				pace = 1.0 if far > 3.0 else 0.75
		&"lead":
			if is_instance_valid(leader) and _leg < route.size():
				var end := route[route.size() - 1]
				var behind := leader.global_position.distance_to(end) > global_position.distance_to(end)
				if behind and global_position.distance_to(leader.global_position) > 9.0:
					face = leader.eyes()
				else:
					goal = route[_leg]
					face = Vector3.INF
					if global_position.distance_to(goal) < 1.3:
						_leg += 1
						if _leg >= route.size():
							at = end
							order = &"stand"
							arrived_there.emit()
		&"crawl":
			if _leg < route.size():
				var to := route[_leg] - global_position
				to.y = 0.0
				if to.length() > 0.25:
					straight = to.normalized()
				else:
					_leg += 1
					if _leg >= route.size():
						order = &"stand"
						arrived_there.emit()
		&"patrol":
			pace = 0.42
			if _pause > 0.0:
				_pause -= delta
			elif not route.is_empty():
				goal = route[_leg % route.size()]
				if global_position.distance_to(goal) < 1.0:
					_leg += 1
					_pause = 2.0
		&"hunt":
			if is_instance_valid(leader):
				if global_position.distance_to(leader.global_position) > 7.0:
					goal = leader.global_position
					hurry = global_position.distance_to(goal) > 16.0
	# Never in the player's way.
	var player: Fighter = mission.player if mission else null
	var crowding := player != null and team == player.team and not surrendered and Vector2(player.global_position.x - global_position.x, player.global_position.z - global_position.z).length() < 1.0
	if goal != Vector3.INF:
		mover.go_to(goal)
		wish = mover.direction(delta) * pace
	else:
		mover.stop()
		wish = straight
	if crowding and wish.length() < 0.3:
		var away := global_position - player.global_position
		away.y = 0.0
		away = away.normalized() if away.length() > 0.05 else Vector3.RIGHT
		if world.walkable(global_position + away * 0.8):
			wish = away * 0.7
	if wish.length() > 0.1:
		var look_at := mover.ahead(4.0) + Vector3.UP * 1.45 if goal != Vector3.INF else eyes() + wish
		_turn(look_at, delta)
		hold_button(&"sprint", hurry and pace >= 1.0 and not mover.jump)
		if mover.jump:
			tap(&"jump")
	elif face != Vector3.INF:
		_turn(face, delta)
	if kneeling and wish.length() < 0.1:
		hold_button(&"crouch", true)
	if lying != _lie_down:
		tap(&"prone")


func _turn(point_to: Vector3, _delta: float) -> void:
	if point_to.distance_to(eyes()) > 0.3:
		var to := aim_hand.angles_to(point_to)
		aim_hand.look_way(to.x, clampf(to.y, -30.0, 30.0))


func _show(delta: float) -> void:
	super(delta)
	_show_pose()


func _show_pose() -> void:
	if body == null or body._rig == null:
		return
	if pose == &"" or down:
		if _posed:
			_posed = false
			body._rig.forget()
			body._gun.visible = true
		return
	_posed = true
	var rig := body._rig
	body._gun.visible = false
	var way := (body.global_basis.inverse() * (point_at - eyes())).normalized()
	for s in 2:
		if pose == &"point" and s == 1:
			continue
		var upper: int = rig._upper[s]
		var lower: int = rig._lower[s]
		var side := signf(rig.rest[upper].x)
		var first := Vector3(side * 0.8, 0.35, -0.1).normalized() if pose == &"hands_up" else way
		var then := Vector3(side * 0.05, 1.0, -0.1).normalized() if pose == &"hands_up" else way
		var turn_up := Basis(Quaternion((rig.rest[lower] - rig.rest[upper]).normalized(), first))
		var turn_low := Basis(Quaternion((rig.rest[rig._hand[s]] - rig.rest[lower]).normalized(), then))
		rig.skeleton.set_bone_pose_rotation(upper, (rig.turns[rig.parents[upper]].transposed() * turn_up).get_rotation_quaternion())
		rig.skeleton.set_bone_pose_rotation(lower, (turn_up.transposed() * turn_low).get_rotation_quaternion())
