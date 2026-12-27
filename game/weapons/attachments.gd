class_name Attachments
extends Object
## Everything that can be mounted on a gun, which gun takes what, and what each thing changes. A fitted
## gun is a copy of the gun's own data with other numbers, so nothing else in the game has to know: it
## reads the data as always. There is one rule: one part in every place.

## The places on a gun, in the order the lobby shows them.
const PLACES := {&"sight": "Sight", &"muzzle": "Muzzle", &"barrel": "Barrel", &"under": "Under the barrel",
	&"side": "Side", &"magazine": "Magazine", &"stock": "Stock", &"trigger": "Trigger", &"pair": "Second gun"}

## Name to [title, what it does, place].
const TABLE := {
	&"red_dot": ["Red dot sight", "A clear dot in a thin ring of steel.", &"sight"],
	&"reflex": ["Reflex sight", "An open window with a ring and dot. The widest view, the least zoom.", &"sight"],
	&"holo": ["Holographic sight", "A square window with a fine ring and dot. A little slower to aim.", &"sight"],
	&"scope2x": ["2x scope", "A short scope, twice as close. Slower to aim.", &"sight"],
	&"scope3x": ["3x scope", "Three times as close. Slower to aim still.", &"sight"],
	&"scope4x": ["4x scope", "Four times as close for long shots. Slow to aim.", &"sight"],
	&"heat": ["Heat sight", "Warm bodies glow white. Slow to aim.", &"sight"],
	&"vzoom": ["Variable zoom", "Turn the wheel while aiming to change how close it looks.", &"sight"],
	&"silencer": ["Silencer", "Hides you from the minimap and from ears. Shorter range.", &"muzzle"],
	&"brake": ["Muzzle brake", "The gun climbs less. A big flash out to the sides.", &"muzzle"],
	&"compensator": ["Compensator", "Much less kick to the sides. A bigger flash.", &"muzzle"],
	&"flash_hider": ["Flash hider", "Hardly any flash, so you are hard to spot. Still on the minimap.", &"muzzle"],
	&"choke": ["Choke", "The pellets stay close together and reach further. Less forgiving close up.", &"muzzle"],
	&"long_barrel": ["Long barrel", "Full damage further out. Slower to aim and to carry.", &"barrel"],
	&"short_barrel": ["Short barrel", "Quicker to aim and to carry. Shorter range, more kick.", &"barrel"],
	&"grip": ["Front grip", "Much less kick, steadier from the hip. A little slower.", &"under"],
	&"slant_grip": ["Slanted grip", "Quicker to aim and after a sprint. A little steadier.", &"under"],
	&"bipod": ["Bipod", "Crouch and hold still: hardly any kick. A little slower.", &"under"],
	&"launcher": ["Grenade launcher", "A 40 mm tube under the barrel. Press 6 to switch.", &"under"],
	&"shotgun": ["Under-barrel shotgun", "A small pump shotgun under the barrel. Press 6 to switch.", &"under"],
	&"laser": ["Laser", "Tighter fire from the hip. Enemies can see its beam and dot.", &"side"],
	&"lamp": ["Lamp", "Lights up dark places while the gun is up. Enemies can see it too.", &"side"],
	&"big_mag": ["Bigger magazine", "Half as many rounds again. Slower to reload.", &"magazine"],
	&"tape_mag": ["Taped magazines", "Two taped together: every second reload is fast.", &"magazine"],
	&"speed_loader": ["Speed loader", "All six rounds go in at once.", &"magazine"],
	&"light_stock": ["Light stock", "Walk much faster while aiming. More kick.", &"stock"],
	&"cheek_pad": ["Cheek pad", "Calmer telescope and less kick. A little slower to aim.", &"stock"],
	&"rapid": ["Faster trigger", "Fires a fifth faster. Kicks a little more.", &"trigger"],
	&"akimbo": ["Two pistols", "One in each hand, one mouse button each. No aiming.", &"pair"],
}

## The small honest trades, all in one place. "times" multiplies a number of the gun's data, "plus" adds
## to it. Sights, magazines and the second pistol need a little sum of their own: see _change().
const TIMES := {
	&"silencer": {"range_near": 0.75, "range_far": 0.75},
	# Climbs less. Its price is the flash (see FLASH).
	&"brake": {"kick_up": 0.8, "gun_kick": 0.9},
	&"compensator": {"kick_side": 0.62},
	&"choke": {"hip_spread": 0.75, "hip_spread_max": 0.75, "aim_spread": 0.72, "range_near": 1.15, "range_far": 1.15, "max_range": 1.1},
	&"long_barrel": {"range_near": 1.2, "range_far": 1.2, "max_range": 1.1},
	&"short_barrel": {"range_near": 0.8, "range_far": 0.8, "kick_up": 1.08, "hip_spread": 0.93},
	&"grip": {"hip_spread": 0.85, "hip_spread_max": 0.85, "hip_spread_moving": 0.7, "kick_up": 0.78, "kick_side": 0.72,
		"center_speed": 1.15, "gun_kick": 0.8},
	&"slant_grip": {"kick_up": 0.9, "kick_side": 0.88, "center_speed": 1.08},
	&"laser": {"hip_spread": 0.65, "hip_spread_max": 0.7, "hip_spread_moving": 0.75},
	&"light_stock": {"aim_move_multiplier": 1.5, "kick_up": 1.12, "kick_side": 1.1, "center_speed": 0.92},
	&"cheek_pad": {"sway": 0.6, "kick_up": 0.92, "kick_side": 0.9, "gun_kick": 0.9},
	&"rapid": {"rounds_per_minute": 1.2, "kick_up": 1.08, "kick_side": 1.08},
}
const PLUS := {
	&"long_barrel": {"aim_time": 0.03, "sprint_out_time": 0.03, "move_multiplier": -0.025},
	&"short_barrel": {"aim_time": -0.03, "sprint_out_time": -0.03, "move_multiplier": 0.02},
	&"grip": {"aim_time": 0.01, "move_multiplier": -0.01},
	&"slant_grip": {"aim_time": -0.035, "sprint_out_time": -0.02},
	&"bipod": {"aim_time": 0.02, "move_multiplier": -0.02},
	&"light_stock": {"move_multiplier": 0.01},
	&"cheek_pad": {"aim_time": 0.02},
}
## How big the flash of a shot is with this on the muzzle, times the gun's own. 0 is none.
const FLASH := {&"silencer": 0.0, &"brake": 1.35, &"compensator": 1.2, &"flash_hider": 0.3}
## A bipod that is standing on something takes away this much of the kick.
const BIPOD_KICK := 0.3

## Each sight's zoom (the share of the hip field of view) and how much slower it is to aim.
const ZOOM := {&"holo": [-0.02, 0.015], &"red_dot": [-0.04, 0.01], &"reflex": [0.04, 0.0]}
## Magnifying sights: the share of the hip view that makes them that many times closer.
const SCOPES := {&"scope2x": [0.52, 0.03], &"scope3x": [0.355, 0.05], &"scope4x": [0.26, 0.07]}
## What a non-magnifying sight shows on a rifle whose own telescope has been taken off.
const BARE_ZOOM := 0.8

const SIGHTS: Array[StringName] = [&"red_dot", &"reflex", &"holo", &"scope2x", &"scope3x", &"scope4x", &"heat", &"vzoom"]
const DOTS: Array[StringName] = [&"red_dot", &"reflex", &"holo"]
## What is small enough to sit on a pistol.
const SMALL_SIGHTS: Array[StringName] = [&"red_dot", &"reflex"]
## The key that switches to what hangs under the barrel, and back.
const UNDER_ACTION := &"underbarrel"
const UNDER_KEY := KEY_6

const MUZZLES: Array[StringName] = [&"silencer", &"brake", &"compensator", &"flash_hider"]
const BARRELS: Array[StringName] = [&"long_barrel", &"short_barrel"]
const SIDES: Array[StringName] = [&"laser", &"lamp"]
const STOCKS: Array[StringName] = [&"light_stock", &"cheek_pad"]
const GRIPS: Array[StringName] = [&"grip", &"slant_grip"]

## What each kind of gun takes, as much as a real one could. Launchers and the two special weapons take
## nothing: they have sights of their own and nowhere to hang anything that would do them good.
static var _kinds := {
	WeaponData.Group.RIFLE: SIGHTS + MUZZLES + BARRELS + GRIPS + SIDES + STOCKS + [&"launcher", &"shotgun", &"big_mag", &"tape_mag"],
	WeaponData.Group.SMG: SIGHTS + MUZZLES + BARRELS + GRIPS + SIDES + STOCKS + [&"big_mag", &"tape_mag", &"rapid"],
	WeaponData.Group.LMG: SIGHTS + MUZZLES + BARRELS + GRIPS + SIDES + STOCKS + [&"bipod", &"big_mag"],
	WeaponData.Group.SNIPER: SIGHTS + MUZZLES + BARRELS + SIDES + STOCKS + [&"bipod", &"big_mag"],
	WeaponData.Group.SHOTGUN: DOTS + SIDES + STOCKS + GRIPS + [&"scope2x", &"choke", &"silencer"],
	WeaponData.Group.PISTOL: SMALL_SIGHTS + SIDES + MUZZLES + [&"big_mag", &"akimbo"],
}
## Guns that are not quite like their kind: what they cannot take.
const WITHOUT := {
	# Caseless rounds in a sealed case: nothing screws on or hangs under it, and the case is the stock.
	&"g11": MUZZLES + BARRELS + GRIPS + STOCKS + [&"launcher", &"shotgun", &"big_mag", &"tape_mag"],
	# Loaded from a clip into a fixed box, and an old rifle with no room for a grip under it.
	&"kar98k": [&"big_mag"],
	# A front grip is part of these.
	&"mp5k": GRIPS + BARRELS + STOCKS,
	&"spectre": GRIPS,
	&"pm63": GRIPS + BARRELS + STOCKS + [&"tape_mag"],
	# The barrel ends where a front grip would hang: a hand there would be in front of the muzzle.
	&"skorpion": GRIPS + BARRELS + STOCKS,
	# The magazine is inside the pistol grip, where a second one cannot be taped.
	&"uzi": [&"tape_mag"],
	&"mac11": [&"tape_mag", &"long_barrel", &"short_barrel", &"light_stock", &"cheek_pad"],
	# A revolver loses its gas at the drum, so nothing on the muzzle can help, and it has no magazine.
	&"python": MUZZLES + [&"big_mag"],
	# Its magazine is a clear frame round bare rounds; a longer one would be rounds in the air.
	&"asp": [&"big_mag"],
	# A double barrel has no place for a grip, and its two mouths take no can.
	&"olympia": GRIPS + [&"silencer"],
}
## The guns whose stock is a piece of its own and can come off for the open one. The rest have a wire or
## tube stock already, none at all, or one carved in one piece with the grip.
const OPENS: Array[StringName] = [&"m4a1", &"commando", &"ak47", &"scarh", &"hk21", &"rpk", &"m60", &"stoner63"]
## Things the shape of a gun rules out.
const NOT_ON := {
	# No bare barrel to work on.
	&"long_barrel": [&"ak47", &"rpk", &"stoner63", &"barrett", &"kar98k", &"mpl", &"mp40"],
	&"short_barrel": [&"ak47", &"rpk", &"stoner63", &"barrett", &"kar98k", &"mpl", &"mp40", &"uzi", &"g11", &"intervention", &"skorpion"],
	# No stock to lay a cheek on.
	&"cheek_pad": [&"mp5k", &"skorpion", &"mac11", &"uzi", &"pm63", &"spectre", &"kiparis", &"mp40", &"stakeout", &"spas12"],
	# These have legs of their own.
	&"bipod": [&"rpk", &"stoner63", &"l96a1", &"intervention", &"barrett"],
}
## The speed loader is for the one gun that loads round by round into a drum.
const ALSO := {&"python": [&"speed_loader"]}


static func for_gun(gun: WeaponData) -> Array[StringName]:
	var found: Array[StringName] = []
	for part: StringName in _kinds.get(gun.group, []) + ALSO.get(gun.id, []):
		if part not in WITHOUT.get(gun.id, []) and gun.id not in NOT_ON.get(part, []) and (part != &"light_stock" or gun.id in OPENS):
			found.append(part)
	return found


## The places of this gun that have something for them, in the lobby's order.
static func places(gun: WeaponData) -> Array[StringName]:
	var found: Array[StringName] = []
	for place: StringName in PLACES:
		if not for_place(gun, place).is_empty():
			found.append(place)
	return found


static func for_place(gun: WeaponData, place: StringName) -> Array[StringName]:
	var found: Array[StringName] = []
	for part in for_gun(gun):
		if place_of(part) == place:
			found.append(part)
	return found


static func place_of(part: StringName) -> StringName:
	return TABLE[part][2] if TABLE.has(part) else &""


static func title(part: StringName) -> String:
	return TABLE[part][0] if TABLE.has(part) else String(part)


static func line(part: StringName) -> String:
	return TABLE[part][1] if TABLE.has(part) else ""


## Where this place is on the gun's model, in gun space: for a camera that looks at it and a dot on it.
static func point(gun: WeaponData, place: StringName) -> Vector3:
	return load("res://weapons/attachments/places.gd").point(gun, place)


## Two things that cannot be on one gun together.
static func excludes(a: StringName, b: StringName) -> bool:
	if a == b or not TABLE.has(a) or not TABLE.has(b):
		return false
	if place_of(a) == place_of(b):
		return true
	# With a gun in each hand nothing can be looked through, and no hand is left to hold under or behind.
	var held: Array[StringName] = [&"sight", &"under", &"stock"]
	return a == &"akimbo" and place_of(b) in held or b == &"akimbo" and place_of(a) in held


## The parts of the list this gun can really carry: the first of two that clash wins.
static func allowed(gun: WeaponData, parts: Array[StringName]) -> Array[StringName]:
	var takes := for_gun(gun)
	var out: Array[StringName] = []
	for part in parts:
		if part in takes and part not in out and not out.any(func(other: StringName) -> bool: return excludes(part, other)):
			out.append(part)
	return out


## A set for a bot: now and then a sight, and for the better ones more besides.
static func some_for(gun: WeaponData, rng: RandomNumberGenerator, skill: float) -> Array[StringName]:
	var out: Array[StringName] = []
	# What is commonly seen, place by place: [chance for the best, what to choose from].
	var likely := {
		&"sight": [0.75, [&"red_dot", &"red_dot", &"holo", &"holo", &"reflex", &"scope2x", &"scope3x", &"scope4x"]],
		&"muzzle": [0.35, [&"silencer", &"silencer", &"brake", &"compensator", &"flash_hider", &"choke", &"choke"]],
		&"under": [0.4, [&"grip", &"grip", &"slant_grip", &"bipod", &"bipod"]],
		&"side": [0.25, [&"laser", &"lamp"]],
		&"magazine": [0.2, [&"big_mag", &"tape_mag"]],
		&"stock": [0.15, [&"cheek_pad", &"light_stock"]],
	}
	var takes := for_gun(gun)
	for place: StringName in likely:
		# A sniper rifle mostly keeps the telescope it came with.
		var chance: float = likely[place][0] * clampf(0.35 + 0.65 * skill, 0.0, 1.0)
		if place == &"sight" and gun.scoped:
			chance *= 0.2
		var from: Array = likely[place][1].filter(func(p: StringName) -> bool: return p in takes)
		if not from.is_empty() and rng.randf() < chance:
			out.append(from[rng.randi() % from.size()])
	return out


## A copy of this gun with these parts on it.
static func fit(gun: WeaponData, parts: Array[StringName]) -> WeaponData:
	var fitted := gun.duplicate() as WeaponData
	fitted.fitted = allowed(gun, parts)
	for part in fitted.fitted:
		_change(fitted, gun.scoped, part)
	return fitted


static func _change(gun: WeaponData, telescoped: bool, part: StringName) -> void:
	for field: String in TIMES.get(part, {}):
		gun.set(field, gun.get(field) * TIMES[part][field])
	for field: String in PLUS.get(part, {}):
		gun.set(field, gun.get(field) + PLUS[part][field])
	if ZOOM.has(part) or SCOPES.has(part):
		_look_through(gun, telescoped, part)
	match part:
		&"heat":
			_telescope(gun, 0.45 if gun.group != WeaponData.Group.SNIPER else 0.3, 0.08)
		&"vzoom":
			_telescope(gun, zoom_steps(gun)[0], 0.05)
		&"big_mag":
			var more := roundi(gun.magazine * 1.5)
			gun.reserve = roundi(gun.reserve * float(more) / gun.magazine)
			gun.magazine = more
			gun.reload_time *= 1.08
			gun.reload_empty_time *= 1.08
			gun.reload_commit *= 1.08
			gun.move_multiplier -= 0.02
		&"speed_loader":
			gun.reload_style = WeaponData.Reload.MAGAZINE
			gun.reload_time = 1.8
			gun.reload_empty_time = 1.8
			gun.reload_commit = 1.3
		&"akimbo":
			gun.magazine *= 2
			gun.reserve *= 2
			# There is no aiming with both hands full: the sights never come up.
			gun.aim_time = 1.0e9
			gun.aim_zoom = 1.0
			gun.hip_spread *= 1.2
			# One gun after the other.
			var one := gun.reload_time if gun.reload_style == WeaponData.Reload.MAGAZINE else gun.first_round_time + gun.next_round_time * 3.0
			gun.reload_style = WeaponData.Reload.MAGAZINE
			gun.reload_time = one * 1.7
			gun.reload_empty_time = gun.reload_time
			gun.reload_commit = gun.reload_time * 0.82


## A sight that is looked through without filling the screen, or the 4x, which does. On a rifle that had
## a telescope of its own, that one is gone: nothing sways and the screen stays open.
static func _look_through(gun: WeaponData, telescoped: bool, part: StringName) -> void:
	if telescoped:
		gun.scoped = false
		if part != &"scope4x":
			gun.sway = 0.0
		gun.aim_time -= 0.05
		gun.aim_zoom = BARE_ZOOM
	if ZOOM.has(part):
		gun.aim_zoom = minf(gun.aim_zoom + ZOOM[part][0], 0.9)
		gun.aim_time += ZOOM[part][1]
		return
	gun.aim_zoom = SCOPES[part][0]
	gun.aim_time += SCOPES[part][1]
	gun.scoped = part == &"scope4x"


## A magnifying sight: the eye goes into it and the picture fills the screen.
static func _telescope(gun: WeaponData, zoom: float, slower: float) -> void:
	gun.aim_zoom = minf(zoom, gun.aim_zoom)
	gun.aim_time += slower
	gun.scoped = true


## The two magnifications of a variable sight, wide then close.
static func zoom_steps(gun: WeaponData) -> Array[float]:
	if gun.group == WeaponData.Group.SNIPER or Arsenal.data(gun.id).group == WeaponData.Group.SNIPER:
		return [0.3, 0.14]
	return [0.4, 0.2]


## A bipod is standing when its owner is crouched or lying, and still.
## (Untyped, so that the tools which read this file do not have to compile a whole fighter.)
static func bipod_stands(who: Object) -> bool:
	return &"bipod" in who.weapon.data.fitted and maxf(who.crouch, who.prone) > 0.8 and Vector2(who.velocity.x, who.velocity.z).length() < 0.4


## How much of a shot's kick this fighter feels now.
static func kick_share(who: Object) -> float:
	return BIPOD_KICK if bipod_stands(who) else 1.0


static func is_silenced(gun: WeaponData) -> bool:
	return &"silencer" in gun.fitted


static func under_of(gun: WeaponData) -> StringName:
	for part: StringName in [&"launcher", &"shotgun"]:
		if part in gun.fitted:
			return part
	return &""


## The numbers of what hangs under this gun, as a gun of its own that keeps the gun's name, so that
## its key, and everything drawn from it, stays the same while it is fired.
static func under_data(gun: WeaponData) -> WeaponData:
	var out := gun.duplicate() as WeaponData
	out.fitted = gun.fitted.duplicate()
	out.scoped = false
	out.sway = 0.0
	out.aim_zoom = 0.85
	out.lock = WeaponData.Lock.NONE
	out.reload_commit = 0.0
	out.burst_count = 1
	if under_of(gun) == &"launcher":
		out.display_name = "Grenade launcher"
		out.fire_mode = WeaponData.FireMode.SEMI
		out.action = WeaponData.Action.SELF
		out.shot = WeaponData.Shot.GRENADE
		out.pellets = 1
		out.rounds_per_minute = 60.0
		out.magazine = 1
		out.reserve = 2
		out.shot_speed = 38.0
		out.shot_drop = 0.7
		out.shot_fuse = 0.0
		out.arm_distance = 5.0
		out.direct_damage = 135.0
		out.blast_radius = 6.5
		out.blast_near = 140.0
		out.blast_far = 25.0
		out.reload_style = WeaponData.Reload.MAGAZINE
		out.reload_time = 2.5
		out.reload_empty_time = 2.5
		out.reload_commit = 1.8
		out.hip_spread = 1.6
		out.hip_spread_max = 3.0
		out.aim_spread = 0.4
		out.kick_up = Vector2(55.0, 75.0)
		out.kick_side = Vector2(-20.0, 20.0)
		out.gun_kick = 1.9
	else:
		out.display_name = "Under-barrel shotgun"
		out.fire_mode = WeaponData.FireMode.SEMI
		out.action = WeaponData.Action.PUMP
		out.shot = WeaponData.Shot.BULLET
		out.pellets = 8
		out.damage_near = 34.0
		out.damage_far = 10.0
		out.range_near = 6.0
		out.range_far = 13.0
		out.max_range = 14.0
		out.head_multiplier = 1.0
		out.penetration = 0.05
		out.rounds_per_minute = 72.0
		out.magazine = 4
		out.reserve = 8
		out.reload_style = WeaponData.Reload.ROUNDS
		out.first_round_time = 0.95
		out.next_round_time = 0.55
		out.finish_time = 0.45
		out.hip_spread = 3.0
		out.hip_spread_max = 3.6
		out.hip_spread_moving = 0.3
		out.hip_spread_air = 0.6
		out.hip_spread_per_shot = 0.3
		out.aim_spread = 2.1
		out.kick_up = Vector2(50.0, 80.0)
		out.kick_side = Vector2(-25.0, 30.0)
		out.gun_kick = 1.8
	return out


## Make sure the switch key exists, whoever set up the other keys.
static func ensure_inputs() -> void:
	if InputMap.has_action(UNDER_ACTION):
		return
	InputMap.add_action(UNDER_ACTION, 0.2)
	var event := InputEventKey.new()
	event.physical_keycode = UNDER_KEY
	InputMap.action_add_event(UNDER_ACTION, event)
