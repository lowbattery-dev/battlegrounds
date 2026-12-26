class_name RangeDrone
extends Node3D
## The practice drone for the launchers: a small boxy target aircraft that flies a
## slow banking loop off the end of the range, breaks up when shot down and is soon back.

## The loop, seen from above, and how high it rides.
const CENTRE := Vector3(-6.0, 19.0, -82.0)
const REACH := Vector2(30.0, 13.0)
const CLIMB := 3.0
const LAP_SECONDS := 42.0
const AWAY_SECONDS := 6.0
const HITBOX_LAYER := 4
const PIECE_SECONDS := 5.0
const FALL := 9.8
const BODY := Color("d9782d")
const TRIM := Color("d3cdb8")
const DARK := Color("3b3d37")
## Where it is hit: middle and size of the fuselage, the wing and the tail.
const BOXES := [
	[Vector3(0, 0, 0), Vector3(0.9, 0.9, 3.4)],
	[Vector3(0, 0.12, -0.2), Vector3(4.6, 0.6, 1.0)],
	[Vector3(0, 0.3, 1.5), Vector3(1.8, 0.7, 0.55)],
]

var health := Health.new()
## The flying part. It is what launchers lock on to.
var craft := Node3D.new()

var _lamp := MeshInstance3D.new()
var _pieces: Array[MeshInstance3D] = []
var _velocities: Array[Vector3] = []
var _spins: Array[Vector3] = []
var _clock: float = 0.0
## Seconds since it was shot down, or negative while it flies.
var _down: float = -1.0
var _heading := Vector3.FORWARD


func _ready() -> void:
	health.name = "Health"
	craft.name = "Craft"
	craft.add_child(health)
	craft.add_to_group(&"aircraft")
	add_child(craft)
	health.died.connect(_on_died)
	_build()
	_build_pieces()
	reset()
	Sfx.follow.call_deferred(&"drone_fly", craft)


## Back at the start of its loop, whole.
func reset() -> void:
	_clock = 0.0
	_revive()
	for piece in _pieces:
		piece.visible = false
	_fly()


func _physics_process(delta: float) -> void:
	_clock += delta
	_fly()
	_lamp.visible = fmod(_clock, 0.8) < 0.25
	if _down < 0.0:
		return
	_down += delta
	_drop_pieces(delta)
	if _down >= AWAY_SECONDS:
		_revive()


func _where(seconds: float) -> Vector3:
	var a := TAU * seconds / LAP_SECONDS
	return CENTRE + Vector3(cos(a) * REACH.x, sin(a * 2.0) * CLIMB, sin(a) * REACH.y)


## Nose along the path, and leaning into the turn by how fast the path bends.
func _fly() -> void:
	var at := _where(_clock)
	var way := _where(_clock + 0.1) - at
	var before := at - _where(_clock - 0.1)
	var turning := Vector2(before.x, before.z).angle_to(Vector2(way.x, way.z)) / 0.1
	_heading = way / 0.1
	var basis := Basis.looking_at(way.normalized(), Vector3.UP)
	craft.transform = Transform3D(basis * Basis(Vector3.FORWARD, clampf(turning * 1.5, -0.75, 0.75)), at)


func _revive() -> void:
	_down = -1.0
	health.reset()
	craft.visible = true
	_set_solid(true)
	if is_node_ready():
		Sfx.follow(&"drone_fly", craft)


func _set_solid(solid: bool) -> void:
	for box in health.boxes:
		box.collision_layer = HITBOX_LAYER if solid else 0


func _on_died(_hit: HitInfo) -> void:
	_down = 0.0
	craft.visible = false
	Sfx.unfollow(craft)
	_set_solid.call_deferred(false)
	var at := craft.global_position
	Fx.explosion(at, 3.5)
	Sfx.play_at(&"drone_down", at)
	Events.score_popup.emit(100, "Drone")
	for i in _pieces.size():
		var piece := _pieces[i]
		piece.global_transform = craft.global_transform
		piece.visible = true
		var out := craft.global_basis * Vector3([-4.0, 4.0, 0.0, 0.5, -0.5][i], [1.0, 1.5, 3.0, 2.0, 0.5][i], [0.0, 0.5, -3.0, 3.0, 0.0][i])
		_velocities[i] = _heading * 0.8 + out
		_spins[i] = Vector3(2.0 + i, 3.0 - i, [-4.0, 4.0, 1.0, -2.0, 1.5][i])


func _drop_pieces(delta: float) -> void:
	for i in _pieces.size():
		var piece := _pieces[i]
		if not piece.visible:
			continue
		_velocities[i] += Vector3.DOWN * FALL * delta
		piece.global_position += _velocities[i] * delta
		piece.rotate_object_local(_spins[i].normalized(), _spins[i].length() * delta)
		if _down > PIECE_SECONDS or piece.global_position.y < RangeScenery.SEA_LEVEL:
			piece.visible = false
		elif i < 2 and Engine.get_physics_frames() % 6 == i * 3:
			Fx.puff(piece.global_position, Vector3.UP, 1.6, Color(0.16, 0.15, 0.14, 0.75))


func _build() -> void:
	var kit := MapKit.new()
	_fuselage(kit)
	for side: float in [-1.0, 1.0]:
		_wing(kit, side)
	_nose(kit)
	_tail(kit)
	var view := MeshInstance3D.new()
	view.mesh = kit.take_mesh()
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	craft.add_child(view)
	kit.box(Vector3.ZERO, Vector3.ONE * 0.24, Color("ff5a3c"), &"", 0.0, 0.0, MapMaterials.Kind.GLOW)
	_lamp.mesh = kit.take_mesh()
	_lamp.position = Vector3(0, -0.42, 0.2)
	_lamp.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	craft.add_child(_lamp)
	kit.free()
	for part: Array in BOXES:
		var hitbox := Hitbox.new()
		hitbox.surface = &"metal"
		hitbox.health = health
		var shape := CollisionShape3D.new()
		var box := BoxShape3D.new()
		box.size = part[1]
		shape.shape = box
		shape.position = part[0]
		hitbox.add_child(shape)
		craft.add_child(hitbox)


## The five bits it breaks into, made once and shown when needed.
func _build_pieces() -> void:
	var kit := MapKit.new()
	var makers: Array[Callable] = [_wing.bind(-1.0), _wing.bind(1.0), _nose, _tail, _fuselage]
	for maker in makers:
		maker.call(kit)
		var piece := MeshInstance3D.new()
		piece.mesh = kit.take_mesh()
		piece.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		piece.top_level = true
		piece.visible = false
		add_child(piece)
		_pieces.append(piece)
		_velocities.append(Vector3.ZERO)
		_spins.append(Vector3.UP)
	kit.free()


static func _fuselage(kit: MapKit) -> void:
	kit.box(Vector3(0, 0, 0), Vector3(0.55, 0.55, 2.2), BODY, &"", 0.0, 0.1)
	kit.box(Vector3(0, 0.33, -0.2), Vector3(0.34, 0.16, 0.9), DARK, &"", 0.0, 0.04)


## The nose faces -z, with its two-bladed propeller.
static func _nose(kit: MapKit) -> void:
	kit.box(Vector3(0, 0, -1.35), Vector3(0.42, 0.42, 0.5), TRIM, &"", 0.0, 0.12)
	kit.box(Vector3(0, 0, -1.66), Vector3(0.14, 0.14, 0.14), DARK, &"", 0.0, 0.0)
	kit.box(Vector3(0, 0, -1.71), Vector3(1.2, 0.1, 0.03), DARK, &"", 0.0, 0.0)


static func _wing(kit: MapKit, side: float) -> void:
	kit.box(Vector3(side * 1.15, 0.14, -0.2), Vector3(1.9, 0.11, 0.85), BODY, &"", 0.0, 0.0)
	kit.box(Vector3(side * 2.25, 0.14, -0.2), Vector3(0.3, 0.13, 0.87), TRIM, &"", 0.0, 0.0)
	kit.box(Vector3(side * 1.1, 0.205, -0.2), Vector3(0.28, 0.02, 0.87), DARK, &"", 0.0, 0.0)


static func _tail(kit: MapKit) -> void:
	kit.box(Vector3(0, 0.02, 1.3), Vector3(0.3, 0.3, 0.6), BODY, &"", 0.0, 0.05)
	kit.box(Vector3(0, 0.08, 1.55), Vector3(1.8, 0.08, 0.45), TRIM, &"", 0.0, 0.0)
	kit.box(Vector3(0, 0.42, 1.55), Vector3(0.08, 0.66, 0.42), DARK, &"", 0.0, 0.0)
