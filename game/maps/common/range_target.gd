class_name RangeTarget
extends Node3D
## A steel and timber figure on a hinge. It jolts when hit, falls when killed and
## stands up again. It faces its own +z. A pop-up one stays down until told to rise,
## and a mover slides back and forth along a rail.

signal killed(target: RangeTarget, hit: HitInfo, seconds: float)

enum State { UP, FALLING, DOWN, RISING }

const HINGE := 0.12
const THICKNESS := 0.06
const FLAT := 1.5
const DOWN_SECONDS := 2.5
## Left alone this long, a wounded target is whole again.
const FORGET_SECONDS := 4.0
## It can be shot once it leans less than this on the way up.
const UPRIGHT := 0.4
## The painted face of the steel: the sheet's "target" picture covers this much of the figure.
const FACE := Rect2(-0.4, 0.42, 0.8, 1.4)
const PLATE := Color("5a564e")
const ARM := Color("5a564e")
## Zone, surface, colour, then the outline of the part as x, y pairs.
const PARTS := [
	[&"head", &"metal", PLATE, [-0.07, 1.5, 0.07, 1.5, 0.14, 1.59, 0.14, 1.71, 0.07, 1.8, -0.07, 1.8, -0.14, 1.71, -0.14, 1.59]],
	[&"chest", &"metal", PLATE, [-0.19, 1.13, 0.19, 1.13, 0.27, 1.41, 0.17, 1.5, -0.17, 1.5, -0.27, 1.41]],
	[&"stomach", &"metal", PLATE, [-0.17, 0.87, 0.17, 0.87, 0.19, 1.13, -0.19, 1.13]],
	[&"limb", &"metal", ARM, [-0.39, 0.86, -0.29, 0.85, -0.25, 1.33, -0.27, 1.41, -0.36, 1.35]],
	[&"limb", &"metal", ARM, [0.29, 0.85, 0.39, 0.86, 0.36, 1.35, 0.27, 1.41, 0.25, 1.33]],
	[&"limb", &"wood", MapProps.WOOD, [-0.2, 0.17, -0.07, 0.17, -0.02, 0.87, -0.17, 0.87]],
	[&"limb", &"wood", MapProps.WOOD, [0.07, 0.17, 0.2, 0.17, 0.17, 0.87, 0.02, 0.87]],
]

## A pop-up starts flat and only rises when asked.
var popup: bool = false
## A mover slides between these two places.
var rail_to := Vector3.ZERO
var rail_speed: float = 0.0
var health := Health.new()
var state: State = State.UP

var _pivot := Node3D.new()
var _angle: float = 0.0
var _spin: float = 0.0
var _wobble: float = 0.0
var _wobble_speed: float = 0.0
var _twist: float = 0.0
var _twist_speed: float = 0.0
var _away: float = 1.0
var _timer: float = 0.0
var _rise_from: float = 0.0
var _rise_time: float = 0.6
## Game time since the first hit, or -1 if it has not been hit.
var _hit_age: float = -1.0
var _quiet: float = 0.0
## Stops people walking through a standing target. Bullets ignore it.
var _block: CollisionShape3D
var _bounced: bool = false
var _rail_from := Vector3.ZERO
var _view: MeshInstance3D
var _travel: float = 0.0

static var _figure: ArrayMesh
static var _carriage: ArrayMesh


func _ready() -> void:
	health.name = "Health"
	add_child(health)
	health.damaged.connect(_on_damaged)
	health.died.connect(_on_died)
	_build()
	_rail_from = position
	if popup:
		_lie_down()


## Stand up again at once, or for a pop-up, lie flat again.
func reset() -> void:
	_wobble = 0.0
	_wobble_speed = 0.0
	_twist = 0.0
	_twist_speed = 0.0
	_hit_age = -1.0
	health.reset()
	if popup:
		_lie_down()
	else:
		state = State.UP
		_angle = 0.0
	_pose()


## For a RangeTargetCrowd to draw: where the figure stands now. It stops drawing itself.
func hand_over() -> Node3D:
	_view.visible = false
	return _view


## Bring a pop-up into view.
func rise(seconds: float = 0.28) -> void:
	if state == State.UP or state == State.RISING:
		return
	state = State.RISING
	_rise_from = _angle
	_rise_time = seconds
	_timer = 0.0
	Sfx.play_at(&"target_up", global_position + Vector3.UP)


## Put a standing pop-up away without it being shot.
func fold() -> void:
	if state == State.UP or state == State.RISING:
		health.dead = true
		_away = 1.0
		_drop(1.0)


func _physics_process(delta: float) -> void:
	if _hit_age >= 0.0 and not health.dead:
		_hit_age += delta
		_quiet += delta
		if _quiet >= FORGET_SECONDS:
			_hit_age = -1.0
			health.reset()
	if _block:
		_block.disabled = state != State.UP
	match state:
		State.FALLING:
			_tick_fall(delta)
		State.DOWN:
			_timer += delta
			if not popup and _timer >= DOWN_SECONDS:
				rise(0.65)
		State.RISING:
			_tick_rise(delta)
		State.UP:
			if rail_speed > 0.0:
				_tick_rail(delta)
	_wobble_speed += (-_wobble * 320.0 - _wobble_speed * 7.0) * delta
	_wobble += _wobble_speed * delta
	_twist_speed += (-_twist * 220.0 - _twist_speed * 8.0) * delta
	_twist += _twist_speed * delta
	_pose()


func _pose() -> void:
	_pivot.rotation = Vector3(-(_angle + _wobble) * _away, _twist, 0.0)


func _tick_fall(delta: float) -> void:
	# Gravity pulls harder the further it leans.
	_spin += 16.0 * sin(_angle + 0.12) * delta
	_angle += _spin * delta
	if _angle >= FLAT and _spin > 0.0:
		_angle = FLAT
		if not _bounced:
			_bounced = true
			Sfx.play_at(&"target_down", global_position)
		if _spin < 1.4:
			state = State.DOWN
			_timer = 0.0
		_spin *= -0.3


func _tick_rise(delta: float) -> void:
	_timer += delta
	var t := clampf(_timer / _rise_time, 0.0, 1.0)
	_angle = _rise_from * (1.0 - ease(t, -1.8))
	if health.dead and _angle < UPRIGHT:
		_hit_age = -1.0
		health.reset()
	if t >= 1.0:
		state = State.UP
		_wobble_speed = -0.8


func _tick_rail(delta: float) -> void:
	var length := _rail_from.distance_to(rail_to)
	_travel = fmod(_travel + rail_speed * delta, length * 2.0)
	var along := pingpong(_travel, length) / length
	# Ease off a little at each end, as a winch would.
	position = _rail_from.lerp(rail_to, lerpf(along, smoothstep(0.0, 1.0, along), 0.5))


func _lie_down() -> void:
	state = State.DOWN
	_angle = FLAT
	_away = 1.0
	_timer = 0.0
	health.dead = true
	_pose()


func _drop(speed: float) -> void:
	state = State.FALLING
	_spin = speed
	_bounced = false


func _on_damaged(hit: HitInfo) -> void:
	_quiet = 0.0
	if _hit_age < 0.0:
		_hit_age = 0.0
	var local := global_basis.inverse() * hit.direction
	# Still rising: changing the way it leans now would make it jump.
	if state != State.RISING:
		_away = 1.0 if local.z <= 0.0 else -1.0
	_wobble_speed += minf(hit.damage, 150.0) * 0.065
	var side := (global_transform.affine_inverse() * hit.position).x
	_twist_speed += clampf(side * hit.damage * 0.22, -3.0, 3.0) * -_away
	if _is_blast(hit):
		# A blast from the side spins it on its post, away from where it went off.
		_twist_speed += local.x * 5.0
	if hit.zone == &"head":
		Sfx.play_at(&"ping_steel", hit.position)


func _on_died(hit: HitInfo) -> void:
	_drop(1.2 + minf(hit.damage, 150.0) * 0.02)
	killed.emit(self, hit, maxf(_hit_age, 0.0))
	Events.score_popup.emit(100, "Headshot" if hit.zone == &"head" and not _is_blast(hit) else "")


## A blast reaches the nearest part of a figure, so its zone says nothing about aim.
static func _is_blast(hit: HitInfo) -> bool:
	return hit.weapon != null and hit.weapon.is_explosive()


func _build() -> void:
	if _figure == null:
		_make_meshes()
	if rail_speed > 0.0:
		# A mover takes its stand with it. Others have theirs merged into the map.
		var stand := MeshInstance3D.new()
		stand.name = "Carriage"
		stand.mesh = _carriage
		add_child(stand)
	elif not popup:
		_make_solid()
	_pivot.position.y = HINGE
	add_child(_pivot)
	_view = MeshInstance3D.new()
	_view.mesh = _figure
	_view.position.y = -HINGE
	_pivot.add_child(_view)
	for part: Array in PARTS:
		var hitbox := Hitbox.new()
		hitbox.zone = part[0]
		hitbox.surface = part[1]
		hitbox.health = health
		var shape := CollisionShape3D.new()
		var convex := ConvexPolygonShape3D.new()
		var points := PackedVector3Array()
		for p in _outline(part[3]):
			for z: float in [-0.5, 0.5]:
				points.append(Vector3(p.x, p.y - HINGE, z * THICKNESS))
		convex.points = points
		shape.shape = convex
		hitbox.add_child(shape)
		_pivot.add_child(hitbox)


func _make_solid() -> void:
	var body := StaticBody3D.new()
	body.collision_layer = MapKit.BOUNDS
	body.collision_mask = 0
	var box := BoxShape3D.new()
	box.size = Vector3(0.6, 1.8, 0.14)
	_block = CollisionShape3D.new()
	_block.shape = box
	_block.position.y = 0.9
	body.add_child(_block)
	add_child(body)


static func _outline(pairs: Array) -> PackedVector2Array:
	var outline := PackedVector2Array()
	for i in range(0, pairs.size(), 2):
		outline.append(Vector2(pairs[i], pairs[i + 1]))
	return outline


static func _make_meshes() -> void:
	var kit := MapKit.new()
	for part: Array in PARTS:
		var steel: bool = part[1] == &"metal"
		var outline := _outline(part[3])
		kit.surf = MapSurf.RUST if steel else MapSurf.PLYWOOD
		kit.extrude(Transform3D.IDENTITY, outline, THICKNESS, part[2] if steel else Color("76613f"), &"", MapMaterials.Kind.MATTE, 0.0)
		if not steel:
			continue
		# White paint on both faces, chipped to the metal where rounds have struck.
		var centre := Vector2.ZERO
		for p in outline:
			centre += p / outline.size()
		for side: float in [1.0, -1.0]:
			var face := PackedVector3Array()
			for p in outline:
				var q := p.move_toward(centre, 0.006)
				face.append(Vector3(q.x, q.y, side * (THICKNESS * 0.5 + 0.0015)))
			kit.printed("target", face, Vector3(0, 0, side), FACE)
	# A welded spine behind, gussets and the bar the legs are bolted to.
	kit.surf = MapSurf.RUST
	kit.box(Vector3(0, 1.17, -0.045), Vector3(0.06, 0.74, 0.03), Color("4a3a2e"), &"", 0.0, 0.0)
	kit.box(Vector3(0, 0.87, 0), Vector3(0.4, 0.055, 0.085), Color("4a4640"), &"", 0.0, 0.012)
	for x: float in [-0.23, 0.23]:
		kit.box(Vector3(x, 1.37, -0.036), Vector3(0.13, 0.05, 0.02), Color("4a3a2e"), &"", 0.0, 0.0)
	for x: float in [-0.13, -0.05, 0.05, 0.13]:
		kit.box(Vector3(x, 0.87, 0.046), Vector3(0.022, 0.022, 0.01), Color("8a877e"), &"", 0.0, 0.0)
	kit.box(Vector3(0, HINGE + 0.04, 0), Vector3(0.5, 0.075, 0.075), Color("4a4640"), &"", 0.0, 0.012)
	kit.surf = -1
	_figure = kit.take_mesh()
	add_stand(kit, Transform3D.IDENTITY)
	_carriage = kit.take_mesh()
	kit.free()


static func figure_mesh() -> ArrayMesh:
	if _figure == null:
		_make_meshes()
	return _figure


## The part that stays put: a steel skid, spiked down, with the hinge cheeks.
static func add_stand(kit: MapKit, xf: Transform3D) -> void:
	var steel := Color("44423c")
	var before := kit.surf
	kit.surf = MapSurf.RUST
	for z: float in [-0.14, 0.14]:
		kit.box_xf(xf.translated_local(Vector3(0, 0.03, z)), Vector3(0.9, 0.05, 0.075), steel, &"", 0.0)
	for x: float in [-0.3, 0.3]:
		kit.box_xf(xf.translated_local(Vector3(x, 0.065, 0)), Vector3(0.075, 0.03, 0.4), steel.darkened(0.15), &"", 0.0)
		kit.box_xf(xf.translated_local(Vector3(x, HINGE, 0)), Vector3(0.045, 0.13, 0.12), steel, &"", 0.0)
		kit.box_xf(xf.translated_local(Vector3(x * 1.1, HINGE + 0.005, 0)), Vector3(0.025, 0.045, 0.045), Color("8a877e"), &"", 0.0)
		for z: float in [-0.19, 0.19]:
			kit.box_xf(xf.translated_local(Vector3(x, 0.09, z)), Vector3(0.022, 0.06, 0.022), Color("6a5a48"), &"", 0.0)
	kit.surf = before
