extends RefCounted
## What each kind of hit looks like, in three beats: a sharp first frame, pieces thrown with
## weight, and dust that hangs and drifts off. Colours, speeds and sizes all live here.

const T := preload("res://fx/textures.gd")
const Bits := preload("res://fx/weather/bits.gd")
const Wounds := preload("res://fx/wounds.gd")
## Blood: linear colours, very dark, or the low sun turns it into red paint.
const BLOOD := Color(0.085, 0.004, 0.003, 0.97)
const BLOOD_DARK := Color(0.045, 0.002, 0.002, 0.95)
## Drop given to chips when there is no floor to land on.
const NO_FLOOR := 100.0
## One gun lands a hit every 86 ms. When hits come much faster than that, as in a big
## firefight, each burst gets fewer pieces, which nobody can tell apart by then.
const BUSY_GAP := 0.04
const BUSY_SHARE := 0.55

var _fx: Node
## Sparks, embers and drops that are really simulated (the "weather_detail" switch).
var _bits := Bits.new()
## What hits on people leave behind.
var _wounds: Wounds
var _rng := RandomNumberGenerator.new()
var _ray := PhysicsRayQueryParameters3D.new()
## Set for each effect: things far away are made a little bigger so they still read.
var _scale: float = 1.0
var _drop: float = NO_FLOOR
var _share: float = 1.0
## 0 in full sun, down to -0.9 in shadow.
var _shade: float = 0.0
## Whether the surface is seen nearly face on, when a spurt has no direction on screen.
var _face_on: bool = false
## Smoothed time between hits.
var _gap: float = 1.0
var _last_hit: float = 0.0


func _init(fx: Node) -> void:
	_fx = fx
	_rng.seed = 1234
	_ray.collision_mask = 1
	_bits.name = "Bits"
	fx.add_child(_bits)
	_wounds = Wounds.new(fx)
	_wounds.impacts = self
	fx.add_child(_wounds)


func hit(at: Vector3, normal: Vector3, surface: StringName, direction: Vector3, collider: Object) -> void:
	_gap = lerpf(_gap, minf(_fx.now - _last_hit, 0.5), 0.3)
	_last_hit = _fx.now
	_share = BUSY_SHARE if _gap < BUSY_GAP else 1.0
	# A burst behind the player's back is never seen, so only its mark is made.
	var camera: Camera3D = _fx.get_viewport().get_camera_3d()
	_face_on = false
	if camera != null:
		if camera.is_position_behind(at) and camera.global_position.distance_to(at) > 3.0:
			_share = 0.0
		_face_on = normal.dot((camera.global_position - at).normalized()) > 0.82
	_scale = _far_scale(camera, at)
	_shade = _shadow_at(at + normal * 0.06, normal) if _share > 0.0 else 0.0
	# Chips from a floor land where they started. From a wall they fall out of sight.
	_drop = 0.01 if normal.y > 0.7 else clampf(at.y, 0.3, 2.0)
	var bounce := direction.bounce(normal)
	match surface:
		&"metal":
			_metal(at, normal, bounce)
			# A thing marked "thin" is punched through; heavy steel only dents.
			var thin := collider != null and collider.has_meta(&"thin")
			_mark(at, normal, (T.HOLE_THIN if thin else T.HOLE_PAINT) + _rng.randi() % 4,
					_rng.randf_range(0.15, 0.19), collider)
		&"wood":
			_wood(at, normal, bounce)
			_wood_mark(at, normal, collider)
		&"dirt":
			_dirt(at, normal, bounce)
			_mark(at, normal, T.PIT_DIRT + _rng.randi() % 4, _rng.randf_range(0.22, 0.3), collider)
		&"flesh":
			var box := collider as Hitbox
			wound(at, direction, box.zone if box else &"chest", false)
		_:
			_concrete(at, normal, bounce)
			_mark(at, normal, T.HOLE_CONCRETE + _rng.randi() % 4, _rng.randf_range(0.17, 0.22), collider)


## A small cloud that drifts along direction.
func smoke(at: Vector3, direction: Vector3, size: float, colour: Color) -> void:
	_scale = 1.0
	_share = 1.0
	_shade = _shadow_at(at, Vector3.UP)
	for i in 3:
		var push := direction * _rng.randf_range(0.5, 1.2) + _jitter(0.15) + Vector3.UP * 0.12
		_anim(at + direction * 0.03 * i, push, _rng.randf_range(0.9, 1.6), -0.15, 3.0,
				size * 0.3, size * _rng.randf_range(1.1, 1.5), colour, T.PUFF_A if i % 2 == 0 else T.PUFF_B,
				_rng.randf_range(-0.6, 0.6))


## The blast out of the back of a launcher.
func backblast(at: Vector3, direction: Vector3) -> void:
	_scale = 1.0
	_share = 1.0
	_shade = _shadow_at(at, Vector3.UP)
	_flash(at + direction * 0.2, 0.9)
	for i in 10:
		var reach := _rng.randf_range(2.0, 14.0)
		_anim(at + direction * 0.3, direction * reach + _jitter(0.8), _rng.randf_range(0.6, 1.8), -0.2, 4.0,
				0.25, _rng.randf_range(0.8, 1.7), Color(0.7, 0.68, 0.63, 0.55), T.PUFF_B if i % 2 else T.BILLOW)
	for i in 14:
		_spark(at, (direction + _jitter(0.35)) * _rng.randf_range(6.0, 16.0), _rng.randf_range(0.1, 0.35), 0.016)


func explosion(at: Vector3, radius: float) -> void:
	_scale = 1.0
	_share = 1.0
	_shade = _shadow_at(at + Vector3.UP * 0.5, Vector3.UP)
	var r := radius
	_drop = 0.05
	var up := at + Vector3.UP * r * 0.16
	# Beat one: two frames of white-yellow.
	_still(up, Vector3.ZERO, 0.08, 0.0, 0.0, r * 0.8, r * 1.2, Color(1.0, 0.85, 0.5, 0.9), T.GLOW, 0.0, 0.6)
	_still(up, Vector3.ZERO, 0.07, 0.0, 0.0, r * 0.7, r * 0.95, Color(1.0, 0.8, 0.45, 1.0), T.FLASH + _rng.randi() % 4, 0.0, 1.0)
	# Dust racing out along the ground, low and wide.
	for i in 16:
		var angle := TAU * (i + _rng.randf()) / 16.0
		var out := Vector3(cos(angle), 0.0, sin(angle))
		_sprite(at + out * r * 0.12 + Vector3.UP * 0.2, out * r * _rng.randf_range(1.8, 2.9) + Vector3.UP * 0.25,
				_rng.randf_range(1.4, 2.6), 0.0, 3.2, r * 0.14, r * _rng.randf_range(0.36, 0.5),
				Color(0.44, 0.37, 0.27, 0.7), T.PUFF_B + 16 * 256, 0.0, 0.0, _shade, -2.0)
	# Earth thrown straight up.
	for i in 3:
		var lean := Vector3(_rng.randf_range(-0.45, 0.45), 1.0, _rng.randf_range(-0.45, 0.45)).normalized()
		_sprite(at + _jitter(r * 0.06), lean, _rng.randf_range(0.9, 1.3), 0.0, 0.0, r * 0.3, r * _rng.randf_range(0.65, 0.9),
				Color(0.19, 0.145, 0.095, 0.85), T.COLUMN + 16 * 256, 0.0, 0.0, _shade, -1.0)
	# The fireball, which boils and turns to black-brown smoke. Sent after the earth, so it shows in front.
	_fire(up, Vector3.UP * r * 0.2, 1.7, r * 0.55, r * 1.2, Color(0.16, 0.13, 0.11, 1.0), 0.0)
	for i in 3:
		var out := _dome()
		_fire(up + out * r * 0.1, out * r * 0.35, _rng.randf_range(1.2, 1.6), r * 0.3, r * _rng.randf_range(0.6, 0.78),
				Color(0.14, 0.11, 0.09, 1.0), _rng.randf_range(0.0, 0.06))
	# The column that lingers and leans off with the wind.
	for i in 12:
		var high := _rng.randf()
		var grey := _rng.randf_range(0.1, 0.19)
		_anim(at + _jitter(r * 0.1) + Vector3.UP * high * r * 0.25, Vector3.UP * (0.5 + high * 2.6) + _jitter(0.3),
				_rng.randf_range(3.0, 5.5), -0.12, 0.9, r * 0.18, r * _rng.randf_range(0.4, 0.62),
				Color(grey * 1.1, grey, grey * 0.86, 0.6), T.BILLOW if i % 2 else T.PUFF_A, _rng.randf_range(-0.2, 0.2),
				_rng.randf_range(0.15, 0.9))
	# Clods with dust trailing behind them: the trail is laid along the path they will fly.
	for i in 9:
		var velocity := (_dome() + Vector3.UP * 0.5) * _rng.randf_range(5.0, 11.0)
		_still(up, velocity, 1.1, 9.8, 0.6, 0.13, 0.11, Color(0.16, 0.12, 0.08, 1.0), T.CRUMB + _rng.randi() % 6, 0.0, 0.0, 8.0)
		for step in 6:
			var t := 0.04 + step * 0.085
			_anim(_flight(up, velocity, 9.8, 0.6, t), velocity * 0.05, _rng.randf_range(0.6, 1.1), 0.3, 2.0,
					0.1, 0.55 - step * 0.05, Color(0.3, 0.24, 0.17, 0.65), T.PUFF_A, 0.0, t)
	for i in 34:
		_spark(up, _dome() * _rng.randf_range(7.0, 19.0), _rng.randf_range(0.2, 0.75), 0.028)
	for i in 34:
		var shade := _rng.randf_range(0.1, 0.28)
		_chip(up, _dome() * _rng.randf_range(3.0, 11.0), _rng.randf_range(1.0, 2.2), _rng.randf_range(0.04, 0.11),
				Color(shade, shade * 0.9, shade * 0.75), 1.0)
	_embers(at, r)
	_scorch(at, r)


## Take away what is still flying, and the stains.
func clear() -> void:
	_bits.clear()
	_wounds.clear()


func _detailed() -> bool:
	return Settings.values.get(&"weather_detail", true)


## Embers and ash that the hot air of a blast carries up and round, and a push for whatever
## lies loose nearby.
func _embers(at: Vector3, radius: float) -> void:
	if not _detailed():
		return
	for i in 26:
		var out := _dome()
		_bits.emit(Bits.Kind.EMBER, at + out * radius * 0.12 + Vector3.UP * 0.2, out * _rng.randf_range(1.0, 5.5),
				_rng.randf_range(1.2, 4.0), _rng.randf_range(0.018, 0.04), _rng.randf_range(0.0, 0.25))
	for i in 18:
		var out := _dome()
		_bits.emit(Bits.Kind.ASH, at + out * radius * 0.25 + Vector3.UP * 0.6, out * _rng.randf_range(0.5, 3.0),
				_rng.randf_range(2.5, 6.0), _rng.randf_range(0.012, 0.035), _rng.randf_range(0.1, 0.7))
	_fx.get_tree().call_group(&"blown", &"blast", at, radius)


# ---------------------------------------------------------------- surfaces

func _concrete(at: Vector3, normal: Vector3, bounce: Vector3) -> void:
	var out := (normal * 0.75 + bounce * 0.25).normalized()
	_flash(at + normal * 0.03, 0.16)
	# The spurt: pale grit and dust jetting off the face.
	if _face_on:
		_anim(at + normal * 0.05, out * 1.2, 0.4, 1.0, 5.0, 0.16, 0.6, Color(0.5, 0.47, 0.41, 0.8), T.BILLOW)
	else:
		_burst(at, out + _jitter(0.15), _rng.randf_range(0.42, 0.55), 0.3, _rng.randf_range(0.85, 1.2),
				Color(0.48, 0.45, 0.39, 0.8), T.BURST)
	_burst(at, out + _jitter(0.55), 0.3, 0.2, _rng.randf_range(0.45, 0.7), Color(0.52, 0.5, 0.45, 0.75), T.GRIT_BURST)
	# What hangs about.
	_anim(at + normal * 0.08, normal * _rng.randf_range(0.5, 0.9) + _jitter(0.2), _rng.randf_range(1.4, 2.2), -0.04, 2.5,
			0.18, _rng.randf_range(0.7, 1.0), Color(0.52, 0.49, 0.43, 0.45), T.PUFF_B, _rng.randf_range(-0.3, 0.3))
	for i in _some(2):
		_anim(at, (out + _jitter(0.4)) * _rng.randf_range(1.5, 3.5), _rng.randf_range(0.5, 0.8), 1.5, 6.0,
				0.08, _rng.randf_range(0.3, 0.45), Color(0.54, 0.51, 0.45, 0.65), T.PUFF_A)
	for i in _some(8):
		var shade := _rng.randf_range(0.14, 0.3)
		_chip(at, (out + _jitter(0.8)).normalized() * _rng.randf_range(1.5, 4.8), _rng.randf_range(0.5, 1.1),
				_rng.randf_range(0.012, 0.032), Color(shade, shade * 0.98, shade * 0.93), 1.0)


func _metal(at: Vector3, normal: Vector3, bounce: Vector3) -> void:
	_flash(at + normal * 0.03, 0.42)
	# The white-hot knot where the bullet struck.
	_still(at + normal * 0.04, Vector3.ZERO, 0.035, 0.0, 0.0, 0.13, 0.08, Color(1.0, 0.96, 0.85, 1.0), T.GLOW, 0.0, 1.0)
	_still(at + normal * 0.03, Vector3.ZERO, 0.11, 0.0, 0.0, 0.24, 0.1, Color(1.0, 0.55, 0.18, 0.9), T.GLOW, 0.0, 0.5)
	# A fan of sparks off the way the bullet bounced, and a few that drop and linger.
	var way := (bounce * 0.65 + normal * 0.35).normalized()
	for i in _some(18):
		_spark(at + normal * 0.01, (way + _jitter(0.6)).normalized() * _rng.randf_range(3.0, 14.0),
				_rng.randf_range(0.08, 0.4), _rng.randf_range(0.008, 0.017))
	for i in _some(4):
		_spark(at + normal * 0.02, (normal + _jitter(0.9)) * _rng.randf_range(0.6, 2.0), _rng.randf_range(0.4, 0.8), 0.008)
	# Flecks of paint and a thin grey wisp.
	for i in _some(3):
		_chip(at, (normal + _jitter(0.8)) * _rng.randf_range(1.0, 3.0), 0.7, 0.012, Color(0.16, 0.1, 0.08), 1.5)
	_anim(at + normal * 0.05, normal * 0.6, _rng.randf_range(0.8, 1.2), -0.25, 3.0, 0.07, 0.38,
			Color(0.45, 0.46, 0.48, 0.4), T.PUFF_A, _rng.randf_range(-0.8, 0.8))


func _wood(at: Vector3, normal: Vector3, bounce: Vector3) -> void:
	var out := (normal * 0.7 + bounce * 0.3).normalized()
	_flash(at + normal * 0.03, 0.09)
	_burst(at, out + _jitter(0.4), 0.3, 0.2, _rng.randf_range(0.5, 0.75), Color(0.4, 0.27, 0.13, 0.7), T.GRIT_BURST)
	for i in _some(2):
		_anim(at + normal * 0.03, out * _rng.randf_range(0.8, 2.4) + _jitter(0.3), _rng.randf_range(0.5, 0.9), 0.4, 5.0,
				0.08, _rng.randf_range(0.3, 0.45), Color(0.56, 0.42, 0.25, 0.75), T.PUFF_A if i == 0 else T.PUFF_B,
				_rng.randf_range(-1.0, 1.0))
	# Splinters: thin, short, the colour of old wood outside and barely paler where torn.
	for i in _some(11):
		var pale := _rng.randf()
		_chip(at, (out + _jitter(0.75)).normalized() * _rng.randf_range(2.0, 6.0), _rng.randf_range(0.45, 0.9),
				_rng.randf_range(0.006, 0.013), Color(0.2, 0.12, 0.055).lerp(Color(0.5, 0.36, 0.19), pale * pale),
				_rng.randf_range(2.5, 4.5))


func _dirt(at: Vector3, normal: Vector3, bounce: Vector3) -> void:
	# Earth goes up, whatever way the bullet came.
	var up := (normal + Vector3.UP * 0.8 + bounce * 0.15).normalized()
	_flash(at + normal * 0.03, 0.08)
	_burst(at, up, _rng.randf_range(0.55, 0.75), 0.35, _rng.randf_range(0.95, 1.3), Color(0.32, 0.24, 0.15, 0.9), T.COLUMN)
	_burst(at, up + _jitter(0.45), 0.45, 0.25, _rng.randf_range(0.5, 0.75), Color(0.28, 0.2, 0.12, 1.0), T.GRIT_BURST)
	_anim(at + normal * 0.12, normal * 0.45 + _jitter(0.15), _rng.randf_range(1.5, 2.3), 0.0, 2.0, 0.2, 0.9,
			Color(0.52, 0.43, 0.3, 0.4), T.PUFF_B, _rng.randf_range(-0.3, 0.3), 0.08)
	for i in _some(12):
		var shade := _rng.randf_range(0.7, 1.2)
		_chip(at, (up + _jitter(0.6)).normalized() * _rng.randf_range(1.5, 4.8), _rng.randf_range(0.6, 1.0),
				_rng.randf_range(0.018, 0.05), Color(0.23, 0.17, 0.1) * Color(shade, shade, shade), 1.0)


# ---------------------------------------------------------------- people

## One bullet into a person, going "way": a puff of dust off the clothes where it went in, a dark red burst with
## drops out of the far side, and off a helmet a spark and a chip. "fresh" is false when the light is already set.
func wound(at: Vector3, way: Vector3, zone: StringName, fresh := true) -> void:
	if fresh:
		_set_up(at, -way)
	# A hit on the player must not burst across their own eyes: the screen's red edges say it.
	var camera: Camera3D = _fx.get_viewport().get_camera_3d()
	if camera != null and camera.global_position.distance_to(at) < 1.1:
		return
	# Small things on a far man must still read.
	_scale = 1.15 * _near_far(at, 1.3)
	if _share <= 0.0:
		return
	var back := -way
	var side := _side_of(way)
	var zone_dust := Color(0.3, 0.3, 0.28, 0.5) if zone == &"head" else Color(0.38, 0.35, 0.29, 0.55)
	# The dust jumps off the cloth towards the shooter and hangs a moment.
	_anim(at + back * 0.08, back * 0.8 + Vector3.UP * 0.35 + _jitter(0.3), _rng.randf_range(0.38, 0.55), -0.15, 5.0,
			0.07, _rng.randf_range(0.3, 0.42), zone_dust, T.PUFF_A, _rng.randf_range(-1.5, 1.5))
	_burst(at + back * 0.06, back * 0.5 + Vector3.UP * 0.7 + side * 0.7, 0.24, 0.1, 0.34,
			Color(zone_dust * 0.75, 0.65), T.GRIT_BURST)
	if Wounds.blood():
		_burst(at + back * 0.09, way * 0.3 + Vector3.UP * 0.55 + side, 0.3, 0.14, 0.46, BLOOD, T.BURST)
		_anim(at + back * 0.1, way * 0.7 + Vector3.UP * 0.3 + _jitter(0.35), _rng.randf_range(0.28, 0.38), 1.2, 5.0,
				0.06, _rng.randf_range(0.2, 0.28), Color(BLOOD_DARK, 0.85), T.PUFF_B, _rng.randf_range(-2.0, 2.0))
		_still(at + back * 0.1, way * 0.8 + Vector3.UP * 0.9, 0.26, 5.0, 2.0, 0.16, 0.5, BLOOD, T.SPECKS + _rng.randi() % 4)
		_drops(at, way, _some(6), 1.0)
		if _rng.randf() < 0.3:
			_wounds.spatter(at, way, _rng.randf_range(0.25, 0.45), false)
	if zone == &"head":
		# Off the helmet.
		_flash(at + back * 0.05, 0.14)
		for i in _some(5):
			_spark(at, (back + side + _jitter(0.8)) * _rng.randf_range(2.0, 5.0), _rng.randf_range(0.08, 0.2), 0.009)
		_chip(at, (back + Vector3.UP + _jitter(0.6)) * _rng.randf_range(1.5, 3.0), 0.7, 0.02, Color(0.09, 0.09, 0.07), 1.5)


## The killing shot: a dark splash half a metre across with drops flying up and away, hanging a third of a second.
func splash(at: Vector3, way: Vector3, zone: StringName, kind: StringName) -> void:
	_set_up(at, -way)
	_scale = _near_far(at, 1.7)
	if _share <= 0.0:
		return
	var back := -way
	var side := _side_of(way)
	var much := 0.65 if kind == &"pistol" or kind == &"knife" else (1.3 if kind == &"heavy" else 1.0)
	_anim(at + back * 0.05, back * 0.6 + Vector3.UP * 0.4, 0.7, -0.1, 4.0, 0.12, 0.6 * much,
			Color(0.4, 0.37, 0.31, 0.4), T.PUFF_B, _rng.randf_range(-0.8, 0.8))
	if not Wounds.blood():
		return
	var up := Vector3.UP * (1.3 if zone == &"head" else 0.8)
	_burst(at + back * 0.1, way * 0.5 + up + side * 0.5, 0.42, 0.2 * much, 0.75 * much, BLOOD, T.BURST)
	_burst(at + back * 0.08, way * 0.4 + up * 0.4 - side * 0.8, 0.34, 0.15 * much, 0.55 * much, BLOOD_DARK, T.BURST)
	for i in 3:
		_anim(at + back * 0.1 + _jitter(0.05), way * _rng.randf_range(0.5, 1.6) + up * 0.5 + _jitter(0.5),
				_rng.randf_range(0.34, 0.52), 1.3, 4.0, 0.1 * much, _rng.randf_range(0.27, 0.42) * much,
				Color(BLOOD_DARK, 0.85) if i == 0 else Color(BLOOD, 0.7), T.PUFF_A if i == 1 else T.PUFF_B, _rng.randf_range(-2.0, 2.0))
	_still(at + back * 0.12, way * 0.7 + up, 0.4, 4.0, 1.5, 0.25 * much, 0.85 * much, BLOOD, T.SPECKS + _rng.randi() % 4)
	_drops(at, way, roundi(14 * much), 1.5)


## The flash at another man's muzzle, which must be seen from across the yard.
func gunfire(at: Vector3, way: Vector3) -> void:
	_set_up(at, way)
	_shade = 0.0
	_scale = _near_far(at, 1.2)
	var nose := at + way * 0.08
	_still(nose, Vector3.ZERO, 0.045, 0.0, 0.0, 0.34, 0.24, Color(1.0, 0.8, 0.45, 1.0), T.FLASH + _rng.randi() % 4, 0.0, 1.0)
	_still(nose, Vector3.ZERO, 0.06, 0.0, 0.0, 0.62, 0.4, Color(1.0, 0.55, 0.2, 0.55), T.GLOW, 0.0, 0.5)
	if _rng.randf() < 0.3:
		_anim(nose, way * 0.8 + Vector3.UP * 0.25, _rng.randf_range(0.5, 0.9), -0.2, 3.0, 0.08, 0.42,
				Color(0.45, 0.43, 0.4, 0.22), T.PUFF_A, _rng.randf_range(-0.8, 0.8))


## Single drops, drawn as short streaks, thrown up and on.
func _drops(at: Vector3, way: Vector3, many: int, force: float) -> void:
	for i in many:
		var fly := way * _rng.randf_range(0.6, 3.0) + Vector3.UP * _rng.randf_range(0.2, 2.4) + _jitter(1.3)
		var width := _rng.randf_range(0.014, 0.028)
		_sprite(at, fly * force, _rng.randf_range(0.28, 0.55), 9.8, 0.6, width, width * 0.8, BLOOD,
				T.STREAK + 256, 0.0, 0.0, _shade, 0.02)


## A sideways way, to one hand or the other.
func _side_of(way: Vector3) -> Vector3:
	var side := way.cross(Vector3.UP)
	if side.length_squared() < 0.01:
		side = Vector3.RIGHT
	return side.normalized() * (_rng.randf_range(0.4, 1.0) * (1.0 if _rng.randf() < 0.5 else -1.0))


## Light and crowding for an effect that no bullet set up.
func _set_up(at: Vector3, normal: Vector3) -> void:
	_share = 1.0
	_shade = _shadow_at(at + normal * 0.4, normal)


## Like _far_scale, but for people, who must read further off.
func _near_far(at: Vector3, most: float) -> float:
	var camera: Camera3D = _fx.get_viewport().get_camera_3d()
	if camera == null:
		return 1.0
	var looks := camera.global_position.distance_to(at) * tan(deg_to_rad(camera.fov) * 0.5) / 0.47
	return 1.0 + clampf((looks - 8.0) / 30.0, 0.0, most)


# ---------------------------------------------------------------- marks

func _mark(at: Vector3, normal: Vector3, tile: int, size: float, collider: Object) -> void:
	# Painted and dented things keep their lit side up.
	var across := normal.cross(Vector3.DOWN if absf(normal.y) < 0.9 else Vector3.RIGHT).normalized()
	_fx.marks.add(at, normal, across.rotated(normal, _rng.randf() * TAU), size, tile, collider)


## Splinters follow the grain, which runs up a wall, give or take a little.
func _wood_mark(at: Vector3, normal: Vector3, collider: Object) -> void:
	var across := Vector3.UP.cross(normal) if absf(normal.y) < 0.9 else Vector3.RIGHT
	var lean := _rng.randf_range(-0.15, 0.15) + (PI if _rng.randf() < 0.5 else 0.0)
	_fx.marks.add(at, normal, across.normalized().rotated(normal, lean), _rng.randf_range(0.23, 0.3),
			T.HOLE_WOOD + _rng.randi() % 4, collider)


func _scorch(at: Vector3, radius: float) -> void:
	var world: World3D = _fx.get_viewport().find_world_3d()
	if world == null:
		return
	_ray.from = at + Vector3.UP * 0.4
	_ray.to = at + Vector3.DOWN * radius * 0.5
	var found := world.direct_space_state.intersect_ray(_ray)
	if found.is_empty():
		return
	var across := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU)
	_fx.marks.add_scorch(found.position, found.normal, across, radius * 0.8, T.SCORCH + _rng.randi() % 4, found.collider)


# ---------------------------------------------------------------- pieces

## One sprite. cell is the picture code the shader reads; w is glow (above 0) or shade.
func _sprite(at: Vector3, velocity: Vector3, life: float, gravity: float, drag: float, size_from: float,
		size_to: float, colour: Color, cell: int, spin: float, delay: float, w: float, mode: float) -> void:
	if _share > 0.0:
		_fx.puffs.emit(_fx.now + delay, at, velocity, life, gravity, drag, size_from * _scale, size_to * _scale,
				colour, Color(cell, spin, mode, w))


## Smoke or dust that develops through its 16 pictures.
func _anim(at: Vector3, velocity: Vector3, life: float, gravity: float, drag: float, size_from: float,
		size_to: float, colour: Color, row: int, spin: float = 0.0, delay: float = 0.0) -> void:
	_sprite(at, velocity, life, gravity, drag, size_from, size_to, colour, row + 16 * 256, spin, delay, _shade, 0.0)


## A spurt standing on the surface, pointing along way.
func _burst(at: Vector3, way: Vector3, life: float, size_from: float, size_to: float, colour: Color, row: int) -> void:
	_sprite(at, way.normalized(), life, 0.0, 0.0, size_from, size_to, colour, row + 16 * 256, 0.0, 0.0, _shade, -1.0)


func _still(at: Vector3, velocity: Vector3, life: float, gravity: float, drag: float, size_from: float,
		size_to: float, colour: Color, cell: int, spin: float = 0.0, glow: float = 0.0, turning: float = 0.0) -> void:
	_sprite(at, velocity, life, gravity, drag, size_from, size_to, colour, cell + 256, spin + turning, 0.0,
			glow if glow > 0.0 else _shade, 0.0)


func _fire(at: Vector3, velocity: Vector3, life: float, size_from: float, size_to: float, smoke_colour: Color,
		delay: float) -> void:
	_sprite(at, velocity, life, -0.6, 1.8, size_from, size_to, smoke_colour, 65536 + 48 * 256, 0.0, delay, _shade, 0.0)


## The bright knot of the first frame.
func _flash(at: Vector3, size: float) -> void:
	_still(at, Vector3.ZERO, 0.05, 0.0, 0.0, size, size * 0.8, Color(1.0, 0.78, 0.42, 1.0), T.FLASH + _rng.randi() % 4, 0.0, 0.8)


func _spark(at: Vector3, velocity: Vector3, life: float, width: float) -> void:
	if _detailed():
		# Simulated ones live longer: long enough to fall, bounce and cool.
		if _share > 0.0:
			var long_ := _rng.randf()
			_bits.emit(Bits.Kind.SPARK, at, velocity * lerpf(0.6, 1.15, long_), life * (0.5 + 2.6 * long_ * long_ * long_),
					width * _rng.randf_range(0.45, 1.05) * _scale)
		return
	_sprite(at, velocity, life, 9.8, 1.6, width * 1.6, width, Color(1.0, _rng.randf_range(0.62, 0.86), 0.28, 1.0),
			T.STREAK + 256, 0.0, 0.0, 0.9, 0.028)


func _chip(at: Vector3, velocity: Vector3, life: float, size: float, colour: Color, length: float) -> void:
	_fx.chips.emit(_fx.now, at, velocity, life, 9.8, 0.8, size * _scale, size * _scale, colour,
			Color(length, _rng.randf_range(-22.0, 22.0), 0.0, _drop))


## Where something thrown will be after t seconds, the same sum as the shader's.
func _flight(at: Vector3, velocity: Vector3, gravity: float, drag: float, t: float) -> Vector3:
	var settle := Vector3(0.0, -gravity / drag, 0.0)
	return at + settle * t + (velocity - settle) * (1.0 - exp(-drag * t)) / drag


## -0.75 where something stands between the point and the sun, else 0.
func _shadow_at(at: Vector3, normal: Vector3) -> float:
	var to_sun: Vector3 = _fx.to_sun
	if normal.dot(to_sun) < -0.05:
		return -0.75
	var world: World3D = _fx.get_viewport().find_world_3d()
	if world == null:
		return 0.0
	_ray.from = at
	_ray.to = at + to_sun * 40.0
	return 0.0 if world.direct_space_state.intersect_ray(_ray).is_empty() else -0.75


## How many of n pieces to throw just now.
func _some(n: int) -> int:
	return ceili(n * _share)


func _far_scale(camera: Camera3D, at: Vector3) -> float:
	if camera == null:
		return 1.0
	# Narrow views (aiming) magnify, so judge by how big things look.
	var looks := camera.global_position.distance_to(at) * tan(deg_to_rad(camera.fov) * 0.5) / 0.47
	return 1.0 + clampf((looks - 8.0) / 45.0, 0.0, 0.9)


func _jitter(amount: float) -> Vector3:
	return Vector3(_rng.randf_range(-amount, amount), _rng.randf_range(-amount, amount), _rng.randf_range(-amount, amount))


## A random direction in the upper half.
func _dome() -> Vector3:
	var angle := _rng.randf() * TAU
	var height := _rng.randf_range(0.05, 1.0)
	var flat := sqrt(1.0 - height * height)
	return Vector3(cos(angle) * flat, height, sin(angle) * flat)
