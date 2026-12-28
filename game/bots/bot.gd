class_name Bot
extends Fighter
## A fighter run by the computer. It steers only through the controls every Fighter has: where to walk,
## which buttons are down and where to look. Same speed, damage and reloads as the player, and it knows
## only what its own eyes and ears, and its team mates' word, have told it.

## How often it looks and decides.
const THINK_SECONDS := 0.1

## Time spent in all bots since it was last set to zero, in microseconds, for measuring.
static var spent_usec: int = 0
## Of that, deciding and steering; and apart from it, posing the bodies each frame.
static var think_usec: int = 0
static var pose_usec: int = 0
## How many bots each team has been given, so that habits are dealt round.
static var _dealt := {}

var skill: BotSkill
var temper: BotPersona.Temper = BotPersona.Temper.FLANKER
var rng := RandomNumberGenerator.new()
var world: BotWorld
var senses: BotSenses
var aim_hand: BotAim
var trigger: BotTrigger
var mover: BotMover
var grenade: BotGrenade
var brain: BotBrain
var body: SoldierBody
## Which way it wants to go this tick, flat in the world, at most 1 long.
var wish := Vector3.ZERO
## Fighting: turn as fast as the hand can.
var urgent: bool = false
## Sets bots apart so they do not sweep their heads in step.
var phase: float = 0.0

## Whether the rules give a running fighter a slide. Without one, crouching at a run is a dive.
var can_slide: bool = false

var _loadout: Array[WeaponData] = []
var _think_in: float = 0.0
var _since_think: float = 0.0
## The mode is carried out every other tick; the hand on the mouse moves every tick.
var _act_wait: float = 0.0
var _act_due: bool = true
var _shown := BodyState.new()
var _prev_yaw: float = 0.0


## A new bot, ready to be added to the scene and placed with revive() or teleport().
## "level" is a BotSkill.Level; "guns" is two WeaponData or ids, or empty to pick by temperament.
static func create(team_id: int, bot_name: String, level: int = BotSkill.Level.REGULAR, guns: Array = [],
		habits: int = -1, spread: bool = true) -> Bot:
	var bot := Bot.new()
	bot.rng.randomize()
	bot.team = team_id
	bot.display_name = bot_name
	bot.name = "Bot_%s" % bot_name.validate_node_name()
	bot.skill = BotSkill.make(level, bot.rng if spread else null)
	if habits < 0:
		habits = BotPersona.temper_for(_dealt.get(team_id, 0))
		_dealt[team_id] = _dealt.get(team_id, 0) + 1
	bot.temper = habits as BotPersona.Temper
	for gun: Variant in guns:
		bot._loadout.append(gun if gun is WeaponData else Arsenal.data(gun))
	if bot._loadout.size() < 2:
		var usual := BotPersona.guns_for(bot.temper, bot.rng)
		bot._loadout.append_array(usual.slice(bot._loadout.size()))
	bot._assemble()
	return bot


func _assemble() -> void:
	var own_shape := CollisionShape3D.new()
	own_shape.name = "Shape"
	add_child(own_shape)
	var own_health := Health.new()
	own_health.name = "Health"
	own_health.regenerates = true
	add_child(own_health)
	for gun_name: String in ["Weapon", "Weapon2"]:
		var gun := Weapon.new()
		gun.name = gun_name
		add_child(gun)
	body = SoldierBody.new()
	body.name = "Body"
	body.top_level = true
	add_child(body)
	scripted = true
	can_slide = _rules_have_slide(get_script())
	phase = rng.randf() * TAU
	senses = BotSenses.new(self)
	aim_hand = BotAim.new(self)
	trigger = BotTrigger.new(self)
	mover = BotMover.new(self)
	grenade = BotGrenade.new(self)
	brain = BotBrain.new(self)


static func _rules_have_slide(of: Script) -> bool:
	while of:
		for constant: StringName in of.get_script_constant_map():
			if String(constant).begins_with("SLIDE"):
				return true
		of = of.get_base_script()
	return false


func _ready() -> void:
	super()
	world = BotWorld.of(self)
	body.setup(team, health)
	spare_own_boxes()
	give(1, _loadout[1])
	give(0, _loadout[0])
	health.damaged.connect(_on_hurt)
	revived.connect(_on_back)
	_on_back()
	_show(0.0)


func _on_back() -> void:
	senses.clear()
	mover.stop()
	script_buttons.clear()
	wish = Vector3.ZERO
	_act_wait = 0.0
	_act_due = rng.randf() < 0.5
	trigger.reset()
	grenade.reset()
	brain.reset()
	aim_hand.reset()
	_prev_yaw = yaw
	_think_in = rng.randf() * THINK_SECONDS


func teleport(to: Transform3D) -> void:
	super(to)
	_prev_yaw = yaw
	if aim_hand:
		aim_hand.reset()


## New guns for the next time it comes back.
func arm(guns: Array) -> void:
	for i in mini(guns.size(), 2):
		_loadout[i] = guns[i] if guns[i] is WeaponData else Arsenal.data(guns[i])
		give(i, _loadout[i])


func _on_hurt(hit: HitInfo) -> void:
	senses.felt(hit)
	aim_hand.flinch(clampf(hit.damage / 40.0, 0.3, 1.5))


func _physics_process(delta: float) -> void:
	var began := Time.get_ticks_usec()
	_prev_yaw = yaw
	super(delta)
	spent_usec += Time.get_ticks_usec() - began


func _think(delta: float) -> void:
	var began := Time.get_ticks_usec()
	_decide(delta)
	think_usec += Time.get_ticks_usec() - began


func _decide(delta: float) -> void:
	script_move = Vector2.ZERO
	if frozen or not world.is_inside_tree():
		script_buttons.clear()
		return
	_think_in -= delta
	_since_think += delta
	if _think_in <= 0.0 and world.thinks < BotWorld.THINKS and world.rays < BotWorld.SIGHT_RAYS:
		world.thinks += 1
		_think_in += THINK_SECONDS
		_think_in = maxf(_think_in, 0.0)
		var gap := minf(_since_think, 0.4)
		_since_think = 0.0
		senses.look(gap, world.fighters)
		brain.think(gap)
	_act_wait += delta
	_act_due = not _act_due
	if _act_due:
		# Buttons stay as they were in between.
		script_buttons.clear()
		brain.act(_act_wait)
		_act_wait = 0.0
	aim_hand.tick(delta, urgent)
	_steer()
	if map_floor() > global_position.y:
		# Fell out of the world.
		var hit := HitInfo.new()
		hit.damage = 1000.0
		health.apply(hit)


## Standing still on firm ground there is nothing to move, and asking the physics costs time.
func _tick_movement(delta: float, stick: Vector2) -> void:
	if on_ground and stick == Vector2.ZERO and velocity.length_squared() < 0.0001 and not pressed(&"jump") and _jump_buffer <= 0.0:
		velocity = Vector3.ZERO
		return
	super(delta, stick)


## Feeling ahead for a stair is a physics question every step. A bot asks it only once something is in
## the way: a sixtieth of a second later than the player, which nobody can see.
func _climb_step(delta: float) -> void:
	if is_on_wall():
		super(delta)


func map_floor() -> float:
	return world.map.floor_limit if world.map else -1000.0


## Turn the wished-for way in the world into a push on the stick, for where it now faces.
func _steer() -> void:
	if wish == Vector3.ZERO:
		return
	var facing := Basis(Vector3.UP, deg_to_rad(yaw))
	script_move = Vector2(wish.dot(facing.x), wish.dot(-facing.z)).limit_length(1.0)


func hold_button(action: StringName, down_now: bool) -> void:
	if down_now:
		script_buttons[action] = true
	else:
		script_buttons.erase(action)


## Press once: up for a tick if it was down the last one.
func tap(action: StringName) -> void:
	if not _script_last.get(action, false):
		script_buttons[action] = true


func was_pressed(action: StringName) -> bool:
	return _script_last.get(action, false)


func _process(delta: float) -> void:
	_show(delta)


## Draw the body between the last two ticks.
func _show(delta: float) -> void:
	_shown.copy_from(state)
	if not down:
		var between := Engine.get_physics_interpolation_fraction()
		_shown.at = _prev_position.lerp(global_position, between)
		_shown.yaw = rad_to_deg(lerp_angle(deg_to_rad(_prev_yaw), deg_to_rad(yaw), between))
	else:
		_shown.at = global_position
	var began := Time.get_ticks_usec()
	body.show_state(_shown, delta)
	pose_usec += Time.get_ticks_usec() - began
