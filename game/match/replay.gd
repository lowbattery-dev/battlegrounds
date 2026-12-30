class_name Replay
extends Node3D
## Plays a piece of the recording back through the killer's eyes: ghost bodies for everyone, the killer's
## own hands and gun, and the shots, grenades and explosions as they happened. The match goes on unseen.

signal finished

const Puppet := preload("res://match/puppet.gd")
const Scope := preload("res://ui/scope.gd")
const GRENADE := "res://weapons/models/m67.res"

var recorder: Recorder
var playing: bool = false
var time: float = 0.0
var from_time: float = 0.0
var to_time: float = 0.0
var killer: int = -1

var _puppet: Puppet
var _ghosts: Array[SoldierBody] = []
var _grenades: Array[MeshInstance3D] = []
var _seen: Array[BodyState] = []
var _glass := CanvasLayer.new()
var _scope: Control
## What was hidden to make way, to be shown again.
var _hidden: Array[Node3D] = []
var _camera_before: Camera3D


func _init(of: Recorder) -> void:
	recorder = of
	# After the live fighters, so their bodies stay hidden.
	process_priority = 60


func _ready() -> void:
	_puppet = Puppet.make() as Puppet
	add_child(_puppet)
	_puppet.visible = false
	_glass.layer = 0
	add_child(_glass)
	_scope = Scope.new()
	_glass.add_child(_scope)
	_scope.visible = false
	_scope.process_mode = Node.PROCESS_MODE_DISABLED
	var model := load(GRENADE) as GunModel if ResourceLoader.exists(GRENADE) else null
	for i in Recorder.FLYING:
		var grenade := MeshInstance3D.new()
		if model:
			grenade.mesh = model.parts.get(&"body")
			grenade.material_override = model.world_skin()
		grenade.visible = false
		add_child(grenade)
		_grenades.append(grenade)


## The bodies and hands the replay will need, made now so that the first one does not stop the game.
func prepare(guns: Array) -> void:
	_make_ghosts()
	for ghost in _ghosts:
		ghost.visible = false
	for data: WeaponData in guns:
		_puppet.viewmodel._view_for(data)


func ghosts() -> Array[SoldierBody]:
	return _ghosts


## Show from "start" to "end" (recorder times) as fighter number "by" saw it.
func play(by: int, start: float, end: float) -> bool:
	if recorder.written < 2 or by < 0:
		return false
	stop()
	killer = by
	from_time = maxf(start, recorder.oldest())
	to_time = end
	time = from_time
	playing = true
	_make_ghosts()
	_hide_the_living()
	_camera_before = get_viewport().get_camera_3d()
	_puppet.visible = true
	_puppet.camera.current = true
	_scope.visible = false
	_scope.process_mode = Node.PROCESS_MODE_INHERIT
	_scope.call(&"bind", _puppet)
	_step(0.0)
	return true


func stop() -> void:
	if not playing:
		return
	playing = false
	Hazards.show_now(get_tree())
	for node in _hidden:
		if is_instance_valid(node):
			node.visible = true
	_hidden.clear()
	for ghost in _ghosts:
		ghost.visible = false
	for grenade in _grenades:
		grenade.visible = false
	_scope.visible = false
	_scope.process_mode = Node.PROCESS_MODE_DISABLED
	_puppet.visible = false
	_puppet.camera.current = false
	if is_instance_valid(_camera_before):
		_camera_before.current = true


func _make_ghosts() -> void:
	while _ghosts.size() < recorder.fighters.size():
		var ghost := SoldierBody.new()
		var fighter := recorder.fighters[_ghosts.size()]
		var worn := fighter.find_children("*", "SoldierBody", true, false) if is_instance_valid(fighter) else []
		ghost.setup(fighter.team, null, (worn[0] as SoldierBody).look if worn else -1)
		add_child(ghost)
		_ghosts.append(ghost)
		_seen.append(BodyState.new())


func _hide_the_living() -> void:
	for fighter in recorder.fighters:
		if not is_instance_valid(fighter):
			continue
		if fighter is Player:
			_hide(fighter)
		for body: Node in fighter.find_children("*", "SoldierBody", true, false):
			_hide(body as Node3D)


func _hide(node: Node3D) -> void:
	if node.visible:
		node.visible = false
		_hidden.append(node)


func _process(delta: float) -> void:
	if not playing:
		return
	for thing: Node in get_tree().get_nodes_in_group(&"projectiles"):
		_hide(thing as Node3D)
	_step(delta)
	if time >= to_time:
		finished.emit()


func _step(delta: float) -> void:
	var before := time
	time = minf(time + delta, to_time)
	for i in _ghosts.size():
		recorder.sample(i, time, _seen[i])
		_ghosts[i].show_state(_seen[i], delta)
		_ghosts[i].visible = i != killer
	_puppet.pose(_seen[killer], delta)
	_scope.visible = _puppet.weapon.data.scoped
	_show_grenades()
	_replay_events(before, time)
	Hazards.show_past(get_tree(), recorder.clock - time, time - before)


func _show_grenades() -> void:
	var slot := (recorder.frame_at(time) % Recorder.FRAMES) * Recorder.FLYING
	for k in Recorder.FLYING:
		_grenades[k].visible = recorder.flying_id[slot + k] != 0
		if _grenades[k].visible:
			_grenades[k].global_position = recorder.flying_at[slot + k]


## Shots, throws and explosions that fell between the last frame and this one.
func _replay_events(before: float, now: float) -> void:
	for i in range(maxi(recorder.shots_written - Recorder.SHOTS, 0), recorder.shots_written):
		var slot := i % Recorder.SHOTS
		if recorder.shot_times[slot] > before and recorder.shot_times[slot] <= now:
			_shot(recorder.shot_by[slot], recorder.shot_from[slot])
	for i in range(maxi(recorder.throws_written - Recorder.THROWS, 0), recorder.throws_written):
		var slot := i % Recorder.THROWS
		if recorder.throw_times[slot] > before and recorder.throw_times[slot] <= now and recorder.throw_by[slot] == killer:
			_puppet.cook_time = -1.0
			_puppet.grenade_thrown.emit()
	for i in range(maxi(recorder.booms_written - Recorder.BOOMS, 0), recorder.booms_written):
		var slot := i % Recorder.BOOMS
		if recorder.boom_times[slot] > before and recorder.boom_times[slot] <= now:
			Fx.explosion(recorder.boom_at[slot], recorder.boom_radius[slot])
			Sfx.play_at(&"explosion", recorder.boom_at[slot])


func _shot(who: int, from: Vector3) -> void:
	if who >= _seen.size():
		return
	var seen := _seen[who]
	var way := -Basis.from_euler(Vector3(deg_to_rad(seen.pitch), deg_to_rad(seen.yaw), 0.0)).z
	var query := PhysicsRayQueryParameters3D.create(from, from + way * 120.0, 1)
	var hit := get_world_3d().direct_space_state.intersect_ray(query)
	var end: Vector3 = hit.get("position", from + way * 120.0)
	Sfx.shot(Weapon.sound_of(Arsenal.data(seen.gun)), from, who == killer)
	if who == killer:
		_puppet.viewmodel.on_fired(0, end)
	else:
		Fx.tracer(_ghosts[who].muzzle(), end)
