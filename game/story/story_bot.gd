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
## Goes crouched, moving or not: under lids, past windows.
var low: bool = false
## "", point or hands_up.
var pose: StringName = &"":
	set(value):
		pose = value
		if moves:
			moves.arms.hands_up = value == &"hands_up"
			if value != &"point":
				moves.arms.stop_pointing()
var point_at := Vector3.ZERO
var surrendered: bool = false
## Recorded movements over the body: standing, talking, sitting (characters/moves).
var moves: MovePlayer
var _leg: int = 0
## So many first legs of a lead are walked straight: indoors, where the paths do not go.
var _straight := 0
var _pause: float = 0.0
## Whom the script says to look at, and for how long somebody speaking is looked at anyway.
var _watch: Node3D
var _heed: Node3D
var _heed_for := 0.0
var _seat_yaw := NAN
var _seat_at := Vector3.ZERO
var _hearing := false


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
## False for those the story gives no gun: their arms are free.
var _has_gun := true


func _ready() -> void:
	# Somebody the story names has a face of their own.
	if cast_name != &"":
		body.person = Cast.body(cast_name)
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


## Walk these points, waiting and looking back whenever the one led falls behind. The first "straight" of
## them are walked in a straight line, out of a room the paths do not know.
func lead(points: PackedVector3Array, who: Fighter, straight: int = 0) -> void:
	order = &"lead"
	_straight = straight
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


## Point at a place, with the arm nearer to it; a soldier's right hand keeps his rifle.
func point(where: Vector3, seconds: float = 2.6) -> void:
	pose = &"point"
	point_at = where
	face = where
	if moves:
		var side := 1
		if not moves.armed:
			side = 0 if Basis(Vector3.UP, deg_to_rad(yaw)).x.dot(where - global_position) > 0.0 else 1
		moves.arms.point(where, side, seconds)


## A recorded movement on top of whatever he is doing: talk_calm, talk_urgent, nod, shake_head, shrug, wave_on,
## think, listen, knock... "seconds" cuts a long one short (0 lets it run out).
func gesture(name: StringName, seconds: float = 0.0) -> void:
	if moves:
		moves.gesture(name, seconds)


## sit, sit_wait, crouch, work_table, read, lean, hurt_walk, look_out, or "" to stand again.
func posture(name: StringName) -> void:
	if moves:
		moves.posture(name)


## Sit on a chair or a crate whose seat is at "where", facing "facing" degrees: walk up, turn, sit.
func sit(where: Vector3, facing: float) -> void:
	var back := MovePlayer.seat_offset()
	_seat_at = where + Basis(Vector3.UP, deg_to_rad(facing)) * Vector3(-back.x, 0.0, -back.z)
	_seat_at.y = where.y - 0.5
	go(_seat_at)
	_seat_yaw = facing


func stand_up() -> void:
	_seat_yaw = NAN
	posture(&"")
	stand()


## Look at somebody until told otherwise (null).
func look_at_person(who: Node3D) -> void:
	_watch = who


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
	_seat_yaw = NAN
	posture(&"")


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
					# Out of a room one has to be clear of the door posts before one turns off.
					if global_position.distance_to(goal) < (0.75 if _leg < _straight else 1.3):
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
	if goal != Vector3.INF and order == &"lead" and _leg < _straight:
		mover.stop()
		wish = Vector3(goal.x - global_position.x, 0.0, goal.z - global_position.z).normalized() * pace
	elif goal != Vector3.INF:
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
		hold_button(&"sprint", hurry and pace >= 1.0 and not mover.jump and not low)
		if mover.jump:
			tap(&"jump")
	elif face != Vector3.INF:
		_turn(face, delta)
	if low or kneeling and wish.length() < 0.1:
		hold_button(&"crouch", true)
	if lying != _lie_down:
		tap(&"prone")


func _turn(point_to: Vector3, _delta: float) -> void:
	if point_to.distance_to(eyes()) > 0.3:
		var to := aim_hand.angles_to(point_to)
		aim_hand.look_way(to.x, clampf(to.y, -30.0, 30.0))


func _show(delta: float) -> void:
	_move(delta)
	super(delta)


# ---------------------------------------------------------------- the body

## What the recordings need to know before the body is posed.
func _move(delta: float) -> void:
	if moves == null:
		if body == null or body._rig == null:
			return
		_start_moving()
	_hear()
	moves.calm = not down and (surrendered or brain.target == null)
	moves.armed = _has_gun and not surrendered
	moves.relaxed = moves.calm and not kneeling
	moves.pace = Vector2(velocity.x, velocity.z).length()
	_heed_for -= delta
	var seen: Node3D = _watch
	if seen == null and _heed_for > 0.0:
		seen = _heed
	if seen == null and mission and team == Teams.LANTERN and is_instance_valid(mission.player) and order != &"lead":
		# Company looks up when he comes close and stands before them.
		var off := mission.player.global_position - global_position
		if off.length_squared() < 9.0:
			seen = mission.player
	moves.look = _eyes_of(seen) if moves.calm and is_instance_valid(seen) else Vector3.INF
	if not is_nan(_seat_yaw) and order == &"stand":
		face = eyes() + Basis(Vector3.UP, deg_to_rad(_seat_yaw)) * Vector3(0.0, 0.0, -4.0)
		# The last few centimetres, so that he comes down on the seat and not beside it.
		global_position.x = move_toward(global_position.x, _seat_at.x, delta * 0.7)
		global_position.z = move_toward(global_position.z, _seat_at.z, delta * 0.7)
		if absf(wrapf(yaw - _seat_yaw, -180.0, 180.0)) < 8.0:
			posture(&"sit")


func _start_moving() -> void:
	moves = MovePlayer.new()
	moves.space = body
	_has_gun = cast_name == &"" or not Cast.of(cast_name).guns.is_empty()
	moves.armed = _has_gun
	moves.idle(MovePlayer.WAITING)
	body.moves = moves
	pose = pose


static func _eyes_of(who: Node3D) -> Vector3:
	if who is Fighter:
		return (who as Fighter).eyes()
	# Anything else (a camera, a marker) is looked at where it is.
	return who.global_position


## Every line that starts: the speaker's mouth and hands, and heads turning to him.
func _hear() -> void:
	if _hearing or mission == null or mission.voice == null:
		return
	_hearing = true
	mission.voice.began.connect(_on_line)


func _on_line(line: StoryVoice.Line) -> void:
	if down or moves == null or line.through == &"loudspeaker":
		return
	var near := line.from if is_instance_valid(line.from) else null
	if line.who == cast_name and cast_name != &"":
		_speak(line)
	elif near and near.global_position.distance_to(global_position) < 9.0:
		_heed = near
		_heed_for = line.seconds + 0.8


func _speak(line: StoryVoice.Line) -> void:
	moves.face.say(line.id)
	if mission.player:
		_heed = mission.player
		_heed_for = line.seconds + 0.8
	if not moves.calm:
		return
	if line.through == &"radio":
		moves.arms.to_ear(line.seconds)
	elif line.seconds > 2.2 and moves.posture_now() == &"crouch":
		moves.gesture(&"crouch_talk", line.seconds)
	elif line.seconds > 2.2:
		var urgent := line.text.ends_with("!")
		var choice := [&"talk_urgent", &"talk_keen"] if urgent else [&"talk_calm", &"talk_calm_2", &"talk_easy", &"talk_sure"]
		moves.gesture(choice[rng.randi() % choice.size()], line.seconds)
