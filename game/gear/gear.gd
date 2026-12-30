class_name Gear
extends Object
## Everything a fighter can throw, place or have as a perk: names, one line each, icons, how many are carried,
## and the numbers. Menus, the screen display and the kill feed all read from here.

const ICONS := "res://ui/gear/icons/%s.svg"
const MODELS := "res://gear/models/%s.res"
## Metres a second and seconds from the hand to going off (0: on touching something).
const THROWN := {
	&"frag": {"title": "Frag grenade", "line": "Cook it, then let it bounce.", "count": 2, "speed": 19.0, "fuse": 3.5},
	&"sticky": {"title": "Sticky grenade", "line": "Holds on to whatever it hits.", "count": 2, "speed": 18.0, "fuse": 2.2},
	&"axe": {"title": "Throwing axe", "line": "Kills in one hit. Walk over it to take it back.", "count": 1, "speed": 25.0, "fuse": 0.0},
	&"flash": {"title": "Flash", "line": "Blinds and deafens anyone looking.", "count": 2, "speed": 19.0, "fuse": 1.5},
	&"stun": {"title": "Stun", "line": "Leaves them slow, heavy and blurred.", "count": 2, "speed": 19.0, "fuse": 1.5},
	&"smoke": {"title": "Smoke", "line": "A thick cloud nobody sees through.", "count": 1, "speed": 17.0, "fuse": 1.8},
	&"gas": {"title": "Gas", "line": "Slows and chokes anyone inside.", "count": 1, "speed": 17.0, "fuse": 1.8},
	&"decoy": {"title": "Decoy", "line": "Fires fake shots and fools their map.", "count": 2, "speed": 17.0, "fuse": 2.0},
}
const LETHAL: Array[StringName] = [&"frag", &"sticky", &"axe"]
const TACTICAL: Array[StringName] = [&"flash", &"stun", &"smoke", &"gas", &"decoy"]
const GADGETS := {
	&"tripwire": {"title": "Tripwire mine", "line": "Goes off when an enemy breaks a beam.", "count": 2},
	&"charge": {"title": "Remote charge", "line": "Tap twice to set it off.", "count": 2},
	&"sensor": {"title": "Motion sensor", "line": "Puts moving enemies on your map.", "count": 1},
	&"beacon": {"title": "Spawn beacon", "line": "You come back where you left it.", "count": 1},
}
const MOST_PLACED := 2
## Body, hands and senses, in the order of the three places in a Kit.
const PERK_GROUPS: Array = [
	[&"light_kit", &"pack_mule", &"low_profile", &"padding", &"head_start"],
	[&"deep_cut", &"long_breath", &"steady_grip", &"quick_hands", &"kitted_out"],
	[&"clear_head", &"long_legs", &"soft_soles", &"last_word", &"tinkerer"],
]
## Without use in the game as it is: nobody is offered them.
const WAITING: Array[StringName] = []
const PERKS := {
	&"light_kit": {"title": "Light Kit", "line": "Move faster."},
	&"pack_mule": {"title": "Pack Mule", "line": "Take ammunition from the fallen."},
	&"low_profile": {"title": "Low Profile", "line": "Sensors, sweeps and gunships miss you."},
	&"padding": {"title": "Padding", "line": "Blasts hurt 35% less."},
	&"head_start": {"title": "Head Start", "line": "Rewards need one kill fewer."},
	&"deep_cut": {"title": "Deep Cut", "line": "Bullets go through more."},
	&"long_breath": {"title": "Long Breath", "line": "Steadier scopes, longer breath."},
	&"steady_grip": {"title": "Steady Grip", "line": "Tighter fire from the hip."},
	&"quick_hands": {"title": "Quick Hands", "line": "Reload in half the time."},
	&"kitted_out": {"title": "Kitted Out", "line": "Change guns in half the time."},
	&"clear_head": {"title": "Clear Head", "line": "Flash, stun and gas hurt less."},
	&"long_legs": {"title": "Long Legs", "line": "Sprint twice as long."},
	&"soft_soles": {"title": "Soft Soles", "line": "Silent steps."},
	&"last_word": {"title": "Last Word", "line": "A pistol and one more chance when you fall."},
	&"tinkerer": {"title": "Tinkerer", "line": "See and disarm enemy gadgets."},
}
const LIGHT_KIT_PACE := 1.08
const DEEP_CUT := 1.8
const STEADY := 0.65
const RELOAD := 0.5
const BREATH_SWAY := 0.45
## Kitted Out: the time to put a gun away and to bring one up.
const SWAP := 0.5

static var _icons := {}
static var _data := {}
static var _tuned := {}
## Models and their parts merged, kept once loaded: read again from disk in the middle of a fight
## each costs a hitch.
static var _models := {}
static var _wholes := {}


## Title, line and the rest of any thrown thing, gadget or perk. Empty for an unknown name.
static func about(id: StringName) -> Dictionary:
	return THROWN.get(id, GADGETS.get(id, PERKS.get(id, {})))


static func icon(id: StringName) -> Texture2D:
	# Kept: a picture let go of while still on screen draws as a white square.
	if not _icons.has(id) and about(id):
		_icons[id] = load("res://ui/icons/frag.svg" if id == &"frag" else ICONS % id)
	return _icons.get(id)


static func model(id: StringName) -> GunModel:
	if not _models.has(id):
		_models[id] = load("res://weapons/models/m67.res" if id == &"frag" else MODELS % id) as GunModel
	return _models[id]


## Every part of a model as one mesh.
static func whole(id: StringName) -> Mesh:
	if not _wholes.has(id):
		var from := model(id)
		var tool := SurfaceTool.new()
		for part: StringName in from.parts:
			tool.append_from(from.parts[part], 0, Transform3D.IDENTITY)
		_wholes[id] = tool.commit()
	return _wholes[id]


## Read everything that can be thrown, set down or dropped, behind the loading cover.
static func warm() -> void:
	for id: StringName in THROWN.keys() + GADGETS.keys() + [&"pack"]:
		if id == &"frag" or ResourceLoader.exists(MODELS % id):
			whole(id)
			model(id).world_skin()


## The numbers of something that does damage, in the form bullets and blasts use.
static func data(id: StringName) -> WeaponData:
	if id == &"frag":
		return Fighter.FRAG
	if _data.has(id):
		return _data[id]
	var out := WeaponData.new()
	out.id = id
	out.display_name = about(id).title
	out.group = WeaponData.Group.SPECIAL
	out.shot_drop = 1.0
	if THROWN.has(id):
		out.shot_speed = THROWN[id].speed
		out.shot_fuse = THROWN[id].fuse
	# GRENADE is what bots run from; a BOLT they do not.
	out.shot = WeaponData.Shot.BOLT
	match id:
		&"sticky":
			_blast(out, 6.0, 200.0, 50.0)
			out.shot = WeaponData.Shot.GRENADE
		&"axe":
			out.shot_drop = 0.55
			out.direct_damage = 250.0
		&"tripwire":
			_blast(out, 4.5, 220.0, 40.0)
		&"charge":
			_blast(out, 5.0, 200.0, 50.0)
	_data[id] = out
	return out


static func _blast(out: WeaponData, radius: float, near: float, far: float) -> void:
	out.blast_radius = radius
	out.blast_near = near
	out.blast_far = far


## The gun as this kit's perks leave it: a copy with other numbers, made once.
static func tune(gun: WeaponData, kit: Kit) -> WeaponData:
	if gun == null:
		return null
	if gun.has_meta(&"base"):
		gun = gun.get_meta(&"base")
	var mine: Array = [&"deep_cut", &"long_breath", &"steady_grip", &"quick_hands", &"kitted_out"].filter(kit.has_perk)
	if mine.is_empty():
		return gun
	var key := "%d %s" % [gun.get_instance_id(), mine]
	if _tuned.has(key):
		return _tuned[key]
	var out := gun.duplicate() as WeaponData
	out.set_meta(&"base", gun)
	if &"deep_cut" in mine:
		out.penetration *= DEEP_CUT
	if &"long_breath" in mine:
		out.sway *= BREATH_SWAY
	if &"steady_grip" in mine:
		for field: String in ["hip_spread", "hip_spread_max", "hip_spread_moving", "hip_spread_air", "hip_spread_per_shot"]:
			out.set(field, float(out.get(field)) * STEADY)
	if &"quick_hands" in mine:
		for field: String in ["reload_time", "reload_empty_time", "reload_commit", "first_round_time", "next_round_time", "finish_time"]:
			out.set(field, float(out.get(field)) * RELOAD)
	if &"kitted_out" in mine:
		out.raise_time *= SWAP
		out.lower_time *= SWAP
	_tuned[key] = out
	return out


## Kills needed for a reward that normally takes "kills". For the killstreaks.
static func streak_cost(who: Fighter, kills: int) -> int:
	return kills - (1 if who.has_perk(&"head_start") else 0)


## May Sweep, the Sentry, the Gunhawk or a motion sensor find them?
static func shows_to_machines(who: Fighter) -> bool:
	return not who.has_perk(&"low_profile")
