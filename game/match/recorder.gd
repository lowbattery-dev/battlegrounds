class_name Recorder
extends Node
## Remembers the last 12 seconds of a match for kill replays: what every fighter looked like 30 times a
## second, plus shots, throws, grenades in flight and explosions. All room is made before play starts, and
## new moments write over the oldest, so recording never allocates.

const SECONDS := 12.0
const EVERY := 2
const RATE := 30
const FRAMES := int(SECONDS * RATE)
const MOST_FIGHTERS := 12
## Things in the air remembered in each frame.
const FLYING := 12
const SHOTS := 768
const BOOMS := 48
const THROWS := 96

var fighters: Array[Fighter] = []
## Seconds of play so far. Stands still when the game is paused.
var clock: float = 0.0

var frame_times := PackedFloat64Array()
## Frames written since the start. The newest is at (written - 1) % FRAMES.
var written: int = 0
var _states: Array[Array] = []
var flying_id := PackedInt64Array()
var flying_at := PackedVector3Array()

var shot_times := PackedFloat64Array()
var shot_by := PackedInt32Array()
var shot_from := PackedVector3Array()
var shots_written: int = 0
var boom_times := PackedFloat64Array()
var boom_at := PackedVector3Array()
var boom_radius := PackedFloat32Array()
var booms_written: int = 0
var throw_times := PackedFloat64Array()
var throw_by := PackedInt32Array()
var throws_written: int = 0

var _tick: int = 0
## Explosive things being watched, to see where they go off: node, data, last place.
var _live: Array[Projectile] = []
var _live_data: Array[WeaponData] = []
var _live_at := PackedVector3Array()


func _init() -> void:
	frame_times.resize(FRAMES)
	flying_id.resize(FRAMES * FLYING)
	flying_at.resize(FRAMES * FLYING)
	shot_times.resize(SHOTS)
	shot_by.resize(SHOTS)
	shot_from.resize(SHOTS)
	boom_times.resize(BOOMS)
	boom_at.resize(BOOMS)
	boom_radius.resize(BOOMS)
	throw_times.resize(THROWS)
	throw_by.resize(THROWS)
	_live.resize(FLYING * 2)
	_live_data.resize(FLYING * 2)
	_live_at.resize(FLYING * 2)
	for i in MOST_FIGHTERS:
		var frames: Array[BodyState] = []
		frames.resize(FRAMES)
		for k in FRAMES:
			frames[k] = BodyState.new()
		_states.append(frames)
	# After the fighters have moved this tick.
	process_physics_priority = 50


func _ready() -> void:
	Events.shot_fired.connect(_on_shot)


## Follow this fighter from now on. Returns their number in the recording.
func watch(fighter: Fighter) -> int:
	assert(fighters.size() < MOST_FIGHTERS)
	fighters.append(fighter)
	fighter.grenade_thrown.connect(_on_throw.bind(fighters.size() - 1))
	return fighters.size() - 1


func _physics_process(delta: float) -> void:
	clock += delta
	_watch_blasts()
	_tick += 1
	if _tick < EVERY:
		return
	_tick = 0
	var slot := written % FRAMES
	frame_times[slot] = clock
	for i in fighters.size():
		if is_instance_valid(fighters[i]):
			(_states[i][slot] as BodyState).copy_from(fighters[i].state)
	var base := slot * FLYING
	var count := 0
	for thing in _live:
		if count < FLYING and is_instance_valid(thing):
			flying_id[base + count] = thing.get_instance_id()
			flying_at[base + count] = thing.global_position
			count += 1
	for k in range(count, FLYING):
		flying_id[base + k] = 0
	written += 1


## Explosions make no announcement, so watch each explosive thing until it is gone.
func _watch_blasts() -> void:
	for i in _live.size():
		if _live_data[i] == null:
			continue
		if is_instance_valid(_live[i]):
			if _live[i]._spent:
				_live_data[i] = null
				_live[i] = null
			else:
				_live_at[i] = _live[i].global_position
		else:
			_boom(_live_at[i], _live_data[i].blast_radius)
			_live_data[i] = null
			_live[i] = null
	for node: Node in get_tree().get_nodes_in_group(&"projectiles"):
		var thing := node as Projectile
		if thing.data.blast_radius <= 0.0 or thing._spent or _live.has(thing):
			continue
		var free := _live_data.find(null)
		if free >= 0:
			_live[free] = thing
			_live_data[free] = thing.data
			_live_at[free] = thing.global_position


## A reward's explosion, which no projectile made.
func note_boom(at: Vector3, radius: float) -> void:
	_boom(at, radius)


func _boom(at: Vector3, radius: float) -> void:
	var slot := booms_written % BOOMS
	boom_times[slot] = clock
	boom_at[slot] = at
	boom_radius[slot] = radius
	booms_written += 1


func _on_shot(shooter: Node, origin: Vector3, _loudness: float) -> void:
	var who := fighters.find(shooter)
	if who < 0:
		return
	var slot := shots_written % SHOTS
	shot_times[slot] = clock
	shot_by[slot] = who
	shot_from[slot] = origin
	shots_written += 1


func _on_throw(who: int) -> void:
	var slot := throws_written % THROWS
	throw_times[slot] = clock
	throw_by[slot] = who
	throws_written += 1


# ---------------------------------------------------------------- reading it back

## The earliest and latest moments still held.
func oldest() -> float:
	return frame_times[maxi(written - FRAMES, 0) % FRAMES] if written > 0 else clock


func newest() -> float:
	return frame_times[(written - 1) % FRAMES] if written > 0 else clock


## The number of the last frame at or before "time", counted from the start of the match.
func frame_at(time: float) -> int:
	var low := maxi(written - FRAMES, 0)
	var high := written - 1
	while low < high:
		var middle := (low + high + 1) >> 1
		if frame_times[middle % FRAMES] <= time:
			low = middle
		else:
			high = middle - 1
	return low


func state_of(who: int, frame: int) -> BodyState:
	return _states[who][frame % FRAMES]


## Fill "into" with how fighter "who" looked at "time", smoothed between the two frames round it.
func sample(who: int, time: float, into: BodyState) -> void:
	if written == 0:
		return
	var before := frame_at(time)
	var after := mini(before + 1, written - 1)
	var a := state_of(who, before)
	var b := state_of(who, after)
	var gap := frame_times[after % FRAMES] - frame_times[before % FRAMES]
	var share := clampf((time - frame_times[before % FRAMES]) / gap, 0.0, 1.0) if gap > 0.0 else 0.0
	into.copy_from(a)
	# Coming back somewhere else is a jump, not a slide across the map.
	if a.down and not b.down:
		return
	into.at = a.at.lerp(b.at, share)
	into.velocity = a.velocity.lerp(b.velocity, share)
	into.yaw = rad_to_deg(lerp_angle(deg_to_rad(a.yaw), deg_to_rad(b.yaw), share))
	into.pitch = lerpf(a.pitch, b.pitch, share)
	into.level = lerpf(a.level, b.level, share)
	into.slide = lerpf(a.slide, b.slide, share)
	into.aim = lerpf(a.aim, b.aim, share)
	if b.gun == a.gun and b.gun_state == a.gun_state:
		into.reload = lerpf(a.reload, b.reload, share)


## Bytes set aside for the recording, near enough, for the report.
func room() -> int:
	return MOST_FIGHTERS * FRAMES * 200 + FRAMES * FLYING * 20 + SHOTS * 24 + BOOMS * 24 + THROWS * 12
