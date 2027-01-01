class_name Mission
extends Node3D
## Runs one story level. A level extends this and gives its map, briefing and beats: async functions, run
## in order. Every wait inside a beat hangs on one short-lived "take"; when the player dies or fails, the
## take is freed, which drops the whole half-run beat, and the beat is started again from the checkpoint.
## docs/STORY_ENGINE.md lists every call.

signal finished
signal alarm(at: Vector3)
## A checkpoint was reached: {beat, memory, at}.
signal saved(state: Dictionary)

const PLAYER := preload("res://player/player.tscn")
const HUD := preload("res://ui/hud.tscn")
const Screen := preload("res://ui/story/screen.gd")
const Subtitles := preload("res://ui/story/subtitles.gd")
## Seconds from falling to standing again: looking, fading, back.
const FALL_SECONDS := 1.6
const FADE_SECONDS := 0.5
const MOST_ALIVE := 12


## The kit is the mission's own: the key that opens the armoury does nothing here.
class Keys extends Node:
	func _unhandled_input(event: InputEvent) -> void:
		if event.is_action_pressed(&"armoury"):
			get_viewport().set_input_as_handled()


## One attempt at a beat. Freeing it drops everything that was waiting on it.
class Take extends Node:
	@warning_ignore("unused_signal")
	signal tick

var player: Player
var map: BattleMap
var voice: StoryVoice
var stage: StoryStage
var screen: Screen
var company := {}
var groups: Array[StoryGroup] = []

## What the level must remember through a death: flags, counts, pages taken.
var memory := {}
## 0 Recruit to 3 Elite.
var difficulty: int = BotSkill.Level.REGULAR
var beat: int = 0
var checkpoint_state := {}
var alarmed: bool = false
var over: bool = false
var restarts: int = 0
## Seconds of the level so far; stops with the game, so waits are not cut short by a pause.
var clock: float = 0.0

## What the screen reads.
var objective_text: String = ""
var objective_at: Variant = null
var source: String = "SRC: MAINLAND"
var key_prompt: String = ""
var radio_channel: int = 0
## Every objective set, in order: tests read it.
var objectives: Array[String] = []

## Set false to skip the briefing card.
var show_briefing: bool = true
## Awaited once everything is built, before the briefing: the game lifts its loading card here.
var curtain: Callable
## Rounds the player has fired, for the card at the end.
var shots: int = 0
## Things eyes do not see well through, such as hung nets: (from, to) -> bool.
var screens: Callable
var hud: CanvasLayer

var _take: Take

var _idle: Array[Dictionary] = []
var _ahead: Array[Dictionary] = []
var _made: Array[Node] = []
var _used := {}
var _restart_in: float = -1.0
var _fail_words: String = ""


# ---------------------------------------------------------------- what a level fills in

## Name of the map in MatchMaps, by number.
func map_index() -> int:
	return 0


## Lines of the card shown before the level.
func briefing() -> PackedStringArray:
	return PackedStringArray()


func beats() -> Array[Callable]:
	return []


## How many pages there are to find.
func pages_total() -> int:
	return 0


## Once, after the map is up: props and stand-in ground.
func build() -> void:
	pass


## Put player, friends and things where they belong at the start of this beat, from memory.
func set_scene(_index: int) -> void:
	pass


# ---------------------------------------------------------------- starting

func _ready() -> void:
	map = MatchMaps.load_map(map_index())
	add_child(map)
	hud = HUD.instantiate()
	add_child(hud)
	add_child(Keys.new())
	voice = StoryVoice.new()
	add_child(voice)
	stage = StoryStage.new()
	stage.mission = self
	add_child(stage)
	player = PLAYER.instantiate()
	player.team = Teams.LANTERN
	player.display_name = "Orrin"
	add_child(player)
	player.fell.connect(_on_fell)
	_arm()
	screen = Screen.new()
	screen.mission = self
	add_child(screen)
	var words := Subtitles.new()
	words.voice = voice
	screen.add_child(words)
	Events.shot_fired.connect(_on_shot)
	build()
	# The mesh and the colliders need a moment before anyone is put on them.
	for i in 3:
		await get_tree().physics_frame
	if curtain.is_valid():
		await curtain.call()
	clock = checkpoint_state.get("clock", 0.0)
	shots = checkpoint_state.get("shots", 0)
	if show_briefing and checkpoint_state.is_empty():
		await screen.brief(briefing())
	beat = checkpoint_state.get("beat", 0)
	memory = checkpoint_state.get("memory", {}).duplicate(true)
	_begin(checkpoint_state.get("at"))


func _exit_tree() -> void:
	Engine.time_scale = 1.0
	Fx.clear()


func _arm() -> void:
	player.kit.perks = [&"", &"", &""]
	player.give(1, Arsenal.data(&"m1911+silencer"))
	player.give(0, Arsenal.data(&"commando"))
	player.grenades = Fighter.GRENADES


func _begin(at: Variant = null) -> void:
	_take = Take.new()
	add_child(_take)
	set_scene(beat)
	if at is Transform3D:
		player.teleport(at)
	if not checkpoint_state.has("beat"):
		checkpoint()
	_play()


func _play() -> void:
	var list := beats()
	while beat < list.size():
		_idle.clear()
		_ahead.clear()
		await list[beat].call()
		beat += 1
	over = true
	objective_text = ""
	finished.emit()


# ---------------------------------------------------------------- the running of it

func _physics_process(delta: float) -> void:
	if _take == null or over:
		return
	if _restart_in >= 0.0:
		_restart_in -= delta
		screen.fade = clampf(1.0 - _restart_in / FADE_SECONDS, 0.0, 1.0)
		screen.fail_words = _fail_words
		if _restart_in < 0.0:
			_restart()
		return
	clock += delta
	screen.fade = move_toward(screen.fade, 0.0, delta / FADE_SECONDS)
	_bring_in()
	_watch_lines(delta)
	_take.tick.emit()


func _on_fell(_hit: HitInfo) -> void:
	_restart_in = FALL_SECONDS


func _restart() -> void:
	restarts += 1
	_take.free()
	_take = null
	voice.stop_all()
	for group in groups:
		for man in group.members:
			if is_instance_valid(man):
				man.queue_free()
	groups.clear()
	for thing in _made:
		if is_instance_valid(thing):
			thing.queue_free()
	_made.clear()
	_used.clear()
	stage.reset()
	screen.reset()
	Fx.clear()
	alarmed = false
	objective_text = ""
	objective_at = null
	key_prompt = ""
	radio_channel = 0
	_fail_words = ""
	_idle.clear()
	_ahead.clear()
	beat = checkpoint_state.get("beat", 0)
	memory = checkpoint_state.get("memory", {}).duplicate(true)
	var at: Transform3D = checkpoint_state.get("at", player.global_transform)
	if player.down:
		player.revive(at)
	_arm()
	for friend: Companion in company.values():
		if friend.down:
			friend.revive(friend.global_transform)
		friend.stand()
		friend.tight = true
		friend.pose = &""
		friend.kneeling = false
		friend.senses.clear()
		friend.brain.reset()
	_begin(at)


## Remember here: the beat now running, what is in memory, and where the player stands.
func checkpoint() -> void:
	checkpoint_state = {"beat": beat, "memory": memory.duplicate(true), "at": player.global_transform, "clock": clock, "shots": shots}
	saved.emit(checkpoint_state)


## Back to the last checkpoint at once, as the pause menu asks.
func restart() -> void:
	_fail_words = ""
	_restart_in = FADE_SECONDS


## How the level went: time, rounds fired and pages found, of how many.
func result() -> Dictionary:
	return {"seconds": int(clock), "shots": shots, "pages": memory.get("pages", []).size(), "of": pages_total()}


## The level is lost: say why, fade, and go back. Await it; it never returns.
func fail(words: String = "") -> void:
	if _restart_in < 0.0:
		_fail_words = words
		_restart_in = FALL_SECONDS
	await _take.tick


# ---------------------------------------------------------------- waiting

func until(condition: Callable) -> void:
	while not condition.call():
		await _take.tick


## Wait for whichever of these conditions comes first; says which (0, 1, ...).
func any_of(conditions: Array) -> int:
	while true:
		for i in conditions.size():
			if (conditions[i] as Callable).call():
				return i
		await _take.tick
	return -1


func seconds(count: float) -> void:
	await until(when_after(count))


func when_after(count: float) -> Callable:
	var due := clock + count
	return func() -> bool: return clock >= due


## The player is there; with "friends" true, so is everyone else.
func when_reached(place: Variant, friends: bool = false, radius: float = 3.0) -> Callable:
	return func() -> bool:
		if player.down or not _at(player, place, radius):
			return false
		return not friends or company.values().all(func(who: Companion) -> bool: return _at(who, place, radius + 5.0))


func reached(place: Variant, friends: bool = false, radius: float = 3.0) -> void:
	await until(when_reached(place, friends, radius))


func _at(who: Fighter, place: Variant, radius: float) -> bool:
	if place is BattleMap.Area:
		return (place as BattleMap.Area).holds(who.global_position)
	var off: Vector3 = who.global_position - (place as Vector3)
	return Vector2(off.x, off.z).length() <= radius and absf(off.y) < 2.5


func when_used(thing: Usable) -> Callable:
	if not _used.has(thing):
		_used[thing] = false
		thing.used.connect(func(_by: Fighter) -> void: _used[thing] = true, CONNECT_ONE_SHOT)
	return func() -> bool: return _used.get(thing, false)


func used(thing: Usable) -> void:
	await until(when_used(thing))


func when_cleared(group: StoryGroup) -> Callable:
	return group.cleared


func cleared(group: StoryGroup) -> void:
	await until(group.cleared)


# ---------------------------------------------------------------- talking

## Say a line and wait until it has been heard. Without await it just joins the queue.
func say(id: StringName, urgent: bool = false, from: Node3D = null) -> void:
	var line := _speak(id, urgent, from)
	while not line.done:
		await _take.tick


## Wait for quiet first, so that it talks over nothing.
func say_when_free(id: StringName) -> void:
	while voice.busy():
		await _take.tick
	await say(id)


func _speak(id: StringName, urgent: bool, from: Node3D) -> StoryVoice.Line:
	if from == null:
		var who := StringName(str(voice.table.get(String(id), {}).get("who", "")).to_lower())
		from = player if who == &"tam" else company.get(who)
	return voice.say(id, from, urgent)


## Said if the player stands about for this long; "again" seconds later, again (0 means once).
func idle_line(id: StringName, after_seconds: float, again: float = 0.0) -> void:
	_idle.append({"id": id, "after": after_seconds, "again": again, "clock": 0.0, "from": player.global_position})


## Said once if the player gets to "where" ahead of the friends.
func ahead_line(id: StringName, where: Vector3, radius: float = 3.0) -> void:
	_ahead.append({"id": id, "at": where, "radius": radius})


func _watch_lines(delta: float) -> void:
	for watch in _idle:
		if player.global_position.distance_to(watch.from) > 2.0 or voice.busy():
			watch.from = player.global_position
			watch.clock = 0.0
			continue
		watch.clock += delta
		if watch.clock >= watch.after:
			_speak(watch.id, false, null)
			watch.clock = 0.0
			watch.after = watch.again if watch.again > 0.0 else 1.0e9
	for watch in _ahead.duplicate():
		if _at(player, watch.at, watch.radius) and not company.values().any(func(who: Companion) -> bool: return _at(who, watch.at, 8.0)):
			_speak(watch.id, false, null)
			_ahead.erase(watch)


# ---------------------------------------------------------------- the screen

## The line at the top, with a marker if "where" is a place or a node.
func objective(text: String, where: Variant = null) -> void:
	objective_text = text
	objective_at = where
	objectives.append(text)


## A one-line lesson, such as which key to press. Empty takes it away.
func prompt(text: String) -> void:
	key_prompt = text


## A hold-F thing that lasts until the beat is thrown away. "reach" big means from far off.
func hold_point(where: Vector3, words: String, hold: float = 0.8, reach: float = 2.2) -> Usable:
	var thing := Usable.new()
	thing.words = words
	thing.seconds = hold
	thing.reach = reach
	thing.allowed = func(who: Fighter) -> bool: return who == player
	add_child(thing)
	thing.global_position = where
	_made.append(thing)
	return thing


## The radio dial turns to eight and the player must hold F, wherever they stand.
func check_in(channel: int = 8) -> void:
	radio_channel = channel
	var thing := hold_point(player.global_position, "check in", 1.0)
	thing.area = Vector3(5.0, 4.0, 5.0)
	var done := when_used(thing)
	while not done.call():
		# The set goes where the player goes.
		thing.global_position = player.global_position
		await _take.tick
	thing.queue_free()
	radio_channel = 0


## Take a bearing with the hand compass: look at the landmark and hold F.
func bearing(where: Vector3, name_of_it: String) -> void:
	var thing := hold_point(where, "take a bearing on %s" % name_of_it, 1.2, 600.0)
	screen.compass = true
	await used(thing)
	screen.bearings.append(screen.heading_to(where))
	thing.queue_free()


## Something to read on screen; closes on the use key.
func read_page(heading: String, body: String) -> void:
	var found: Array = memory.get_or_add("pages", [])
	if heading not in found:
		found.append(heading)
	screen.open_page(heading, body)
	while screen.reading():
		await _take.tick


# ---------------------------------------------------------------- people

## The friend of this name, brought into the world if not there yet.
func friend(who: StringName, at: Vector3 = Vector3.ZERO, facing: float = 0.0) -> Companion:
	var made: Companion = company.get(who)
	if made == null:
		made = Companion.join(who)
		made.mission = self
		add_child(made)
		company[who] = made
		put(made, at, facing)
	return made


func put(who: Fighter, at: Vector3, facing: float = 0.0) -> void:
	who.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(facing)), at))
	if who is StoryBot:
		(who as StoryBot).stand()


## Bring in a group. Each entry: {at, facing, route, bell, guns}; only "at" is needed.
func group(group_name: String, people: Array, quiet: bool = true) -> StoryGroup:
	var made := StoryGroup.new()
	made.name = group_name
	made.quiet = quiet
	for entry: Dictionary in people:
		made.waiting.append(entry)
	groups.append(made)
	_bring_in()
	return made


func alive_count() -> int:
	var count := 1 + company.size()
	for each in groups:
		count += each.alive().size()
	return count


func _bring_in() -> void:
	for each in groups:
		while not each.waiting.is_empty() and alive_count() < MOST_ALIVE:
			# The first ones are already standing there; later ones must not appear in view.
			if each.spawned >= 1 and each.spawned + each.waiting.size() > MOST_ALIVE - 1 - company.size() and _in_view(each.waiting[0].at):
				break
			_spawn(each, each.waiting.pop_front())


func _in_view(at: Vector3) -> bool:
	var eye := player.view()
	var to := at + Vector3.UP * 1.4 - eye.origin
	if (-eye.basis.z).dot(to.normalized()) < 0.35:
		return false
	return get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(eye.origin, at + Vector3.UP * 1.4, 1)).is_empty()


func _spawn(into: StoryGroup, entry: Dictionary) -> void:
	var man := StoryBot.make(Sentry, Teams.CORVANE, "Guard", difficulty, entry.get("guns", [&"ak74u", &"makarov"])) as Sentry
	man.mission = self
	man.bell = entry.get("bell", Vector3.INF)
	add_child(man)
	man.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(entry.get("facing", 0.0))), entry.at))
	man.stand()
	if entry.has("route"):
		man.patrol(PackedVector3Array(entry.route))
	into.members.append(man)
	into.spawned += 1
	if not into.quiet or alarmed:
		man.alert(player.global_position)
	elif into.order != &"stand":
		into.apply(man, player)


func raise_alarm(at: Vector3) -> void:
	if alarmed:
		return
	alarmed = true
	for each in groups:
		for man in each.alive():
			man.alert(player.global_position)
	weapons_free(true)
	alarm.emit(at)


func weapons_free(free_now: bool) -> void:
	for who: Companion in company.values():
		who.tight = not free_now


## Loud shots wake everybody in earshot; a silenced one, a blade or a bolt only those close by.
func _on_shot(shooter: Node, origin: Vector3, _loudness: float) -> void:
	if shooter != player:
		return
	shots += 1
	var data := player.weapon.data
	var soft := data.shot == WeaponData.Shot.BLADE or data.shot == WeaponData.Shot.BOLT or Attachments.is_silenced(data)
	for each in groups:
		for man in each.alive():
			var far := man.global_position.distance_to(origin)
			if soft and far < 5.0:
				man.notice(0.55, origin)
			elif not soft and far < 45.0:
				man.notice(1.0, origin)
