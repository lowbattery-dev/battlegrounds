extends Node
## Every sound in the game goes through here.
## All files are loaded once at the start and played through fixed pools of players,
## so firing never creates anything. Missing names warn once and are then ignored.

const FOLDER := "res://audio/sounds/"
## Name: how many variations, level in dB, bus, how far the pitch may wander.
const SOUNDS := {
	&"shot_close": [6, -0.5, &"PlayerGun", 0.025],
	&"shot_last": [3, -5.0, &"PlayerGun", 0.02],
	&"shot_tail_out": [3, -5.0, &"PlayerGun", 0.04],
	&"shot_tail_in": [3, -6.0, &"PlayerGun", 0.04],
	&"shot_world": [6, 0.0, &"Weapons", 0.04],
	&"shot_far": [4, -2.0, &"Weapons", 0.05],
	&"step_concrete": [6, -11.0, &"World", 0.06],
	&"step_metal": [6, -13.0, &"World", 0.05],
	&"step_wood": [6, -11.0, &"World", 0.06],
	&"step_dirt": [6, -10.0, &"World", 0.07],
	&"land_concrete": [2, -6.0, &"World", 0.05],
	&"land_metal": [2, -8.0, &"World", 0.05],
	&"land_wood": [2, -6.0, &"World", 0.05],
	&"land_dirt": [2, -5.0, &"World", 0.05],
	&"impact_concrete": [4, -5.0, &"World", 0.08],
	&"impact_metal": [4, -7.0, &"World", 0.08],
	&"impact_wood": [4, -5.0, &"World", 0.08],
	&"impact_dirt": [4, -5.0, &"World", 0.08],
	&"impact_flesh": [4, -4.0, &"World", 0.08],
	&"ping_steel": [4, -3.0, &"World", 0.015],
	&"target_up": [1, -5.0, &"World", 0.03],
	&"target_down": [1, -5.0, &"World", 0.03],
	&"buzzer": [1, -8.0, &"World", 0.0],
	&"mantle": [2, -8.0, &"World", 0.05],
	&"casing": [4, -12.0, &"World", 0.08],
	&"near_miss": [4, -4.0, &"World", 0.06],
	&"dry_fire": [2, -10.0, &"Weapons", 0.03],
	&"raise": [1, -12.0, &"Weapons", 0.03],
	&"aim_in": [2, -13.0, &"Weapons", 0.05],
	&"aim_out": [2, -15.0, &"Weapons", 0.05],
	&"reload_mag_out": [1, -10.0, &"Weapons", 0.02],
	&"reload_mag_in": [1, -8.0, &"Weapons", 0.02],
	&"reload_bolt": [1, -8.0, &"Weapons", 0.02],
	&"reload_foley": [3, -14.0, &"Weapons", 0.05],
	&"hit": [1, -2.0, &"UI", 0.0],
	&"hit_head": [1, -3.0, &"UI", 0.0],
	&"kill": [1, -3.5, &"UI", 0.0],
	&"ui_move": [1, -12.0, &"UI", 0.0],
	&"ui_select": [1, -8.0, &"UI", 0.0],
}
## Names of the per-surface sounds, built once so steps and hits make no new strings.
const STEPS := {&"concrete": &"step_concrete", &"metal": &"step_metal", &"wood": &"step_wood", &"dirt": &"step_dirt", &"flesh": &"step_dirt"}
const LANDS := {&"concrete": &"land_concrete", &"metal": &"land_metal", &"wood": &"land_wood", &"dirt": &"land_dirt", &"flesh": &"land_dirt"}
const IMPACTS := {&"concrete": &"impact_concrete", &"metal": &"impact_metal", &"wood": &"impact_wood", &"dirt": &"impact_dirt", &"flesh": &"impact_flesh"}
## Name: distance in metres at full level, distance where it is silent. Others use DEFAULT_REACH.
const REACH := {
	&"shot_world": [14.0, 350.0],
	&"shot_far": [45.0, 600.0],
	&"ping_steel": [14.0, 200.0],
	&"buzzer": [10.0, 90.0],
	&"impact_metal": [6.0, 110.0],
	&"casing": [2.0, 20.0],
}
const DEFAULT_REACH := [4.0, 70.0]

const LOCAL_VOICES := 24
const UI_VOICES := 4
const SHOT_VOICES := 6
const TAIL_VOICES := 4
const WORLD_3D_VOICES := 24
const SHOT_3D_VOICES := 12
const PENDING := 24

const SOUND_SPEED := 343.0
const LAST_ROUNDS := 6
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

var _banks := {}
var _warned := {}
var _rng := RandomNumberGenerator.new()
var _player: Player

var _local: Array[AudioStreamPlayer] = []
## Hit ticks and menu clicks. These keep playing while the game is paused.
var _ui: Array[AudioStreamPlayer] = []
var _shots: Array[AudioStreamPlayer] = []
var _tails_out: Array[AudioStreamPlayer] = []
var _tails_in: Array[AudioStreamPlayer] = []
var _world: Array[AudioStreamPlayer3D] = []
var _gunfire: Array[AudioStreamPlayer3D] = []
var _next_local: int = 0
var _next_shot: int = 0
var _next_tail: int = 0
var _next_world: int = 0
var _next_gunfire: int = 0

## Shots from others that are still on their way to the listener.
var _due := PackedFloat32Array()
var _from := PackedVector3Array()

var _probe_left: float = 0.0
var _indoor_target: float = 0.0
var _probe: PhysicsRayQueryParameters3D


func _ready() -> void:
	_rng.randomize()
	for sound: StringName in SOUNDS:
		_load_bank(sound)
	_make_voices(_local, LOCAL_VOICES)
	_make_voices(_ui, UI_VOICES)
	for voice in _ui:
		voice.process_mode = Node.PROCESS_MODE_ALWAYS
	_make_voices(_shots, SHOT_VOICES)
	_make_voices(_tails_out, TAIL_VOICES)
	_make_voices(_tails_in, TAIL_VOICES)
	_make_voices_3d(_world, WORLD_3D_VOICES)
	_make_voices_3d(_gunfire, SHOT_3D_VOICES)
	_due.resize(PENDING)
	_due.fill(-1.0)
	_from.resize(PENDING)
	_probe = PhysicsRayQueryParameters3D.new()
	_probe.collision_mask = 1
	Events.player_spawned.connect(func(p: Player) -> void: _player = p)


## Silence everything on the way out, so quitting mid-sound leaves nothing behind.
func _exit_tree() -> void:
	for voice in _local + _ui + _shots + _tails_out + _tails_in:
		voice.stop()
		voice.stream = null
	for voice in _world + _gunfire:
		voice.stop()
		voice.stream = null
	_banks.clear()
	# Give the mixer one turn to let go of what it was playing.
	OS.delay_msec(60)


## A rifle shot. local means the player at the keyboard fired it.
## There is one rifle so far, so every weapon_id sounds like the Kestrel.
func shot(_weapon_id: StringName, at: Vector3, local: bool) -> void:
	if local:
		_local_shot()
		return
	var distance := at.distance_to(_listener())
	if distance < 12.0:
		_gunshot_arrives(at, distance)
		return
	for i in PENDING:
		if _due[i] < 0.0:
			_due[i] = distance / SOUND_SPEED
			_from[i] = at
			return


## A named sound at a place in the world.
func play_at(sound: StringName, at: Vector3, volume_db: float = 0.0) -> void:
	var bank := _bank(sound)
	if bank == null:
		return
	var voice := _free_3d(_world, _next_world)
	_next_world = (_world.find(voice) + 1) % WORLD_3D_VOICES
	_start_3d(voice, bank, at, volume_db)


## A named sound with no place: the player's own gun handling, hit ticks, menus.
func play(sound: StringName, volume_db: float = 0.0) -> void:
	var bank := _bank(sound)
	if bank == null:
		return
	if bank.bus == &"UI":
		_start(_ui[_free(_ui, 0)], bank, volume_db)
		return
	_next_local = _free(_local, _next_local)
	_start(_local[_next_local], bank, volume_db)


func footstep(surface: StringName, at: Vector3, loudness: float, local: bool) -> void:
	var sound: StringName = STEPS.get(surface, &"step_concrete")
	# Crouching is about 0.2, walking 0.7, sprinting 1.
	var level := linear_to_db(clampf(loudness, 0.1, 1.0)) * 0.7 + 2.0
	if local:
		play(sound, level)
	else:
		play_at(sound, at, level + 6.0)


func land(surface: StringName, at: Vector3, strength: float) -> void:
	play_at(LANDS.get(surface, &"land_concrete"), at, linear_to_db(clampf(strength, 0.2, 1.0)) * 0.6)


func impact(surface: StringName, at: Vector3) -> void:
	play_at(IMPACTS.get(surface, &"impact_concrete"), at)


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
			_gunshot_arrives(_from[i], _from[i].distance_to(_listener()))


## A few times a second, look for a roof and walls around the player.
func _physics_process(delta: float) -> void:
	indoor = move_toward(indoor, _indoor_target, delta * 2.5)
	_probe_left -= delta
	if _probe_left > 0.0 or not is_instance_valid(_player):
		return
	_probe_left = PROBE_EVERY
	var space := _player.get_world_3d().direct_space_state
	var head := _player.global_position + Vector3.UP * 1.5
	var walls := 0
	for i in PROBE_SIDES:
		var angle := TAU * i / PROBE_SIDES
		if _blocked(space, head, head + Vector3(cos(angle), 0.0, sin(angle)) * PROBE_AROUND):
			walls += 1
	if _blocked(space, head, head + Vector3.UP * PROBE_UP):
		_indoor_target = clampf(0.4 + walls * 0.15, 0.0, 1.0)
	else:
		_indoor_target = 0.25 if walls >= PROBE_SIDES - 1 else 0.0


func _blocked(space: PhysicsDirectSpaceState3D, from: Vector3, to: Vector3) -> bool:
	_probe.from = from
	_probe.to = to
	return not space.intersect_ray(_probe).is_empty()


func _local_shot() -> void:
	_next_shot = _play_shot_layer(&"shot_close", _next_shot, 0.0)
	if is_instance_valid(_player) and _player.weapon.ammo < LAST_ROUNDS:
		# The action gets louder as the magazine runs out.
		var emptier := 1.0 - float(_player.weapon.ammo) / LAST_ROUNDS
		_next_shot = _play_shot_layer(&"shot_last", _next_shot, lerpf(-5.0, 1.0, emptier))
	# One tail at a time: the old one ducks away as the new one starts, so a burst never stacks them.
	_next_tail = (_next_tail + 1) % TAIL_VOICES
	for i in TAIL_VOICES:
		_tails_out[i].set_meta(&"old", true)
		_tails_in[i].set_meta(&"old", true)
	_start_tail(_tails_out[_next_tail], &"shot_tail_out", cos(indoor * PI * 0.5))
	_start_tail(_tails_in[_next_tail], &"shot_tail_in", sin(indoor * PI * 0.5))


func _play_shot_layer(sound: StringName, next: int, volume_db: float) -> int:
	var bank := _bank(sound)
	if bank == null:
		return next
	_start(_shots[next], bank, volume_db)
	return (next + 1) % SHOT_VOICES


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


## Someone else's shot reaching the listener: close up it cracks, far away it thumps.
func _gunshot_arrives(at: Vector3, distance: float) -> void:
	var far := smoothstep(30.0, 75.0, distance)
	_gunshot_layer(&"shot_world", at, 1.0 - far)
	_gunshot_layer(&"shot_far", at, far)


func _gunshot_layer(sound: StringName, at: Vector3, share: float) -> void:
	var bank := _bank(sound)
	if bank == null or share < 0.03:
		return
	var voice := _free_3d(_gunfire, _next_gunfire)
	_next_gunfire = (_gunfire.find(voice) + 1) % SHOT_3D_VOICES
	_start_3d(voice, bank, at, linear_to_db(share))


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


func _bank(sound: StringName) -> Bank:
	var bank: Bank = _banks.get(sound)
	if bank == null and not _warned.has(sound):
		_warned[sound] = true
		push_warning("Sfx: no sound called '%s'" % sound)
	return bank


func _load_bank(sound: StringName) -> void:
	var entry: Array = SOUNDS[sound]
	var bank := Bank.new()
	bank.gain = entry[1]
	bank.bus = entry[2]
	bank.jitter = entry[3]
	var reach: Array = REACH.get(sound, DEFAULT_REACH)
	bank.reach = reach[0]
	bank.silent_at = reach[1]
	# Other people's close shots are the same recordings, placed in the world.
	var files: StringName = &"shot_close" if sound == &"shot_world" else sound
	for i in int(entry[0]):
		var path := "%s%s_%d.wav" % [FOLDER, files, i + 1]
		if ResourceLoader.exists(path):
			bank.streams.append(load(path) as AudioStream)
		else:
			push_warning("Sfx: missing file " + path)
	if not bank.streams.is_empty():
		_banks[sound] = bank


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
