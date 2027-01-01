class_name Fighter
extends CharacterBody3D
## Someone who fights: the player or a bot. Everything a body can do is here, once, so both obey the same
## rules: moving, climbing, diving, guns, knife and grenades. Whoever steers it says which way to go
## (_stick), which controls are down (pressed) and where to look (yaw and pitch).
## The body moves 60 times a second.

signal footstep(surface: StringName, loudness: float)
signal landed(speed: float)
signal jumped
## A different gun is coming up.
signal weapon_changed(weapon: Weapon)
## Whichever gun is out has fired.
signal fired(shot: int, end_point: Vector3)
signal melee_started
## The blade has arrived: whether it is in somebody, and the way the cut goes.
signal knifed(hit: bool, way: Vector3)
signal grenade_started
signal grenade_thrown
signal dived
## Hit the ground for good, until revive().
signal fell(hit: HitInfo)
signal revived

const WALK_SPEED := 4.83
const SPRINT_SHARE := 1.5
const CROUCH_SHARE := 0.65
const PRONE_SHARE := 0.15
const STRAFE_SHARE := 0.8
const BACK_SHARE := 0.7
## Ground feel: how hard the feet push, how well they grip, and the speed below which grip stays constant.
const PUSH := 10.0
const GRIP := 5.5
const GRIP_FLOOR := 2.54
## With no key down the feet brake harder: a stop in about a tenth of a second.
const STOP_GRIP := 12.0
const AIR_PUSH := 1.0
const JUMP_SPEED := 6.3
const GRAVITY := 20.0
const SPRINT_SECONDS := 4.0
const SPRINT_RECOVERY := 1.0
const SPRINT_AGAIN := 0.8
## A click while running lowers the pace for this long, so the gun can come up and fire.
const SPRINT_PAUSE := 0.4

const HEIGHTS := [1.8, 1.2, 0.6]
const EYES := [1.62, 1.02, 0.36]
const CROUCH_SECONDS := 0.18
const PRONE_SECONDS := 0.38
const RADIUS := 0.34
const STEP_HEIGHT := 0.42
const MANTLE_MIN := 0.5
const MANTLE_MAX := 1.75
const MANTLE_REACH := 0.75

const DIVE_SPEED := 7.4
const DIVE_LIFT := 2.9
const DIVE_GRIP := 9.0
const DIVE_RECOVER := 0.55

const STRIDE_WALK := 1.75
const STRIDE_SPRINT := 2.35

## The knife. With a gun in hand: how long it is all busy, when the blade is in them, and how long after a
## miss. With the knife in hand: a slash from either side, and the slow strong stab.
const MELEE_SECONDS := 0.68
const MELEE_MISS_SECONDS := 0.78
const MELEE_LANDS := 0.1
const SLASH_SECONDS := 0.45
const STAB_SECONDS := 0.92
const STAB_MISS_SECONDS := 1.05
const STAB_LANDS := 0.28
const MELEE_DAMAGE := 150.0
const STAB_DAMAGE := 200.0
## Anyone this near and within this angle of where one looks is cut. A little farther and right in
## front, one steps in to them.
const MELEE_REACH := 1.9
const MELEE_ANGLE := 60.0
const MELEE_LUNGE := 3.0
const LUNGE_ANGLE := 20.0
## A click that comes during a slash or while the knife is coming out still counts this long.
const MELEE_MEMORY := 0.3
## The three weapons: main, second, and the knife everybody has.
const KNIFE_SLOT := 2
const KNIFE := preload("res://weapons/data/knife.tres")
const FRAG := preload("res://weapons/data/frag.tres")
## The most a blast moves the view, in metres.
const SHAKE := 0.04
const GRENADES := 2
const HITBOX_MASK := 0b101
## What the boots throw up in a slide, by surface.
const SLIDE_DUST := {
	&"concrete": Color(0.45, 0.43, 0.4, 0.16), &"dirt": Color(0.31, 0.24, 0.16, 0.26),
	&"wood": Color(0.38, 0.32, 0.25, 0.13), &"metal": Color(0.42, 0.43, 0.45, 0.09),
}

@onready var shape: CollisionShape3D = $Shape
@onready var health: Health = $Health
@onready var weapons: Array[Weapon] = [$Weapon, $Weapon2, _make_knife()]

## See core/teams.gd. Nobody's side is 0, and everyone may hurt them.
var team: int = 0
var display_name: String = ""
var kills: int = 0
var deaths: int = 0
var assists: int = 0
var score: int = 0
## Kills since the last death.
var streak: int = 0

## What they carry. Perks are asked for by name: has_perk(&"soft_soles").
var kit := Kit.new()
var weapon: Weapon
var slot: int = 0
## The one held before this, to go back to.
var last_slot: int = 1
var grenades: int = GRENADES
var infinite_grenades: bool = false

var recoil := Recoil.new()
## Where they look, in degrees, before recoil and sway are added.
var yaw: float = 0.0
var pitch: float = 0.0
## 0 is from the hip, 1 is fully aimed.
var aim: float = 0.0
## 0 standing, 1 crouched, 2 lying down, and everything between while moving.
var level: float = 0.0
var crouch: float = 0.0
var prone: float = 0.0
var sprinting: bool = false
var diving: bool = false
## The slide: its rules and how far along it is (core/fighter_slide.gd).
var slide: FighterSlide
## Seconds the run has gone on without a break.
var sprint_for: float = 0.0
## 0 while sprinting, 1 when the gun is up and can fire.
var gun_ready: float = 1.0
var on_ground: bool = true
var mantling: bool = false
## Dead, and lying there until revive().
var down: bool = false
## Grows by one for each step. The gun and head bob follow it, so they match the sound.
var stride: float = 0.0
## Seconds since the knife came out, or since the grenade pin was pulled. Negative when not doing it.
var melee_time: float = -1.0
var cook_time: float = -1.0
## What the use key would work here, and what it is working on now.
var usable: Usable
var using: Usable
## True while a menu is open or a match has not begun. Letting go also clears click-to-aim, click-to-crouch
## and lying down.
var frozen: bool = false:
	set(value):
		frozen = value
		_aim_toggled = false
		_crouch_toggled = false
		_just_thawed = not value
## True until the first tick after a menu closes, so a tap on its button is not a shot.
var _just_thawed: bool = false

## Bots and test runs steer through these instead of the keyboard.
var scripted: bool = false
var script_move := Vector2.ZERO
var script_buttons := {}
var _script_last := {}

## What can be seen of them from outside, brought up to date at the end of every tick.
var state := BodyState.new()

## Steps and shots sound close and full to the one whose ears these are.
var own_ears: bool = false

var _shape: CylinderShape3D
var _sprint_left: float = SPRINT_SECONDS
var _sprint_pause: float = 0.0
## Ran until out of breath: the key has to be let go before running again.
var _run_out: bool = false
var _aim_toggled: bool = false
var _crouch_toggled: bool = false
var _lie_down: bool = false
var _dive_recover: float = 0.0
var _scrape: SlideSound
var _was_sliding: bool = false
var _braking: bool = false
var _scrape_left: float = 0.0
## Where the body and eyes were a tick ago, to draw them smoothly between ticks.
var _prev_position := Vector3.ZERO
var _prev_eye: float = EYES[0]
## The height of the eyes the hitboxes were last fitted to.
var _boxes_eye: float = EYES[0]
var _fall_speed: float = 0.0
var _air_time: float = 0.0
## Height of the last ground stood on.
var _ground_y: float = 0.0
var _jump_buffer: float = 0.0
var _last_step: int = 0
var _mantle_from := Vector3.ZERO
var _mantle_to := Vector3.ZERO
var _mantle_time: float = 0.0
var _mantle_length: float = 0.0
var _next_slot: int = 0
var _bolt_left: float = 0.0
var _melee_done: bool = true
## Which cut is being made, how long it takes, and whether it is in somebody.
var melee_kind: StringName = &"quick"
var melee_length: float = MELEE_SECONDS
var melee_hit: bool = false
var _melee_asked: float = 0.0
var _stab_asked: bool = false
var _melee_target: Hitbox
var _from_right: bool = true
## A click made while changing weapons, to fire as soon as the new one is up.
var _click_waiting: bool = false
## Seconds the throwing hand is still busy.
var throw_left: float = 0.0
## Throwing, gadgets, what gets to them and Last Word (gear/fighter_gear.gd).
var gear: FighterGear


## Here and not in _ready: a replay's puppet is a fighter too, and never gets that far.
func _init() -> void:
	gear = FighterGear.new(self)
	slide = FighterSlide.new(self)


func _ready() -> void:
	add_to_group(&"fighters")
	collision_layer = 2
	collision_mask = 1
	floor_max_angle = deg_to_rad(47.0)
	floor_snap_length = STEP_HEIGHT
	_shape = CylinderShape3D.new()
	_shape.radius = RADIUS
	shape.shape = _shape
	_fit_body()
	health.fighter = self
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	for gun in weapons:
		gun.shooter = self
		gun.get_muzzle_ray = view
		gun.fired.connect(_on_fired)
		gun.lowered.connect(_on_lowered)
		gun.action_worked.connect(_on_action_worked)
	spare_own_boxes()
	weapon = weapons[0]
	teleport(global_transform)


## Bullets start inside the shooter's own head, so they must ignore the shooter's body. Call it again
## when the body gets new hitboxes.
func spare_own_boxes() -> void:
	var skip: Array[RID] = []
	for box in find_children("*", "Hitbox", true, false):
		skip.append((box as Hitbox).get_rid())
	for gun in weapons:
		gun.ignore = skip


func teleport(to: Transform3D) -> void:
	global_position = to.origin
	velocity = Vector3.ZERO
	_prev_position = global_position
	_ground_y = global_position.y
	yaw = rad_to_deg(to.basis.get_euler().y)
	pitch = 0.0
	recoil.clear()
	mantling = false
	diving = false
	_dive_recover = 0.0
	_lie_down = false
	slide.clear()
	_prev_eye = eye_height()


func _make_knife() -> Weapon:
	var blade := Weapon.new()
	blade.name = "Knife"
	blade.data = KNIFE
	add_child(blade)
	return blade


## Is the knife the weapon in hand?
func knife_out() -> bool:
	return slot == KNIFE_SLOT


## Where the eyes are. Bullets leave from here.
func eyes() -> Vector3:
	return global_position + Vector3.UP * eye_height()


## How far above the feet the eyes are: by stance, and lower still in a slide.
func eye_height() -> float:
	var usual := _between(EYES)
	return minf(usual, lerpf(usual, FighterSlide.EYE, smoothstep(0.0, 1.0, slide.low)))


## The eyes and which way they point. Forward is -Z. Bullets and grenades follow this.
func view() -> Transform3D:
	var turn := Vector3(deg_to_rad(pitch + recoil.angle.y), deg_to_rad(yaw - recoil.angle.x), 0.0)
	return Transform3D(Basis.from_euler(turn), eyes())


# ---------------------------------------------------------------- what the one in charge fills in

## Once a tick, before anything moves. A bot decides here what to do.
func _think(_delta: float) -> void:
	pass


## Which way to go: x right, y forward, at most 1 long.
func _stick() -> Vector2:
	return Vector2.ZERO if frozen else script_move


## Is this control down? Names are the actions in core/input_setup.gd.
func pressed(action: StringName) -> bool:
	return not frozen and script_buttons.get(action, false)


## Did it go down this very tick?
func just_pressed(action: StringName) -> bool:
	return not frozen and not _just_thawed and script_buttons.get(action, false) and not _script_last.get(action, false)


## A telescopic sight drifts and breath runs out: only for people.
func _tick_breath(_delta: float) -> void:
	pass


func _tick_recoil(delta: float) -> void:
	recoil.update(delta)


## The body moved up or down a step in one go.
func _smooth_step(height: float) -> void:
	_prev_position.y += height


## The body took a knock, such as landing.
func _jolt(_strength: float) -> void:
	pass


## The body is now this tall: move the hitboxes with it.
func _fit_boxes(_height: float) -> void:
	pass


# ---------------------------------------------------------------- weapons in hand

## Take up everything in this kit, the main gun in hand.
func equip(with: Kit) -> void:
	kit = with
	gear.refill()
	give(KNIFE_SLOT, KNIFE)
	give(1, kit.second())
	give(0, kit.first())


func has_perk(perk: StringName) -> bool:
	return kit.has_perk(perk)


## Put a gun in a slot: 0 is the main weapon, 1 the second. If that slot is out, it comes up at once.
func give(to_slot: int, gun: WeaponData) -> void:
	weapons[to_slot].equip(Gear.tune(gun, kit))
	if to_slot == slot:
		_draw(to_slot)


## That gun up at once, without putting the other away first.
func draw_now(to_slot: int) -> void:
	weapon.cancel_reload()
	_draw(to_slot)


func switch_to(to_slot: int) -> void:
	if to_slot == _next_slot or weapons[to_slot].data == null or gear.last_stand:
		return
	_next_slot = to_slot
	_click_waiting = false
	if weapon.is_out():
		weapon.lower()
	elif weapon.state == Weapon.State.LOWERING and to_slot == slot:
		# Changed their mind before it was gone.
		weapon.raise()


func _on_lowered() -> void:
	_draw(_next_slot)


func _draw(to_slot: int) -> void:
	if to_slot != slot:
		last_slot = slot
	slot = to_slot
	_next_slot = to_slot
	weapon = weapons[to_slot]
	aim = 0.0
	_bolt_left = 0.0
	weapon.raise()
	weapon_changed.emit(weapon)


## Hands are doing something else, so the gun has to wait. A knife does not stop the legs: for them it
## does not count.
func hands_busy(with_knife: bool = true) -> bool:
	return (with_knife and melee_time >= 0.0) or cook_time >= 0.0 or throw_left > 0.0 or gear.busy() or diving or _dive_recover > 0.0 or mantling or using != null


func _on_fired(shot: int, end_point: Vector3) -> void:
	recoil.kick(weapon.data, Attachments.kick_share(self))
	Sfx.shot(weapon.sound_id(), eyes(), own_ears)
	state.shots += 1
	fired.emit(shot, end_point)


## A bolt has to be worked by hand, so the eye leaves a telescopic sight.
func _on_action_worked(duration: float) -> void:
	if weapon.data.scoped:
		_bolt_left = duration * 0.85


# ---------------------------------------------------------------- 60 times a second

func _physics_process(delta: float) -> void:
	_prev_position = global_position
	_prev_eye = eye_height()
	if down:
		_tick_down(delta)
		_note_state()
		return
	_think(delta)
	gear.tick(delta)
	_tick_use(delta)
	var stick := Vector2.ZERO if using and using.kneel else _stick()
	_tick_recoil(delta)
	_tick_hands(delta)
	_tick_stance(delta, stick)
	_tick_aim(delta)
	if mantling:
		_tick_mantle(delta)
	else:
		_tick_movement(delta, stick)
	_tick_weapon()
	_tick_slide_signs(delta)
	_just_thawed = false
	if scripted:
		_script_last = script_buttons.duplicate()
	_note_state()


func _note_state() -> void:
	state.at = global_position
	state.velocity = velocity
	state.yaw = yaw
	state.pitch = pitch
	state.level = level
	state.aim = aim
	state.sprinting = sprinting
	state.on_ground = on_ground
	state.mantling = mantling
	state.diving = diving
	state.sliding = slide.on
	state.slide = slide.low
	state.down = down
	state.gun = weapon.data.key if weapon.data else &""
	state.gun_state = weapon.state
	state.reload = weapon.reload_elapsed / maxf(weapon.reload_length, 0.01) if weapon.state == Weapon.State.RELOADING else 0.0
	state.cooking = cook_time >= 0.0
	state.using = using != null
	state.held = gear.held
	state.last_stand = gear.last_stand
	state.blind = gear.effects.blind()
	state.daze = maxf(gear.effects.daze(), gear.effects.choke_now())


func _tick_stance(delta: float, stick: Vector2) -> void:
	var want_crouch := pressed(&"crouch")
	var crouch_tapped := just_pressed(&"crouch")
	var toggles := not Settings.on(&"hold_to_crouch") and not scripted
	# Just out of a slide with the key still down: that is a wish to stay down.
	if _was_sliding and not slide.on and toggles and want_crouch:
		_crouch_toggled = true
	_was_sliding = slide.on
	# Running and then crouching slides. Running and then lying down is a dive.
	if crouch_tapped and sprinting:
		slide.ask()
	if toggles:
		if crouch_tapped and not sprinting:
			_crouch_toggled = not _crouch_toggled or _lie_down
		want_crouch = _crouch_toggled
	var prone_tapped := just_pressed(&"prone")
	if sprinting and on_ground and prone_tapped:
		slide.due(delta)
		_dive()
	elif slide.due(delta):
		_start_slide()
	elif _dive_recover <= 0.0 and not diving:
		if prone_tapped:
			_lie_down = not _lie_down
			slide.end()
		elif crouch_tapped:
			_lie_down = false
	# Asked for and never started: then it was an ordinary crouch.
	if slide.lapsed(delta) and toggles and sprinting:
		_crouch_toggled = true
	if slide.coming():
		want_crouch = false

	_tick_sprint(delta, stick, want_crouch)
	if gear.last_stand:
		_lie_down = true
		slide.end()

	var kneeling := using != null and using.kneel
	var target := 1.0 if kneeling or slide.on or slide.falling else (2.0 if _lie_down else (1.0 if want_crouch else 0.0))
	var rate := 1.0 / (PRONE_SECONDS if level > 1.0 or target > 1.0 and level >= 1.0 else CROUCH_SECONDS)
	if diving:
		rate = 1.0 / 0.16
	elif slide.on:
		rate = 1.0 / FighterSlide.SINK
	if target < level and not _room_for(target):
		target = 1.0 if _room_for(1.0) else 2.0
	level = move_toward(level, target, rate * delta)
	_fit_body()


func _start_slide() -> void:
	slide.start()
	sprinting = false
	_lie_down = false
	_crouch_toggled = false
	_sprint_left = maxf(_sprint_left - FighterSlide.BREATH, 0.0)
	state.slides += 1
	Sfx.land(_floor_surface(), global_position, 0.3)


## Dust off the boots and the scrape, for as long as it goes on.
func _tick_slide_signs(delta: float) -> void:
	if slide.on:
		_scrape_left -= delta
		if _scrape_left <= 0.0 and slide.pace > 4.0:
			_scrape_left = 0.05
			var surface := _floor_surface()
			var at := global_position + slide.way * 0.75 + Vector3.UP * 0.08
			Fx.puff(at, (Vector3.UP * 0.35 - slide.way * 0.45), 0.42 * slide.pace / slide.top, SLIDE_DUST.get(surface, SLIDE_DUST[&"concrete"]))
		if _scrape == null:
			_scrape = SlideSound.new(own_ears)
			add_child(_scrape)
		_scrape.run(_floor_surface(), slide.pace / maxf(slide.top, 0.1))
	elif _scrape:
		_scrape.stop()


func _tick_sprint(delta: float, stick: Vector2, want_crouch: bool) -> void:
	var blade := knife_out()
	if just_pressed(&"fire") and not blade:
		_sprint_pause = SPRINT_PAUSE
	_sprint_pause -= delta
	var wanted := pressed(&"sprint") and stick.y > 0.5 and absf(stick.x) < 0.8 and _sprint_pause <= 0.0 \
			and (blade or not pressed(&"fire") and not _wants_aim()) and not hands_busy(false) \
			and gear.effects.daze() < 0.3 and not gear.last_stand and not slide.on and not slide.falling
	if wanted and weapon.state == Weapon.State.RELOADING:
		if weapon.reload_can_be_cut():
			weapon.cancel_reload()
		else:
			wanted = false
	var sprint_tapped := just_pressed(&"sprint")
	if wanted and _lie_down and not sprint_tapped:
		# Still holding the key from before a dive is not a wish to get up.
		wanted = false
	if wanted and level > 0.0:
		# Sprinting stands you up, unless a crouch key is being held.
		_lie_down = false
		wanted = not (want_crouch and pressed(&"crouch"))
		if wanted:
			_crouch_toggled = false
	if not pressed(&"sprint"):
		_run_out = false
	if sprinting:
		_sprint_left -= delta
		_run_out = _sprint_left <= 0.0
		sprinting = wanted and not _run_out
	else:
		if not slide.on:
			_sprint_left = minf(_sprint_left + delta * SPRINT_RECOVERY, sprint_most())
		sprinting = wanted and not _run_out and _sprint_left > SPRINT_AGAIN and on_ground and level < 0.5
	sprint_for = sprint_for + delta if sprinting else 0.0


## The pace of a flat-out run with this gun.
func sprint_pace() -> float:
	var top := WALK_SPEED * SPRINT_SHARE * gear.effects.move_share() * weapon.data.move_multiplier
	return top * Gear.LIGHT_KIT_PACE if has_perk(&"light_kit") else top


## Seconds of running in one breath.
func sprint_most() -> float:
	return SPRINT_SECONDS * (2.0 if has_perk(&"long_legs") else 1.0)


## Rested, as at the start of a life.
func catch_breath() -> void:
	_sprint_left = sprint_most()


func _wants_aim() -> bool:
	return _aim_toggled if not Settings.on(&"hold_to_aim") and not scripted else pressed(&"aim")


## What the eye gets for a share of the aim: one pull that starts at once and ends softly. The camera, the
## gun and its sway all follow it, so they arrive together.
static func eased_aim(share: float) -> float:
	return lerpf(smoothstep(0.0, 1.0, share), share * (2.0 - share), 0.6)


func _tick_aim(delta: float) -> void:
	if not Settings.on(&"hold_to_aim") and not scripted and just_pressed(&"aim"):
		_aim_toggled = not _aim_toggled
	_bolt_left -= delta
	gun_ready = move_toward(gun_ready, 0.0 if sprinting or hands_busy(false) else 1.0, delta / weapon.data.sprint_out_time)
	var can_aim := _wants_aim() and not knife_out() and melee_time < 0.0 and gun_ready > 0.15 \
			and weapon.state == Weapon.State.READY and _bolt_left <= 0.0
	if can_aim:
		aim = move_toward(aim, 1.0, delta / weapon.data.aim_time)
	else:
		aim = move_toward(aim, 0.0, delta / (weapon.data.aim_time * 0.75))
	_tick_breath(delta)


func _tick_movement(delta: float, stick: Vector2) -> void:
	if just_pressed(&"jump"):
		_jump_buffer = 0.12
	_jump_buffer -= delta
	if diving or _dive_recover > 0.0 or gear.last_stand:
		stick = Vector2.ZERO

	var facing := Basis(Vector3.UP, deg_to_rad(yaw))
	var push := stick.limit_length(1.0)
	var wish := (facing * Vector3(push.x, 0.0, -push.y)).normalized()
	var top := _top_speed(push)
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	if slide.on and _jump_buffer > 0.0:
		# Out of the slide and into the air, at no more than sprint pace.
		_jump_buffer = 0.0
		if on_ground and _room_for(0.0):
			flat = slide.way * minf(slide.pace, sprint_pace())
			velocity = Vector3(flat.x, velocity.y, flat.z)
			slide.end()
			_jump()
	if on_ground:
		_ground_y = global_position.y
		if slide.on:
			flat = slide.advance(delta)
		else:
			# A lunge at somebody keeps its pace until the blade is there.
			_braking = push == Vector2.ZERO and not (melee_time >= 0.0 and melee_time < MELEE_LANDS)
			flat = _grip(flat, delta)
			_braking = false
			flat = _push(flat, wish, top, PUSH, delta)
		velocity.y = 0.0
	else:
		var before := flat.length()
		flat = _push(flat, wish, top, AIR_PUSH, delta).limit_length(maxf(before, top))
		velocity.y -= GRAVITY * delta
	velocity.x = flat.x
	velocity.z = flat.z

	if _jump_buffer > 0.0:
		if stick.y > 0.3 and level < 1.5 and _try_mantle(facing):
			_jump_buffer = 0.0
			return
		if on_ground and level > 0.5:
			# The first press gets you up. The next one jumps.
			_jump_buffer = 0.0
			_crouch_toggled = false
			if _dive_recover <= 0.0:
				_lie_down = false
		elif on_ground:
			_jump_buffer = 0.0
			_jump()
	elif not on_ground and not diving and pressed(&"jump") and stick.y > 0.3 and _try_mantle(facing):
		return

	_fall_speed = -velocity.y
	var was_on_ground := on_ground
	if on_ground:
		_climb_step(delta)
	var height := global_position.y
	move_and_slide()
	on_ground = is_on_floor()
	if was_on_ground and not on_ground and velocity.y <= 0.0:
		on_ground = _step_down()
	if was_on_ground and on_ground and velocity.y <= 0.0:
		var drop := global_position.y - height
		if absf(drop) > 0.06 and (not is_on_floor() or get_floor_normal().y > 0.99):
			_smooth_step(drop)
	slide.after_move(Vector2(global_position.x - _prev_position.x, global_position.z - _prev_position.z).length(), delta)
	if on_ground:
		slide.falling = false
	if on_ground and not was_on_ground:
		_on_landed()
	_air_time = 0.0 if on_ground else _air_time + delta
	_tick_steps(delta)


func _jump() -> void:
	velocity.y = JUMP_SPEED
	on_ground = false
	jumped.emit()
	Sfx.footstep(_floor_surface(), global_position, 0.8, own_ears)


func _top_speed(push: Vector2) -> float:
	if push == Vector2.ZERO:
		return 0.0
	var ahead := push.y * (1.0 if push.y > 0.0 else BACK_SHARE)
	var top := WALK_SPEED * Vector2(push.x * STRAFE_SHARE, ahead).length()
	if sprinting:
		top *= SPRINT_SHARE
	top *= lerpf(lerpf(1.0, CROUCH_SHARE, crouch), PRONE_SHARE, prone)
	if has_perk(&"light_kit"):
		top *= Gear.LIGHT_KIT_PACE
	return top * gear.effects.move_share() * weapon.data.move_multiplier * lerpf(1.0, weapon.data.aim_move_multiplier, aim)


func _grip(flat: Vector3, delta: float) -> Vector3:
	var speed := flat.length()
	if speed < 0.01:
		return Vector3.ZERO
	var strength := DIVE_GRIP if diving or _dive_recover > 0.0 else (STOP_GRIP if _braking else GRIP)
	return flat * maxf(speed - maxf(speed, GRIP_FLOOR) * strength * delta, 0.0) / speed


func _push(flat: Vector3, wish: Vector3, top: float, strength: float, delta: float) -> Vector3:
	var missing := top - flat.dot(wish)
	if missing <= 0.0:
		return flat
	# At a crawl the feet still have to beat the grip, or they would never get going.
	return flat + wish * minf(strength * maxf(top, GRIP_FLOOR) * delta, missing)


func _tick_steps(delta: float) -> void:
	var speed := Vector2(velocity.x, velocity.z).length()
	if not on_ground or speed < 0.4 or diving or _dive_recover > 0.0 or slide.on:
		return
	var fast := clampf((speed - WALK_SPEED) / (WALK_SPEED * (SPRINT_SHARE - 1.0)), 0.0, 1.0)
	stride += speed * delta / lerpf(lerpf(STRIDE_WALK, STRIDE_SPRINT, fast), 0.7, prone)
	if int(stride) == _last_step:
		return
	_last_step = int(stride)
	var loudness := clampf(speed / (WALK_SPEED * SPRINT_SHARE), 0.2, 1.0) * lerpf(1.0, 0.45, crouch)
	var surface := _floor_surface()
	if has_perk(&"soft_soles"):
		# Nobody else hears a thing; their own boots only whisper.
		if own_ears:
			Sfx.footstep(surface, global_position, loudness * 0.2, true)
		return
	footstep.emit(surface, loudness)
	Sfx.footstep(surface, global_position, loudness, own_ears)


func _tick_weapon() -> void:
	if just_pressed(&"weapon_1"):
		switch_to(0)
	elif just_pressed(&"weapon_2"):
		switch_to(1)
	elif just_pressed(&"weapon_3"):
		# Once more on the knife's key goes back to the gun.
		switch_to(last_slot if _next_slot == KNIFE_SLOT else KNIFE_SLOT)
	elif just_pressed(&"weapon_last"):
		switch_to(last_slot)
	var changing := slot != _next_slot or not weapon.is_out() or weapon.state == Weapon.State.RAISING
	weapon.trigger = pressed(&"fire") and not knife_out()
	if knife_out():
		_click_waiting = false
	elif just_pressed(&"fire"):
		# Coming out of a sprint, the click waits for the gun to come up; so does one made while changing.
		_click_waiting = changing
		weapon.pull_trigger(weapon.data.sprint_out_time + 0.1 if gun_ready < 1.0 and not hands_busy() else Weapon.TAP_MEMORY)
	if _click_waiting and slot == _next_slot and weapon.state == Weapon.State.READY:
		_click_waiting = false
		weapon.pull_trigger()
	weapon.blocked = gun_ready < 1.0 or hands_busy()
	weapon.aim = aim
	weapon.airborne = not on_ground
	weapon.crouched = level > 0.5
	weapon.prone = level > 1.5
	weapon.moving = clampf(Vector2(velocity.x, velocity.z).length() / WALK_SPEED, 0.0, 1.3)
	if just_pressed(&"reload") and not hands_busy():
		weapon.start_reload()


# ---------------------------------------------------------------- using things

func _tick_use(delta: float) -> void:
	if using:
		if not is_instance_valid(using):
			using = null
		elif not pressed(&"interact") or not using.open_to(self) or using.suits(self) < 0.0:
			_stop_using()
		elif using.advance(delta):
			var done := using
			using = null
			done.finish()
		return
	# Bots look only when they press the key; for the player there is a prompt to show.
	usable = Usable.best_for(self) if (own_ears or pressed(&"interact")) and not hands_busy() else null
	if usable and (just_pressed(&"interact") or not own_ears):
		using = usable
		usable = null
		weapon.cancel_reload()
		using.begin(self)


func _stop_using() -> void:
	if is_instance_valid(using):
		using.give_up()
	using = null


# ---------------------------------------------------------------- knife and grenades

func _tick_hands(delta: float) -> void:
	throw_left -= delta
	_dive_recover -= delta
	_tick_melee(delta)
	gear.tick_throwing(delta)
	gear.tick_gadget(delta)


func _tick_melee(delta: float) -> void:
	var blade := knife_out()
	_melee_asked -= delta
	if just_pressed(&"melee") or blade and just_pressed(&"fire"):
		_melee_asked = MELEE_MEMORY
		_stab_asked = false
	elif blade and just_pressed(&"aim"):
		_melee_asked = MELEE_MEMORY
		_stab_asked = true
	if melee_time >= 0.0:
		melee_time += delta
		if not _melee_done and melee_time >= (STAB_LANDS if melee_kind == &"stab" else MELEE_LANDS):
			_melee_done = true
			_land_blade()
		if melee_time >= melee_length:
			melee_time = -1.0
	if melee_time < 0.0 and _melee_asked > 0.0 and _can_knife():
		_start_melee()


func _can_knife() -> bool:
	if hands_busy() or gear.last_stand:
		return false
	# Taken out as the weapon, it cuts only once it is out.
	return not knife_out() or weapon.state == Weapon.State.READY and slot == _next_slot


func _start_melee() -> void:
	_melee_asked = 0.0
	if not knife_out():
		melee_kind = &"quick"
		melee_length = MELEE_SECONDS
	elif _stab_asked:
		melee_kind = &"stab"
		melee_length = STAB_SECONDS
	else:
		melee_kind = &"slash_right" if _from_right else &"slash_left"
		melee_length = SLASH_SECONDS
		_from_right = not _from_right
	melee_time = 0.0
	melee_hit = false
	_melee_done = false
	_melee_target = _knife_target(MELEE_REACH, MELEE_ANGLE)
	if _melee_target == null:
		_melee_target = _knife_target(MELEE_LUNGE, LUNGE_ANGLE)
		if _melee_target:
			_lunge(_melee_target)
	state.stabs += 1
	state.stab_kind = melee_kind
	weapon.cancel_reload()
	melee_started.emit()
	own_sound(&"knife_swing")


## A noise this fighter makes: in the ears for yourself, from where they stand for everybody else.
func own_sound(sound: StringName) -> void:
	if own_ears:
		Sfx.play(sound)
	else:
		Sfx.play_at(sound, eyes())


## A short, soft step to somebody just out of reach.
func _lunge(target: Hitbox) -> void:
	var gap := _middle(target) - global_position
	gap.y = 0.0
	if gap.length() < 1.3 or not on_ground:
		return
	if slide.on:
		slide.way = slide.way.slerp(gap.normalized(), 0.6)
	else:
		velocity += gap.normalized() * minf((gap.length() - 1.2) * 6.0, 5.5)


## The blade arrives: whoever was in reach when it set out or is now.
func _land_blade() -> void:
	var stab := melee_kind == &"stab"
	var target := _knife_target(MELEE_REACH, MELEE_ANGLE)
	# Running past, they may be a step behind by the time the blade is there.
	if target == null and is_instance_valid(_melee_target) and not _is_corpse(_melee_target) \
			and _middle(_melee_target).distance_to(eyes()) < MELEE_REACH + 0.9 and _clear_to(_middle(_melee_target)):
		target = _melee_target
	var eye := view()
	var side := -eye.basis.x if melee_kind in [&"quick", &"slash_right"] else eye.basis.x
	var cut := -eye.basis.z if stab else (side * 0.8 - eye.basis.z * 0.6).normalized()
	if target:
		melee_hit = true
		_cut(target, cut, STAB_DAMAGE if stab else MELEE_DAMAGE)
	else:
		melee_length = STAB_MISS_SECONDS if stab else (MELEE_MISS_SECONDS if melee_kind == &"quick" else SLASH_SECONDS)
		_scratch()
	Hazards.slashed(get_tree(), eye.origin, -eye.basis.z)
	knifed.emit(melee_hit, cut)


func _cut(box: Hitbox, way: Vector3, damage: float) -> void:
	var eye := view()
	var hit := HitInfo.new()
	hit.kind = &"knife"
	hit.damage = damage
	hit.position = _middle(box).lerp(eye.origin - eye.basis.z * 0.9, 0.25)
	hit.direction = way
	hit.normal = -way
	hit.surface = box.surface
	hit.shooter = self
	var report := ShotReport.new()
	report.add(box.take_hit(hit), hit)
	report.tell(self)
	# Blood along the way the blade went.
	for along: float in [-0.14, 0.0, 0.14]:
		Fx.impact(hit.position + way * along, hit.normal, hit.surface, way, box)
	own_sound(&"knife_hit")


## Nobody there: a wall close in front is scratched.
func _scratch() -> void:
	var eye := view()
	var wall := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye.origin, eye.origin - eye.basis.z * 1.3, 1))
	if not wall.is_empty():
		var surface := Surface.of(wall.collider)
		Sfx.play_at(&"knife_wall", wall.position)
		Fx.impact(wall.position, wall.normal, surface, -eye.basis.z, wall.collider)


## The nearest body no farther than reach and no more than angle degrees off where one looks, that
## can be seen. Never through a wall.
func _knife_target(reach: float, angle: float) -> Hitbox:
	var ball := SphereShape3D.new()
	ball.radius = reach + 0.5
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = ball
	query.transform = Transform3D(Basis.IDENTITY, global_position + Vector3.UP * 1.0)
	query.collision_mask = HITBOX_MASK & ~1
	query.collide_with_areas = true
	query.collide_with_bodies = false
	query.exclude = weapon.ignore
	var eye := view()
	var ahead := Vector2(-eye.basis.z.x, -eye.basis.z.z).normalized()
	var best: Hitbox = null
	var nearest := reach
	for found: Dictionary in get_world_3d().direct_space_state.intersect_shape(query, 64):
		var box := found.collider as Hitbox
		if box == null or _is_corpse(box) or _is_friend(box):
			continue
		var middle := _middle(box)
		var flat := Vector2(middle.x - global_position.x, middle.z - global_position.z)
		var far := flat.length()
		var up := middle.y - global_position.y
		if far >= nearest or up < -0.8 or up > 2.3:
			continue
		# Right against them the angle means little.
		if far > 0.5 and absf(ahead.angle_to(flat)) > deg_to_rad(angle):
			continue
		if not _clear_to(middle):
			continue
		nearest = far
		best = box
	return best


func _middle(box: Hitbox) -> Vector3:
	for child in box.get_children():
		if child is CollisionShape3D:
			return (child as CollisionShape3D).global_position
	return box.global_position


func _clear_to(point: Vector3) -> bool:
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eyes(), point, 1)).is_empty()


func _is_friend(box: Hitbox) -> bool:
	var other := box.health.fighter if box.health else null
	return team != 0 and other != null and other.team == team


## A range target has no health of its own, so it is never dead.
func _is_corpse(box: Hitbox) -> bool:
	return box.health != null and box.health.dead


# ---------------------------------------------------------------- the body

func _fit_body() -> void:
	crouch = clampf(level, 0.0, 1.0)
	prone = clampf(level - 1.0, 0.0, 1.0)
	var height := _between(HEIGHTS)
	# A slide is under low things from its first instant.
	if slide.on:
		height = minf(height, HEIGHTS[1])
	var eye := eye_height()
	if not is_equal_approx(height, _shape.height) or not is_equal_approx(eye, _boxes_eye):
		_shape.height = height
		shape.position.y = height * 0.5
		_boxes_eye = eye
		_fit_boxes(height)


func _between(values: Array) -> float:
	return lerpf(lerpf(values[0], values[1], crouch), values[2], prone)


func _room_for(new_level: float) -> bool:
	var tall := lerpf(lerpf(HEIGHTS[0], HEIGHTS[1], clampf(new_level, 0.0, 1.0)), HEIGHTS[2], clampf(new_level - 1.0, 0.0, 1.0))
	return not test_move(global_transform, Vector3.UP * (tall - _shape.height + 0.01))


## From a sprint, throw yourself forward and land flat.
func _dive() -> void:
	diving = true
	sprinting = false
	_lie_down = true
	_crouch_toggled = false
	on_ground = false
	weapon.cancel_reload()
	velocity = -Basis(Vector3.UP, deg_to_rad(yaw)).z * DIVE_SPEED + Vector3.UP * DIVE_LIFT
	dived.emit()
	own_sound(&"dive")


## Stairs and kerbs: if something low blocks the way, lift the body onto it.
func _climb_step(delta: float) -> void:
	var motion := Vector3(velocity.x, 0.0, velocity.z) * delta
	if motion.length_squared() < 0.000001 or not test_move(global_transform, motion):
		return
	var lift := Vector3.UP * STEP_HEIGHT
	if test_move(global_transform, lift):
		return
	var ahead := motion.normalized() * maxf(motion.length(), 0.08)
	var raised := global_transform.translated(lift)
	if test_move(raised, ahead):
		return
	var landing := KinematicCollision3D.new()
	if not test_move(raised.translated(ahead), -lift, landing):
		return
	var gain := STEP_HEIGHT - landing.get_travel().length()
	if gain < 0.02 or landing.get_normal().y < 0.7:
		return
	global_position.y += gain
	_smooth_step(gain)


## Godot lets go of the floor at sharp stair edges, so follow the steps down ourselves.
func _step_down() -> bool:
	var landing := KinematicCollision3D.new()
	if not test_move(global_transform, Vector3.DOWN * STEP_HEIGHT, landing):
		return false
	if landing.get_normal().y < 0.7:
		# Touching an edge gives a slanted answer, so look at the top just past that edge.
		var touch := landing.get_position()
		var outward := Vector3(touch.x - global_position.x, 0.0, touch.z - global_position.z).normalized() * 0.03
		var from := touch + outward + Vector3.UP * 0.1
		var under := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.2, 1))
		if under.is_empty() or under.normal.y < 0.7:
			return false
	global_position += landing.get_travel()
	velocity.y = 0.0
	return true


func _try_mantle(facing: Basis) -> bool:
	var space := get_world_3d().direct_space_state
	var ahead := -facing.z
	var feet := global_position
	# Something solid in front, somewhere between knee and chest.
	var wall := {}
	for height: float in [0.45, 0.9, 1.35]:
		var from := feet + Vector3.UP * height
		wall = space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + ahead * (RADIUS + MANTLE_REACH), 1))
		if not wall.is_empty() and absf(wall.normal.y) < 0.4:
			break
		wall = {}
	if wall.is_empty() or ahead.dot(-wall.normal) < 0.6:
		return false
	# Find the top of it.
	var over: Vector3 = Vector3(wall.position.x, feet.y + MANTLE_MAX + 0.1, wall.position.z) - wall.normal * 0.2
	var top := space.intersect_ray(PhysicsRayQueryParameters3D.create(over, over + Vector3.DOWN * (MANTLE_MAX + 0.1 - MANTLE_MIN), 1))
	if top.is_empty() or top.normal.y < 0.8:
		return false
	var rise: float = top.position.y - feet.y
	# Measured from the ground too, or a jump would add a metre to the reach.
	if rise < MANTLE_MIN or rise > MANTLE_MAX or top.position.y - _ground_y > MANTLE_MAX + 0.05:
		return false
	# Is there room to be there, at least crouched?
	var spot: Vector3 = Vector3(top.position.x, top.position.y + 0.03, top.position.z) - wall.normal * 0.12
	var room := CylinderShape3D.new()
	room.radius = RADIUS * 0.9
	room.height = HEIGHTS[1] - 0.05
	var query := PhysicsShapeQueryParameters3D.new()
	query.shape = room
	query.transform = Transform3D(Basis.IDENTITY, spot + Vector3.UP * (HEIGHTS[1] * 0.5))
	# Everything that stops this body counts, including the edge of the map.
	query.collision_mask = collision_mask
	if not space.intersect_shape(query, 1).is_empty():
		return false
	mantling = true
	slide.end()
	_mantle_from = feet
	_mantle_to = spot
	_mantle_time = 0.0
	_mantle_length = lerpf(0.28, 0.52, (rise - MANTLE_MIN) / (MANTLE_MAX - MANTLE_MIN))
	velocity = Vector3.ZERO
	weapon.cancel_reload()
	query.transform.origin = spot + Vector3.UP * (HEIGHTS[0] * 0.5)
	room.height = HEIGHTS[0] - 0.05
	if not space.intersect_shape(query, 1).is_empty():
		level = maxf(level, 1.0)
		_fit_body()
	Sfx.play_at(&"mantle", global_position)
	return true


func _tick_mantle(delta: float) -> void:
	_mantle_time += delta
	var t := clampf(_mantle_time / _mantle_length, 0.0, 1.0)
	# Up first, then forward.
	var up := ease(clampf(t / 0.7, 0.0, 1.0), 0.45)
	var along := smoothstep(0.35, 1.0, t)
	global_position = Vector3(
		lerpf(_mantle_from.x, _mantle_to.x, along),
		lerpf(_mantle_from.y, _mantle_to.y, up),
		lerpf(_mantle_from.z, _mantle_to.z, along))
	if t >= 1.0:
		mantling = false
		on_ground = true
		velocity = -Basis(Vector3.UP, deg_to_rad(yaw)).z * 2.0
		_jolt(0.9)
		Sfx.footstep(_floor_surface(), global_position, 0.7, own_ears)


func _floor_surface() -> StringName:
	var from := global_position + Vector3.UP * 0.3
	var found := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, from + Vector3.DOWN * 0.9, 1))
	return Surface.of(found.get("collider"))


func _on_landed() -> void:
	if diving:
		diving = false
		_dive_recover = DIVE_RECOVER
		_jolt(1.6)
		landed.emit(_fall_speed)
		Sfx.land(_floor_surface(), global_position, 0.9)
		return
	if _air_time < 0.12:
		return
	_jolt(clampf(_fall_speed * 0.28, 0.4, 3.2))
	landed.emit(_fall_speed)
	Sfx.land(_floor_surface(), global_position, clampf(_fall_speed / 11.0, 0.2, 1.0))


# ---------------------------------------------------------------- hurt, dead and back

func _on_damaged(hit: HitInfo) -> void:
	state.hurts += 1
	state.hit_way = hit.direction
	state.hit_zone = hit.zone
	state.hit_force = clampf(hit.damage / 50.0, 0.4, 3.0)
	state.hit_at = hit.position
	state.hit_kind = BodyState.kind_of(hit)


func _on_died(hit: HitInfo) -> void:
	down = true
	deaths += 1
	streak = 0
	collision_layer = 0
	sprinting = false
	diving = false
	mantling = false
	# The view falls from where it was, so how low it is stays.
	slide.on = false
	if _scrape:
		_scrape.stop()
	aim = 0.0
	melee_time = -1.0
	weapon.trigger = false
	weapon.blocked = true
	weapon.cancel_reload()
	_stop_using()
	usable = null
	if cook_time >= 0.0:
		# The hand lets go of a live grenade.
		gear.let_go(false)
	gear.on_died()
	fell.emit(hit)
	Events.fighter_died.emit(self, hit)


## Dead bodies still fall and slide to a stop.
func _tick_down(delta: float) -> void:
	velocity.y = 0.0 if is_on_floor() else velocity.y - GRAVITY * delta
	var flat := _grip(Vector3(velocity.x, 0.0, velocity.z), delta)
	velocity = Vector3(flat.x, velocity.y, flat.z)
	move_and_slide()


## Back on their feet somewhere, healed, with full guns.
func revive(at: Transform3D) -> void:
	down = false
	collision_layer = 2
	health.reset()
	gear.refill()
	level = 0.0
	slide.clear()
	_fit_body()
	teleport(gear.come_back_at(at))
	for gun in weapons:
		if gun.data:
			gun.equip(gun.data)
	_draw(0)
	revived.emit()
	Events.fighter_spawned.emit(self)
