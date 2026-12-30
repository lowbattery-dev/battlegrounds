class_name Helicopter
extends StreakThing
## A helicopter of the yard's own years: it comes in from far off, leans into its turns, throws up dust,
## can be shot at, smokes when hit hard, and at the end spins down and breaks up outside the yard.
## What it does while it is there is filled in by the gunship and the supply run.

enum Flight { COMING, ON_STATION, LEAVING, FALLING }

const HEIGHT := 21.0
const RADIUS := 27.0
const SPEED := 12.0
const RUSH := 27.0
const AGILITY := 9.0
const FAR := 150.0
const HUB := Vector3(0.0, 3.73, 0.1)
const TAIL := Vector3(-0.33, 2.75, 8.42)
const EXHAUST := Vector3(0.0, 2.75, 2.9)
## Below this height over the ground the wash raises dust.
const WASH := 30.0

var health := AirHealth.new()
var flight := Flight.COMING
var velocity := Vector3.ZERO
## Seconds on station before it goes.
var stays := 40.0

var _on := 0.0
var _turned := 0.0
var _lean := Vector2.ZERO
var _spin := 0.0
var _crash_at := Vector3.ZERO
var _hull := Node3D.new()
var _craft := Node3D.new()
var _model: Node3D
var _disc: ShaderMaterial
var _tail_disc: ShaderMaterial
var _rotor_turn := 0.0
var _dust_in := 0.0
var _smoke_in := 0.0
var _smoked := Vector3.INF
var _rotor_voice: AudioStreamPlayer3D
var _turbine_voice: AudioStreamPlayer3D
var _seen_at := Vector3.ZERO
var _alarmed := false


func _build() -> void:
	_model = StreakModels.make(&"heli")
	body.add_child(_model)
	var far := _model.find_child("far", true, false) as MeshInstance3D
	far.visibility_range_begin = 75.0
	for part: String in ["body", "glass"]:
		(_model.find_child(part, true, false) as MeshInstance3D).visibility_range_end = 75.0
	(_model.find_child("rotor", true, false) as Node3D).visible = false
	(_model.find_child("tail_rotor", true, false) as Node3D).visible = false
	_disc = _make_disc(HUB, 7.05, Basis.IDENTITY)
	_tail_disc = _make_disc(TAIL, 1.32, Basis(Vector3.FORWARD, PI * 0.5))
	_rotor_voice = StreakSound.loop(&"rotor", body, -5.0, 28.0)
	_turbine_voice = StreakSound.loop(&"turbine", body, -12.0, 12.0)
	_start()
	_build_body()
	_seen_at = at.origin


## Where it first is: far out, on the line that will bring it onto its circle.
func _start() -> void:
	var angle := randf() * TAU
	var out := Vector3(cos(angle), 0.0, sin(angle))
	var ahead := Vector3(-sin(angle), 0.0, cos(angle))
	var from := keeper.centre() + out * RADIUS - ahead * FAR + Vector3.UP * (HEIGHT + 14.0)
	velocity = ahead * RUSH
	at = Transform3D(Basis.looking_at(ahead), from)


## Boxes that bullets and blasts can find, and the point a missile locks on to.
func _build_body() -> void:
	health.team = team
	health.died.connect(_on_downed)
	health.damaged.connect(_on_struck)
	add_child(health)
	_hull.top_level = true
	add_child(_hull)
	_hull.global_transform = at
	for shape: Array in [[Vector3(0.0, 1.45, -0.9), Vector3(2.5, 2.3, 6.4)], [Vector3(0.0, 1.8, 5.2), Vector3(0.6, 0.8, 6.0)], [Vector3(0.0, 2.9, 0.8), Vector3(1.4, 0.8, 3.6)]]:
		var box := Hitbox.new()
		box.health = health
		box.surface = &"metal"
		var form := CollisionShape3D.new()
		var size := BoxShape3D.new()
		size.size = shape[1]
		form.shape = size
		form.position = shape[0]
		box.add_child(form)
		_hull.add_child(box)
	_craft.position = Vector3(0.0, 1.5, 0.0)
	_craft.add_to_group(&"aircraft")
	_hull.add_child(_craft)


func _make_disc(where: Vector3, radius: float, turned: Basis) -> ShaderMaterial:
	var mesh := QuadMesh.new()
	mesh.size = Vector2.ONE * radius * 2.0
	mesh.orientation = PlaneMesh.FACE_Y
	var material := ShaderMaterial.new()
	material.shader = preload("res://streaks/rotor.gdshader")
	material.set_shader_parameter(&"radius", radius)
	mesh.material = material
	var disc := MeshInstance3D.new()
	disc.mesh = mesh
	disc.transform = Transform3D(turned, where)
	disc.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.add_child(disc)
	return material


func _disc_visible(seen: bool) -> void:
	for node in body.get_children():
		if node is MeshInstance3D and (node as MeshInstance3D).mesh is QuadMesh:
			(node as Node3D).visible = seen


func flying() -> bool:
	return gone == INF


func threatens() -> bool:
	return flight != Flight.FALLING


func _step(delta: float) -> void:
	match flight:
		Flight.COMING:
			var off := at.origin - keeper.centre()
			off.y = 0.0
			_fly(delta, _on_circle(off), RUSH if off.length() > RADIUS * 2.2 else SPEED)
			if off.length() < RADIUS * 1.25:
				flight = Flight.ON_STATION
		Flight.ON_STATION:
			_on += delta
			_station(delta)
			if _on >= stays:
				_depart()
		Flight.LEAVING:
			_on += delta
			var away := Vector3(velocity.x, 0.0, velocity.z).normalized()
			_fly(delta, at.origin + away * 40.0 + Vector3.UP * 9.0, RUSH)
			if (at.origin - keeper.centre()).length() > FAR:
				retire()
		Flight.FALLING:
			_fall(delta)
	_hull.global_transform = at
	extra = 1.0 - health.current / health.maximum


## What it does over the yard: here, just round and round.
func _station(delta: float) -> void:
	var off := at.origin - keeper.centre()
	off.y = 0.0
	_fly(delta, _on_circle(off), SPEED)


## A point a little further round the circle than "off" from the middle.
func _on_circle(off: Vector3) -> Vector3:
	var angle := atan2(off.z, off.x) + 0.55
	return keeper.centre() + Vector3(cos(angle), 0.0, sin(angle)) * RADIUS + Vector3.UP * HEIGHT


func _depart() -> void:
	flight = Flight.LEAVING


## Gone for good: whatever hangs on it is let go.
func retire() -> void:
	_craft.remove_from_group(&"aircraft")
	for box in _hull.get_children():
		if box is Hitbox:
			(box as Hitbox).collision_layer = 0
	super()


## Steer for "goal" like a heavy thing: speed builds and dies, the body banks into the turn and the nose
## drops with pace.
func _fly(delta: float, goal: Vector3, pace: float) -> void:
	var to := goal - at.origin
	var wanted := to.normalized() * pace
	wanted.y = clampf(to.y * 0.7, -5.0, 6.0)
	var before := velocity
	velocity = velocity.move_toward(wanted, AGILITY * delta)
	var here := at.origin + velocity * delta
	var flat := Vector3(velocity.x, 0.0, velocity.z)
	var heading := -at.basis.z
	heading.y = 0.0
	heading = heading.normalized()
	if flat.length() > 1.0:
		var turn := heading.signed_angle_to(flat.normalized(), Vector3.UP)
		heading = heading.rotated(Vector3.UP, clampf(turn, -1.1 * delta, 1.1 * delta))
	var push := (velocity - before) / maxf(delta, 0.001)
	var turning := flat.length() * clampf(heading.signed_angle_to(flat.normalized(), Vector3.UP) * 3.0 + _turn_rate(), -1.0, 1.0)
	var right := heading.cross(Vector3.UP)
	var lean := Vector2(clampf(-turning / 9.8 * 1.0 + push.dot(right) / 30.0, -0.36, 0.36), clampf(flat.length() * 0.006 + push.dot(heading) / 26.0, -0.2, 0.22))
	_lean = _lean.lerp(lean, 1.0 - exp(-1.6 * delta))
	var basis := Basis.looking_at(heading)
	basis = basis.rotated(heading, -_lean.x).rotated(right, -_lean.y)
	at = Transform3D(basis, here)


## How fast the circle itself turns it, in radians a second.
func _turn_rate() -> float:
	return -SPEED / RADIUS if flight == Flight.ON_STATION else 0.0


func _on_struck(hit: HitInfo) -> void:
	if randf() < 0.5 or hit.weapon == null or hit.weapon.is_explosive():
		Fx.impact(hit.position, -hit.direction, &"metal", hit.direction, null)
	if not _alarmed and health.current < health.maximum * 0.4:
		_alarmed = true
		StreakSound.at(&"alarm", at.origin, -2.0, 25.0)


func _on_downed(hit: HitInfo) -> void:
	flight = Flight.FALLING
	_craft.remove_from_group(&"aircraft")
	var shooter := hit.shooter as Fighter
	if shooter:
		shooter.score += 100
		if shooter == keeper.game.player:
			Events.score_popup.emit(100, "Helicopter down")
	Fx.explosion(at * EXHAUST, 2.6, &"rpg7")
	keeper.game.recorder.note_boom(at * EXHAUST, 2.6)
	StreakSound.at(&"alarm", at.origin, 0.0, 30.0)
	# Down outside the yard, the way it was already going.
	var away := at.origin - keeper.centre()
	away.y = 0.0
	away = (away.normalized() + Vector3(velocity.x, 0.0, velocity.z).normalized()).normalized()
	var rect := keeper.game.map.plan_rect
	_crash_at = keeper.centre() + away * (rect.size.length() * 0.5 + 7.0)
	_crash_at = keeper.ground(_crash_at)


func _fall(delta: float) -> void:
	_spin = minf(_spin + delta * 2.6, 6.0)
	var to := _crash_at - at.origin
	var flat := Vector3(to.x, 0.0, to.z)
	velocity.y = maxf(velocity.y - 6.0 * delta, -15.0)
	var side := flat.normalized() * clampf(flat.length() * 0.8, 2.0, 16.0)
	velocity.x = move_toward(velocity.x, side.x, 14.0 * delta)
	velocity.z = move_toward(velocity.z, side.z, 14.0 * delta)
	var here := at.origin + velocity * delta
	var basis := at.basis.rotated(Vector3.UP, _spin * delta)
	basis = basis.rotated(basis.x.normalized(), 0.25 * delta).orthonormalized()
	at = Transform3D(basis, here)
	var floor_there := keeper.ground(here)
	if here.y - floor_there.y < 1.0 or here.y < -0.5:
		_crash(floor_there)


func _crash(where: Vector3) -> void:
	var up := where + Vector3.UP * 1.2
	Fx.explosion(up, 8.0, &"crash")
	Sfx.play_at(&"explosion", up, 6.0)
	keeper.game.recorder.note_boom(up, 8.0)
	if where.y > -0.3:
		Flames.make(keeper, where, 2.6, 10.0)
		Flames.make(keeper, where + Vector3(2.0, 0.0, 1.0), 1.4, 8.0)
	retire()


func _dress(_age: float, delta: float, hurt: float) -> void:
	var here := body.global_position
	var moving := (here - _seen_at) / maxf(delta, 0.001)
	_seen_at = here
	if moving.length() > 60.0:
		moving = Vector3.ZERO
	_rotor_turn = fmod(_rotor_turn + delta * 11.0, TAU)
	_disc.set_shader_parameter(&"turn", _rotor_turn)
	_tail_disc.set_shader_parameter(&"turn", _rotor_turn * 2.7)
	StreakSound.ride(_rotor_voice, moving, 1.0 - hurt * 0.12)
	StreakSound.ride(_turbine_voice, moving, 1.0 - hurt * 0.2)
	(_model.find_child("lamp", true, false) as Node3D).visible = fmod(_age, 1.1) < 0.12
	_raise_dust(delta, here)
	if hurt > 0.38:
		_trail_smoke(delta, hurt)


## The wash: dust and grit pushed outwards along the ground under it.
func _raise_dust(delta: float, here: Vector3) -> void:
	_dust_in -= delta
	if _dust_in > 0.0:
		return
	_dust_in = 0.07
	var under := keeper.ground(here + Vector3(randf_range(-3.0, 3.0), 0.0, randf_range(-3.0, 3.0)))
	var height := here.y - under.y
	if height > WASH or under.y < -0.5:
		return
	var out := Vector3.RIGHT.rotated(Vector3.UP, randf() * TAU)
	var strength := 1.0 - height / WASH
	Fx.puff(under + out * randf_range(1.0, 4.5) + Vector3.UP * 0.15, out + Vector3.UP * 0.12,
			randf_range(1.2, 2.8), Color(0.42, 0.37, 0.29, 0.08 + 0.34 * strength))


func _trail_smoke(delta: float, hurt: float) -> void:
	_smoke_in -= delta
	if _smoke_in > 0.0:
		return
	var bad := hurt > 0.68 or hurt >= 1.0
	_smoke_in = 0.035 if bad else 0.09
	var from := body.global_transform * EXHAUST
	var last := from if _smoked == Vector3.INF or _smoked.distance_to(from) > 4.0 else _smoked
	_smoked = from
	var steps := maxi(ceili(last.distance_to(from) / 0.4), 1)
	for i in steps:
		var spot := last.lerp(from, float(i + 1) / steps) + Vector3(randf_range(-0.2, 0.2), randf_range(-0.2, 0.2), randf_range(-0.2, 0.2))
		Fx.puff(spot, Vector3(0.0, 0.3, 0.0), randf_range(1.8, 3.2) if bad else randf_range(0.8, 1.6),
				Color(0.05, 0.047, 0.044, 0.55) if bad else Color(0.2, 0.19, 0.18, 0.3))
	if hurt >= 1.0 and randf() < 0.7:
		Fx.puff(from + Vector3(randf_range(-0.5, 0.5), 0.0, randf_range(-0.5, 0.5)), Vector3.UP, 1.1, Color(1.0, 0.5, 0.12, 0.45))
