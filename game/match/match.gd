class_name Match
extends Node3D
## Everything round a match, whatever the mode: the map and the fighters, the countdown, deaths and coming
## back, what each one has done, recording and kill replays, and the end. A mode extends it and says how
## points are won and when it is over.

enum Phase { WAITING, COUNTDOWN, PLAYING, ENDING, FINAL_CAM, RESULT }

signal phase_changed(phase: Phase)
## Someone died. For the kill feed and the death card.
signal killed(notice: KillNotice)
## The player is back on their feet.
signal player_back
## A short note for the player.
signal told(words: String)

const COUNTDOWN := 5.0
const BACK_AFTER := 3.0
const ASSIST_DAMAGE := 40.0
const ASSIST_POINTS := 25
const QUICK_KILLS := 4.0
const LONG_SHOT := 35.0
const STREAKS := {3: "Killing spree", 5: "On a tear", 7: "Unstoppable", 10: "Ten in a row"}
## Real seconds the end takes to fade, and how slowly the world moves meanwhile.
const END_SECONDS := 2.6
const END_PACE := 0.3
## The kill replay: seconds before the death that it starts, and after it that it stops.
const CAM_BEFORE := 3.0
const CAM_AFTER := 0.75
## Time to watch yourself fall before the replay starts.
const CAM_WAIT := 1.1
## A press this soon into a replay is the shot you were already firing, not a wish to skip.
const CAM_DEAF := 0.35
const BOUNDS_LAYER := 5
const CALLSIGNS: Array[String] = ["Marrow", "Pell", "Okafor", "Vance", "Ibarra", "Kowalski", "Reyes", "Haddad",
	"Lindqvist", "Mbeki", "Tanaka", "Doyle", "Ferreira", "Novak", "Sable", "Quill", "Hollis", "Brandt"]
## What bots bring, and how often each kind turns up.
const BOT_PRIMARIES: Array = [
	[[&"m4a1", &"ak47", &"commando", &"galil", &"famas", &"aug", &"enfield"], 0.55],
	[[&"mp5k", &"ak74u", &"spectre", &"uzi", &"mpl"], 0.28],
	[[&"hk21", &"stoner63"], 0.06],
	[[&"l96a1", &"dragunov"], 0.05],
	[[&"spas12", &"stakeout"], 0.06],
]
const BOT_SECONDARIES: Array[StringName] = [&"m1911", &"makarov", &"cz75", &"python"]

var setup: MatchSetup
var map: BattleMap
var player: Player
var cards: Array[MatchCard] = []
var fighters: Array[Fighter] = []
var spawner: Spawner
var recorder: Recorder
var replay: Replay
var streaks: Streaks
var phase: Phase = Phase.WAITING
var countdown: float = COUNTDOWN
## Seconds of play so far.
var play_time: float = 0.0
## Points of each team, by Teams number.
var scores: Array[int] = [0, 0, 0]
## The winning team once it is over, or Teams.NONE for a draw.
var winner: int = Teams.NONE
## 0 to 1: the picture going dark at the end.
var end_fade: float = 0.0
## The death the player is looking at now.
var died_to: KillNotice
## Whether this kill replay is the last one, shown to everyone.
var final_cam: bool = false

var _end_clock: float = 0.0
var _last_kill: KillNotice
var _first_blood: bool = false
var _cam_due: float = -1.0
var _cam_clock: float = 0.0
## What the player carried when the armoury opened.
var _held: Array = []
var _rng := RandomNumberGenerator.new()


func _init(with: MatchSetup) -> void:
	setup = with


## Build the map, put everyone on it and wait. begin() starts the countdown.
func _ready() -> void:
	_rng.randomize()
	map = MatchMaps.load_map(setup.map)
	add_child(map)
	spawner = Spawner.new(map)
	recorder = Recorder.new()
	add_child(recorder)
	var side := setup.side if setup.side != Teams.NONE else _rng.randi_range(Teams.LANTERN, Teams.CORVANE)
	_add_player(side)
	_add_bots(side)
	_give_goals()
	replay = Replay.new(recorder)
	add_child(replay)
	replay.finished.connect(_on_replay_done)
	streaks = Streaks.new(self)
	add_child(streaks)
	Events.fighter_died.connect(_on_fighter_died)
	Events.shot_fired.connect(_on_shot)
	Events.decoy_fired.connect(_on_shot)


func _exit_tree() -> void:
	if is_inside_tree():
		BotSource.release(get_tree())
	Engine.time_scale = 1.0
	Fx.clear()


func begin() -> void:
	countdown = COUNTDOWN
	_enter(Phase.COUNTDOWN)


# ---------------------------------------------------------------- who is in it

func _add_player(side: int) -> void:
	player = (load("res://player/player.tscn") as PackedScene).instantiate()
	player.team = side
	player.display_name = "You"
	add_child(player)
	_join(player)


func _add_bots(side: int) -> void:
	var names := CALLSIGNS.duplicate()
	names.shuffle()
	var count := 0
	for team: int in [side, Teams.other(side)]:
		for i in setup.team_size - (1 if team == side else 0):
			var bot := BotSource.create(team, names[count], setup.difficulty, _bot_guns(), map)
			count += 1
			add_child(bot)
			_join(bot)


func _join(who: Fighter) -> void:
	who.set_collision_mask_value(BOUNDS_LAYER, true)
	who.teleport(spawner.opening(who.team))
	who.frozen = true
	fighters.append(who)
	cards.append(MatchCard.new(who, recorder.watch(who)))


func _bot_guns() -> Array[WeaponData]:
	var roll := _rng.randf()
	var list: Array = BOT_PRIMARIES[0][0]
	for kind: Array in BOT_PRIMARIES:
		roll -= kind[1]
		if roll <= 0.0:
			list = kind[0]
			break
	return [Arsenal.data(list[_rng.randi() % list.size()]), Arsenal.data(BOT_SECONDARIES[_rng.randi() % BOT_SECONDARIES.size()])]


func card(who: Fighter) -> MatchCard:
	var at := fighters.find(who)
	return cards[at] if at >= 0 else null


func team_cards(team: int) -> Array[MatchCard]:
	var found: Array[MatchCard] = []
	for entry in cards:
		if entry.fighter.team == team:
			found.append(entry)
	found.sort_custom(func(a: MatchCard, b: MatchCard) -> bool:
		if a.fighter.score != b.fighter.score:
			return a.fighter.score > b.fighter.score
		return a.fighter.deaths < b.fighter.deaths)
	return found


## Whoever did the most, on either side.
func best_card() -> MatchCard:
	var best := cards[0]
	for entry in cards:
		if entry.fighter.score > best.fighter.score or (entry.fighter.score == best.fighter.score and entry.fighter.deaths < best.fighter.deaths):
			best = entry
	return best


# ---------------------------------------------------------------- what a mode fills in

func title() -> String:
	return MatchSetup.MODES[setup.mode]


## A line under the title, such as what it takes to win.
func aim_words() -> String:
	return ""


func time_left() -> float:
	return maxf(setup.seconds() - play_time, 0.0)


## Tell each team what matters.
func _give_goals() -> void:
	pass


## Give points for this death.
func _score_death(_notice: KillNotice) -> void:
	pass


## The team that has won, Teams.NONE for a draw, or -1 while it goes on.
func _winner_if_over() -> int:
	return -1


# ---------------------------------------------------------------- the clock

func _physics_process(delta: float) -> void:
	spawner.clock += delta
	match phase:
		Phase.COUNTDOWN:
			_lower_guns()
			countdown -= delta
			if countdown <= 0.0:
				_start_play()
		Phase.PLAYING:
			play_time += delta
			_thaw_player()
			_catch_fallen()
			_tick_back()
			_check_over()


func _process(delta: float) -> void:
	# Real seconds, whatever pace the world is running at.
	var real := delta / maxf(Engine.time_scale, 0.01)
	if phase == Phase.ENDING:
		_end_clock += real
		end_fade = clampf((_end_clock - 0.7) / (END_SECONDS - 0.7), 0.0, 1.0)
		if _end_clock >= END_SECONDS:
			_after_ending()
	elif phase == Phase.FINAL_CAM:
		end_fade = move_toward(end_fade, 0.0, real * 3.0)
		# Slow as the last shot lands.
		var near := replay.time - _last_kill.at
		Engine.time_scale = 0.45 if near > -0.3 and near < 0.35 else 1.0
	if replay.playing:
		_cam_clock += real


## The look stays free in the countdown, so the mouse still turns the view while everything else waits.
func _unhandled_input(event: InputEvent) -> void:
	var motion := event as InputEventMouseMotion
	if motion and phase == Phase.COUNTDOWN and Input.mouse_mode == Input.MOUSE_MODE_CAPTURED:
		var turn := motion.screen_relative * 0.022 * Settings.num(&"mouse_sensitivity")
		player.look(Vector2(turn.x, turn.y if Settings.on(&"invert_y") else -turn.y))
	elif player.down and (event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire")):
		skip_replay()


func _lower_guns() -> void:
	for who in fighters:
		who.weapon.state = Weapon.State.STOWED


func _start_play() -> void:
	_enter(Phase.PLAYING)
	for who in fighters:
		who.frozen = false
		who.weapon.raise()


## A menu closing puts the player back as it found them, which may be still waiting for the countdown.
func _thaw_player() -> void:
	if player.frozen and Input.mouse_mode != Input.MOUSE_MODE_VISIBLE:
		player.frozen = false


func _catch_fallen() -> void:
	for who in fighters:
		if not who.down and who.global_position.y < map.floor_limit:
			var hit := HitInfo.new()
			hit.damage = 10000.0
			hit.position = who.global_position
			who.health.apply(hit)


func _enter(next: Phase) -> void:
	phase = next
	phase_changed.emit(next)


# ---------------------------------------------------------------- dying

func _on_shot(shooter: Node, origin: Vector3, loudness: float) -> void:
	# A silencer keeps the shooter off the map.
	if loudness < 0.5:
		return
	var entry := card(shooter as Fighter)
	# The bolt and the blade make no noise worth a mark.
	if entry and entry.fighter.weapon.data.group != WeaponData.Group.SPECIAL:
		entry.heard_at = play_time
		entry.heard_from = origin


func _on_fighter_died(victim: Fighter, hit: HitInfo) -> void:
	var dead := card(victim)
	if dead == null or (phase != Phase.PLAYING and phase != Phase.COUNTDOWN):
		return
	var notice := _notice(victim, hit)
	dead.back_at = play_time + BACK_AFTER + (0.0 if victim == player else _rng.randf() * 0.6)
	spawner.note_death(victim.global_position, victim.team)
	var medals: PackedStringArray = []
	if notice.killer:
		medals = _credit(notice, card(notice.killer), dead)
		_last_kill = notice
		_give_assists(notice)
		_score_death(notice)
	dead.run = 0
	dead.quick = 0
	dead.last_killer = notice.killer
	if notice.killer == player:
		Events.score_popup.emit(MatchSetup.POINTS_PER_KILL, "  \u00b7  ".join(medals.slice(0, 2)) if not medals.is_empty() else "Kill")
	if victim == player:
		died_to = notice
		_cam_due = play_time + CAM_WAIT if notice.killer else -1.0
	killed.emit(notice)
	_check_over()


func _notice(victim: Fighter, hit: HitInfo) -> KillNotice:
	var notice := KillNotice.new()
	notice.victim = victim
	notice.at = recorder.clock
	var by := hit.shooter as Fighter
	# Your own grenade, or a fall, is nobody's kill.
	notice.killer = by if by != victim and fighters.has(by) else null
	notice.weapon = hit.weapon
	if hit.weapon and hit.weapon.id == &"frag":
		notice.how = &"grenade"
	elif hit.weapon and hit.weapon.has_meta(&"streak"):
		notice.how = &"streak"
	elif hit.weapon == null:
		notice.how = &"knife" if by else &"fall"
	notice.headshot = hit.zone == &"head" and notice.how == &"gun" and not (hit.weapon and hit.weapon.is_explosive())
	if notice.killer:
		notice.distance = notice.killer.global_position.distance_to(victim.global_position)
	return notice


## Count the kill for the one who made it. Returns the words worth saying about it.
func _credit(notice: KillNotice, by: MatchCard, dead: MatchCard) -> PackedStringArray:
	var medals: PackedStringArray = []
	var killer := by.fighter
	killer.kills += 1
	killer.score += MatchSetup.POINTS_PER_KILL
	by.run += 1
	killer.streak = by.run
	by.best_streak = maxi(by.best_streak, by.run)
	by.quick = by.quick + 1 if play_time - by.last_kill_at < QUICK_KILLS else 1
	by.last_kill_at = play_time
	if by.quick == 2:
		medals.append("Double kill")
	elif by.quick >= 3:
		medals.append("Triple kill" if by.quick == 3 else "Multi kill")
	if not _first_blood:
		_first_blood = true
		medals.append("First blood")
	if STREAKS.has(by.run):
		medals.append(STREAKS[by.run])
	if notice.headshot:
		by.headshots += 1
		medals.append("Headshot")
	if by.last_killer == dead.fighter:
		by.last_killer = null
		medals.append("Revenge")
	if notice.how == &"gun" and notice.distance > LONG_SHOT:
		medals.append("Long shot")
	return medals


func _give_assists(notice: KillNotice) -> void:
	var hurt := notice.victim.health.hurt_by
	for who: Fighter in hurt:
		if who != notice.killer and hurt[who] >= ASSIST_DAMAGE and fighters.has(who) and who.team != notice.victim.team:
			who.assists += 1
			who.score += ASSIST_POINTS
			if who == player:
				Events.score_popup.emit(ASSIST_POINTS, "Assist")


# ---------------------------------------------------------------- coming back

func _tick_back() -> void:
	if _cam_due >= 0.0 and play_time >= _cam_due:
		_cam_due = -1.0
		var by := card(died_to.killer)
		if by:
			_cam_clock = 0.0
			replay.play(by.index, died_to.at - CAM_BEFORE, died_to.at + CAM_AFTER)
	for entry in cards:
		if entry.back_at < 0.0 or play_time < entry.back_at:
			continue
		if entry.fighter == player and (replay.playing or _cam_due >= 0.0):
			continue
		bring_back(entry)


## Stop watching and come back as soon as the three seconds are up.
func skip_replay() -> void:
	if phase == Phase.PLAYING and replay.playing and _cam_clock > CAM_DEAF:
		replay.stop()
	elif phase == Phase.FINAL_CAM and _cam_clock > CAM_DEAF:
		_show_result()


func can_skip() -> bool:
	return replay.playing and _cam_clock > CAM_DEAF


func _on_replay_done() -> void:
	if phase == Phase.FINAL_CAM:
		_show_result()
	else:
		replay.stop()


func bring_back(entry: MatchCard) -> void:
	entry.back_at = -1.0
	var who := entry.fighter
	who.revive(spawner.pick(who, fighters))
	who.streak = 0
	if who == player:
		_arm_player()
		died_to = null
		player_back.emit()


## The guns last chosen in the armoury.
func _arm_player() -> void:
	player.equip(Loadout.kit())


## The armoury changes nothing in your hands during a fight: remember them...
func armoury_opened() -> void:
	_held.clear()
	if phase != Phase.PLAYING or player.down:
		return
	for gun in player.weapons:
		_held.append([gun.data, gun.ammo, gun.reserve])


## ...and hand them back on the way out. The new choice comes with the next life.
func armoury_closed() -> void:
	if _held.is_empty() or player.down:
		_held.clear()
		return
	var changed := false
	for i in 2:
		var gun := player.weapons[i]
		if gun.data != _held[i][0]:
			player.give(i, _held[i][0])
			gun.ammo = _held[i][1]
			gun.reserve = _held[i][2]
			changed = true
	_held.clear()
	if changed:
		told.emit("New weapons when you next spawn")


# ---------------------------------------------------------------- the end

func _check_over() -> void:
	if phase != Phase.PLAYING:
		return
	var won := _winner_if_over()
	if won >= 0:
		finish(won)


## It is over: hold everyone, slow down and fade.
func finish(won: int) -> void:
	winner = won
	_end_clock = 0.0
	replay.stop()
	_cam_due = -1.0
	for who in fighters:
		who.frozen = true
	Engine.time_scale = END_PACE
	_enter(Phase.ENDING)


func _after_ending() -> void:
	Engine.time_scale = 1.0
	get_tree().call_group(&"projectiles", &"queue_free")
	var by := card(_last_kill.killer) if _last_kill and is_instance_valid(_last_kill.killer) else null
	# Only if the recording still holds it: a match can run out on the clock long after the last kill.
	if by and _last_kill.at - 1.0 > recorder.oldest():
		recorder.process_mode = Node.PROCESS_MODE_DISABLED
		_cam_clock = 0.0
		final_cam = true
		if replay.play(by.index, _last_kill.at - CAM_BEFORE, _last_kill.at + CAM_AFTER):
			_enter(Phase.FINAL_CAM)
			return
	_show_result()


func _show_result() -> void:
	Engine.time_scale = 1.0
	replay.stop()
	final_cam = false
	end_fade = 0.0
	_enter(Phase.RESULT)


func final_kill() -> KillNotice:
	return _last_kill
