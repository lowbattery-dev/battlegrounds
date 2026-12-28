class_name BombMode
extends ObjectiveMatch
## Bomb: one side brings a charge to site A or B and arms it, the other stops them. One life a round. A
## round goes to whoever blows the site, kills the other side, defuses, or is defending when time runs out.
## Sides swap halfway; first to the chosen number of rounds wins.

enum Round { FREEZE, LIVE, PLANTED, OVER }

const Charge := preload("res://match/modes/bomb_charge.gd")
const SiteBlast := preload("res://match/modes/site_blast.gd")
const Spectator := preload("res://match/modes/spectator.gd")
const PlantHands := preload("res://match/modes/plant_hands.gd")
const Sense := preload("res://bots/bomb_sense.gd")
const SitePaint := preload("res://match/modes/site_paint.gdshader")

const ROUND_SECONDS := 120.0
const FUSE := 45.0
const PLANT_SECONDS := 5.0
const DEFUSE_SECONDS := 5.0
## The countdown before the first round, and before the later ones, which open with the last round's card.
const FIRST_FREEZE := 5.0
const FREEZE := 5.0
## After a round is decided, before the replay or the next round.
const BREATHE := 2.4
const PICK_UP := 1.1
const PLANT_POINTS := 100
const DEFUSE_POINTS := 200
## On top of the kill's own points, for killing whoever carries, plants or defuses.
const KEY_KILL := 100
const LAST_STANDING := 100
const STEER_EVERY := 0.25
## How many times faster a round is played out when you skip it.
const FAST := 6

var round_state: Round = Round.FREEZE
var round_number: int = 0
var attackers: int = Teams.LANTERN
## Seconds of the live round gone, and left on the fuse once planted.
var round_clock: float = 0.0
var fuse_left: float = 0.0
var charge: Charge
var spectator: Spectator
var blast: SiteBlast
## The site it was planted on, or -1.
var planted_site: int = -1
## The site the attackers have agreed on.
var target_site: int = 0
var fast: bool = false
## The last round: who took it, why, who did most in it, and whether that ends the match.
var last_winner: int = Teams.NONE
var last_why := ""
var best_fighter: Fighter
var best_points: int = 0
var best_kills: int = 0
var match_decided: bool = false

var _plant_at: Array[Usable] = []
var _defuse := Usable.new()
var _over_clock: float = 0.0
var _exploded := false
var _round_replay := false
var _round_kill: KillNotice
## Which side of the map's starts the defenders use.
var _defence_end: int = Teams.CORVANE
var _score_before := {}
var _kills_before := {}
var _steer_in := 0.0
var _told_last := false
## This round began with the sides changing over.
var _swapped := false
## Who was last busy planting or defusing, and when.
var _worker: Fighter
var _worked_at := -10.0
var _bus_was_muted := false


func _ready() -> void:
	super()
	charge = Charge.new(self)
	add_child(charge)
	blast = SiteBlast.new()
	add_child(blast)
	spectator = Spectator.new(self)
	add_child(spectator)
	add_child(PlantHands.new(self))
	_defence_end = _end_near_sites()
	# A map that paints its own letters says so; the others get one sprayed on the floor.
	if not map.has_meta(&"paints_sites"):
		for site in map.sites:
			_spray(site)
	attackers = _rng.randi_range(Teams.LANTERN, Teams.CORVANE)
	for i in map.sites.size():
		_plant_at.append(_make_usable(map.sites[i].at, map.sites[i].size, "plant the charge", "Planting", PLANT_SECONDS,
				func(who: Fighter) -> bool: return round_state == Round.LIVE and who == charge.carrier))
		_plant_at[i].used.connect(_planted.bind(i))
	var defend := func(who: Fighter) -> bool: return round_state == Round.PLANTED and who.team == defenders()
	_defuse = _make_usable(Vector3.ZERO, Vector3(2.4, 2.2, 2.4), "defuse the charge", "Defusing", DEFUSE_SECONDS, defend)
	_defuse.used.connect(_defused)
	_defuse.enabled = false
	for team: int in [Teams.LANTERN, Teams.CORVANE]:
		var head := director_of(team)
		if head:
			head.planner = Sense.new(self)
	fit_heads()


func _exit_tree() -> void:
	normal_pace()
	super()


func _make_usable(at: Vector3, size: Vector3, words: String, doing: String, seconds: float, who_may: Callable) -> Usable:
	var thing := Usable.new()
	thing.words = words
	thing.doing = doing
	thing.seconds = seconds
	thing.area = size
	thing.kneel = true
	thing.allowed = who_may
	add_child(thing)
	thing.global_position = at
	thing.started.connect(_on_work.bind(thing))
	thing.stopped.connect(_on_let_go.bind(thing))
	return thing


## The site's letter in old yellow paint on its floor, its head away from the side that comes to it.
func _spray(site: BattleMap.Area) -> void:
	var paint := MeshInstance3D.new()
	var quad := QuadMesh.new()
	quad.size = Vector2(1.3, 1.3)
	paint.mesh = quad
	var material := ShaderMaterial.new()
	material.shader = SitePaint
	material.set_shader_parameter(&"letter", int(site.title == "B"))
	paint.material_override = material
	paint.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	paint.visibility_range_end = 40.0
	add_child(paint)
	var from := Vector3.ZERO
	for spawn in map.spawns:
		if spawn.side == Teams.other(_defence_end):
			from = spawn.at.origin
			break
	var way := from - site.at
	paint.global_transform = Transform3D(Basis(Vector3.UP, atan2(way.x, way.z)) * Basis(Vector3.RIGHT, -PI * 0.5), floor_under(site.at) + Vector3.UP * 0.012)


## Defenders start at whichever end of the map lies nearer the sites.
func _end_near_sites() -> int:
	var middle := Vector3.ZERO
	for site in map.sites:
		middle += site.at / map.sites.size()
	var far := [INF, INF, INF]
	for side: int in [Teams.LANTERN, Teams.CORVANE]:
		var sum := Vector3.ZERO
		var count := 0
		for spawn in map.spawns:
			if spawn.side == side:
				sum += spawn.at.origin
				count += 1
		far[side] = (sum / maxi(count, 1)).distance_to(middle)
	return Teams.LANTERN if far[Teams.LANTERN] < far[Teams.CORVANE] else Teams.CORVANE


func defenders() -> int:
	return Teams.other(attackers)


func end_of(team: int) -> int:
	return _defence_end if team == defenders() else Teams.other(_defence_end)


func aim_words() -> String:
	return "First to %d rounds" % setup.score_limit()


func job_words() -> String:
	if player.team == attackers:
		return "You carry the charge: take it to A or B" if charge.carrier == player else "Plant the charge at A or B"
	return "Defend the sites"


func time_left() -> float:
	match round_state:
		Round.PLANTED:
			return maxf(fuse_left, 0.0)
		Round.OVER:
			return maxf(fuse_left if planted_site >= 0 else ROUND_SECONDS - round_clock, 0.0)
	return maxf(ROUND_SECONDS - round_clock, 0.0)


func cinematic() -> bool:
	return blast.watching


# ---------------------------------------------------------------- the rounds

func begin() -> void:
	_new_round()
	countdown = FIRST_FREEZE
	_enter(Phase.COUNTDOWN)
	_say_side()


func _say_side() -> void:
	say(&"swap" if _swapped else (&"attack" if player.team == attackers else &"defend"), true)


## Everyone back at their end, whole, and the charge to one of the attackers.
func _new_round() -> void:
	normal_pace()
	round_number += 1
	_swapped = round_number == setup.score_limit() and round_number > 1
	if _swapped:
		attackers = defenders()
		told.emit("Sides swap")
	round_state = Round.FREEZE
	round_clock = 0.0
	fuse_left = 0.0
	planted_site = -1
	_over_clock = 0.0
	_exploded = false
	_round_kill = null
	_told_last = false
	blast.clear()
	spectator.stop()
	replay.stop()
	_cam_due = -1.0
	_defuse.enabled = false
	charge.clear()
	get_tree().call_group(&"projectiles", &"queue_free")
	Fx.clear()
	# Drums and glass stand whole again, and nothing of the last round stays in the air.
	Hazards.reset(map)
	streaks.clear_field()
	spawner.forget_claims()
	for entry in cards:
		_bring_to_start(entry, _swapped)
	var mine := alive(attackers)
	charge.carried_by(mine[_rng.randi() % mine.size()])
	_choose_site()
	for entry in cards:
		_score_before[entry.fighter] = entry.fighter.score
		_kills_before[entry.fighter] = entry.fighter.kills
	_new_plans()


func _bring_to_start(entry: MatchCard, swapped: bool) -> void:
	var who := entry.fighter
	entry.back_at = -1.0
	if who.down or swapped:
		who.streak = 0
		entry.run = 0
	entry.quick = 0
	who.revive(spawner.opening(end_of(who.team)))
	who.frozen = true
	if who == player:
		_arm_player()
		died_to = null
		player_back.emit()


## By chance, and by what happened last: a site that worked is more often tried again.
func _choose_site() -> void:
	var again := 0.6 if last_winner == attackers else 0.35
	if round_number == 1:
		target_site = _rng.randi() % map.sites.size()
	elif _rng.randf() > again:
		target_site = (target_site + 1) % map.sites.size()


func _new_plans() -> void:
	for team: int in [Teams.LANTERN, Teams.CORVANE]:
		var head := director_of(team)
		if head == null:
			continue
		var goals: Array[MatchGoal] = []
		var guard := _goal(&"guard", map.sites[maxi(planted_site, 0)].at, 1.0)
		goals.append(guard)
		if team == attackers:
			goals.append(_goal(&"plant", map.sites[target_site].at, 0.0))
		else:
			goals.append(_goal(&"defuse", charge.position, 0.0))
		head.set_goals(goals)


func _goal(kind: StringName, at: Vector3, weight: float) -> MatchGoal:
	var goal := MatchGoal.new()
	goal.kind = kind
	goal.at = at
	goal.weight = weight
	return goal


func _start_play() -> void:
	super()
	round_state = Round.LIVE


func _physics_process(delta: float) -> void:
	super(delta)
	if phase != Phase.PLAYING:
		return
	match round_state:
		Round.LIVE:
			round_clock += delta
			_pick_up()
			_elimination()
			if round_state == Round.LIVE and round_clock >= ROUND_SECONDS:
				_end_round(defenders(), "Out of time")
		Round.PLANTED:
			fuse_left -= delta
			charge.fuse = fuse_left
			_elimination()
			if round_state == Round.PLANTED and fuse_left <= 0.0:
				_explode()
		Round.OVER:
			_after_round(delta / maxf(Engine.time_scale, 0.01))
	_steer_in -= delta
	if _steer_in <= 0.0 and round_state != Round.OVER:
		_steer_in = STEER_EVERY
		for team: int in [Teams.LANTERN, Teams.CORVANE]:
			var head := director_of(team)
			if head and head.planner:
				head.planner.call(&"steer", head)
	_show_setting()


## While somebody is arming it, it lies in front of them.
func _show_setting() -> void:
	charge.being_set = false
	for thing in _plant_at:
		if thing.user != null:
			charge.being_set = true
			charge.set_at = _in_front_of(thing.user)


## A place on the floor just in front of someone, turned to face them.
func _in_front_of(who: Fighter) -> Transform3D:
	var facing := Basis(Vector3.UP, deg_to_rad(who.yaw))
	var at := who.global_position - facing.z * 0.62
	var space := map.get_world_3d().direct_space_state
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(who.global_position + Vector3.UP * 0.4, at + Vector3.UP * 0.4, 1))
	if not wall.is_empty():
		at = who.global_position - facing.z * 0.3
	return Transform3D(facing, floor_under(at, 0.8))


func _pick_up() -> void:
	if charge.state != Charge.State.DROPPED:
		return
	for who in alive(attackers):
		var off := charge.position - who.global_position
		if Vector2(off.x, off.z).length() < PICK_UP and absf(off.y) < 1.5:
			charge.carried_by(who)
			if player.team == attackers:
				say(&"bomb_taken")
				if who == player:
					told.emit("You have the charge")
			_new_plans()
			return


## Where the charge comes to rest when its carrier falls: under them if feet can get there, else at the
## nearest ground that can be reached.
func _rest_place(at: Vector3) -> Vector3:
	var floor_at := floor_under(at, 0.6)
	if map.region:
		var near := NavigationServer3D.map_get_closest_point(map.region.get_navigation_map(), floor_at if floor_at.y > map.floor_limit else at)
		if Vector2(near.x - floor_at.x, near.z - floor_at.z).length() > 0.9 or absf(near.y - floor_at.y) > 0.9 or floor_at.y < map.floor_limit:
			return floor_under(near, 0.6)
	return floor_at


func _drop(from: Fighter) -> void:
	charge.drop(_rest_place(from.global_position), from.yaw)
	if player.team == attackers:
		say(&"bomb_dropped")
	_new_plans()


func _planted(by: Fighter, site: int) -> void:
	if round_state != Round.LIVE:
		return
	round_state = Round.PLANTED
	planted_site = site
	fuse_left = FUSE
	var lies := _in_front_of(by)
	charge.being_set = false
	charge.plant(lies.origin, by.yaw, FUSE)
	_defuse.global_position = lies.origin
	_defuse.enabled = true
	award(by, PLANT_POINTS, "Planted")
	say_sides("planted", attackers)
	told.emit("Charge planted at %s" % map.sites[site].title)
	_new_plans()


func _defused(by: Fighter) -> void:
	if round_state != Round.PLANTED:
		return
	award(by, DEFUSE_POINTS, "Saved the round" if fuse_left < 5.0 or alive(defenders()).size() == 1 else "Defused")
	charge.drop(charge.position, rad_to_deg(charge.rotation.y))
	say_sides("defused", defenders())
	_end_round(defenders(), "Charge defused")


func _explode() -> void:
	var at := charge.position
	var site := planted_site
	_exploded = true
	_end_round(attackers, "Site %s destroyed" % map.sites[site].title)
	say_sides("exploded", attackers)
	charge.clear()
	blast.go(self, at, not fast)
	Hazards.blasted(get_tree(), at, 10.0, null)


func _elimination() -> void:
	var attacking := alive(attackers).size()
	var defending := alive(defenders()).size()
	if attacking == 0 and round_state == Round.LIVE:
		_end_round(defenders(), "Attackers eliminated")
	elif defending == 0:
		_end_round(attackers, "Defenders eliminated")
	elif not _told_last and not player.down and alive(player.team).size() == 1 and setup.team_size > 1:
		_told_last = true
		say(&"last_alive", true)


func _end_round(winner_: int, why: String) -> void:
	if round_state == Round.OVER:
		return
	round_state = Round.OVER
	_over_clock = 0.0
	last_winner = winner_
	last_why = why
	scores[winner_] += 1
	for thing in _plant_at:
		thing.enabled = false
	_defuse.enabled = false
	replay.stop()
	_cam_due = -1.0
	var left := alive(player.team)
	if winner_ == player.team and left.size() == 1 and left[0] == player and setup.team_size > 1:
		award(player, LAST_STANDING, "Last one standing")
	_find_best()
	match_decided = scores[winner_] >= setup.score_limit()
	# The match's own end says who won; a blast and a defusing have their own lines.
	if not match_decided and why != "Charge defused" and not _exploded:
		say(&"round_won" if winner_ == player.team else &"round_lost", true)
	normal_pace()


func _find_best() -> void:
	best_fighter = null
	best_points = -1
	for entry in cards:
		var gained: int = entry.fighter.score - _score_before.get(entry.fighter, 0)
		if gained > best_points:
			best_points = gained
			best_fighter = entry.fighter
			best_kills = entry.fighter.kills - int(_kills_before.get(entry.fighter, 0))


## Real seconds after a round is decided: the blast is watched, then the last kill, then the next round.
func _after_round(real: float) -> void:
	_over_clock += real
	if _over_clock < (SiteBlast.SECONDS if _exploded else BREATHE):
		return
	for thing in _plant_at:
		thing.enabled = true
	blast.stop_watching()
	if match_decided:
		spectator.stop()
		finish(last_winner)
	elif not _replay_round():
		_next_round()


## The round's last kill again, for everyone.
func _replay_round() -> bool:
	if _round_kill == null or not is_instance_valid(_round_kill.killer) or recorder.clock - _round_kill.at > 8.0 \
			or _round_kill.at - 1.0 < recorder.oldest():
		return false
	var by := card(_round_kill.killer)
	spectator.stop()
	_cam_due = -1.0
	_cam_clock = 0.0
	if not replay.play(by.index, _round_kill.at - CAM_BEFORE, _round_kill.at + CAM_AFTER):
		return false
	_round_replay = true
	final_cam = true
	for who in fighters:
		who.frozen = true
	_enter(Phase.FINAL_CAM)
	return true


func _next_round() -> void:
	_round_replay = false
	final_cam = false
	end_fade = 0.0
	Engine.time_scale = 1.0
	replay.stop()
	for thing in _plant_at:
		thing.enabled = true
	_new_round()
	countdown = FREEZE
	_enter(Phase.COUNTDOWN)
	_say_side()


## Whether the replay showing is the round's and not the match's.
func round_replay() -> bool:
	return _round_replay


func _on_replay_done() -> void:
	if _round_replay:
		_next_round()
	else:
		super()


func skip_replay() -> void:
	if _round_replay:
		if _cam_clock > CAM_DEAF:
			_next_round()
	else:
		super()


func _winner_if_over() -> int:
	return -1


# ---------------------------------------------------------------- dying and after

func _on_fighter_died(victim: Fighter, hit: HitInfo) -> void:
	if phase != Phase.PLAYING and phase != Phase.COUNTDOWN:
		return
	var carried := charge.carrier == victim
	super(victim, hit)
	var dead := card(victim)
	if dead:
		dead.back_at = -1.0
	if carried and round_state != Round.OVER:
		_drop(victim)
	if victim == player and round_state == Round.OVER:
		_cam_due = -1.0
	if round_state == Round.LIVE or round_state == Round.PLANTED:
		_elimination()


func _notice(victim: Fighter, hit: HitInfo) -> KillNotice:
	var notice := super(victim, hit)
	if hit.weapon and hit.weapon.id == &"bomb":
		notice.how = &"charge"
	return notice


func _score_death(notice: KillNotice) -> void:
	_round_kill = notice
	var busy := notice.victim == _worker and play_time - _worked_at < 0.3
	if notice.victim == charge.carrier or busy:
		award(notice.killer, KEY_KILL, "Carrier down" if notice.victim == charge.carrier else "Stopped them")


func _on_work(by: Fighter, _thing: Usable) -> void:
	_worker = by
	_worked_at = play_time


func _on_let_go(by: Fighter, _thing: Usable) -> void:
	_worker = by
	_worked_at = play_time


func _unhandled_input(event: InputEvent) -> void:
	# The round's replay can be skipped by the living as well.
	if _round_replay and (event.is_action_pressed(&"interact") or event.is_action_pressed(&"fire")):
		skip_replay()
		return
	var watching := phase == Phase.PLAYING and player.down and not replay.playing and _cam_due < 0.0 and round_state != Round.OVER
	if not watching:
		super(event)
		return
	if event.is_action_pressed(&"fire"):
		spectator.step(1)
	elif event.is_action_pressed(&"aim"):
		spectator.step(-1)
	elif event.is_action_pressed(&"interact"):
		play_out()


func _process(delta: float) -> void:
	super(delta)
	var gone := phase == Phase.PLAYING and player.down and not replay.playing and _cam_due < 0.0 and round_state != Round.OVER and not fast
	if gone and not spectator.watching():
		spectator.step(0)
	elif not gone and spectator.watching() and round_state != Round.OVER:
		spectator.stop()


func viewed() -> Fighter:
	return spectator.target if spectator and spectator.watching() else player


## The rest of the round, played fast and unseen by the same rules.
func play_out() -> void:
	if fast or not player.down or round_state == Round.OVER:
		return
	fast = true
	spectator.stop()
	Engine.physics_ticks_per_second = 60 * FAST
	Engine.max_physics_steps_per_frame = 8 * FAST
	Engine.time_scale = FAST
	get_viewport().disable_3d = true
	_bus_was_muted = AudioServer.is_bus_mute(0)
	AudioServer.set_bus_mute(0, true)


func normal_pace() -> void:
	if not fast:
		return
	fast = false
	Engine.physics_ticks_per_second = 60
	Engine.max_physics_steps_per_frame = 8
	Engine.time_scale = 1.0
	get_viewport().disable_3d = false
	AudioServer.set_bus_mute(0, _bus_was_muted)


# ---------------------------------------------------------------- the screen

func marks() -> Array[Mark]:
	var found: Array[Mark] = []
	if phase == Phase.ENDING or cinematic():
		return found
	var attacking := player.team == attackers
	if round_state == Round.PLANTED:
		var at_it := _mark(charge.position + Vector3.UP * 0.7, map.sites[planted_site].title, "Defend" if attacking else "Defuse",
				Teams.OWN_COLOR if attacking else HudStyle.WHITE)
		at_it.alarm = not attacking
		at_it.progress = _defuse.progress if _defuse.user else -1.0
		if _defuse.user and attacking:
			at_it.alarm = true
		found.append(at_it)
		return found
	for i in map.sites.size():
		var mark := _mark(map.sites[i].at + Vector3.UP * 1.7, map.sites[i].title, "Plant" if attacking else "Defend",
				HudStyle.AMBER if attacking else Teams.OWN_COLOR)
		if _plant_at[i].user:
			mark.progress = _plant_at[i].progress
			mark.alarm = not attacking
		found.append(mark)
	if attacking and charge.state == Charge.State.CARRIED and charge.carrier != viewed():
		var carried := _mark(charge.carrier.global_position, "C", "", HudStyle.AMBER)
		carried.map_only = true
		found.append(carried)
	if attacking and charge.state == Charge.State.DROPPED:
		found.append(_mark(charge.position + Vector3.UP * 0.5, "C", "Take", HudStyle.AMBER))
	return found


func _mark(at: Vector3, letter: String, verb: String, tint: Color) -> Mark:
	var mark := Mark.new()
	mark.at = at
	mark.letter = letter
	mark.verb = verb
	mark.tint = tint
	return mark
