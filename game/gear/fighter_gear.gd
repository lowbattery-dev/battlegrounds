class_name FighterGear
extends RefCounted
## One fighter's equipment at work: what is carried and how many, the hand that throws and places, what
## gets to them (flash, stun, gas), and Last Word. Fighter asks it once a tick.

## The pin is out before it can leave the hand, and the hand is busy this long after.
const PULL := 0.3
const RECOVER := 0.5
## Placing: the thing is down partway through.
const PLACE_SECONDS := 0.55
const PLACE_LANDS := 0.32
const PRESS_SECONDS := 0.45
const PRESS_LANDS := 0.18
## A tap is shorter than this; a second one within TWICE sets the charges off.
const TAP := 0.22
const TWICE := 0.35
const LAST_HEALTH := 30.0
const LAST_SECONDS := 9.0
const LAST_UP_HEALTH := 40.0

var me: Fighter
var effects := Afflictions.new()
var tacticals: int = 0
var gadgets: int = 0
## What is in the hand to be thrown.
var held: StringName = &"frag"
## Seconds the gadget key has been down with one ready to place, or -1.
var readying: float = -1.0
## Seconds into putting one down, or into pressing the detonator, or -1.
var placing: float = -1.0
var pressing: float = -1.0
var last_stand: bool = false
var bleed: float = 0.0
## Times a sensor has caught them: for the tests.
var sensed: int = 0
var bot_hands: BotGear
var _button: StringName = &"grenade"
var _last_used: bool = false
var _fall: HitInfo
var _tapped: float = -1.0
var _down_for: float = 0.0
var _spot := {}
var _ghost: MeshInstance3D
var _helper: Usable


func _init(owner: Fighter) -> void:
	me = owner
	if me is Bot:
		bot_hands = BotGear.new(me as Bot)


## Counts and states as at the start of a life.
func refill() -> void:
	var kit := me.kit
	me.grenades = Gear.THROWN.get(kit.lethal, {}).get("count", 0)
	tacticals = Gear.THROWN.get(kit.tactical, {}).get("count", 0)
	gadgets = Gear.GADGETS.get(kit.gadget, {}).get("count", 0)
	held = kit.lethal
	me.catch_breath()
	effects.clear()
	effects.set_clear_head(me.has_perk(&"clear_head"))
	last_stand = false
	_last_used = false
	_drop_helper()
	_quiet_hands()


func busy() -> bool:
	return readying >= 0.0 or placing >= 0.0 or pressing >= 0.0


func _quiet_hands() -> void:
	readying = -1.0
	placing = -1.0
	pressing = -1.0
	_tapped = -1.0
	_show_ghost({})


func tick(delta: float) -> void:
	effects.tick(delta)
	if bot_hands:
		bot_hands.tick(delta)
	if last_stand:
		bleed -= delta
		if bleed <= 0.0:
			_die()


# ---------------------------------------------------------------- throwing

func tick_throwing(delta: float) -> void:
	if me.cook_time >= 0.0:
		me.cook_time += delta
		var fuse := Gear.data(held).shot_fuse
		if held == &"frag" and me.cook_time >= fuse:
			let_go(true)
		elif me.cook_time >= PULL and not me.pressed(_button):
			let_go(false)
		return
	if me.hands_busy() or last_stand:
		return
	if me.just_pressed(&"grenade") and me.kit.lethal != &"" and (me.grenades > 0 or me.infinite_grenades):
		_take_out(me.kit.lethal, &"grenade")
	elif me.just_pressed(&"tactical") and me.kit.tactical != &"" and (tacticals > 0 or me.infinite_grenades):
		_take_out(me.kit.tactical, &"tactical")


func _take_out(id: StringName, button: StringName) -> void:
	held = id
	_button = button
	me.cook_time = 0.0
	me.weapon.cancel_reload()
	me.grenade_started.emit()
	if id != &"axe":
		me.own_sound(&"grenade_pin")


func let_go(too_late: bool) -> void:
	if not me.infinite_grenades:
		if held == me.kit.lethal:
			me.grenades -= 1
		else:
			tacticals -= 1
	var thing := Thrown.new()
	var eye := me.view()
	var way := (-eye.basis.z + Vector3.UP * (0.12 if held != &"axe" else 0.04)).normalized()
	var from := eye.origin + way * 0.4
	# Against a wall it starts on this side of it.
	var wall := me.get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye.origin, from, 1))
	if not wall.is_empty():
		from = eye.origin
	thing.arm(held, me, from, way, me.weapon.ignore)
	if held == &"frag":
		thing.fuse = 0.001 if too_late else Gear.data(held).shot_fuse - me.cook_time
	elif held == &"sticky" or held == &"axe":
		thing.fuse = 0.0
	thing.velocity += me.velocity * 0.5
	me.get_parent().add_child(thing)
	me.cook_time = -1.0
	me.throw_left = RECOVER
	me.state.throws += 1
	me.grenade_thrown.emit()
	me.own_sound(&"grenade_throw")


## An axe picked back up, or found by someone who carries them.
func take_axe() -> bool:
	if me.kit.lethal != &"axe" or me.grenades >= Gear.THROWN.axe.count:
		return false
	me.grenades += 1
	return true


# ---------------------------------------------------------------- gadgets

func tick_gadget(delta: float) -> void:
	_tapped -= delta
	if placing >= 0.0:
		var before := placing
		placing += delta
		if before < PLACE_LANDS and placing >= PLACE_LANDS:
			_put_down()
		if placing >= PLACE_SECONDS:
			placing = -1.0
		return
	if pressing >= 0.0:
		var before := pressing
		pressing += delta
		if before < PRESS_LANDS and pressing >= PRESS_LANDS:
			detonate()
		if pressing >= PRESS_SECONDS:
			pressing = -1.0
		return
	var kind := me.kit.gadget
	if kind == &"" or last_stand:
		return
	var has := gadgets > 0 or me.infinite_grenades
	var out := kind == &"charge" and not Gadget.of_owner(me, kind).is_empty()
	var down := me.pressed(&"gadget")
	if readying >= 0.0:
		_down_for += delta
		if down:
			readying += delta
			# With charges out a quick tap must not place another, so the preview waits.
			if not out or readying >= TAP:
				_spot = Gadget.spot(me, kind)
				_show_ghost(_spot)
			return
		var quick := readying < TAP
		readying = -1.0
		_show_ghost({})
		if out and quick:
			if _tapped > 0.0:
				press()
			else:
				_tapped = TWICE
			return
		_spot = Gadget.spot(me, kind)
		if _spot.ok:
			placing = 0.0
		elif me is Player:
			GearSound.play(&"no_fit", -6.0)
		return
	if not me.just_pressed(&"gadget") or me.hands_busy():
		return
	if out and (not has or _tapped > 0.0):
		press()
	elif has:
		readying = 0.0
		_down_for = 0.0
		me.weapon.cancel_reload()


func press() -> void:
	_tapped = -1.0
	pressing = 0.0
	GearSound.at(&"clacker", me.eyes(), 0.0, 3.0)


func detonate() -> void:
	for charge in Gadget.of_owner(me, &"charge"):
		charge.explode()


func _put_down() -> void:
	if _spot.is_empty() or not (gadgets > 0 or me.infinite_grenades):
		return
	var kind := me.kit.gadget
	var out := Gadget.of_owner(me, kind)
	if out.size() >= Gear.MOST_PLACED:
		out[0].queue_free()
	Gadget.place(me, kind, _spot.at)
	if not me.infinite_grenades:
		gadgets -= 1


func take_back(kind: StringName) -> void:
	if kind == me.kit.gadget:
		gadgets = mini(gadgets + 1, Gear.GADGETS[kind].count)


## The see-through copy where it would go: blue where it fits, red where it does not. Only the player needs it.
func _show_ghost(where: Dictionary) -> void:
	if not me is Player:
		return
	if where.is_empty():
		if is_instance_valid(_ghost):
			_ghost.visible = false
		return
	if not is_instance_valid(_ghost) or _ghost.get_meta(&"of") != me.kit.gadget:
		if is_instance_valid(_ghost):
			_ghost.queue_free()
		_ghost = MeshInstance3D.new()
		_ghost.set_meta(&"of", me.kit.gadget)
		_ghost.mesh = Gear.whole(me.kit.gadget)
		var see_through := StandardMaterial3D.new()
		see_through.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
		see_through.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
		_ghost.material_override = see_through
		_ghost.top_level = true
		me.add_child(_ghost)
	_ghost.visible = true
	_ghost.global_transform = where.at
	(_ghost.material_override as StandardMaterial3D).albedo_color = Color(0.55, 0.8, 1.0, 0.5) if where.ok else Color(1.0, 0.25, 0.2, 0.5)


# ---------------------------------------------------------------- perks that act

func resupply() -> bool:
	var took := false
	for gun in me.weapons:
		var full := gun.data.reserve if gun.data else 0
		if gun.data and gun.reserve < full:
			gun.reserve = mini(gun.reserve + gun.data.magazine, full)
			took = true
	if me.grenades < Gear.THROWN.get(me.kit.lethal, {}).get("count", 0):
		me.grenades += 1
		took = true
	# Those already standing somewhere count too, or they could be picked up again on top.
	if gadgets + Gadget.of_owner(me, me.kit.gadget).size() < Gear.GADGETS.get(me.kit.gadget, {}).get("count", 0):
		gadgets += 1
		took = true
	return took


## Instead of dying, once a life: down on your back with a pistol. Not from a knife, a head shot or a big blast.
func last_word(hit: HitInfo) -> bool:
	if _last_used or not me.has_perk(&"last_word") or hit.weapon == null or hit.zone == &"head" or hit.damage >= 150.0:
		return false
	_last_used = true
	last_stand = true
	bleed = LAST_SECONDS
	_fall = hit
	me.cook_time = -1.0
	me.melee_time = -1.0
	_quiet_hands()
	if me.weapons[1].data == null or me.weapons[1].data.group != WeaponData.Group.PISTOL:
		me.give(1, Arsenal.data(&"m1911"))
	me.draw_now(1)
	Events.fighter_died.connect(_on_someone_died)
	_helper = Usable.new()
	_helper.words = "help them up"
	_helper.seconds = 2.2
	_helper.position = Vector3.UP * 0.4
	_helper.allowed = func(who: Fighter) -> bool: return who != me and Teams.friends(who, me)
	_helper.used.connect(func(_who: Fighter) -> void: get_up())
	me.add_child(_helper)
	GearSound.at(&"last_word", me.global_position)
	return true


func get_up() -> void:
	if not last_stand:
		return
	last_stand = false
	_drop_helper()
	me.health.current = LAST_UP_HEALTH
	me.health.changed.emit(me.health.current)


func _on_someone_died(victim: Fighter, hit: HitInfo) -> void:
	if victim != me and hit.shooter == me and me.is_inside_tree():
		get_up.call_deferred()


## The blow that put them down is what kills, so it is credited to whoever struck it.
func _die() -> void:
	var hit := _fall
	hit.damage = 1000.0
	hit.shooter = _fall.shooter if is_instance_valid(_fall.shooter) else null
	me.health.apply(hit)


func _drop_helper() -> void:
	if is_instance_valid(_helper):
		_helper.queue_free()
	_helper = null
	if Events.fighter_died.is_connected(_on_someone_died):
		Events.fighter_died.disconnect(_on_someone_died)


## Someone's flash or gas reached them: that counts towards an assist.
func marked_by(who: Fighter) -> void:
	if is_instance_valid(who) and not Teams.friends(me, who):
		me.health.hurt_by[who] = me.health.hurt_by.get(who, 0.0) + 1.0


func on_died() -> void:
	last_stand = false
	_drop_helper()
	effects.clear()
	_quiet_hands()
	if me.is_inside_tree() and me.get_parent() is Match:
		AmmoPack.drop(me.get_parent(), me)


## The beacon they left, if nobody on the other side is standing over it; otherwise the place offered.
func come_back_at(offered: Transform3D) -> Transform3D:
	if not me.is_inside_tree():
		return offered
	for beacon in Gadget.of_owner(me, &"beacon"):
		var taken := false
		for who: Fighter in me.get_tree().get_nodes_in_group(&"fighters"):
			if who != me and not who.down and who.global_position.distance_to(beacon.global_position) < (8.0 if beacon.is_enemy(who) else 1.0):
				taken = true
		if not taken:
			return Transform3D(Basis(Vector3.UP, beacon.global_rotation.y), beacon.global_position + Vector3.UP * 0.05)
	return offered
