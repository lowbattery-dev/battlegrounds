class_name Attachments
extends Object
## What can be mounted on a gun and what each thing changes. A fitted gun is a copy of the gun's own data
## with other numbers, so nothing else in the game has to know: it reads the data as always.
## Which gun takes what follows the kinds of gun of 2010: rifles the most, launchers nothing.

## Name to [title, what it does, group]. Two things of one group cannot both be mounted.
const TABLE := {
	&"red_dot": ["Red dot sight", "A clear dot to aim with, in a short tube.", &"sight"],
	&"reflex": ["Reflex sight", "An open window with a ring and dot. The widest view.", &"sight"],
	&"scope4x": ["4x scope", "Magnified four times for long shots. Slower to aim.", &"sight"],
	&"heat": ["Heat sight", "Warm bodies glow white. Slower to aim.", &"sight"],
	&"vzoom": ["Variable zoom", "Turn the wheel while aiming to change magnification.", &"sight"],
	&"silencer": ["Silencer", "Hides you from the minimap and from ears. Shorter range.", &"muzzle"],
	&"big_mag": ["Bigger magazine", "Half as many rounds again.", &"magazine"],
	&"tape_mag": ["Taped magazines", "Two taped together: every second reload is fast.", &"magazine"],
	&"grip": ["Front grip", "Steadier from the hip and under fire.", &"under"],
	&"launcher": ["Grenade launcher", "A 40 mm tube under the barrel. Press 6 to switch.", &"under"],
	&"shotgun": ["Under-barrel shotgun", "A small pump shotgun under the barrel. Press 6 to switch.", &"under"],
	&"rapid": ["Faster trigger", "Fires a fifth faster. Kicks a little more.", &"trigger"],
	&"speed_loader": ["Speed loader", "All six rounds go in at once.", &"loader"],
	&"akimbo": ["Two pistols", "One in each hand, one mouse button each. No aiming.", &"akimbo"],
}
const SIGHTS: Array[StringName] = [&"red_dot", &"reflex", &"scope4x", &"heat", &"vzoom"]
## The key that switches to what hangs under the barrel, and back.
const UNDER_ACTION := &"underbarrel"
const UNDER_KEY := KEY_6

const RIFLE: Array[StringName] = [&"red_dot", &"reflex", &"scope4x", &"heat", &"big_mag", &"tape_mag", &"launcher", &"shotgun", &"silencer"]
const SMG: Array[StringName] = [&"red_dot", &"reflex", &"scope4x", &"big_mag", &"tape_mag", &"grip", &"silencer", &"rapid"]
const LMG: Array[StringName] = [&"red_dot", &"reflex", &"scope4x", &"heat", &"big_mag", &"grip"]
const SNIPER: Array[StringName] = [&"heat", &"vzoom", &"big_mag", &"silencer"]
const PISTOL: Array[StringName] = [&"big_mag", &"silencer", &"akimbo"]
## Guns that are not quite like their kind.
const OWN := {
	# Caseless rounds in a sealed case: nothing screws on or hangs under it.
	&"g11": [&"vzoom", &"heat"],
	# Loaded from a clip into a fixed box.
	&"kar98k": [&"heat", &"vzoom", &"silencer"],
	# A front grip is part of these.
	&"mp5k": [&"red_dot", &"reflex", &"scope4x", &"big_mag", &"tape_mag", &"silencer", &"rapid"],
	&"spectre": [&"red_dot", &"reflex", &"scope4x", &"big_mag", &"tape_mag", &"silencer", &"rapid"],
	&"pm63": [&"red_dot", &"reflex", &"scope4x", &"big_mag", &"silencer", &"rapid"],
	# The barrel ends where a front grip would hang: a hand there would be in front of the muzzle.
	&"skorpion": [&"red_dot", &"reflex", &"scope4x", &"big_mag", &"tape_mag", &"silencer", &"rapid"],
	# The magazine is inside the pistol grip, where a second one cannot be taped.
	&"uzi": [&"red_dot", &"reflex", &"scope4x", &"big_mag", &"grip", &"silencer", &"rapid"],
	&"mac11": [&"red_dot", &"reflex", &"scope4x", &"big_mag", &"grip", &"silencer", &"rapid"],
	&"python": [&"speed_loader", &"akimbo"],
	# Its magazine is a clear frame round bare rounds; a longer one would be rounds in the air.
	&"asp": [&"silencer", &"akimbo"],
	&"olympia": [],
	&"stakeout": [&"grip", &"silencer"],
	&"spas12": [&"silencer"],
	&"hs10": [&"silencer"],
}


static func for_gun(gun: WeaponData) -> Array[StringName]:
	var found: Array[StringName] = []
	if OWN.has(gun.id):
		found.assign(OWN[gun.id])
		return found
	match gun.group:
		WeaponData.Group.RIFLE: found.assign(RIFLE)
		WeaponData.Group.SMG: found.assign(SMG)
		WeaponData.Group.LMG: found.assign(LMG)
		WeaponData.Group.SNIPER: found.assign(SNIPER)
		WeaponData.Group.PISTOL: found.assign(PISTOL)
	return found


static func title(part: StringName) -> String:
	return TABLE[part][0] if TABLE.has(part) else String(part)


static func line(part: StringName) -> String:
	return TABLE[part][1] if TABLE.has(part) else ""


## Two things that cannot be on one gun together.
static func excludes(a: StringName, b: StringName) -> bool:
	if a == b or not TABLE.has(a) or not TABLE.has(b):
		return false
	# A gun in each hand leaves no hand for anything else.
	return a == &"akimbo" or b == &"akimbo" or TABLE[a][2] == TABLE[b][2]


## The parts of the list this gun can really carry: the first of two that clash wins.
static func allowed(gun: WeaponData, parts: Array[StringName]) -> Array[StringName]:
	var takes := for_gun(gun)
	var out: Array[StringName] = []
	for part in parts:
		if part in takes and part not in out and not out.any(func(other: StringName) -> bool: return excludes(part, other)):
			out.append(part)
	return out


## A copy of this gun with these parts on it.
static func fit(gun: WeaponData, parts: Array[StringName]) -> WeaponData:
	var fitted := gun.duplicate() as WeaponData
	fitted.fitted = allowed(gun, parts)
	for part in fitted.fitted:
		_change(fitted, part)
	return fitted


static func _change(gun: WeaponData, part: StringName) -> void:
	match part:
		&"red_dot":
			gun.aim_zoom = gun.aim_zoom - 0.04
			gun.aim_time += 0.01
		&"reflex":
			gun.aim_zoom = minf(gun.aim_zoom + 0.04, 0.9)
		&"scope4x":
			# A true four times what the bare eye sees from the hip.
			_telescope(gun, 0.26, 0.07)
		&"heat":
			_telescope(gun, 0.45 if gun.group != WeaponData.Group.SNIPER else 0.3, 0.08)
		&"vzoom":
			_telescope(gun, zoom_steps(gun)[0], 0.05)
		&"silencer":
			gun.range_near *= 0.75
			gun.range_far *= 0.75
		&"big_mag":
			var more := roundi(gun.magazine * 1.5)
			gun.reserve = roundi(gun.reserve * float(more) / gun.magazine)
			gun.magazine = more
			gun.reload_time *= 1.08
			gun.reload_empty_time *= 1.08
			gun.reload_commit *= 1.08
			gun.move_multiplier -= 0.02
		&"grip":
			gun.hip_spread *= 0.85
			gun.hip_spread_max *= 0.85
			gun.hip_spread_moving *= 0.7
			gun.kick_up *= 0.78
			gun.kick_side *= 0.72
			gun.center_speed *= 1.15
			gun.gun_kick *= 0.8
		&"rapid":
			gun.rounds_per_minute *= 1.2
			gun.kick_up *= 1.08
			gun.kick_side *= 1.08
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
