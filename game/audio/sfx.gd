extends Node
## Every sound in the game goes through here.
## Named sounds load at the start; a gun's shots load in the background when it is first carried.
## Everything plays through fixed pools of players, so firing never creates anything.
## Missing names warn once and are then ignored.

const FOLDER := "res://audio/sounds/"
## Name: how many variations, level in dB, bus, how far the pitch may wander.
const SOUNDS := {
	# The layers of a shot that guns share, by class of gun.
	&"shot_last": [3, -5.0, &"PlayerGun", 0.02],
	&"tail_rifle_out": [3, -5.0, &"PlayerGun", 0.04],
	&"tail_rifle_in": [3, -6.0, &"PlayerGun", 0.04],
	&"tail_smg_out": [3, -7.0, &"PlayerGun", 0.04],
	&"tail_smg_in": [3, -8.0, &"PlayerGun", 0.04],
	&"tail_heavy_out": [3, -4.5, &"PlayerGun", 0.04],
	&"tail_heavy_in": [3, -5.5, &"PlayerGun", 0.04],
	&"tail_shotgun_out": [3, -3.5, &"PlayerGun", 0.04],
	&"tail_shotgun_in": [3, -5.0, &"PlayerGun", 0.04],
	&"tail_sniper_out": [3, -2.5, &"PlayerGun", 0.04],
	&"tail_sniper_in": [3, -4.0, &"PlayerGun", 0.04],
	&"far_rifle": [4, -2.0, &"Weapons", 0.05],
	&"far_smg": [3, -4.0, &"Weapons", 0.05],
	&"far_heavy": [3, -1.0, &"Weapons", 0.05],
	&"far_shotgun": [3, -0.5, &"Weapons", 0.05],
	&"far_sniper": [3, 0.0, &"Weapons", 0.05],
	# The body and the world.
	&"step_concrete": [6, -11.0, &"World", 0.06],
	&"step_metal": [6, -13.0, &"World", 0.05],
	&"step_wood": [6, -11.0, &"World", 0.06],
	&"step_dirt": [6, -10.0, &"World", 0.07],
	&"step_snow": [6, -10.0, &"World", 0.06],
	&"step_gravel": [6, -9.0, &"World", 0.06],
	# Kit rattling at a run, and the body of someone hurt or out of breath.
	&"gear": [4, -19.0, &"World", 0.08],
	&"heartbeat": [1, -7.0, &"UI", 0.0],
	&"breath_hurt": [2, -12.0, &"UI", 0.04],
	&"breath_run": [2, -13.0, &"UI", 0.04],
	&"ricochet": [3, -4.0, &"World", 0.12],
	&"crawl": [4, -9.0, &"World", 0.06],
	&"land_concrete": [2, -6.0, &"World", 0.05],
	&"land_metal": [2, -8.0, &"World", 0.05],
	&"land_wood": [2, -6.0, &"World", 0.05],
	&"land_dirt": [2, -5.0, &"World", 0.05],
	&"impact_concrete": [4, -5.0, &"World", 0.08],
	&"impact_metal": [4, -7.0, &"World", 0.08],
	&"impact_wood": [4, -5.0, &"World", 0.08],
	&"impact_dirt": [4, -5.0, &"World", 0.08],
	&"impact_flesh": [4, -4.0, &"World", 0.08],
	# A man hit, killed and coming down, and his gun after him.
	&"grunt": [8, -7.0, &"World", 0.06],
	&"death": [6, -5.0, &"World", 0.05],
	&"body_fall": [3, -4.0, &"World", 0.06],
	&"gun_drop": [3, -7.0, &"World", 0.06],
	&"ping_steel": [4, -3.0, &"World", 0.015],
	&"target_up": [1, -5.0, &"World", 0.03],
	&"target_down": [1, -5.0, &"World", 0.03],
	&"buzzer": [1, -8.0, &"World", 0],
	&"mantle": [2, -8.0, &"World", 0.05],
	&"casing": [4, -12.0, &"World", 0.08],
	&"near_miss": [4, 0.0, &"World", 0.1],
	&"dive": [2, -5.0, &"World", 0.06],
	&"breath_in": [1, -12.0, &"World", 0.03],
	&"breath_out": [1, -11.0, &"World", 0.03],
	&"knife_swing": [3, -7.0, &"World", 0.06],
	&"knife_hit": [3, -4.0, &"World", 0.06],
	&"knife_wall": [2, -9.0, &"World", 0.06],
	&"grenade_pin": [1, -7.0, &"World", 0.02],
	&"grenade_throw": [2, -8.0, &"World", 0.05],
	&"grenade_bounce": [3, -5.0, &"World", 0.07],
	# A blast, what rains down after it, its roll in the open, between walls and indoors, one far off,
	# and the ring it leaves in the ears.
	&"explosion": [3, 0.0, &"Blast", 0.05],
	&"explosion_far": [3, -1.0, &"Blast", 0.05],
	&"blast_debris": [3, -5.0, &"World", 0.06],
	&"blast_tail_out": [2, -3.0, &"Blast", 0.04],
	&"blast_tail_walls": [2, -2.0, &"Blast", 0.04],
	&"blast_tail_in": [2, -2.0, &"Blast", 0.04],
	&"ear_ring": [1, -18.0, &"UI", 0.0],
	&"beep": [1, -9.0, &"World", 0],
	&"rocket_fly": [1, -4.0, &"World", 0.03],
	&"drone_fly": [1, -7.0, &"World", 0.02],
	&"drone_down": [1, -3.0, &"World", 0.04],
	# Handling the gun.
	&"dry_fire": [2, -10.0, &"Weapons", 0.03],
	&"dry_fire_light": [2, -11.0, &"Weapons", 0.03],
	&"raise": [1, -12.0, &"Weapons", 0.03],
	&"raise_light": [1, -12.0, &"Weapons", 0.03],
	&"raise_heavy": [1, -11.0, &"Weapons", 0.03],
	&"lower": [1, -13.0, &"Weapons", 0.03],
	&"aim_in": [2, -13.0, &"Weapons", 0.05],
	&"aim_out": [2, -15.0, &"Weapons", 0.05],
	&"scope_in": [2, -12.0, &"Weapons", 0.03],
	&"scope_out": [2, -13.0, &"Weapons", 0.03],
	&"reload_mag_out": [1, -10.0, &"Weapons", 0.02],
	&"reload_mag_in": [1, -8.0, &"Weapons", 0.02],
	&"reload_bolt": [1, -8.0, &"Weapons", 0.02],
	&"reload_foley": [3, -14.0, &"Weapons", 0.05],
	&"mag_out_light": [1, -10.0, &"Weapons", 0.03],
	&"mag_in_light": [1, -9.0, &"Weapons", 0.03],
	&"slide_back": [1, -10.0, &"Weapons", 0.03],
	&"slide_home": [1, -9.0, &"Weapons", 0.03],
	&"mag_out_heavy": [1, -8.0, &"Weapons", 0.03],
	&"mag_in_heavy": [1, -7.0, &"Weapons", 0.03],
	&"bolt_heavy": [1, -7.0, &"Weapons", 0.03],
	&"handle_pull": [1, -10.0, &"Weapons", 0.03],
	&"handle_home": [1, -8.0, &"Weapons", 0.03],
	&"catch_slap": [1, -7.0, &"Weapons", 0.03],
	&"shell_in": [3, -9.0, &"Weapons", 0.03],
	&"pump_back": [1, -7.0, &"Weapons", 0.03],
	&"pump_home": [1, -7.0, &"Weapons", 0.03],
	&"break_open": [1, -8.0, &"Weapons", 0.03],
	&"break_shut": [1, -7.0, &"Weapons", 0.03],
	&"shells_out": [1, -9.0, &"Weapons", 0.03],
	&"cover_open": [1, -9.0, &"Weapons", 0.03],
	&"cover_shut": [1, -8.0, &"Weapons", 0.03],
	&"belt_lay": [1, -10.0, &"Weapons", 0.03],
	&"cylinder_open": [1, -10.0, &"Weapons", 0.03],
	&"cylinder_shut": [1, -9.0, &"Weapons", 0.03],
	&"round_in": [2, -11.0, &"Weapons", 0.03],
	&"casings_drop": [2, -11.0, &"Weapons", 0.03],
	&"bolt_up": [1, -9.0, &"Weapons", 0.03],
	&"bolt_back": [1, -8.0, &"Weapons", 0.03],
	&"bolt_home": [1, -8.0, &"Weapons", 0.03],
	&"bolt_down": [1, -9.0, &"Weapons", 0.03],
	&"rocket_in": [1, -7.0, &"Weapons", 0.03],
	&"tube_drop": [1, -8.0, &"Weapons", 0.03],
	&"tube_shoulder": [1, -9.0, &"Weapons", 0.03],
	&"string_draw": [1, -9.0, &"Weapons", 0.03],
	&"bolt_lay": [1, -10.0, &"Weapons", 0.03],
	&"blade_in": [1, -8.0, &"Weapons", 0.03],
	&"lock_seek": [1, -12.0, &"Weapons", 0],
	&"lock_on": [1, -12.0, &"Weapons", 0],
	# Hit ticks and menus. These keep playing while the game is paused.
	&"hit": [3, -2.0, &"UI", 0.04],
	&"hit_head": [3, -3.0, &"UI", 0.03],
	&"kill": [3, -2.5, &"UI", 0.02],
	&"ui_move": [1, -5.0, &"UI", 0],
	&"ui_select": [1, -2.0, &"UI", 0],
	&"armoury_open": [1, -7.0, &"UI", 0],
	&"armoury_pick": [1, -9.0, &"UI", 0],
	&"armoury_take": [1, -7.0, &"UI", 0],
}
## Gun: the class of its echo and far-off sound, and the level of its own shot in dB.
## An empty class is a gun too quiet to echo.
const GUNS := {
	&"m4a1": [&"rifle", -2.4],
	&"m16": [&"rifle", -1.1],
	&"enfield": [&"rifle", -2.7],
	&"m14": [&"heavy", -0.5],
	&"famas": [&"rifle", -1.0],
	&"galil": [&"rifle", -1.9],
	&"aug": [&"rifle", -2.0],
	&"fnfal": [&"heavy", -0.4],
	&"ak47": [&"rifle", -2.7],
	&"commando": [&"rifle", -1.7],
	&"g11": [&"rifle", -0.7],
	&"mp5k": [&"smg", -2.1],
	&"skorpion": [&"smg", -0.9],
	&"mac11": [&"smg", -2.6],
	&"ak74u": [&"smg", -1.8],
	&"uzi": [&"smg", -2.7],
	&"pm63": [&"smg", -2.4],
	&"mpl": [&"smg", -3.1],
	&"spectre": [&"smg", -1.5],
	&"kiparis": [&"smg", -2.3],
	&"hk21": [&"heavy", -1.4],
	&"rpk": [&"heavy", -1.1],
	&"m60": [&"heavy", -2.3],
	&"stoner63": [&"heavy", -1.3],
	&"dragunov": [&"sniper", -0.1],
	&"wa2000": [&"sniper", -0.3],
	&"l96a1": [&"sniper", -0.3],
	&"psg1": [&"sniper", 0.0],
	&"olympia": [&"shotgun", -1.2],
	&"stakeout": [&"shotgun", 0.0],
	&"spas12": [&"shotgun", 0.0],
	&"hs10": [&"shotgun", 0.0],
	&"asp": [&"smg", -1.8],
	&"makarov": [&"smg", -3.8],
	&"cz75": [&"smg", -3.7],
	&"m1911": [&"smg", -6.0],
	&"python": [&"sniper", -0.6],
	&"m72law": [&"shotgun", -2.6],
	&"rpg7": [&"shotgun", -4.0],
	&"strela3": [&"shotgun", -4.9],
	&"chinalake": [&"smg", -5.1],
	&"crossbow": [&"", -7.1],
	&"ballistic_knife": [&"", -7.5],
	&"scarh": [&"heavy", -0.8],
	&"mp40": [&"smg", -3.3],
	&"intervention": [&"sniper", 0.0],
	&"barrett": [&"sniper", -0.5],
	&"kar98k": [&"sniper", 0.0],
	# Through a silencer: no echo, and nobody far off hears it.
	&"quiet_rifle": [&"", -8.0],
	&"quiet_smg": [&"", -9.0],
	&"quiet_pistol": [&"", -10.0],
	&"quiet_sniper": [&"", -6.0],
}
## Guns that have their own version of a handling sound, in files named sound_gun_n.
const OWN := {&"chinalake": [&"shell_in", &"pump_back", &"pump_home"]}
## Each class of gun: tail outdoors, tail indoors, heard from far off.
const CLASSES := {
	&"rifle": [&"tail_rifle_out", &"tail_rifle_in", &"far_rifle"],
	&"smg": [&"tail_smg_out", &"tail_smg_in", &"far_smg"],
	&"heavy": [&"tail_heavy_out", &"tail_heavy_in", &"far_heavy"],
	&"shotgun": [&"tail_shotgun_out", &"tail_shotgun_in", &"far_shotgun"],
	&"sniper": [&"tail_sniper_out", &"tail_sniper_in", &"far_sniper"],
}
## These go round for as long as the thing they follow is there.
const LOOPS: Array[StringName] = [&"rocket_fly", &"drone_fly"]
## Shots recorded for each gun. The M4A1, the first of them, has more.
const VARIATIONS := 4
const MORE_VARIATIONS := {&"m4a1": 6}
## Names of the per-surface sounds, built once so steps and hits make no new strings.
## The sounds a part makes going on in the workshop, by where on the gun it goes: first the part,
## then what holds it, so long after.
const FITTING := {&"sight": [&"bolt_lay", &"catch_slap"], &"muzzle": [&"scope_in", &"cylinder_shut"], &"barrel": [&"break_open", &"break_shut"],
	&"under": [&"handle_pull", &"handle_home"], &"side": [&"bolt_up", &"bolt_down"], &"magazine": [&"mag_out_light", &"mag_in_heavy"],
	&"stock": [&"bolt_back", &"bolt_home"], &"trigger": [&"cylinder_open", &"dry_fire"], &"pair": [&"raise_light", &"slide_home"]}
const FIT_AFTER := 0.22
## How often a bullet on hard things sings off.
const RICOCHETS := {&"metal": 0.35, &"concrete": 0.15}
## How each ground takes a falling cartridge case: level in dB and pitch.
const CASINGS := {&"concrete": [0.0, 1.0], &"metal": [2.0, 1.14], &"wood": [-2.0, 0.74], &"dirt": [-13.0, 0.62], &"flesh": [-13.0, 0.62]}
const STEPS := {&"concrete": &"step_concrete", &"metal": &"step_metal", &"wood": &"step_wood", &"dirt": &"step_dirt", &"flesh": &"step_dirt"}
const LANDS := {&"concrete": &"land_concrete", &"metal": &"land_metal", &"wood": &"land_wood", &"dirt": &"land_dirt", &"flesh": &"land_dirt"}
const IMPACTS := {&"concrete": &"impact_concrete", &"metal": &"impact_metal", &"wood": &"impact_wood", &"dirt": &"impact_dirt", &"flesh": &"impact_flesh"}
## Name: distance in metres at full level, distance where it is silent. Others use DEFAULT_REACH.
const REACH := {
	&"far_rifle": [45.0, 600.0],
	&"far_smg": [40.0, 500.0],
	&"far_heavy": [50.0, 700.0],
	&"far_shotgun": [45.0, 600.0],
	&"far_sniper": [60.0, 900.0],
	&"explosion": [22.0, 400.0],
	&"explosion_far": [25.0, 800.0],
	&"blast_debris": [6.0, 60.0],
	&"blast_tail_out": [30.0, 500.0],
	&"blast_tail_walls": [25.0, 300.0],
	&"blast_tail_in": [20.0, 120.0],
	&"rocket_fly": [12.0, 250.0],
	&"drone_fly": [10.0, 200.0],
	&"drone_down": [14.0, 250.0],
	&"ping_steel": [14.0, 200.0],
	&"buzzer": [10.0, 90.0],
	&"impact_metal": [6.0, 110.0],
	# Your own bullet meeting a man is heard from well off.
	&"impact_flesh": [7.0, 90.0],
	&"ricochet": [7.0, 110.0],
	&"casing": [2.0, 20.0],
	&"grunt": [5.0, 60.0],
	&"death": [6.0, 70.0],
	&"gun_drop": [3.0, 45.0],
}
const DEFAULT_REACH := [4.0, 70.0]
## How far off another's gun is heard, up close.
const GUN_REACH := [14.0, 350.0]
const QUIET_REACH := [3.5, 34.0]
## Another's gun against the same gun in the player's hands, in dB.
const OTHERS_UNDER := 5.0

const LOCAL_VOICES := 24
const UI_VOICES := 4
## Enough for the fastest gun's shots to ring out over each other.
const SHOT_VOICES := 8
const LAST_VOICES := 4
const FOLLOW_VOICES := 8
const TAIL_VOICES := 4
const WORLD_3D_VOICES := 24
const SHOT_3D_VOICES := 12
const PENDING := 24

const SOUND_SPEED := 343.0
## A blast nearer than this dulls the ears, a metre further for every point of its size.
const DEAFENS := 9.0
## Seconds after the bang that the first stones land.
const DEBRIS_AFTER := 0.3
## Beyond this a blast throws no stones at the listener and has no roll of its own.
const BLAST_NEAR := 45.0
## The action rings out over the last fifth of a magazine, within these limits.
const LAST_SHARE := 0.2
const LAST_FEWEST := 3
const LAST_MOST := 10
## Magazines smaller than this have no warning.
const LAST_MAGAZINE := 8
const TAIL_FADE := 420.0
const PROBE_EVERY := 0.25
const PROBE_UP := 14.0
const PROBE_AROUND := 9.0
const PROBE_SIDES := 6


class Bank:
	var streams: Array[AudioStream] = []
	var last: int = -1
	var gain: float = 0.0
	var bus: StringName = &"World"
	var jitter: float = 0.0
	var reach: float = 4.0
	var silent_at: float = 70.0


## 0 outdoors, 1 in a room. Picks between the two shot tails.
var indoor: float = 0.0
## What a map's loose ground is under a boot: earth, gravel or snow.
var loose_ground: StringName = &"step_dirt"

var _banks := {}
## A gun's shot as its holder hears it, and as others do.
var _close := {}
var _others := {}
var _own := {}
## Guns whose shots are still being read, with the files asked for.
var _loading := {}
var _warned := {}
var _rng := RandomNumberGenerator.new()
var _player: Player

var _local: Array[AudioStreamPlayer] = []
## Hit ticks and menu clicks. These keep playing while the game is paused.
var _ui: Array[AudioStreamPlayer] = []
var _shots: Array[AudioStreamPlayer] = []
var _lasts: Array[AudioStreamPlayer] = []
var _tails_out: Array[AudioStreamPlayer] = []
var _tails_in: Array[AudioStreamPlayer] = []
var _world: Array[AudioStreamPlayer3D] = []
var _gunfire: Array[AudioStreamPlayer3D] = []
var _followers: Array[AudioStreamPlayer3D] = []
## What each follower is following, and which sound it is.
var _followed: Array = []
var _following: Array[StringName] = []
var _next_last: int = 0
var _next_local: int = 0
var _next_shot: int = 0
var _next_tail: int = 0
var _next_world: int = 0
var _next_gunfire: int = 0

## Shots and blasts that are still on their way to the listener, and each blast's size.
var _due := PackedFloat32Array()
var _from := PackedVector3Array()
var _what: Array[StringName] = []
var _sizes := PackedFloat32Array()
var _ears: BlastEars
## Share of the directions round the listener that are closed by a wall.
var _walled: float = 0.0

var _probe_left: float = 0.0
var _indoor_target: float = 0.0
var _probe: PhysicsRayQueryParameters3D


func _ready() -> void:
	_rng.randomize()
	# Asked for all at once, the files are read side by side on every core.
	for sound: StringName in SOUNDS:
		for i in int(SOUNDS[sound][0]):
			ResourceLoader.load_threaded_request("%s%s_%d.wav" % [FOLDER, sound, i + 1])
	for sound: StringName in SOUNDS:
		_load_bank(sound)
	for gun: StringName in OWN:
		_load_own(gun)
	_make_voices(_local, LOCAL_VOICES)
	_make_voices(_ui, UI_VOICES)
	for voice in _ui:
		voice.process_mode = Node.PROCESS_MODE_ALWAYS
	_make_voices(_shots, SHOT_VOICES)
	_make_voices(_lasts, LAST_VOICES)
	_make_voices(_tails_out, TAIL_VOICES)
	_make_voices(_tails_in, TAIL_VOICES)
	_make_voices_3d(_world, WORLD_3D_VOICES)
	_make_voices_3d(_gunfire, SHOT_3D_VOICES)
	_make_voices_3d(_followers, FOLLOW_VOICES)
	_followed.resize(FOLLOW_VOICES)
	_following.resize(FOLLOW_VOICES)
	_what.resize(PENDING)
	_due.resize(PENDING)
	_due.fill(-1.0)
	_from.resize(PENDING)
	_sizes.resize(PENDING)
	_ears = BlastEars.new()
	add_child(_ears)
	add_child(preload("res://audio/body_sounds.gd").new())
	_probe = PhysicsRayQueryParameters3D.new()
	_probe.collision_mask = 1
	Events.player_spawned.connect(func(p: Player) -> void: _player = p)


## Silence everything on the way out, so quitting mid-sound leaves nothing behind.
func _exit_tree() -> void:
	for voice in _local + _ui + _shots + _lasts + _tails_out + _tails_in:
		voice.stop()
		voice.stream = null
	for voice in _world + _gunfire + _followers:
		voice.stop()
		voice.stream = null
	for gun: StringName in _loading.keys():
		_finish(gun)
	_banks.clear()
	_close.clear()
	_others.clear()
	_own.clear()
	# Give the mixer one turn to let go of what it was playing.
	OS.delay_msec(60)


## A shot. local means the player at the keyboard fired it.
func shot(weapon_id: StringName, at: Vector3, local: bool) -> void:
	prepare(weapon_id)
	if local:
		_local_shot(weapon_id)
	else:
		_send(weapon_id, at, 12.0)


## Ask for a gun's shots ahead of time, so that its first one does not wait for them.
func prepare(weapon_id: StringName) -> void:
	if _close.has(weapon_id):
		return
	if not GUNS.has(weapon_id):
		if not _warned.has(weapon_id):
			_warned[weapon_id] = true
			push_warning("Sfx: no shot for gun '%s'" % weapon_id)
		return
	var close := Bank.new()
	var files: Array[String] = []
	for i in int(MORE_VARIATIONS.get(weapon_id, VARIATIONS)):
		files.append("%sshot_%s_%d.wav" % [FOLDER, weapon_id, i + 1])
		ResourceLoader.load_threaded_request(files[i])
	_loading[weapon_id] = files
	close.gain = GUNS[weapon_id][1]
	close.bus = &"PlayerGun"
	close.jitter = 0.022
	var other := Bank.new()
	other.streams = close.streams
	# Always clearly under the player's own, even at arm's length.
	other.gain = close.gain - OTHERS_UNDER
	other.bus = &"Weapons"
	other.jitter = 0.04
	var heard: Array = QUIET_REACH if weapon_id.begins_with("quiet_") else GUN_REACH
	other.reach = heard[0]
	other.silent_at = heard[1]
	_close[weapon_id] = close
	_others[weapon_id] = other


## Take in a gun's shots, waiting for any still on the way. Both banks share the list.
func _finish(weapon_id: StringName) -> void:
	for path: String in _loading[weapon_id]:
		var stream := ResourceLoader.load_threaded_get(path) as AudioStream
		if stream:
			_close[weapon_id].streams.append(stream)
	_loading.erase(weapon_id)


## Keep a sound on a moving thing until it is gone. Rocket and drone sounds go round until then.
func follow(sound: StringName, node: Node3D) -> void:
	var bank := _bank(sound)
	if bank == null or not is_instance_valid(node):
		return
	var spare := -1
	for i in FOLLOW_VOICES:
		if not _followers[i].playing:
			spare = i
		elif _followed[i] == node and _following[i] == sound:
			return
	if spare < 0:
		return
	_followed[spare] = node
	_following[spare] = sound
	_start_3d(_followers[spare], bank, node.global_position, 0.0)


## Stop what follows a thing that stays about after it should be quiet.
func unfollow(node: Node3D) -> void:
	for i in FOLLOW_VOICES:
		if _followers[i].playing and _followed[i] == node:
			_followers[i].stop()
			_followed[i] = null


## A named sound at a place in the world. For a blast, volume_db is its size: 0 a hand grenade,
## more is bigger and deeper, less is smaller and sharper.
func play_at(sound: StringName, at: Vector3, volume_db: float = 0.0) -> void:
	# A blast is heard late and dull from far off, so it goes the same way as gunfire.
	if sound == &"explosion":
		_send(sound, at, 25.0, volume_db)
		return
	var pace := 1.0
	# A case and a body sound of what they come down on.
	if sound == &"casing":
		var ground: Array = CASINGS.get(_surface_under(at), CASINGS[&"concrete"])
		volume_db += float(ground[0])
		pace = ground[1]
	elif sound == &"body_fall":
		play_at(LANDS.get(_surface_under(at), &"land_concrete"), at, -3.0)
	var bank := _bank(sound)
	if bank == null:
		return
	var voice := _free_3d(_world, _next_world)
	_next_world = (_world.find(voice) + 1) % WORLD_3D_VOICES
	_start_3d(voice, bank, at, volume_db)
	voice.pitch_scale *= pace


## A part put on a gun in the workshop.
func fit(place: StringName) -> void:
	var sounds: Array = FITTING.get(place, [&"armoury_pick", &"armoury_take"])
	play(sounds[0], 6.0)
	get_tree().create_timer(FIT_AFTER, true, false, true).timeout.connect(play.bind(sounds[1], 4.0))


## A named sound with no place: the player's own gun handling, hit ticks, menus.
## A gun with its own version of the sound gets that one.
func play(sound: StringName, volume_db: float = 0.0) -> void:
	var bank := _own_bank(sound)
	if bank == null:
		bank = _bank(sound)
	if bank == null:
		return
	if bank.bus == &"UI":
		_start(_ui[_free(_ui, 0)], bank, volume_db)
		return
	_next_local = _free(_local, _next_local)
	_start(_local[_next_local], bank, volume_db)


func footstep(surface: StringName, at: Vector3, loudness: float, local: bool) -> void:
	var sound: StringName = STEPS.get(surface, &"step_concrete")
	if sound == &"step_dirt":
		sound = loose_ground
	# Flat on the ground there are no steps, only the drag of clothes and kit.
	if local and is_instance_valid(_player) and _player.level > 1.5:
		sound = &"crawl"
	# Crouching is about 0.2, walking 0.7, sprinting 1.
	var level := linear_to_db(clampf(loudness, 0.1, 1.0)) * 0.7 + 2.0
	if local:
		play(sound, level)
		if is_instance_valid(_player) and _player.sprinting:
			play(&"gear")
	else:
		# A few dB under your own at the same pace, so the two are told apart.
		play_at(sound, at, level + 3.0)


func land(surface: StringName, at: Vector3, strength: float) -> void:
	play_at(LANDS.get(surface, &"land_concrete"), at, linear_to_db(clampf(strength, 0.2, 1.0)) * 0.6)


func impact(surface: StringName, at: Vector3) -> void:
	play_at(IMPACTS.get(surface, &"impact_concrete"), at)
	if _rng.randf() < float(RICOCHETS.get(surface, 0.0)):
		play_at(&"ricochet", at)


func _process(delta: float) -> void:
	for voice in _tails_out:
		_fade_old_tail(voice, delta)
	for voice in _tails_in:
		_fade_old_tail(voice, delta)
	for i in PENDING:
		if _due[i] < 0.0:
			continue
		_due[i] -= delta
		if _due[i] <= 0.0:
			_due[i] = -1.0
			_arrive(_what[i], _from[i], _from[i].distance_to(_listener()), _sizes[i])
	_move_followers()


## A few times a second, look for a roof and walls around the player.
func _physics_process(delta: float) -> void:
	indoor = move_toward(indoor, _indoor_target, delta * 2.5)
	_probe_left -= delta
	if _probe_left > 0.0 or not is_instance_valid(_player):
		return
	_probe_left = PROBE_EVERY
	for gun in _player.weapons:
		if gun.data:
			prepare(gun.sound_id())
	var space := _player.get_world_3d().direct_space_state
	var head := _player.global_position + Vector3.UP * 1.5
	var walls := 0
	for i in PROBE_SIDES:
		var angle := TAU * i / PROBE_SIDES
		if _blocked(space, head, head + Vector3(cos(angle), 0.0, sin(angle)) * PROBE_AROUND):
			walls += 1
	_walled = float(walls) / PROBE_SIDES
	if _blocked(space, head, head + Vector3.UP * PROBE_UP):
		_indoor_target = clampf(0.4 + walls * 0.15, 0.0, 1.0)
	else:
		_indoor_target = 0.25 if walls >= PROBE_SIDES - 1 else 0.0


## What lies just under a place in the world.
func _surface_under(at: Vector3) -> StringName:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return &"concrete"
	_probe.from = at + Vector3.UP * 0.2
	_probe.to = at + Vector3.DOWN * 1.4
	return Surface.of(camera.get_world_3d().direct_space_state.intersect_ray(_probe).get("collider"))


func _blocked(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	_probe.from = from
	_probe.to = to
	return not space.intersect_ray(_probe).is_empty()


func _local_shot(weapon_id: StringName) -> void:
	if _loading.has(weapon_id):
		_finish(weapon_id)
	var close: Bank = _close.get(weapon_id)
	if close == null or close.streams.is_empty():
		return
	_start(_shots[_next_shot], close, 0.0)
	_next_shot = (_next_shot + 1) % SHOT_VOICES
	_last_rounds()
	var kind: StringName = GUNS[weapon_id][0]
	if kind == &"":
		return
	# One tail at a time: the old one ducks away as the new one starts, so a burst never stacks them.
	_next_tail = (_next_tail + 1) % TAIL_VOICES
	for i in TAIL_VOICES:
		_tails_out[i].set_meta(&"old", true)
		_tails_in[i].set_meta(&"old", true)
	_start_tail(_tails_out[_next_tail], CLASSES[kind][0], cos(indoor * PI * 0.5))
	_start_tail(_tails_in[_next_tail], CLASSES[kind][1], sin(indoor * PI * 0.5))


## The action gets louder as the magazine runs out.
func _last_rounds() -> void:
	if not is_instance_valid(_player) or _player.weapon.data.magazine < LAST_MAGAZINE:
		return
	var last := clampi(roundi(_player.weapon.data.magazine * LAST_SHARE), LAST_FEWEST, LAST_MOST)
	var bank := _bank(&"shot_last")
	if _player.weapon.ammo >= last or bank == null:
		return
	var emptier := 1.0 - float(_player.weapon.ammo) / last
	_start(_lasts[_next_last], bank, lerpf(-5.0, 1.0, emptier))
	_next_last = (_next_last + 1) % LAST_VOICES


func _start_tail(voice: AudioStreamPlayer, sound: StringName, share: float) -> void:
	var bank := _bank(sound)
	if bank == null or share < 0.05:
		return
	voice.set_meta(&"old", false)
	_start(voice, bank, linear_to_db(share))


func _fade_old_tail(voice: AudioStreamPlayer, delta: float) -> void:
	if not voice.playing or not voice.get_meta(&"old"):
		return
	voice.volume_db -= TAIL_FADE * delta
	if voice.volume_db < -50.0:
		voice.stop()


## Another's shot or a blast: at once when near, otherwise after the time sound takes.
func _send(what: StringName, at: Vector3, near: float, size: float = 0.0) -> void:
	var distance := at.distance_to(_listener())
	if distance < near:
		_arrive(what, at, distance, size)
		return
	_later(what, at, distance / SOUND_SPEED, size)


func _later(what: StringName, at: Vector3, seconds: float, size: float) -> void:
	for i in PENDING:
		if _due[i] < 0.0:
			_due[i] = seconds
			_from[i] = at
			_what[i] = what
			_sizes[i] = size
			return


## Close up it cracks, far away it thumps.
func _arrive(what: StringName, at: Vector3, distance: float, size: float) -> void:
	var far := smoothstep(30.0, 75.0, distance)
	if what == &"explosion":
		_blast(at, distance, far, size)
		return
	if what == &"blast_debris":
		_arrive_layer(_world, _bank(what), at, 1.0)
		return
	if not GUNS.has(what):
		return
	if _loading.has(what):
		_finish(what)
	var kind: StringName = GUNS[what][0]
	if kind == &"":
		far = 0.0
	else:
		_arrive_layer(_gunfire, _bank(CLASSES[kind][2]), at, far)
	_arrive_layer(_gunfire, _others.get(what), at, 1.0 - far)


## The bang, then what the place does with it: the roll that suits where the listener stands, stones
## coming down, and ringing ears if it was at hand. A big one is deeper and longer.
func _blast(at: Vector3, distance: float, far: float, size: float) -> void:
	var pace := clampf(1.0 - size * 0.025, 0.8, 1.18)
	var more := clampf(size * 0.4, -5.0, 4.0)
	_arrive_layer(_world, _bank(&"explosion"), at, 1.0 - far, pace, more)
	_arrive_layer(_gunfire, _bank(&"explosion_far"), at, far, pace, more)
	var roll := &"blast_tail_out"
	if indoor > 0.5:
		roll = &"blast_tail_in"
	elif _walled >= 0.5:
		roll = &"blast_tail_walls"
	_arrive_layer(_gunfire, _bank(roll), at, 1.0 - far, pace, more)
	if distance < BLAST_NEAR and size > -3.0:
		_later(&"blast_debris", at, DEBRIS_AFTER, size)
	var deafens := DEAFENS + maxf(size, 0.0)
	if distance < deafens:
		_ears.hit(clampf(1.3 - distance / deafens, 0.3, 1.0))
		play(&"ear_ring", linear_to_db(_ears.dullness()))


func _arrive_layer(pool: Array[AudioStreamPlayer3D], bank: Bank, at: Vector3, share: float, pace: float = 1.0, more: float = 0.0) -> void:
	if bank == null or bank.streams.is_empty() or share < 0.03:
		return
	var next := _next_world if is_same(pool, _world) else _next_gunfire
	var voice := _free_3d(pool, next)
	next = (pool.find(voice) + 1) % pool.size()
	if is_same(pool, _world):
		_next_world = next
	else:
		_next_gunfire = next
	_start_3d(voice, bank, at, linear_to_db(share) + more)
	voice.pitch_scale *= pace


func _move_followers() -> void:
	for i in FOLLOW_VOICES:
		if not _followers[i].playing:
			continue
		var node: Variant = _followed[i]
		if is_instance_valid(node) and node.is_inside_tree() and not node.is_queued_for_deletion():
			_followers[i].global_position = node.global_position
		else:
			_followers[i].stop()
			_followed[i] = null


func _listener() -> Vector3:
	var camera := get_viewport().get_camera_3d()
	return camera.global_position if camera else Vector3.ZERO


func _start(voice: AudioStreamPlayer, bank: Bank, volume_db: float) -> void:
	voice.stream = _pick(bank)
	voice.bus = bank.bus
	voice.volume_db = bank.gain + volume_db + _rng.randf_range(-0.6, 0.6)
	voice.pitch_scale = 1.0 + _rng.randf_range(-bank.jitter, bank.jitter)
	voice.play()


func _start_3d(voice: AudioStreamPlayer3D, bank: Bank, at: Vector3, volume_db: float) -> void:
	voice.stream = _pick(bank)
	voice.bus = bank.bus
	voice.global_position = at
	voice.unit_size = bank.reach
	voice.max_distance = bank.silent_at
	voice.volume_db = bank.gain + volume_db + _rng.randf_range(-1.0, 1.0)
	voice.pitch_scale = 1.0 + _rng.randf_range(-bank.jitter, bank.jitter)
	voice.play()


## A random variation, never the same one twice in a row.
func _pick(bank: Bank) -> AudioStream:
	var count := bank.streams.size()
	var index := 0
	if count > 1:
		index = _rng.randi_range(0, count - 2) if bank.last >= 0 else _rng.randi_range(0, count - 1)
		if bank.last >= 0 and index >= bank.last:
			index += 1
	bank.last = index
	return bank.streams[index]


## The first idle player from next onwards, or next itself when all are busy.
func _free(pool: Array[AudioStreamPlayer], next: int) -> int:
	for i in pool.size():
		var index := (next + i) % pool.size()
		if not pool[index].playing:
			return index
	return next


func _free_3d(pool: Array[AudioStreamPlayer3D], next: int) -> AudioStreamPlayer3D:
	for i in pool.size():
		var voice := pool[(next + i) % pool.size()]
		if not voice.playing:
			return voice
	return pool[next]


func _own_bank(sound: StringName) -> Bank:
	if not is_instance_valid(_player) or _player.weapon.data == null or not _own.has(_player.weapon.data.id):
		return null
	return _own[_player.weapon.data.id].get(sound)


func _bank(sound: StringName) -> Bank:
	var bank: Bank = _banks.get(sound)
	if bank == null and not _warned.has(sound):
		_warned[sound] = true
		push_warning("Sfx: no sound called '%s'" % sound)
	return bank


func _load_bank(sound: StringName) -> void:
	var bank := _new_bank(sound, sound, SOUNDS[sound][0])
	if not bank.streams.is_empty():
		_banks[sound] = bank


func _load_own(gun: StringName) -> void:
	var sounds := {}
	for sound: StringName in OWN[gun]:
		sounds[sound] = _new_bank(sound, "%s_%s" % [sound, gun], 1)
	_own[gun] = sounds


## The settings of a named sound, with the recordings from the files of that name.
func _new_bank(sound: StringName, files: String, count: int) -> Bank:
	var entry: Array = SOUNDS[sound]
	var bank := Bank.new()
	bank.gain = entry[1]
	bank.bus = entry[2]
	bank.jitter = entry[3]
	var reach: Array = REACH.get(sound, DEFAULT_REACH)
	bank.reach = reach[0]
	bank.silent_at = reach[1]
	bank.streams = _load_streams(files, count)
	if sound in LOOPS:
		for stream: AudioStreamWAV in bank.streams:
			stream.loop_mode = AudioStreamWAV.LOOP_FORWARD
			stream.loop_end = roundi(stream.get_length() * stream.mix_rate)
	return bank


## Files name_1.wav to name_count.wav, asked for in advance or read now.
func _load_streams(files: String, count: int) -> Array[AudioStream]:
	var streams: Array[AudioStream] = []
	for i in count:
		var path := "%s%s_%d.wav" % [FOLDER, files, i + 1]
		if not ResourceLoader.exists(path):
			push_warning("Sfx: missing file " + path)
			continue
		var asked := ResourceLoader.load_threaded_get_status(path) != ResourceLoader.THREAD_LOAD_INVALID_RESOURCE
		streams.append((ResourceLoader.load_threaded_get(path) if asked else load(path)) as AudioStream)
	return streams


func _make_voices(pool: Array[AudioStreamPlayer], count: int) -> void:
	for i in count:
		var voice := AudioStreamPlayer.new()
		voice.set_meta(&"old", false)
		add_child(voice)
		pool.append(voice)


func _make_voices_3d(pool: Array[AudioStreamPlayer3D], count: int) -> void:
	for i in count:
		var voice := AudioStreamPlayer3D.new()
		voice.attenuation_model = AudioStreamPlayer3D.ATTENUATION_INVERSE_DISTANCE
		# Far sounds lose their highs.
		voice.attenuation_filter_cutoff_hz = 3500.0
		voice.attenuation_filter_db = -20.0
		# Standing next to a sound must not make it louder than its set level.
		voice.max_db = 0.0
		add_child(voice)
		pool.append(voice)
