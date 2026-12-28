extends Node3D
## The end of a site: a great blast with more going off round it, everyone near thrown down, fires left
## burning on black ground, and everybody shown it for three seconds from a good place to see.

const GunView := preload("res://weapons/viewmodel/gun_view.gd")

const SECONDS := 3.4
const RADIUS := 10.0
## Nobody this near lives.
const KILLS_WITHIN := 13.0
## Later blasts: seconds after the first, how far out, how large, and of which kind.
const MORE := [[0.16, 3.4, 6.0, &"rocket"], [0.34, 2.6, 5.0, &"bottle"], [0.55, 4.2, 5.5, &"rocket"], [0.95, 2.0, 4.0, &"frag"]]
const FIRES := [[0.6, 0.0, 2.0, 45.0], [2.4, 1.9, 1.1, 45.0], [2.9, 3.9, 0.8, 30.0], [3.6, 5.3, 0.6, 20.0]]
const CAMERA_FAR := [16.0, 12.0, 20.0]
const CAMERA_HIGH := [5.5, 3.4, 8.0]

var watching: bool = false

var _at := Vector3.ZERO
var _clock := 0.0
var _next := 0
var _camera := Camera3D.new()
var _before: Camera3D
var _fires: Array[Node3D] = []


func _init() -> void:
	process_mode = Node.PROCESS_MODE_PAUSABLE


func _ready() -> void:
	_camera.fov = 62.0
	_camera.far = 400.0
	# Nothing held in anyone's hands belongs in this view.
	_camera.cull_mask &= ~GunView.HELD_LAYER
	add_child(_camera)
	set_process(false)


## Set it all off at "at". The watching begins unless the pace is fast and nothing is drawn.
func go(match_: Match, at: Vector3, watch: bool) -> void:
	_at = at
	_clock = 0.0
	_next = 0
	set_process(true)
	if watch:
		_look(match_)
	Fx.explosion(at + Vector3.UP * 0.3, RADIUS, &"strike")
	Sfx.play_at(&"explosion", at + Vector3.UP, 8.0)
	_throw_down(match_)


func _throw_down(match_: Match) -> void:
	var charge := WeaponData.new()
	charge.id = &"bomb"
	charge.display_name = "The charge"
	charge.blast_radius = KILLS_WITHIN
	for who in match_.fighters:
		if who.down or who.global_position.distance_to(_at) > KILLS_WITHIN:
			continue
		var hit := HitInfo.new()
		hit.damage = 10000.0
		hit.weapon = charge
		hit.position = who.global_position + Vector3.UP
		hit.direction = (who.global_position - _at + Vector3.UP * 0.4).normalized()
		hit.distance = who.global_position.distance_to(_at)
		who.health.apply(hit)


## The best place to see it from: clear lines to the site, far enough to take it in.
func _look(match_: Match) -> void:
	var space := match_.map.get_world_3d().direct_space_state
	var best := _at + Vector3(0.0, 14.0, 9.0)
	var most := 0.0
	var toward := Vector3.ZERO
	for spawn in match_.map.spawns:
		toward += spawn.at.origin / match_.map.spawns.size()
	toward = (toward - _at).normalized()
	for turn in 24:
		var way := Vector3.RIGHT.rotated(Vector3.UP, TAU * turn / 24.0)
		for i in CAMERA_FAR.size():
			var eye: Vector3 = _at + way * CAMERA_FAR[i] + Vector3.UP * CAMERA_HIGH[i]
			var score := way.dot(toward) * 0.6 - i * 0.3
			for off: Vector3 in [Vector3.UP * 0.8, Vector3(0, 3.0, 0), Vector3(2.5, 1.2, 0), Vector3(-2.5, 1.2, 0), Vector3(0, 1.2, 2.5), Vector3(0, 1.2, -2.5)]:
				score += float(space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, _at + off, 1)).is_empty())
			# Not pressed against a wall.
			if not space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, eye + (_at - eye).normalized() * 3.0, 1)).is_empty():
				score -= 4.0
			if score > most:
				most = score
				best = eye
	_before = get_viewport().get_camera_3d()
	_camera.position = best
	_camera.look_at_from_position(best, _at + Vector3.UP * 2.0)
	_camera.current = true
	watching = true


func _process(delta: float) -> void:
	_clock += delta
	while _next < MORE.size() and _clock >= float(MORE[_next][0]):
		var more: Array = MORE[_next]
		var out := Vector3.RIGHT.rotated(Vector3.UP, _next * 2.2 + 0.7) * float(more[1])
		Fx.explosion(_at + out + Vector3.UP * 0.4, more[2], more[3])
		Sfx.play_at(&"explosion", _at + out)
		_next += 1
	if _clock >= 0.7 and _fires.is_empty():
		_burn()
	if watching:
		# A slow push in while it rolls upwards.
		_camera.global_position += -_camera.global_basis.z * delta * 0.35
		if _clock >= SECONDS:
			stop_watching()
	if _clock >= SECONDS:
		set_process(false)


func _burn() -> void:
	var space := get_world_3d().direct_space_state
	for fire: Array in FIRES:
		var spot := _at + Vector3.RIGHT.rotated(Vector3.UP, fire[1]) * float(fire[0]) * float(int(fire[1] > 0.0))
		var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(spot + Vector3.UP * 1.5, spot + Vector3.DOWN * 4.0, 1))
		if not hit.is_empty():
			_fires.append(Flames.make(self, hit.position, fire[2], fire[3]))


func stop_watching() -> void:
	if not watching:
		return
	watching = false
	_camera.current = false
	if is_instance_valid(_before):
		_before.current = true


## Put the site out again for the next round.
func clear() -> void:
	stop_watching()
	set_process(false)
	for fire in _fires:
		if is_instance_valid(fire):
			fire.queue_free()
	_fires.clear()
