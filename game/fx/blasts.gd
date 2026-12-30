extends RefCounted
## Explosions and the back blast of a launcher: what goes off, in what order, and what is left.
## A blast is laid down in layers by the clock: the white first frame, the fireball, thousands of
## specks, stones on real arcs, a ring of dust, the smoke column and the burnt ground that smokes.

const T := preload("res://fx/textures.gd")
const Bits := preload("res://fx/weather/bits.gd")

## What each kind is made of. ball/smoke/earth sizes are shares of the radius; balls is how many
## fireballs, heat how hot (0 to 2), burn how long the fire lives in seconds.
const KINDS := {
	&"frag": {"flash": 0.75, "balls": 3, "ball": 0.44, "heat": 0.9, "burn": 0.42, "column": 10, "tone": Color(0.2, 0.17, 0.135),
			"dust": 26, "earth": 12, "specks": 5, "sparks": 60, "stones": 44, "scorch": 0.75},
	&"m40": {"flash": 0.65, "balls": 2, "ball": 0.4, "heat": 1.05, "burn": 0.5, "column": 9, "tone": Color(0.19, 0.16, 0.13),
			"dust": 24, "earth": 10, "specks": 5, "sparks": 60, "stones": 34, "scorch": 0.65},
	&"sharp": {"flash": 0.95, "balls": 2, "ball": 0.42, "heat": 1.15, "burn": 0.3, "column": 9, "tone": Color(0.3, 0.3, 0.3),
			"dust": 16, "earth": 5, "specks": 7, "sparks": 80, "stones": 30, "scorch": 0.6},
	&"rocket": {"flash": 0.85, "balls": 6, "ball": 0.6, "heat": 1.02, "burn": 0.75, "column": 9, "tone": Color(0.07, 0.06, 0.055),
			"dust": 22, "earth": 7, "specks": 6, "sparks": 70, "stones": 30, "scorch": 0.8},
	&"bottle": {"flash": 0.4, "balls": 5, "ball": 0.85, "heat": 0.82, "burn": 1.0, "column": 10, "tone": Color(0.04, 0.035, 0.032),
			"dust": 8, "earth": 0, "specks": 3, "sparks": 40, "stones": 8, "scorch": 0.9},
	&"strike": {"flash": 0.8, "balls": 7, "ball": 0.95, "heat": 1.0, "burn": 1.3, "column": 22, "tone": Color(0.11, 0.095, 0.08),
			"dust": 36, "earth": 16, "specks": 9, "sparks": 110, "stones": 60, "scorch": 0.6},
	# A mortar or artillery shell: earth, nearly black, straight up and ten metres high; no fire.
	&"shell": {"flash": 0.45, "balls": 0, "ball": 0.0, "heat": 0.0, "burn": 0.0, "column": 4, "tone": Color(0.2, 0.158, 0.115),
			"dust": 30, "earth": 12, "specks": 3, "sparks": 30, "stones": 70, "scorch": 0.6},
	# A helicopter or a plane coming to grief: petrol and black smoke, larger than any drum.
	&"crash": {"flash": 0.6, "balls": 5, "ball": 0.8, "heat": 0.86, "burn": 1.4, "column": 16, "tone": Color(0.035, 0.03, 0.028),
			"dust": 24, "earth": 10, "specks": 6, "sparks": 130, "stones": 50, "scorch": 0.85},
	&"burst": {"flash": 2.4, "balls": 0, "ball": 0.0, "heat": 0.0, "burn": 0.0, "column": 3, "tone": Color(0.62, 0.62, 0.62),
			"dust": 0, "earth": 0, "specks": 2, "sparks": 24, "stones": 0, "scorch": 0.0},
}
## Weapons and gadgets by name; anything else goes off as a hand grenade.
const OF_ID := {&"sticky": &"sharp", &"charge": &"sharp", &"tripwire": &"sharp", &"crossbow": &"sharp",
		&"rpg7": &"rocket", &"strela3": &"rocket", &"panzerschreck": &"rocket", &"m72law": &"rocket",
		&"thumper": &"m40", &"chinalake": &"m40", &"bottle": &"bottle", &"drum": &"bottle", &"gas_bottle": &"sharp", &"napalm": &"bottle",
		&"mortar": &"shell", &"shell": &"shell", &"crash": &"crash", &"bomb": &"strike", &"strike": &"strike",
		&"flash": &"burst", &"stun": &"burst", &"scuttler": &"rocket"}

var _fx: Node
## Sparks and embers that are really simulated (the "weather_detail" switch).
var _bits := Bits.new()
var _rng := RandomNumberGenerator.new()
var _ray := PhysicsRayQueryParameters3D.new()
## 0 in full sun, down to -0.9 in shadow.
var _shade: float = 0.0
## Height of the floor under what is going off.
var _floor: float = 0.0
## Height of a roof over it, or INF under the open sky.
var _roof: float = INF
## When the last explosions went off, and how much of each large cloud the one going off now gets:
## several at once lie over each other, so each is drawn with fewer, a little larger ones.
var _recent: Array[float] = []
var _share := 1.0
## The large sheets still in the air that fill much of the view: [when each goes, how many views it
## covers]. Past MOST_LAYERS of them a further explosion adds no more smoke (fire always is added):
## see-through sheets over see-through sheets are what makes smoke slow, and by then one more cannot
## be told apart. One explosion alone is always whole.
var _layers: Array[Vector2] = []

## How long an explosion counts as still burning.
const AT_ONCE := 2.5
const MOST_LAYERS := 10.0


func _init(fx: Node) -> void:
	_fx = fx
	_rng.seed = 4321
	_ray.collision_mask = 1
	_bits.name = "BlastBits"
	fx.add_child(_bits)


## The blast out of the back of a launcher.
func backblast(at: Vector3, direction: Vector3) -> void:
	_shade = _shadow_at(at, Vector3.UP)
	_floor = _ground(at, 2.5)
	_still(at + direction * 0.2, Vector3.ZERO, 0.05, 0.0, 0.0, 0.9, 0.7, Color(1.0, 0.82, 0.5), T.FLASH + _rng.randi() % 4, 0.0, 0.8)
	_sim(T.FIREBALL, at + direction * 0.6, direction * 7.0, 0.3, 0.0, 6.0, 0.7, 1.4, Color(0.3, 0.28, 0.26, 0.9), 0.2, 1.0)
	for i in 9:
		var reach := _rng.randf_range(3.0, 16.0)
		_sim(T.SMOKEBURST, at + direction * 0.4, direction * reach + _jitter(0.8), _rng.randf_range(0.7, 1.9), -0.2, 4.0,
				0.35, _rng.randf_range(1.1, 2.1), Color(0.55, 0.52, 0.47, 0.6), 0.0, 0.0, i * 0.008)
	for i in 14:
		_spark(at, (direction + _jitter(0.35)) * _rng.randf_range(6.0, 16.0), _rng.randf_range(0.1, 0.35), 0.016)


func explosion(at: Vector3, radius: float, kind: StringName) -> void:
	var what: Dictionary = KINDS[OF_ID.get(kind, &"frag")]
	_shade = _shadow_at(at + Vector3.UP * 0.5, Vector3.UP)
	_floor = _ground(at, radius * 0.6)
	_roof = _above(at, radius * 0.9)
	if what.dust > 0 and _fx.get_tree().get_first_node_in_group(&"snow_ground"):
		# On a map that lies under snow what is thrown up is white; the hole it leaves stays black.
		what = what.duplicate()
		what.tone = (what.tone as Color).lerp(Color(0.78, 0.8, 0.84), 0.82)
	var now: float = _fx.now
	_recent = _recent.filter(func(when: float) -> bool: return now - when < AT_ONCE)
	_share = [1.0, 0.75, 0.5][mini(_recent.size(), 2)]
	_recent.append(now)
	var low := at.y - _floor < radius * 0.35
	var centre := _clear_of_walls(at, radius * 0.3)
	_flash(centre, radius * what.flash)
	if what.dust > 0 and low:
		_dust_ring(at, radius, what.dust)
	_column(centre, radius, what)
	_earth(at, radius, what.earth if low else 0, what.tone)
	if what == KINDS[&"shell"] and low:
		_column_of_earth(at, radius, what.tone)
	if what == KINDS[&"bottle"] or what == KINDS[&"crash"]:
		_petrol(centre, radius, what)
	else:
		_fireballs(centre, radius, what)
	_specks(centre, radius, what.specks)
	_debris(centre, radius, what)
	if what.dust > 0:
		_linger(centre, radius, what.tone)
	if _roof < INF and what.dust > 0:
		_shaken_down(centre, radius)
	if what.scorch > 0.0:
		_scorch(at, radius * what.scorch)
		_scorch_walls(at, radius * what.scorch)


## Take away what is still flying.
func clear() -> void:
	_bits.clear()
	_recent.clear()
	_layers.clear()


## The first picture: white, torn at the edges, black grit in front, and the glow the eye sees.
func _flash(at: Vector3, size: float) -> void:
	var camera: Camera3D = _fx.get_viewport().get_camera_3d()
	if camera != null:
		# Never a white screen, however near.
		size = minf(size, camera.global_position.distance_to(at) * 0.45)
	var up := at + Vector3.UP * size * 0.2
	_still(up, Vector3.ZERO, 0.2, 0.0, 0.0, size * 1.3, size * 1.9, Color(1.0, 0.7, 0.36, 0.5), T.GLOW, 0.0, 0.5)
	for i in 3:
		_still(up + _jitter(size * 0.1), Vector3.ZERO, 0.055 + i * 0.012, 0.0, 0.0, size * (0.8 - i * 0.12), size * (1.05 - i * 0.12),
				Color(1.0, 0.95, 0.84, 1.0), T.FLASH + _rng.randi() % 4, 0.0, 1.8)
	_still(up, Vector3.ZERO, 0.11, 0.0, 0.0, size * 0.25, size * 0.75, Color(0.03, 0.025, 0.02, 0.75), T.SPECKS + _rng.randi() % 4)


## The burning gas: one ball in the middle, smaller ones thrown round it, each a little later, so
## that it has folds and lumps and no round edge. It stands on the floor, which takes its belly.
func _fireballs(at: Vector3, radius: float, what: Dictionary) -> void:
	for i in _thinned(what.balls):
		var size: float = radius * what.ball * (1.0 if i == 0 else _rng.randf_range(0.4, 0.8)) * _swell()
		var out := Vector3.ZERO if i == 0 else _dome()
		var at_ := at + out * size * 0.5 + Vector3.UP * size * 0.2
		var burn: float = what.burn * _rng.randf_range(0.85, 1.15)
		_sim(T.FIREBALL, at_, out * size * 1.1 + Vector3.UP * size * 0.45, burn * 2.0 + _rng.randf_range(0.2, 0.5), -0.3, 2.2,
				size * 0.95, size * 1.3, _soot(what), burn, what.heat, 0.0 if i == 0 else 0.02 * i)


## What the fireball turns to: black after petrol and rockets, dark grey after explosive.
func _soot(what: Dictionary) -> Color:
	return Color(0.5, 0.44, 0.38) if what.burn >= 0.7 else Color(0.9, 0.83, 0.74)


## Burning petrol: one rolling mass that lifts off the ground on a stem of fire, lumps breaking out
## of it, and a splash of flame running out low. All grown into one another, never balls apart.
func _petrol(at: Vector3, radius: float, what: Dictionary) -> void:
	var size: float = radius * what.ball
	var burn: float = what.burn
	_sim(T.FIREBALL, at + Vector3.UP * size * 0.2, Vector3.UP * size * 0.9, burn * 2.4, -0.4, 2.0,
			size * 0.75, size * 1.25, Color(0.5, 0.44, 0.38, 1.0), burn, what.heat)
	for i in 7:
		var out := _dome()
		var own := size * _rng.randf_range(0.36, 0.62)
		_sim(T.FIREBALL, at + out * size * 0.22 + Vector3.UP * size * 0.25, out * size * 0.55 + Vector3.UP * size * _rng.randf_range(0.5, 1.1),
				burn * 2.0, -0.4, 2.1, own * 0.7, own * 1.35, Color(0.5, 0.44, 0.38, 1.0),
				burn * _rng.randf_range(0.6, 1.1), what.heat * _rng.randf_range(0.85, 1.05), 0.02 + i * 0.02)
	for i in 4:
		var own := size * _rng.randf_range(0.24, 0.34)
		_sim(T.FIREBALL, at + _jitter(own * 0.3) + Vector3.UP * size * i * 0.07, Vector3.UP * size * 0.25, burn * 1.6, 0.0, 2.0,
				own, own * 1.5, Color(0.5, 0.44, 0.38, 1.0), burn * 0.6, what.heat * 0.9)
	for i in 10:
		var angle := TAU * (i + _rng.randf()) / 10.0
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var own := radius * _rng.randf_range(0.14, 0.24)
		_sim(T.FIREBALL, at + out * 0.3, out * radius * _rng.randf_range(1.2, 2.6) + Vector3.UP * 0.4, _rng.randf_range(0.45, 0.7), 0.6, 3.2,
				own * 0.6, own * 1.3, Color(0.5, 0.44, 0.38, 0.95), _rng.randf_range(0.3, 0.55), what.heat * 0.85, _rng.randf_range(0.0, 0.05))


## Dark smoke and dust that keeps the shape of the burst, rises and leans off with the wind.
func _column(at: Vector3, radius: float, what: Dictionary) -> void:
	var tone: Color = what.tone
	var count := _thinned(what.column)
	var big := radius > 10.0
	for i in count:
		var high := float(i) / maxf(count - 1, 1)
		var shade := _rng.randf_range(0.82, 1.2)
		var colour := Color(tone.r * shade, tone.g * shade, tone.b * shade, 0.92 - high * 0.2)
		var size := radius * _rng.randf_range(0.3, 0.46) * (1.0 if radius > 2.0 else 1.6) * _swell()
		var rise := _rng.randf_range(0.3, 1.0) + high * (7.0 if big else 1.8)
		var out := _dome()
		var spread := 0.16
		if _roof < INF:
			# A roof holds it: it rises no farther than that and rolls out under it instead.
			rise = minf(rise, maxf(_roof - at.y - size * 0.7, 0.0) * 0.8)
			spread = 0.34
		_sim(T.SMOKEBURST, at + Vector3(out.x, 0.0, out.z) * size * 0.45 + Vector3.UP * (0.15 + high * radius * 0.14),
				Vector3(out.x, 0.0, out.z) * radius * spread + Vector3.UP * rise, _rng.randf_range(3.6, 6.0) * (1.6 if big else 1.0),
				-0.14, 0.95, size * 0.8, size * (1.6 + high * 0.5), colour,
				0.34 if i < 3 and what.burn > 0.0 else 0.0, what.heat * 0.7, 0.02 + high * (0.5 if big else 0.18))


## A low ring of dust racing out along the ground, stopped and turned by what stands in the way.
func _dust_ring(at: Vector3, radius: float, count: int) -> void:
	var world: World3D = _fx.get_viewport().find_world_3d()
	count = _thinned(count)
	for i in count:
		var angle := TAU * (i + _rng.randf()) / count
		var out := Vector3(cos(angle), 0.0, sin(angle))
		var reach := radius * _rng.randf_range(0.4, 0.95)
		if world != null:
			_ray.from = at + Vector3.UP * 0.3
			_ray.to = _ray.from + out * reach
			var wall := world.direct_space_state.intersect_ray(_ray)
			if not wall.is_empty():
				reach = maxf(_ray.from.distance_to(wall.position) - 0.4, 0.1)
		var size := radius * _rng.randf_range(0.13, 0.24) * _swell()
		var shade := _rng.randf_range(0.8, 1.15)
		# A burn below zero lays the picture low and wide.
		_sim(T.SMOKEBURST, at + out * 0.15 + Vector3.UP * size * 0.1, out * reach * 3.6 + Vector3.UP * 0.15,
				_rng.randf_range(0.9, 2.2), 0.0, 3.6, size * 0.5, size * 1.4,
				Color(0.3 * shade, 0.25 * shade, 0.19 * shade, 0.38), -1.0, 0.0, _rng.randf_range(0.0, 0.04))


## Earth thrown up: spurts that stand on the ground and shoot out of it, and crumbs that fly to
## their tops and fall back. Nothing of it hangs in the air on its own.
func _earth(at: Vector3, radius: float, count: int, tone: Color) -> void:
	var ground := Vector3(at.x, maxf(_floor, at.y - 0.2), at.z)
	for i in _thinned(count):
		var way := (_dome() * 0.55 + Vector3.UP).normalized()
		var top := radius * _rng.randf_range(0.28, 0.75)
		var shade := _rng.randf_range(0.8, 1.15)
		var colour := Color(tone.r * 1.25 * shade, tone.g * 1.15 * shade, tone.b * 1.05 * shade, 0.9)
		var foot := ground + Vector3(way.x, 0.0, way.z) * radius * 0.08
		_fx.puffs.emit(_fx.now + _rng.randf_range(0.0, 0.05), foot, way, _rng.randf_range(0.65, 1.15), 0.0, 0.05,
				top * 0.35, top * 1.1, colour, Color(T.GRIT_BURST + 16 * 256 + 256 * 0, 0.0, -1.0, _shade))
		# The crumbs at its head, as high as it goes.
		var speed := sqrt(2.0 * 9.8 * top) * 1.25
		for k in 4:
			var grey := _rng.randf_range(0.13, 0.3)
			_chip(foot, (way + _jitter(0.14)).normalized() * speed * _rng.randf_range(0.55, 1.05), _rng.randf_range(0.8, 1.5),
					_rng.randf_range(0.018, 0.05), Color(grey, grey * 0.86, grey * 0.66), 1.0)


## The tall narrow column of a shell: at full height in a fifth of a second, black at the core,
## clods torn out of its head, standing a second and a half, then sagging and thinning to grey.
func _column_of_earth(at: Vector3, radius: float, tone: Color) -> void:
	var ground := Vector3(at.x, maxf(_floor, at.y - 0.2), at.z)
	var high := radius * 1.5
	# Spurts standing one within the other make its body.
	for i in 6:
		var way := (Vector3.UP + _jitter(0.14)).normalized()
		var top := high * (1.0 - i * 0.1)
		_fx.puffs.emit(_fx.now + i * 0.012, ground + _jitter(0.4) * Vector3(1.0, 0.0, 1.0), way, _rng.randf_range(1.2, 1.7), 0.0, 0.05,
				top * 0.45, top, Color(tone.r, tone.g, tone.b, 0.95), Color(T.GRIT_BURST + 16 * 256, 0.0, -1.0, _shade))
	# Lumps of dark dust shot up to their heights and braked hard there, then left to sag.
	for i in 16:
		var share := (i + 0.5) / 16.0
		var size := radius * _rng.randf_range(0.34, 0.48) * (0.8 + share * 0.4)
		var grey := _rng.randf_range(0.8, 1.3)
		_sim(T.SMOKEBURST, ground + Vector3.UP * 0.3 + _jitter(0.3), Vector3.UP * high * share * 7.0 + _jitter(0.8), _rng.randf_range(2.6, 3.8),
				0.45, 7.0, size * 0.7, size * 1.5, Color(tone.r * grey, tone.g * grey, tone.b * grey, 0.8), 0.0, 0.0, share * 0.04)
	for i in 40:
		var grey := _rng.randf_range(0.12, 0.3)
		_chip(ground, Vector3(_rng.randf_range(-2.5, 2.5), _rng.randf_range(0.6, 1.15) * sqrt(2.0 * 9.8 * high) * 1.3, _rng.randf_range(-2.5, 2.5)),
				_rng.randf_range(1.5, 3.0), _rng.randf_range(0.03, 0.12), Color(grey, grey * 0.84, grey * 0.62), 1.0)


## A thin haze of dust that hangs in the light for a good while after, drifting.
func _linger(at: Vector3, radius: float, tone: Color) -> void:
	var dust := tone.lerp(Color(0.55, 0.5, 0.42), 0.6)
	for i in _thinned(4):
		var spot := at + Vector3(_rng.randf_range(-0.45, 0.45), _rng.randf_range(0.05, 0.3), _rng.randf_range(-0.45, 0.45)) * radius
		_sim(T.SMOKEBURST, spot, Vector3(_rng.randf_range(-0.2, 0.2), 0.06, _rng.randf_range(-0.2, 0.2)), _rng.randf_range(8.0, 12.0), 0.0, 0.3,
				radius * 0.3, radius * _rng.randf_range(0.6, 0.85), Color(dust.r, dust.g, dust.b, 0.13), 0.0, 0.0, 0.5 + i * 0.15)


## Dust and grit shaken out of the beams overhead, coming down for a second and more.
func _shaken_down(at: Vector3, radius: float) -> void:
	for i in 14:
		var spot := Vector3(at.x + _rng.randf_range(-radius, radius) * 0.7, _roof - 0.12, at.z + _rng.randf_range(-radius, radius) * 0.7)
		var late := _rng.randf_range(0.08, 0.7)
		_sim(T.SMOKEBURST, spot, Vector3.DOWN * 0.7, _rng.randf_range(1.4, 2.4), 0.5, 1.2, 0.12, _rng.randf_range(0.5, 0.9),
				Color(0.4, 0.36, 0.3, 0.4), 0.0, 0.0, late)
		for k in 3:
			var grey := _rng.randf_range(0.16, 0.32)
			_fx.chips.emit(_fx.now + late + k * 0.07, spot + _jitter(0.2), Vector3.DOWN, 1.6, 9.8, 0.8, 0.02, 0.02, Color(grey, grey * 0.9, grey * 0.76),
					Color(1.0, _rng.randf_range(-14.0, 14.0), 0.0, maxf(spot.y - _floor, 0.0)))


## Thousands of glowing specks for a third of a second.
func _specks(at: Vector3, radius: float, count: int) -> void:
	for i in count:
		var up := at + _dome() * radius * 0.1
		_still(up, Vector3.UP * _rng.randf_range(0.0, 1.5), _rng.randf_range(0.14, 0.32), 2.0, 0.5,
				radius * _rng.randf_range(0.06, 0.12), radius * _rng.randf_range(0.3, 0.6),
				Color(1.0, _rng.randf_range(0.5, 0.75), 0.16, 0.9), T.SPECKS + i % 4, _rng.randf_range(-2.0, 2.0), 0.7)


## Sparks that bounce, stones on real arcs, clods that trail dust, embers and ash.
func _debris(at: Vector3, radius: float, what: Dictionary) -> void:
	var up := at + Vector3.UP * 0.2
	var force := clampf(sqrt(radius / 6.0), 0.5, 1.6)
	for i in int(what.sparks):
		_spark(up, (_dome() + Vector3.UP * 0.25) * _rng.randf_range(6.0, 20.0) * force, _rng.randf_range(0.2, 0.75), 0.024)
	for i in int(what.stones):
		var shade := _rng.randf_range(0.14, 0.36)
		var large := _rng.randf()
		_chip(up, (_dome() + Vector3.UP * 0.3) * _rng.randf_range(3.0, 13.0) * force, _rng.randf_range(1.6, 4.0),
				0.02 + large * large * large * 0.075, Color(shade, shade * 0.9, shade * 0.76), _rng.randf_range(0.8, 1.6))
	for i in int(what.stones) / 7:
		# The trail is laid along the path the clod will fly.
		var velocity := (_dome() + Vector3.UP * 0.8) * _rng.randf_range(4.0, 9.0) * force
		_chip(up, velocity, 2.4, 0.11, Color(0.21, 0.17, 0.12), 1.0)
		for step in 5:
			var t := 0.05 + step * 0.09
			_sim(T.SMOKEBURST, _flight(up, velocity, 9.8, 0.8, t), velocity * 0.05, _rng.randf_range(0.6, 1.1), 0.3, 2.0,
					0.14, 0.6 - step * 0.06, Color(0.27, 0.22, 0.16, 0.7), 0.0, 0.0, t)
	if what.sparks > 30:
		_embers(at, radius)


## Embers and ash that the hot air of a blast carries up and round, and a push for whatever
## lies loose nearby.
func _embers(at: Vector3, radius: float) -> void:
	if not _detailed():
		return
	for i in 26:
		var out := _dome()
		_bits.emit(Bits.Kind.EMBER, at + out * radius * 0.12 + Vector3.UP * 0.2, out * _rng.randf_range(1.0, 5.5),
				_rng.randf_range(1.2, 4.0), _rng.randf_range(0.01, 0.022), _rng.randf_range(0.0, 0.25))
	for i in 18:
		var out := _dome()
		_bits.emit(Bits.Kind.ASH, at + out * radius * 0.25 + Vector3.UP * 0.6, out * _rng.randf_range(0.5, 3.0),
				_rng.randf_range(2.5, 6.0), _rng.randf_range(0.012, 0.035), _rng.randf_range(0.1, 0.7))
	_fx.get_tree().call_group(&"blown", &"blast", at, radius)


## Black stars on the walls that stood close.
func _scorch_walls(at: Vector3, size: float) -> void:
	var world: World3D = _fx.get_viewport().find_world_3d()
	if world == null:
		return
	var from := at + Vector3.UP * 0.5
	for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK]:
		_ray.from = from
		_ray.to = from + way * size * 0.7
		var found := world.direct_space_state.intersect_ray(_ray)
		if found.is_empty() or absf(found.normal.y) > 0.5:
			continue
		var near: float = 1.0 - from.distance_to(found.position) / (size * 1.4)
		_fx.marks.add_scorch(found.position, found.normal, (found.normal as Vector3).cross(Vector3.UP).normalized().rotated(found.normal, _rng.randf() * TAU),
				size * near * 1.2, T.SCORCH + _rng.randi() % 4, found.collider)


## Black ground that glows for a second in its cracks and smokes thinly for ten.
func _scorch(at: Vector3, size: float) -> void:
	var world: World3D = _fx.get_viewport().find_world_3d()
	if world == null:
		return
	_ray.from = at + Vector3.UP * 0.4
	_ray.to = at + Vector3.DOWN * size
	var found := world.direct_space_state.intersect_ray(_ray)
	if found.is_empty():
		return
	var across := Vector3.RIGHT.rotated(Vector3.UP, _rng.randf() * TAU)
	_fx.marks.add_scorch(found.position, found.normal, across, size, T.SCORCH + _rng.randi() % 4, found.collider)
	var ground: Vector3 = found.position
	_still(ground + Vector3.UP * 0.04, Vector3.ZERO, 1.3, 0.0, 0.0, size * 0.5, size * 0.35,
			Color(1.0, 0.3, 0.04, 0.55), T.GLOW, 0.0, 0.25, -2.0)
	for i in 7:
		var spot := ground + _jitter(size * 0.3)
		spot.y = ground.y + 0.02
		_still(spot, Vector3.ZERO, _rng.randf_range(0.8, 2.2), 0.0, 0.0, 0.09, 0.05, Color(1.0, 0.42, 0.06, 1.0), T.GLOW, 0.0, 0.8)
	for i in 3:
		var spot := ground + _jitter(size * 0.25)
		spot.y = ground.y
		_fx.puffs.emit(_fx.now + 0.7 + i * 0.3, spot, Vector3.ZERO, _rng.randf_range(7.0, 10.0), 0.0, 0.05,
				size * 0.12, size * 0.26, Color(0.3, 0.29, 0.28, 0.24),
				Color(-1.0 - T.SIM_COLUMN - T.COLUMN_SMOKE, 16.0, ground.y - 0.1, _level() * 4.0))


## One frame of a simulated sheet. burn is the life of its fire (0: smoke only); heat 0 to 3.9.
func _sim(first: int, at: Vector3, velocity: Vector3, life: float, gravity: float, drag: float, size_from: float,
		size_to: float, colour: Color, burn: float = 0.0, heat: float = 0.0, delay: float = 0.0) -> void:
	if not _room_for(at, size_to, _fx.now + delay + life * 0.6, burn > 0.0):
		return
	_fx.puffs.emit(_fx.now + delay, at, velocity, life, gravity, drag, size_from, size_to, colour,
			Color(-1.0 - first, burn, _floor, _level() * 4.0 + clampf(heat, 0.0, 3.9)))


## Whether one more large sheet may be laid over the view (see MOST_LAYERS); fire always may.
func _room_for(at: Vector3, size: float, until: float, fire: bool) -> bool:
	var camera: Camera3D = _fx.get_viewport().get_camera_3d()
	if camera == null:
		return true
	# The share of the view's height it takes, and so roughly the share of the view it covers.
	var tall := size / maxf(camera.global_position.distance_to(at), 1.0)
	var covers := minf(tall * tall, 1.0)
	if covers < 0.04:
		return true
	var now: float = _fx.now
	var total := 0.0
	_layers = _layers.filter(func(one: Vector2) -> bool: return one.x > now)
	for one in _layers:
		total += one.y
	if total > MOST_LAYERS and not fire and _recent.size() > 1:
		return false
	_layers.append(Vector2(until, covers))
	return true


## How many of a large cloud this explosion gets, never none where there were some.
func _thinned(count: int) -> int:
	return maxi(roundi(count * _share), mini(count, 1))


## And how much larger each is, so that fewer still fill the same room.
func _swell() -> float:
	return 1.0 + (1.0 - _share) * 0.3


## One picture of the noise sheet. glow above 0 gives off light; flat is -2 to lie along the ground.
func _still(at: Vector3, velocity: Vector3, life: float, gravity: float, drag: float, size_from: float,
		size_to: float, colour: Color, cell: int, spin: float = 0.0, glow: float = 0.0, flat: float = 0.0) -> void:
	_fx.puffs.emit(_fx.now, at, velocity, life, gravity, drag, size_from, size_to, colour,
			Color(cell + 256, spin, flat, glow if glow > 0.0 else _shade))


## How deep in shade, 0 to 9, as the sheets take it.
func _level() -> float:
	return roundf(-_shade * 9.0)


func _spark(at: Vector3, velocity: Vector3, life: float, width: float) -> void:
	if _detailed():
		# Simulated ones live longer: long enough to fall, bounce and cool.
		var long_ := _rng.randf()
		_bits.emit(Bits.Kind.SPARK, at, velocity * lerpf(0.6, 1.15, long_), life * (0.5 + 2.6 * long_ * long_ * long_),
				width * _rng.randf_range(0.45, 1.05))
		return
	_fx.puffs.emit(_fx.now, at, velocity, life, 9.8, 1.6, width * 1.6, width,
			Color(1.0, _rng.randf_range(0.62, 0.86), 0.28, 1.0), Color(T.STREAK + 256, 0.0, 0.028, 0.9))


func _chip(at: Vector3, velocity: Vector3, life: float, size: float, colour: Color, length: float) -> void:
	_fx.chips.emit(_fx.now, at, velocity, life, 9.8, 0.8, size, size, colour,
			Color(length, _rng.randf_range(-22.0, 22.0), 0.0, maxf(at.y - _floor - size * 0.2, 0.0)))


func _detailed() -> bool:
	return Settings.values.get(&"weather_detail", true)


## A roof over a point within reach, or INF.
func _above(at: Vector3, reach: float) -> float:
	var world: World3D = _fx.get_viewport().find_world_3d()
	if world == null:
		return INF
	_ray.from = at + Vector3.UP * 0.3
	_ray.to = at + Vector3.UP * reach
	var found := world.direct_space_state.intersect_ray(_ray)
	return INF if found.is_empty() else (found.position as Vector3).y


## The floor under a point, or far below when there is none within reach.
func _ground(at: Vector3, reach: float) -> float:
	var world: World3D = _fx.get_viewport().find_world_3d()
	if world != null:
		_ray.from = at + Vector3.UP * 0.3
		_ray.to = at + Vector3.DOWN * reach
		var found := world.direct_space_state.intersect_ray(_ray)
		if not found.is_empty():
			return (found.position as Vector3).y
	return at.y - 100.0


## Push the middle of the burst away from walls and ceilings, so that it spreads along them.
func _clear_of_walls(at: Vector3, room: float) -> Vector3:
	var world: World3D = _fx.get_viewport().find_world_3d()
	if world == null:
		return at
	var out := at
	for way: Vector3 in [Vector3.RIGHT, Vector3.LEFT, Vector3.FORWARD, Vector3.BACK, Vector3.UP]:
		_ray.from = at + Vector3.UP * 0.1
		_ray.to = _ray.from + way * room
		var found := world.direct_space_state.intersect_ray(_ray)
		if not found.is_empty():
			out -= way * (room - _ray.from.distance_to(found.position)) * 0.7
	return out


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


func _jitter(amount: float) -> Vector3:
	return Vector3(_rng.randf_range(-amount, amount), _rng.randf_range(-amount, amount), _rng.randf_range(-amount, amount))


## Where something thrown will be after t seconds, the same sum as the shader's.
func _flight(at: Vector3, velocity: Vector3, gravity: float, drag: float, t: float) -> Vector3:
	var settle := Vector3(0.0, -gravity / drag, 0.0)
	return at + settle * t + (velocity - settle) * (1.0 - exp(-drag * t)) / drag


## A random direction in the upper half.
func _dome() -> Vector3:
	var angle := _rng.randf() * TAU
	var height := _rng.randf_range(0.05, 1.0)
	var flat := sqrt(1.0 - height * height)
	return Vector3(cos(angle) * flat, height, sin(angle) * flat)
