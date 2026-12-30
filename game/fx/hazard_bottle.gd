extends "res://fx/hazard_vessel.gd"
## A gas bottle. Hit at the valve it blows a blue and yellow flame, races off like a rocket for a
## second and goes off with a sharp bang. Hit hard anywhere, or caught in a blast, it bangs where it
## stands. A body hit just rings.

const T := preload("res://fx/textures.gd")
const RADIUS := 3.5
const FLIES := 1.15
const TOO_MUCH := 110.0

var model := "bottle_small"
var lit_at: float = -1.0
var _taken: float = 0.0
var _fuse: float = -1.0
var _spray: float = 0.0
var _away := Vector3.FORWARD

static var _data: WeaponData


## Two of them side by side, held by a chain. Their backs are to -z.
static func rack() -> Node3D:
	var holder := Node3D.new()
	var here: Script = load("res://fx/hazard_bottle.gd")
	for i in 2:
		var one: Node3D = here.new()
		one.set(&"model", "bottle_small" if i == 0 else "bottle_tall")
		one.position = Vector3(-0.2 if i == 0 else 0.22, 0.0, 0.0)
		one.rotation.y = 0.4 - i * 1.1
		holder.add_child(one)
	holder.add_child(_chain())
	return holder


static func _chain() -> MultiMeshInstance3D:
	var link := TorusMesh.new()
	link.inner_radius = 0.009
	link.outer_radius = 0.016
	link.rings = 8
	link.ring_segments = 4
	var steel := StandardMaterial3D.new()
	steel.albedo_color = Color(0.22, 0.2, 0.18)
	steel.metallic = 0.7
	steel.roughness = 0.55
	link.material = steel
	# Round the front of both, sagging between, back to the wall at either end.
	var points: Array[Vector3] = [Vector3(-0.47, 0.4, -0.2), Vector3(-0.42, 0.39, 0.06), Vector3(-0.24, 0.375, 0.215),
			Vector3(0.0, 0.34, 0.15), Vector3(0.22, 0.37, 0.185), Vector3(0.4, 0.39, 0.06), Vector3(0.45, 0.4, -0.2)]
	var places: Array[Transform3D] = []
	for k in points.size() - 1:
		var from := points[k]
		var way := points[k + 1] - from
		var count := int(way.length() / 0.022)
		for i in count:
			var along_ := way.normalized()
			var side := along_.cross(Vector3.UP).normalized()
			var up := side.cross(along_)
			# Every other link turned a quarter.
			var face := up if places.size() % 2 == 0 else side
			var basis_ := Basis(along_ * 1.35, face, along_.cross(face))
			places.append(Transform3D(basis_, from + way * ((i + 0.5) / count)))
	var chain := MultiMeshInstance3D.new()
	chain.name = "Chain"
	chain.multimesh = MultiMesh.new()
	chain.multimesh.transform_format = MultiMesh.TRANSFORM_3D
	chain.multimesh.mesh = link
	chain.multimesh.instance_count = places.size()
	for i in places.size():
		chain.multimesh.set_instance_transform(i, places[i])
	chain.visibility_range_end = 30.0
	chain.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return chain


func _ready() -> void:
	super()
	build(model)


static func data() -> WeaponData:
	if _data == null:
		_data = weapon(&"gas_bottle", "Gas bottle", RADIUS, 150.0, 35.0)
	return _data


func shot(hit: HitInfo) -> void:
	if blown_at >= 0.0:
		return
	by = hit.shooter
	_taken += hit.damage
	_away = Vector3(hit.direction.x, 0.0, hit.direction.z).normalized()
	Fx.impact(hit.position, hit.normal, &"metal", hit.direction, null)
	if lit_at >= 0.0:
		return
	if hit.damage >= TOO_MUCH * 0.7 or _taken >= TOO_MUCH:
		_bang_soon(0.04)
	elif hit.position.y > global_position.y + tall * 0.74:
		_light_up()
	else:
		sound("tank_ring", hit.position, -4.0)


func blast(at: Vector3, radius: float, shooter: Node) -> void:
	if blown_at >= 0.0 or lit_at >= 0.0:
		return
	var much := felt(at, radius)
	if much > 0.3:
		by = shooter
		var push := middle() - at
		_away = Vector3(push.x, 0.0, push.z).normalized()
		_bang_soon(rng.randf_range(0.16, 0.34))


func _bang_soon(seconds: float) -> void:
	if _fuse < 0.0 or seconds < _fuse:
		_fuse = seconds
		set_physics_process(true)


func _light_up() -> void:
	lit_at = Fx.now
	_chain_down(true)
	let_go()
	_fly()
	sound("jet", middle(), 2.0, true)
	set_physics_process(true)


func _physics_process(delta: float) -> void:
	if lit_at >= 0.0:
		var since := Fx.now - lit_at
		pivot.global_transform = along(path, since)
		for voice in _voices:
			voice.global_position = middle()
		_flame(delta)
		if since >= FLIES:
			_bang()
		return
	_fuse -= delta
	if _fuse <= 0.0:
		_bang()


func _bang() -> void:
	blown_at = Fx.now
	_chain_down(true)
	set_physics_process(false)
	hush()
	# Torn open: it drops where it was, black.
	let_go()
	burnt_look(true)
	go_off(data())
	_drop()


## Once either bottle has gone, the chain that held them lies on the floor.
func _chain_down(down: bool) -> void:
	var chain := get_parent().get_node_or_null(^"Chain") as Node3D
	if chain:
		chain.transform = Transform3D(Basis.from_scale(Vector3(1.0, 0.04, 1.0)), Vector3(0.0, 0.005, 0.06)) if down else Transform3D.IDENTITY


## The torn bottle lies down where it went off.
func _drop() -> void:
	var at := pivot.global_position
	var under := solid(at, at + Vector3.DOWN * 8.0)
	if not under.is_empty():
		at = under.position + Vector3.UP * wide * 0.85
	var lie := Basis(Vector3.UP, rng.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5)
	pivot.global_transform = Transform3D(lie, at)
	settle()


## The flame out of the broken valve: blue at the root, then yellow.
func _flame(delta: float) -> void:
	_spray -= delta
	var back := pivot.global_basis.y
	var valve := middle() + back * tall * 0.52
	while _spray <= 0.0:
		_spray += 0.016
		Fx.puffs.emit(Fx.now, valve + back * 0.08, back * 3.0, 0.07, 0.0, 0.5, 0.24, 0.42, Color(0.25, 0.45, 1.0, 0.95),
				Color(T.GLOW + 256, 0.0, 0.0, 2.2))
		var way := back + Vector3(rng.randf_range(-0.1, 0.1), rng.randf_range(-0.1, 0.1), rng.randf_range(-0.1, 0.1))
		Fx.puffs.emit(Fx.now, valve + back * 0.16, way * rng.randf_range(5.0, 9.0), rng.randf_range(0.14, 0.26), 0.0, 3.0, 0.24, 0.8,
				Color(0.55, 0.5, 0.42, 0.9), Color(-1.0 - T.FIREBALL, 0.3, global_position.y, 1.5))
		if rng.randf() < 0.25:
			Fx.puffs.emit(Fx.now + 0.08, valve + back * 0.5, way, 1.4, -0.2, 1.5, 0.3, 1.1, Color(0.45, 0.44, 0.43, 0.3),
					Color(-1.0 - T.SMOKEBURST, 0.0, global_position.y, 0.0))


## Work out the whole wild ride at once, so that a replay can show any moment of it.
func _fly() -> void:
	var at := middle()
	var way := _away.rotated(Vector3.UP, rng.randf_range(-0.7, 0.7)) + Vector3.UP * rng.randf_range(0.45, 0.95)
	if way.length() < 0.1:
		way = Vector3(1.0, 0.4, 0.0)
	way = way.normalized()
	var velocity := way * 2.0
	var turn := pivot.global_basis.orthonormalized()
	var wobble := Vector3(rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0), rng.randf_range(-1.0, 1.0)).normalized()
	var step := 1.0 / 30.0
	path.clear()
	path.append(pivot.global_transform)
	for i in int(FLIES * 30.0) + 1:
		way = way.rotated(wobble, 2.6 * step).normalized()
		velocity += way * 26.0 * step + Vector3.DOWN * 7.0 * step
		velocity *= 1.0 - 0.9 * step
		var next := at + velocity * step
		var wall := solid(at, next + velocity.normalized() * tall * 0.4)
		if not wall.is_empty():
			velocity = velocity.bounce(wall.normal) * 0.55
			way = way.bounce(wall.normal)
			wobble = -wobble
			next = at + velocity * step
		at = next
		# The valve, and the flame, trail behind.
		var aim := Basis(Quaternion(turn.y.normalized(), -way)) * turn
		turn = turn.slerp(aim.orthonormalized(), minf(step * 14.0 if i > 2 else step * 6.0, 1.0)).orthonormalized()
		path.append(Transform3D(turn, at))


func reset() -> void:
	set_physics_process(false)
	lit_at = -1.0
	_fuse = -1.0
	_taken = 0.0
	whole_again()
	_chain_down(false)


func threat() -> Vector3:
	return middle() if (lit_at >= 0.0 or _fuse >= 0.0) and blown_at < 0.0 else Vector3.INF


func tempting() -> Vector3:
	return middle() if blown_at < 0.0 and lit_at < 0.0 else Vector3.INF


func show_at(when: float, step: float) -> void:
	var gone := blown_at >= 0.0 and when >= blown_at
	var flying := lit_at >= 0.0 and when >= lit_at and not gone
	burnt_look(gone)
	_chain_down(flying or gone)
	if flying:
		pivot.global_transform = along(path, when - lit_at)
		_flame(step)
	elif gone:
		pivot.global_transform = body.global_transform
		if when - step < blown_at:
			var at := along(path, blown_at - lit_at).origin if lit_at >= 0.0 else global_position + Vector3.UP * tall * 0.5
			Fx.explosion(at, RADIUS, &"gas_bottle")
			Sfx.play_at(&"explosion", at, -2.5)
	else:
		pivot.global_transform = global_transform * Transform3D(Basis.IDENTITY, Vector3.UP * tall * 0.5)


func show_live() -> void:
	burnt_look(blown_at >= 0.0)
	_chain_down(lit_at >= 0.0 or blown_at >= 0.0)
	if blown_at >= 0.0:
		pivot.global_transform = body.global_transform
	elif lit_at < 0.0:
		pivot.transform = Transform3D(Basis.IDENTITY, Vector3.UP * tall * 0.5)
