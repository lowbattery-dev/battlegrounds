class_name Lens
extends Node
## What a wide cinema lens does to bright lights, and the sun's beams. Each frame it finds
## where the sun, the registered lamps and fresh flashes are on the screen and whether they
## can be seen. The beams it hands to the grade pass (core/grade.gdshader); streaks and ghosts
## it draws itself, each on its own small rectangle over the picture.
## From anywhere:
##   Lens.register_lamp(light_node, colour, strength)   a lamp that streaks when looked at
##   Lens.flash(position, strength)                     a blast: a short streak
##   Lens.film(true)                                    black bars for replays and story scenes

## Lamps and flashes that can streak at once.
const SLOTS := 4
const FLASH_SECONDS := 0.16
const BAR_SECONDS := 0.55
const GLINT := preload("res://sky/lens_glint.gdshader")
## Where to look for the sun, off its middle (across, up), in sun-distance units.
const SUN_RAYS: Array[Vector2] = [Vector2(0, 0), Vector2(0.005, 0), Vector2(-0.005, 0), Vector2(0.012, 0),
		Vector2(-0.012, 0), Vector2(0.022, 0), Vector2(-0.022, 0), Vector2(0, 0.012), Vector2(0, -0.012)]
## The sun's ghosts, on the line from it through the middle: how far along, size (a share of
## the screen's height), colour.
const GHOSTS := [[1.45, 0.05, Color(0.22, 0.6, 0.5)], [1.75, 0.095, Color(0.18, 0.25, 0.6)], [0.62, 0.024, Color(0.55, 0.36, 0.8)]]

## Set by Grade when the player appears.
var player: Player

var _material: ShaderMaterial
var _time := 0.0
var _film := 0.0
var _sun_shown := 0.0
var _open := 0.0
var _atmosphere: MapAtmosphere
## Lens strengths for a map that keeps a photograph for its sky.
var _plain := SkyWeather.new()
var _streaks: Array[ColorRect] = []
var _ghosts: Array[ColorRect] = []
## Frames left of drawing every piece unseen, so the graphics driver prepares them while the
## loading screen is up and not at the first shot.
var _warm := 4

static var _film_wanted := false
static var _lamps: Array[Dictionary] = []
static var _flashes: Array[Dictionary] = []


static func film(on: bool) -> void:
	_film_wanted = on


## The lamp is forgotten by itself when its node goes.
static func register_lamp(lamp: Node3D, colour: Color = Color(1.0, 0.86, 0.6), strength: float = 1.0) -> void:
	_lamps.append({&"node": lamp, &"colour": colour, &"strength": strength, &"seen": 0.0})


static func flash(at: Vector3, strength: float = 1.0, colour: Color = Color(1.0, 0.66, 0.34)) -> void:
	if _flashes.size() < 12:
		_flashes.append({&"at": at, &"strength": strength, &"colour": colour, &"age": 0.0, &"own": false})


func _init(material: ShaderMaterial) -> void:
	_material = material


func _ready() -> void:
	Events.shot_fired.connect(_on_shot)
	for i in SLOTS + 1:
		_streaks.append(_glint(false))
	for one: Array in GHOSTS:
		var rect := _glint(true)
		var colour: Color = one[2]
		(rect.material as ShaderMaterial).set_shader_parameter(&"tint", Vector3(colour.r, colour.g, colour.b))
		_ghosts.append(rect)


func _glint(ghost: bool) -> ColorRect:
	var rect := ColorRect.new()
	var material := ShaderMaterial.new()
	material.shader = GLINT
	material.set_shader_parameter(&"ghost", ghost)
	rect.material = material
	rect.mouse_filter = Control.MOUSE_FILTER_IGNORE
	rect.visible = false
	add_child(rect)
	return rect


## Put a streak where a light is (at is in screen shares), or hide it.
func _streak(rect: ColorRect, at: Vector2, strength: float, reach: float, tint: Color) -> void:
	rect.visible = strength > 0.004
	if not rect.visible:
		return
	var screen := get_viewport().get_visible_rect().size
	rect.size = Vector2(minf(reach * 7.0 * screen.y, screen.x * 2.0), 0.16 * screen.y)
	rect.position = at * screen - rect.size * 0.5
	var material := rect.material as ShaderMaterial
	material.set_shader_parameter(&"size", rect.size / screen.y)
	material.set_shader_parameter(&"strength", strength)
	material.set_shader_parameter(&"reach", reach)
	material.set_shader_parameter(&"tint", Vector3(tint.r, tint.g, tint.b))


func _exit_tree() -> void:
	_film_wanted = false
	_flashes.clear()


func _on_shot(shooter: Node, origin: Vector3, _loudness: float) -> void:
	if not Settings.values.get(&"lens", true):
		return
	if shooter == player and player != null:
		# Our own: a small one that stays at the muzzle. Aiming, almost none.
		if _flashes.size() < 12:
			_flashes.append({&"at": Vector3.ZERO, &"strength": 0.3 * (1.0 - 0.75 * player.aim),
					&"colour": Color(1.0, 0.66, 0.34), &"age": 0.08, &"own": true})
	else:
		flash(origin, 0.55)


func _process(delta: float) -> void:
	_time += delta
	var bars := 1.0 if _film_wanted else 0.0
	_film = move_toward(_film, bars, delta / BAR_SECONDS)
	_material.set_shader_parameter(&"film", smoothstep(0.0, 1.0, _film))
	var lens_on: bool = Settings.values.get(&"lens", true)
	var rays_on: bool = Settings.values.get(&"sun_beams", true)
	_material.set_shader_parameter(&"lens", 1.0 if lens_on else 0.0)
	var camera := get_viewport().get_camera_3d()
	if camera == null or _streaks.is_empty() or DisplayServer.get_name() == "headless":
		return
	if not is_instance_valid(_atmosphere):
		_atmosphere = get_tree().get_first_node_in_group(&"atmosphere") as MapAtmosphere
	_sun(camera, delta, lens_on, rays_on)
	_lights(camera, delta, lens_on)
	if _warm > 0:
		_warm -= 1
		var every: Array[ColorRect] = _streaks + _ghosts
		for rect in every:
			rect.visible = true
			rect.position = Vector2.ZERO
			rect.size = Vector2(8.0, 8.0)
			(rect.material as ShaderMaterial).set_shader_parameter(&"strength", 0.0)


## A point of the world in screen shares (0 to 1), or far off if it is behind.
func _on_screen(camera: Camera3D, at: Vector3) -> Vector2:
	if camera.is_position_behind(at):
		return Vector2(-10.0, -10.0)
	return camera.unproject_position(at) / get_viewport().get_visible_rect().size


## How far outside the screen a point is, in screen shares.
func _outside(at: Vector2) -> float:
	return maxf(maxf(-at.x, at.x - 1.0), maxf(-at.y, at.y - 1.0))


func _clear_to(camera: Camera3D, to: Vector3) -> bool:
	var query := PhysicsRayQueryParameters3D.create(camera.global_position, to, 1)
	if player != null:
		query.exclude = [player.get_rid()]
	return camera.get_world_3d().direct_space_state.intersect_ray(query).is_empty()


## Rays to the sun's middle and round it, so that it goes behind an edge little by little. Most
## lie in a row across, since what stands thin in front of it is mostly upright: posts, masts.
func _sun_open(camera: Camera3D, way: Vector3) -> float:
	var right := way.cross(Vector3.UP).normalized()
	var up := right.cross(way).normalized()
	var open := 0.0
	for off: Vector2 in SUN_RAYS:
		if _clear_to(camera, camera.global_position + (way + right * off.x + up * off.y) * 250.0):
			open += 1.0
	return open / SUN_RAYS.size()


func _sun(camera: Camera3D, delta: float, lens_on: bool, rays_on: bool) -> void:
	var strength := 0.0
	var at := Vector2.ZERO
	var reach := 0.34 * (1.0 + _film * 0.3)
	var rays := Vector3.ZERO
	if _atmosphere != null and (lens_on or rays_on):
		var way := _atmosphere.sun_way()
		at = _on_screen(camera, camera.global_position + way * 500.0)
		var outside := _outside(at)
		if outside < 0.45:
			_open = lerpf(_open, _sun_open(camera, way), 1.0 - exp(-delta * 8.0))
			var through := _atmosphere.sun_through(camera.global_position)
			_sun_shown = lerpf(_sun_shown, _open * through * through, 1.0 - exp(-delta * 9.0))
			var weather := _atmosphere.weather if _atmosphere.weather != null else _plain
			if lens_on and outside < 0.02:
				var near_edge := 1.0 - smoothstep(-0.04, 0.02, outside)
				# The gun in hand can cover the sun too; no ray finds that.
				var gun := smoothstep(0.48, 0.6, at.x) * smoothstep(0.55, 0.68, at.y)
				strength = _sun_shown * near_edge * (1.0 - gun) * weather.streak * 0.55 * (1.0 + _film * 0.35)
			if rays_on:
				# Strongest with a low sun; a roof or wall over the sun leaves only what
				# comes through the gaps.
				var low := 1.0 - 0.6 * smoothstep(0.35, 0.75, way.y)
				var beam := weather.rays * low * (1.0 - smoothstep(0.05, 0.45, outside)) * lerpf(0.55, 1.0, _open)
				rays = Vector3(at.x, at.y, beam)
				_material.set_shader_parameter(&"rays_tint", weather.glow.lerp(Color.WHITE, 0.25))
		else:
			_sun_shown = 0.0
	_material.set_shader_parameter(&"rays", rays)
	if rays.z > 0.0:
		_material.set_shader_parameter(&"gun", _gun_on_screen(camera))
	_streak(_streaks[SLOTS], at, strength, reach, Color(1.0, 0.86, 0.66))
	var screen := get_viewport().get_visible_rect().size
	for i in GHOSTS.size():
		var rect := _ghosts[i]
		rect.visible = strength > 0.03
		if not rect.visible:
			continue
		var along: float = GHOSTS[i][0]
		var radius: float = GHOSTS[i][1] * screen.y
		rect.size = Vector2(radius * 1.4, radius * 2.0)
		rect.position = (at + (Vector2(0.5, 0.5) - at) * along) * screen - rect.size * 0.5
		(rect.material as ShaderMaterial).set_shader_parameter(&"strength", strength * 0.075)


func _lights(camera: Camera3D, delta: float, lens_on: bool) -> void:
	var found: Array[Array] = []
	for i in range(_flashes.size() - 1, -1, -1):
		var one := _flashes[i]
		one[&"age"] += delta
		if one[&"age"] >= FLASH_SECONDS or not lens_on:
			_flashes.remove_at(i)
			continue
		var at := Vector2.ZERO
		var strength: float = one[&"strength"] * (1.0 - one[&"age"] / FLASH_SECONDS)
		if one[&"own"]:
			at = _muzzle_on_screen(camera)
		else:
			var where: Vector3 = one[&"at"]
			at = _on_screen(camera, where)
			strength *= 1.0 / (1.0 + camera.global_position.distance_to(where) / 40.0)
			if _outside(at) > 0.1 or not _clear_to(camera, where.move_toward(camera.global_position, 0.4)):
				continue
		if _outside(at) < 0.1:
			found.append([strength, at, one[&"colour"], 0.22])
	for i in range(_lamps.size() - 1, -1, -1):
		var lamp := _lamps[i]
		if not is_instance_valid(lamp[&"node"]):
			_lamps.remove_at(i)
			continue
		var node := lamp[&"node"] as Node3D
		if not lens_on or not node.is_inside_tree() or not node.is_visible_in_tree():
			continue
		var where := node.global_position
		var at := _on_screen(camera, where)
		var clear := 0.0
		if _outside(at) < 0.05 and _clear_to(camera, where.move_toward(camera.global_position, 0.35)):
			clear = 1.0
		# A few frames to come and go, so nothing pops.
		lamp[&"seen"] = lerpf(lamp[&"seen"], clear, 1.0 - exp(-delta * 10.0))
		var far := camera.global_position.distance_to(where)
		var strength: float = lamp[&"strength"] * lamp[&"seen"] * 0.42 / (1.0 + far / 45.0)
		if strength > 0.01:
			found.append([strength, at, lamp[&"colour"], 0.17])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in SLOTS:
		if i < found.size():
			var one: Array = found[i]
			_streak(_streaks[i], one[1], one[0] * (1.0 + _film * 0.35), one[3], one[2])
		else:
			_streaks[i].visible = false


## The muzzle of the gun in hand and whether there is one to keep the beams off.
func _gun_on_screen(camera: Camera3D) -> Vector3:
	if not is_instance_valid(player) or not player.viewmodel.is_visible_in_tree():
		return Vector3.ZERO
	var at := _muzzle_on_screen(camera)
	return Vector3(at.x, at.y, 1.0) if _outside(at) < 0.3 else Vector3.ZERO


## The gun is drawn with its own, narrower field of view, so its muzzle is worked out by hand.
func _muzzle_on_screen(camera: Camera3D) -> Vector2:
	var muzzle := player.viewmodel.get(&"_muzzle") as Node3D
	if muzzle == null:
		return Vector2(-10.0, -10.0)
	var seen := camera.global_transform.affine_inverse() * muzzle.global_position
	if seen.z > -0.02:
		return Vector2(-10.0, -10.0)
	var size := get_viewport().get_visible_rect().size
	# The weapon's own field of view (viewmodel.gd, VIEW_FOV).
	var focal := 1.0 / tan(deg_to_rad(52.0) * 0.5)
	return Vector2(0.5 + seen.x / -seen.z * focal * size.y / size.x * 0.5, 0.5 - seen.y / -seen.z * focal * 0.5)
