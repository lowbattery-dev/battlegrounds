extends Node
## Plays a match the way a person does, on a real clock: from the start screen, walking and running,
## swinging the mouse with a hand's weight, reacting a quarter of a second late, and using everything a
## player uses. tests/human_log.gd times every frame and writes what made any hesitation.
## Run (no --fixed-fps): godot --resolution 1920x1080 --path game -- --test=human --out=C:/folder
##   [--seconds=45] [--map=0] [--side=1] [--size=4] [--level=1] [--vsync=off] [--scale=1] [--shots=10,30]

const Watch := preload("res://tests/human_log.gd")
## What a person does between fights, in turn.
const HABITS: Array[StringName] = [&"jump", &"sprint", &"aim", &"crouch", &"reload", &"slide", &"switch", &"melee",
	&"strafe", &"grenade", &"climb", &"prone", &"back", &"tactical"]

var main: Node
var watch: Node
var out := ""
var _player: Player
var _game: Match
var _seconds := 45.0
var _playing := false
var _clock := 0.0
var _rng := RandomNumberGenerator.new()
## Keys held down, and when each is let go.
var _held := {}
## The mouse: how fast it is turning, in degrees a second.
var _hand := Vector2.ZERO
var _look_at := Vector3.ZERO
var _off := Vector2.ZERO
var _off_in := 0.0
var _foe: Fighter
var _noticed_at := 0.0
var _think_in := 0.0
var _path := PackedVector3Array()
var _goal := Vector3.ZERO
var _path_in := 0.0
var _burst := 0.0
var _rest := 0.0
var _side := 1.0
var _side_in := 0.0
var _habit := 0
var _habit_in := 2.0
var _doing: StringName = &""
var _doing_left := 0.0
var _died := 0
var _was_down := false
var _was_replaying := false
var _weapon := &""
var _shots_at: Array[float] = []


func _ready() -> void:
	watch = Watch.new()
	watch.main = main
	add_child(watch)
	_rng.seed = 5
	process_priority = -500
	var setup := MatchSetup.new()
	setup.team_size = int(_argument("size", "4"))
	setup.map = int(_argument("map", "0"))
	setup.side = int(_argument("side", str(Teams.LANTERN)))
	setup.difficulty = int(_argument("level", "1"))
	_seconds = float(_argument("seconds", "45"))
	for at in _argument("shots", "").split(",", false):
		_shots_at.append(float(at))
	out = _argument("out", "user://human")
	DirAccess.make_dir_recursive_absolute(out)
	if _argument("vsync", "on") == "off":
		Settings.put(&"vsync", false)
	Settings.put(&"render_scale", float(_argument("scale", "%.2f" % Settings.num(&"render_scale"))))
	seed(5)
	await get_tree().create_timer(1.0).timeout
	# Press "play" on the start screen.
	var began := Time.get_ticks_msec()
	main.start_screen.play.emit(setup)
	while main.game == null or main.game.phase == Match.Phase.WAITING:
		await get_tree().process_frame
	watch.load_ms = Time.get_ticks_msec() - began
	_game = main.game
	_player = main.player
	watch.start()
	watch.note("the loading cover lifts")
	while _game.phase != Match.Phase.PLAYING:
		await get_tree().process_frame
	watch.note("play starts")
	_playing = true
	get_tree().physics_frame.connect(_tick)
	while _clock < _seconds:
		await get_tree().process_frame
		if not _shots_at.is_empty() and _clock >= _shots_at[0]:
			_snap("at_%02d" % int(_shots_at.pop_front()))
	_playing = false
	watch.recording = false
	_release_all()
	watch.report(out, ["%s, %d against %d, window %s, 3D at %.2f, vsync %s, %d deaths of yours, %d kills" % [
		MatchMaps.LIST[setup.map].title, setup.team_size, setup.team_size, get_window().size,
		get_viewport().scaling_3d_scale, _argument("vsync", "on"), _player.deaths, _player.kills]])
	get_tree().quit()


func _argument(named: String, otherwise: String) -> String:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--%s=" % named):
			return argument.trim_prefix("--%s=" % named)
	return otherwise


func _snap(shot_name: String) -> void:
	await RenderingServer.frame_post_draw
	get_viewport().get_texture().get_image().save_png(out.path_join(shot_name + ".png"))
	watch.note("picture taken")


# ---------------------------------------------------------------- keys and mouse

## Hold a key for so long (or keep holding it, if it is already down).
func _press(action: StringName, seconds: float) -> void:
	if not _held.has(action):
		Input.action_press(action)
	_held[action] = maxf(_clock + seconds, _held.get(action, 0.0))


func _let_go(action: StringName) -> void:
	if _held.erase(action):
		Input.action_release(action)


func _release_all() -> void:
	for action: StringName in _held.keys():
		_let_go(action)


## Push these keys for a wish in the body's own terms (x right, y ahead).
func _walk(wish: Vector2) -> void:
	var still := Vector2(_player.velocity.x, _player.velocity.z).length() < 0.05
	var fresh := false
	for key: Array in [[&"move_forward", wish.y], [&"move_back", -wish.y], [&"move_right", wish.x], [&"move_left", -wish.x]]:
		if key[1] > 0.38:
			fresh = fresh or not _held.has(key[0])
			_press(key[0], _rng.randf_range(0.08, 0.16))
	if fresh and still and _player.on_ground and not _player.frozen:
		watch.await_move()


## The hand: it speeds up, slows down, runs a little past and comes back.
func _process(delta: float) -> void:
	if not _playing or _player.down or _look_at == Vector3.ZERO:
		return
	var to := _look_at - _player.camera.global_position
	var yaw := rad_to_deg(atan2(-to.x, -to.z))
	var pitch := rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))
	_off_in -= delta
	if _off_in <= 0.0:
		_off_in = _rng.randf_range(0.15, 0.4)
		_off = Vector2(_rng.randfn(0.0, 1.0), _rng.randfn(0.0, 0.7))
	var error := Vector2(wrapf(_player.yaw - yaw, -180.0, 180.0), pitch - _player.pitch) + _off
	var left := minf(delta, 0.1)
	var turned := Vector2.ZERO
	while left > 0.0:
		var step := minf(left, 1.0 / 120.0)
		_hand += (error * 130.0 - _hand * 17.0) * step
		_hand = _hand.limit_length(520.0)
		turned += _hand * step
		error -= _hand * step
		left -= step
	_player.look(turned)


# ---------------------------------------------------------------- 60 times a second

func _tick() -> void:
	if not _playing:
		return
	var delta := 1.0 / Engine.physics_ticks_per_second
	_clock += delta
	for action: StringName in _held.keys():
		if _clock >= _held[action]:
			_let_go(action)
	_watch_the_match()
	if _game.phase != Match.Phase.PLAYING or _player.down:
		_release_all()
		# Now and then a person skips the replay.
		if _game.replay.playing and _died % 3 == 2 and _game.can_skip():
			_game.skip_replay()
		return
	_think_in -= delta
	if _think_in <= 0.0:
		_think_in = 0.1
		_look_for_foes()
	if _foe and is_instance_valid(_foe) and not _foe.down:
		_fight(delta)
	else:
		_roam(delta)
	_habits(delta)


func _watch_the_match() -> void:
	var replaying := _game.replay.playing
	if replaying != _was_replaying:
		_was_replaying = replaying
		watch.note("replay starts" if replaying else "replay ends")
	if _player.down and not _was_down:
		_died += 1
		_foe = null
	_was_down = _player.down
	if _player.weapon.data.key != _weapon:
		_weapon = _player.weapon.data.key
		watch.first("time holding %s" % _weapon)
	# Nobody has got you yet, and the replay has to be seen: the nearest enemy does.
	if _died == 0 and _clock > _seconds * 0.45 and not _player.down and _game.phase == Match.Phase.PLAYING:
		for who in _game.fighters:
			if not who.down and not Teams.friends(_player, who):
				var hit := HitInfo.new()
				hit.damage = 500.0
				hit.shooter = who
				hit.weapon = who.weapon.data
				hit.position = _player.eyes()
				hit.direction = (_player.global_position - who.global_position).normalized()
				_player.health.apply(hit)
				break


func _look_for_foes() -> void:
	var eye := _player.camera.global_transform
	var space := _player.get_world_3d().direct_space_state
	var best: Fighter = null
	var near := 55.0
	for who in _game.fighters:
		if who.down or Teams.friends(_player, who):
			continue
		var to := who.global_position + Vector3.UP * 1.1 - eye.origin
		if to.length() > near or (-eye.basis.z).angle_to(to) > deg_to_rad(60.0):
			continue
		if space.intersect_ray(PhysicsRayQueryParameters3D.create(eye.origin, eye.origin + to, 1)).is_empty():
			best = who
			near = to.length()
	if best != _foe and best != null:
		# Seeing someone takes a moment to act on.
		_noticed_at = _clock + _rng.randf_range(0.2, 0.3)
	_foe = best


func _fight(delta: float) -> void:
	_let_go(&"sprint")
	var to := _foe.global_position - _player.global_position
	var far := to.length()
	_look_at = _foe.global_position + Vector3.UP * (1.45 if _foe.crouch < 0.5 else 0.9)
	_side_in -= delta
	if _side_in <= 0.0:
		_side_in = _rng.randf_range(0.25, 0.8)
		_side = -_side
	_walk(Vector2(_side, 0.6 if far > 18.0 else (-0.6 if far < 4.0 else 0.0)))
	if _clock < _noticed_at:
		return
	if far < 1.9:
		_press(&"melee", 0.1)
		return
	if far > 8.0 and _doing != &"switch":
		_press(&"aim", 0.3)
	var gun := _player.weapon
	if gun.ammo == 0:
		if gun.state == Weapon.State.READY:
			_press(&"reload" if _rng.randf() < 0.5 else (&"weapon_2" if _player.slot == 0 else &"weapon_1"), 0.1)
		return
	var view := _player.camera.global_transform
	var off := (-view.basis.z).angle_to(_look_at - view.origin)
	_burst -= delta
	_rest -= delta
	if _burst <= 0.0 and _rest <= 0.0 and off < atan(0.7 / far) + 0.02:
		_burst = _rng.randf_range(0.12, 0.45)
		_rest = _burst + _rng.randf_range(0.1, 0.25)
		if not _held.has(&"fire"):
			if gun.state == Weapon.State.READY and _player.gun_ready >= 1.0 and not _player.hands_busy():
				watch.await_fire()
			_press(&"fire", _burst)


## Nobody in sight: along the map's paths towards where someone is.
func _roam(delta: float) -> void:
	_path_in -= delta
	var here := _player.global_position
	if _path_in <= 0.0 or here.distance_to(_goal) < 2.5:
		_path_in = _rng.randf_range(3.0, 6.0)
		var others := _game.fighters.filter(func(who: Fighter) -> bool: return not who.down and not Teams.friends(_player, who))
		_goal = others[_rng.randi() % others.size()].global_position if not others.is_empty() else here
		_path = NavigationServer3D.map_get_path(_game.map.region.get_navigation_map(), here, _goal, true)
	while _path.size() > 1 and Vector2(_path[0].x - here.x, _path[0].z - here.z).length() < 0.7:
		_path.remove_at(0)
	if _path.is_empty():
		return
	var next := _path[0]
	var way := next - here
	way.y = 0.0
	_look_at = next + Vector3.UP * 1.5 if way.length() > 1.5 else next + way.normalized() * 3.0 + Vector3.UP * 1.5
	var facing := Basis(Vector3.UP, deg_to_rad(_player.yaw))
	way = way.normalized()
	if _doing != &"back":
		_walk(Vector2(way.dot(facing.x), way.dot(-facing.z)))
	if next.y - here.y > 0.5 and _player.is_on_wall():
		_press(&"jump", 0.1)
	# Run when the way is long and straight ahead.
	if here.distance_to(_goal) > 12.0 and way.dot(-facing.z) > 0.9 and _rng.randf() < delta * 1.5:
		_press(&"sprint", _rng.randf_range(0.6, 2.5))


## Every couple of seconds, one of the other things a player does.
func _habits(delta: float) -> void:
	_doing_left -= delta
	if _doing_left <= 0.0:
		_doing = &""
	_habit_in -= delta
	if _habit_in > 0.0:
		if _doing == &"slide" and _doing_left < 0.6 and _player.sprinting:
			_press(&"crouch", 0.3)
		elif _doing == &"back":
			_walk(Vector2(0.0, -1.0))
		return
	_habit_in = _rng.randf_range(1.2, 2.4)
	_doing = HABITS[_habit % HABITS.size()]
	_habit += 1
	_doing_left = 0.8
	watch.note("does " + _doing)
	match _doing:
		&"jump", &"climb": _press(&"jump", 0.12)
		&"sprint": _press(&"sprint", _rng.randf_range(0.8, 1.8))
		&"aim": _press(&"aim", _rng.randf_range(0.5, 1.1))
		&"crouch": _press(&"crouch", _rng.randf_range(0.5, 1.0))
		&"reload": _press(&"reload", 0.1)
		&"slide":
			_press(&"sprint", 1.0)
			_doing_left = 1.2
		&"switch":
			_press(&"weapon_2" if _player.slot == 0 else &"weapon_1", 0.1)
		&"melee": _press(&"melee", 0.1)
		&"strafe": _press(&"move_left" if _rng.randf() < 0.5 else &"move_right", _rng.randf_range(0.4, 0.9))
		&"grenade": _press(&"grenade", _rng.randf_range(0.3, 0.8))
		&"prone":
			_press(&"prone", 0.1)
			# And up again a moment later.
			get_tree().create_timer(0.9, false).timeout.connect(func() -> void:
				if _playing and _player.prone > 0.5:
					_press(&"jump", 0.1))
		&"back": pass
		&"tactical": _press(&"tactical", 0.3)
