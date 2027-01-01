class_name StoryStage
extends Node3D
## The stage hands: each thing a level script can make happen, as one call. Everything made here is thrown
## away by reset(). Bodies built from plain boxes are STAND-INS for real models: the helicopter and the ship.

const Kit := preload("res://story/levels/level1/kit.gd")
const Props := preload("res://maps/common/map_props.gd")

var mission: Mission
var lamp_lights: Array[Light3D] = []
var _props: Array[Node] = []
var _runs: Array[Callable] = []
var _ring: float = 0.0
var _slow: float = 0.0
var _clock: float = -1.0
var _clock_label: String = ""
var _shake: float = 0.0


func reset() -> void:
	for thing in _props:
		if is_instance_valid(thing):
			thing.queue_free()
	_props.clear()
	_runs.clear()
	lamps(true)
	_ring = 0.0
	_slow = 0.0
	_clock = -1.0
	Engine.time_scale = 1.0
	_muffle(0.0)


func _physics_process(delta: float) -> void:
	for run in _runs.duplicate():
		if not run.call(delta):
			_runs.erase(run)
	var real := delta / maxf(Engine.time_scale, 0.05)
	if _slow > 0.0:
		_slow -= real
		if _slow <= 0.0:
			Engine.time_scale = 1.0
	if _ring > 0.0:
		_ring -= real
		mission.screen.white = clampf(_ring / 3.0, 0.0, 0.85)
		_muffle(clampf(_ring / 3.0, 0.0, 1.0))
	if _clock > 0.0:
		_clock = maxf(_clock - delta, 0.0)


func _keep(thing: Node) -> Node:
	add_child(thing)
	_props.append(thing)
	return thing


## A plain box, with a collider when "solid".
func box(at: Vector3, size: Vector3, colour: Color, solid: bool = false, parent: Node3D = null) -> Node3D:
	var root: Node3D = StaticBody3D.new() if solid else Node3D.new()
	var mesh := MeshInstance3D.new()
	var shape := BoxMesh.new()
	shape.size = size
	var paint := StandardMaterial3D.new()
	paint.albedo_color = colour
	paint.roughness = 0.9
	shape.material = paint
	mesh.mesh = shape
	root.add_child(mesh)
	if solid:
		var collider := CollisionShape3D.new()
		var cube := BoxShape3D.new()
		cube.size = size
		collider.shape = cube
		root.add_child(collider)
	if parent:
		parent.add_child(root)
	else:
		_keep(root)
	root.position = at
	return root


func light(at: Vector3, colour: Color, reach: float = 8.0, energy: float = 2.0) -> OmniLight3D:
	var lamp := OmniLight3D.new()
	lamp.light_color = colour
	lamp.omni_range = reach
	lamp.light_energy = energy
	_keep(lamp)
	lamp.position = at
	return lamp


func explosion(at: Vector3, radius: float = 4.0) -> void:
	Fx.explosion(at, radius)
	Sfx.play_at(&"explosion", at)
	var far := mission.player.global_position.distance_to(at)
	shake(clampf(1.0 - far / 30.0, 0.0, 1.0) * 0.06, 0.7)


func fire(at: Vector3, size: float = 1.0) -> Node3D:
	var lamp := light(at + Vector3.UP * 0.5, Color("ff8a30"), 7.0 * size, 2.5)
	var age := [0.0]
	_runs.append(func(delta: float) -> bool:
		if not is_instance_valid(lamp):
			return false
		age[0] += delta
		lamp.light_energy = 2.2 + sin(age[0] * 17.0) * 0.5 + sin(age[0] * 7.3) * 0.4
		if Engine.get_physics_frames() % 6 == 0:
			Fx.puff(at, Vector3.UP, 0.5 * size, Color(0.12, 0.1, 0.09, 0.6))
		return true)
	return lamp


## Put the level's own lamps (in lamp_lights) out, or on again.
func lamps(lit: bool) -> void:
	for lamp in lamp_lights:
		if is_instance_valid(lamp):
			lamp.visible = lit


## A planked door that slides up and away when opened.
func door(at: Vector3, size: Vector3) -> Node3D:
	var root := StaticBody3D.new()
	root.set_meta(&"surface", &"wood")
	var shape := CollisionShape3D.new()
	var cube := BoxShape3D.new()
	cube.size = size
	shape.shape = cube
	root.add_child(shape)
	_keep(root)
	root.position = at
	var planks := Kit.loose(root, "door", Vector3(0.0, -size.y * 0.5, 0.0))
	planks.scale = Vector3(size.x / 1.28, size.y / 2.18, 1.0)
	return root


func open_door(which: Node3D) -> void:
	_move(which, which.position + Vector3.UP * 3.2, 1.2)


func _move(thing: Node3D, to: Vector3, over: float) -> void:
	var from := thing.position
	var age := [0.0]
	_runs.append(func(delta: float) -> bool:
		if not is_instance_valid(thing):
			return false
		age[0] += delta
		thing.position = from.lerp(to, smoothstep(0.0, 1.0, age[0] / over))
		return age[0] < over)


## Move along points at a speed, turning to face the way; loops if asked.
func _drive(thing: Node3D, path: PackedVector3Array, speed: float, loop: bool = false) -> void:
	thing.position = path[0]
	var next := [1]
	_runs.append(func(delta: float) -> bool:
		if not is_instance_valid(thing) or next[0] >= path.size():
			return false
		var to := path[next[0]] - thing.position
		if to.length() <= speed * delta:
			thing.position = path[next[0]]
			next[0] += 1
			if loop and next[0] >= path.size():
				next[0] = 0
		else:
			thing.position += to.normalized() * speed * delta
			if Vector2(to.x, to.z).length() > 0.1:
				thing.rotation.y = lerp_angle(thing.rotation.y, atan2(-to.x, -to.z), 1.0 - exp(-delta * 4.0))
		return true)


## The yard's army truck along a road, solid to people and shots.
func truck(path: PackedVector3Array, speed: float = 6.0) -> Node3D:
	var root := Node3D.new()
	_keep(root)
	var body := Kit.blank(root)
	Props.truck(body, Vector3.ZERO, 0.0)
	Kit.done(body)
	# The model's nose is along -x; the root drives nose first along its own -z.
	body.rotation.y = -PI * 0.5
	_drive(root, path, speed)
	return root


## The crane lets go: the load of chain falls from "from" and lands at "to" with a bang.
func crane_drop(from: Vector3, to: Vector3) -> Node3D:
	var load_box := Kit.loose(self, "chain_load", from)
	_props.append(load_box)
	var speed := [0.0]
	_runs.append(func(delta: float) -> bool:
		if not is_instance_valid(load_box):
			return false
		speed[0] += Fighter.GRAVITY * delta
		load_box.position = load_box.position.move_toward(to, speed[0] * delta)
		if load_box.position.distance_to(to) > 0.01:
			return true
		explosion(to, 2.0)
		return false)
	return load_box


## A helicopter (STAND-IN) that passes along points, or circles them for ever.
func helicopter(path: PackedVector3Array, speed: float = 14.0, circle: bool = false) -> Node3D:
	var root := Node3D.new()
	_keep(root)
	box(Vector3.ZERO, Vector3(1.8, 1.6, 4.0), Color("2b3036"), false, root)
	box(Vector3(0.0, 0.2, 3.8), Vector3(0.4, 0.4, 4.0), Color("2b3036"), false, root)
	var rotor := box(Vector3(0.0, 1.1, 0.0), Vector3(9.0, 0.05, 0.3), Color("17181a"), false, root)
	_runs.append(func(delta: float) -> bool:
		if not is_instance_valid(rotor):
			return false
		rotor.rotate_y(delta * 30.0)
		return true)
	_drive(root, path, speed, circle)
	return root


## Fire from something in the air at a spot near a target: sound, tracers and, if it "hurts", damage.
func gunfire(from: Vector3, at: Vector3, rounds: int = 12, hurts: float = 0.0) -> void:
	var left := [rounds, 0.0]
	_runs.append(func(delta: float) -> bool:
		left[1] -= delta
		if left[1] > 0.0:
			return true
		left[1] = 0.09
		left[0] -= 1
		var spot := at + Vector3(randf_range(-1.2, 1.2), 0.0, randf_range(-1.2, 1.2))
		Sfx.shot(&"m60", from, false)
		Fx.tracer(from, spot)
		Fx.impact(spot, Vector3.UP, &"concrete", (spot - from).normalized(), self)
		if hurts > 0.0 and mission.player.global_position.distance_to(spot) < 0.9:
			var hit := HitInfo.new()
			hit.damage = hurts
			hit.position = spot
			mission.player.health.apply(hit)
		return left[0] > 0)


## A shell: a whistle's delay, then the bang.
func mortar(at: Vector3, delay: float = 1.2) -> void:
	var left := [delay]
	_runs.append(func(delta: float) -> bool:
		left[0] -= delta
		if left[0] > 0.0:
			return true
		explosion(at, 5.0)
		return false)


## A searchlight at "at" that sweeps about "aim", or follows the player.
func searchlight(at: Vector3, aim: Vector3, follows: bool = false) -> SpotLight3D:
	var lamp := SpotLight3D.new()
	lamp.spot_range = 60.0
	lamp.spot_angle = 11.0
	lamp.light_energy = 6.0
	lamp.light_color = Color("dce8ff")
	_keep(lamp)
	lamp.position = at
	var age := [0.0]
	_runs.append(func(delta: float) -> bool:
		if not is_instance_valid(lamp):
			return false
		age[0] += delta
		var spot := mission.player.eyes() if follows else aim + Vector3(sin(age[0] * 0.7) * 8.0, 0.0, 0.0)
		lamp.look_at(spot, Vector3.UP if absf((spot - at).normalized().y) < 0.99 else Vector3.RIGHT)
		return true)
	return lamp


## A signal flare that climbs and hangs, burning and trailing smoke.
func flare(at: Vector3, colour: Color = Color("ff3020")) -> Node3D:
	var lamp := light(at, colour, 30.0, 4.0)
	var ball := SphereMesh.new()
	ball.radius = 0.12
	ball.height = 0.24
	ball.material = Kit.glow(colour, 9.0)
	var burning := MeshInstance3D.new()
	burning.mesh = ball
	lamp.add_child(burning)
	_move(lamp, at + Vector3.UP * 14.0, 3.0)
	_runs.append(func(_delta: float) -> bool:
		if not is_instance_valid(lamp):
			return false
		lamp.light_energy = 3.6 + randf() * 0.8
		if Engine.get_physics_frames() % 5 == 0:
			Fx.puff(lamp.global_position, Vector3.DOWN, 0.5, Color(0.75, 0.7, 0.68, 0.45))
		return true)
	return lamp


func shake(amount: float, seconds_long: float = 0.5) -> void:
	if amount <= 0.0:
		return
	var left := [seconds_long]
	_runs.append(func(delta: float) -> bool:
		left[0] -= delta
		var now := amount * maxf(left[0], 0.0) / seconds_long
		mission.player.camera.h_offset = randf_range(-now, now)
		mission.player.camera.v_offset = randf_range(-now, now)
		return left[0] > 0.0)


## Fade the picture to black (1) or back (0).
func fade(to: float, over: float = 1.0) -> void:
	var from := mission.screen.blackout
	var age := [0.0]
	_runs.append(func(delta: float) -> bool:
		age[0] += delta
		mission.screen.blackout = lerpf(from, to, clampf(age[0] / maxf(over, 0.01), 0.0, 1.0))
		return age[0] < over)


## White and ringing, with the world far off.
func ringing(seconds_long: float = 4.0) -> void:
	_ring = seconds_long


func _muffle(amount: float) -> void:
	var bus := AudioServer.get_bus_index(&"Master")
	AudioServer.set_bus_volume_db(bus, linear_to_db(maxf(Settings.num(&"volume_master"), 0.0001)) - 14.0 * amount)


func slow(seconds_long: float = 1.0, pace: float = 0.35) -> void:
	_slow = seconds_long
	Engine.time_scale = pace


## A countdown on screen; time_left() says what remains.
func countdown(seconds_long: float, label: String = "") -> void:
	_clock = seconds_long
	_clock_label = label


func stop_countdown() -> void:
	_clock = -1.0


func time_left() -> float:
	return _clock


func clock_label() -> String:
	return _clock_label


## Change the air: how thick the fog is and how bright the day.
func weather(fog_density: float, light_energy: float = 1.0, over: float = 4.0) -> void:
	for node in mission.map.find_children("*", "WorldEnvironment", true, false):
		var air := (node as WorldEnvironment).environment
		var from_fog := air.fog_density
		var from_light := air.ambient_light_energy
		var age := [0.0]
		_runs.append(func(delta: float) -> bool:
			age[0] += delta
			var share := clampf(age[0] / maxf(over, 0.01), 0.0, 1.0)
			air.fog_density = lerpf(from_fog, fog_density, share)
			air.ambient_light_energy = lerpf(from_light, light_energy, share)
			return share < 1.0)


## A ship under way, far out or close (STAND-IN).
func ship(path: PackedVector3Array, speed: float = 4.0) -> Node3D:
	var root := Node3D.new()
	_keep(root)
	box(Vector3(0.0, 2.0, 0.0), Vector3(9.0, 4.0, 42.0), Color("23282f"), false, root)
	box(Vector3(0.0, 6.0, 8.0), Vector3(8.0, 4.0, 14.0), Color("8d9096"), false, root)
	for z: float in [-14.0, 6.0]:
		box(Vector3(0.0, 11.0 + z * -0.05, z), Vector3(0.25, 10.0, 0.25), Color("555a60"), false, root)
		var lamp := OmniLight3D.new()
		lamp.omni_range = 10.0
		lamp.light_color = Color("fff0c0")
		lamp.position = Vector3(0.0, 16.0, z)
		root.add_child(lamp)
	_drive(root, path, speed)
	return root
