extends Node3D
## Out of the round: you see it through a living team mate's eyes, with their hands and gun. Fire and aim
## step from one to the next.

const Puppet := preload("res://match/puppet.gd")

var target: Fighter

var _match: Match
var _puppet: Puppet
var _seen := BodyState.new()
var _hidden: Array[Node3D] = []


func _init(of: Match) -> void:
	_match = of
	# After the live bodies have been placed for this frame.
	process_priority = 65


func _ready() -> void:
	_puppet = Puppet.make() as Puppet
	add_child(_puppet)
	_puppet.visible = false
	Events.shot_fired.connect(_on_shot)


func watching() -> bool:
	return target != null


func _others() -> Array[Fighter]:
	var found: Array[Fighter] = []
	for who in _match.fighters:
		if who != _match.player and who.team == _match.player.team and not who.down:
			found.append(who)
	return found


## Step "by" places along the living team mates, starting one if nobody is watched.
func step(by: int) -> void:
	var mates := _others()
	if mates.is_empty():
		stop()
		return
	var at := mates.find(target)
	_take(mates[0 if at < 0 else posmod(at + by, mates.size())])


func _take(who: Fighter) -> void:
	_show_bodies()
	target = who
	_puppet.visible = true
	_puppet.camera.current = true
	for body: Node in who.find_children("*", "SoldierBody", true, false):
		var shown := body as Node3D
		if shown.visible:
			shown.visible = false
			_hidden.append(shown)


func _show_bodies() -> void:
	for body in _hidden:
		if is_instance_valid(body):
			body.visible = true
	_hidden.clear()


func stop() -> void:
	if target == null:
		return
	_show_bodies()
	target = null
	_puppet.visible = false
	_puppet.camera.current = false
	_match.player.camera.current = true


func _process(delta: float) -> void:
	if target == null:
		return
	if not is_instance_valid(target) or target.down:
		# Stay with them a moment, then the next one.
		step(1)
		return
	_seen.copy_from(target.state)
	var between := Engine.get_physics_interpolation_fraction()
	_seen.at = target._prev_position.lerp(target.global_position, between)
	_puppet.pose(_seen, delta)


func _on_shot(shooter: Node, origin: Vector3, _loudness: float) -> void:
	if target != null and shooter == target and _puppet.viewmodel:
		var way := -target.view().basis.z
		var hit := get_world_3d().direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(origin, origin + way * 80.0, 1))
		_puppet.viewmodel.on_fired(0, hit.get("position", origin + way * 80.0))
