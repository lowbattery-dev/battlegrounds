class_name Weather
extends Node3D
## One map's weather, from a few plain settings: rain, snow and wind. Set them and the change
## comes over gently. It also wets the ground and puddles over a minute, lets snow settle, keeps
## both off under roofs, moves leaves and dust, lets steam, drips and spray go, and puts
## drops on a rifle's sight glass. Everything is made once, behind the loading cover.
##
## Add it to a map, then call setup(). The "weather_detail" switch turns off everything but
## the falling rain and snow themselves.

## For sounds to follow: how hard it rains and snows, and whether the player is under a roof.
signal ambience(rain: float, snow: float, sheltered: bool)

const Bits := preload("res://fx/weather/bits.gd")
const Litter := preload("res://fx/weather/litter.gd")
const Textures := preload("res://fx/textures.gd")
const MirrorSky := preload("res://fx/weather/mirror_sky.gd")
const LENS := preload("res://fx/weather/lens_rain.gdshader")
## Seconds of hard rain to wet the ground through, and to dry it again.
const WET_IN := 50.0
const DRY_IN := 120.0
const SNOW_IN := 80.0
const MELT_IN := 40.0
## How fast rain and snow come down, metres a second.
const RAIN_FALL := 9.5
const SNOW_FALL := 0.9
## Frames for which every part is drawn once at the start, unseen, so the driver has it ready.
const WARM := 6

## What is wanted: 0 none, about 0.33 light, 0.66 medium, 1 heavy.
@export_range(0.0, 1.0) var rain := 0.0
@export_range(0.0, 1.0) var snow := 0.0
## Metres a second.
@export var wind := Vector3(2.2, 0.0, 0.9)
## Seconds from nothing to the heaviest.
@export var change_seconds := 8.0

## What there is now.
var rain_now := 0.0
var snow_now := 0.0
## How wet the ground is, and how much snow lies.
var wet := 0.0
var lying := 0.0

var height := SkyHeight.new()
var puddles: Puddles
var sea: Node
var bits: Bits
var litter := Litter.new()
## Script time of the last frame, in microseconds.
var cost: int = 0
## How far the sky has closed over, 0 to 1.
var overcast := 0.0

var _layers := {}
var _travel := {}
var _clock := 0.0
var _player: Player
var _vents: Array[Vector3] = []
var _drips: Array = []
var _surf: Array = []
var _lens := ColorRect.new()
var _lens_material := ShaderMaterial.new()
var _random := RandomNumberGenerator.new()
var _wait := {&"vent": 0.0, &"drip": 0.0, &"breath": 1.0, &"dust": 0.0, &"sheltered": 0.0}
var _sheltered := false
var _warm := WARM
var _detail := true
var _fired_at := -10.0
var _atmosphere: Node
var _feed := 0.0
var _set_overcast := 0.0


func _ready() -> void:
	process_priority = 90
	_random.seed = 5
	_detail = Settings.values.get(&"weather_detail", true)
	Settings.changed.connect(_on_setting)
	height.name = "SkyHeight"
	add_child(height)
	height.baked.connect(_on_baked)
	_add_layer(&"rain_near", "rain", 2200, _strip())
	_add_layer(&"rain_far", "rain", 2000, _strip())
	_add_layer(&"splash", "splash", 900, _splash_mesh())
	_add_layer(&"snow_near", "snow", 900, _strip())
	_add_layer(&"snow_far", "snow", 2200, _strip())
	_tune(&"rain_near", {&"box": Vector3(12.0, 8.0, 12.0), &"streak": 0.55, &"width": 0.0075, &"opacity": 0.55})
	_tune(&"rain_far", {&"box": Vector3(46.0, 18.0, 46.0), &"streak": 1.5, &"width": 0.022, &"opacity": 0.3})
	_tune(&"snow_near", {&"box": Vector3(12.0, 7.0, 12.0), &"size": 0.014})
	_tune(&"snow_far", {&"box": Vector3(40.0, 14.0, 40.0), &"size": 0.03, &"opacity": 0.6})
	litter.name = "Litter"
	litter.height = height
	add_child(litter)
	litter.visible = _detail
	var cover := CanvasLayer.new()
	cover.layer = 2
	add_child(cover)
	_lens_material.shader = LENS
	_lens.material = _lens_material
	_lens.mouse_filter = Control.MOUSE_FILTER_IGNORE
	_lens.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_lens.visible = false
	cover.add_child(_lens)
	Events.player_spawned.connect(_on_player)


## The land the weather is over, and the height of what lies where nothing stands.
func setup(area: Rect2, below: float) -> void:
	height.bake(area, below)


## The pool of simulated bits, which impacts.gd keeps.
func _find_bits() -> void:
	if bits == null:
		bits = Fx.get_node_or_null(^"Bits") as Bits


func add_vent(at: Vector3) -> void:
	_vents.append(at)


## Water drips along the edge of a roof, from a to b.
func add_drips(a: Vector3, b: Vector3) -> void:
	_drips.append([a, b])


## A spot on the water line where waves break.
func add_surf(at: Vector3) -> void:
	_surf.append({"at": at, "high": false, "rest": 0.0})


## Change at once, without the slow coming on: for a map that starts in the rain.
func settle() -> void:
	rain_now = rain
	snow_now = snow
	wet = clampf(rain * 2.0, 0.0, 1.0)
	lying = clampf(snow * 2.0, 0.0, 1.0)
	overcast = _lid()
	_feed = 0.0


## The next map starts dry.
func _exit_tree() -> void:
	wet = 0.0
	lying = 0.0
	_globals()


func _process(delta: float) -> void:
	var began := Time.get_ticks_usec()
	delta = minf(delta, 0.1)
	_clock = fmod(_clock + delta, 3600.0)
	_find_bits()
	rain_now = move_toward(rain_now, rain, delta / maxf(change_seconds, 0.01))
	snow_now = move_toward(snow_now, snow, delta / maxf(change_seconds, 0.01))
	wet = move_toward(wet, 1.0 if rain_now > 0.05 else 0.0, delta * (rain_now / WET_IN if rain_now > 0.05 else 1.0 / DRY_IN))
	lying = move_toward(lying, 1.0 if snow_now > 0.05 else 0.0, delta * (snow_now / SNOW_IN if snow_now > 0.05 else 1.0 / MELT_IN))
	# Slow swells and sharp gusts in the wind.
	var gust := clampf(0.5 + sin(_clock * 0.37) * 0.3 + sin(_clock * 1.13 + 2.0) * 0.25 + sin(_clock * 2.9) * 0.1, 0.0, 1.0)
	var blowing := wind * (0.6 + gust * 0.8)
	_fall(delta, blowing)
	_globals()
	_sky(delta)
	if puddles != null:
		puddles.weather(rain_now, clampf(wet * 1.1, 0.0, 1.0), wind / 3.0, lying)
	if sea != null:
		sea.material.set_shader_parameter(&"rain", rain_now)
	litter.wind = wind
	litter.gust = gust
	litter.visible = _detail and lying < 0.3
	if bits != null:
		bits.blow(blowing * 0.4)
	if _detail and height.ready_:
		_details(delta, gust, blowing)
	_shelter(delta)
	if _warm > 0:
		_warm -= 1
	cost = Time.get_ticks_usec() - began


## How closed the sky should be for what is falling.
func _lid() -> float:
	return clampf(sqrt(maxf(rain_now, snow_now * 0.6)), 0.0, 1.0)


## Close the sky over as rain or snow comes, and keep the water mirroring what is there.
func _sky(delta: float) -> void:
	if _atmosphere == null:
		_atmosphere = get_tree().get_first_node_in_group(&"atmosphere")
	overcast = _lid()
	# The sky's light is worked out again on each change, so change in steps.
	if absf(overcast - _set_overcast) > 0.04 or (overcast != _set_overcast and (overcast == 0.0 or overcast == 1.0)):
		_set_overcast = overcast
		if _atmosphere != null and _atmosphere.has_method(&"overcast"):
			_atmosphere.call(&"overcast", overcast)
			if sea != null:
				sea.relight()
		_feed = 0.0
	_feed -= delta
	if _feed <= 0.0:
		_feed = 0.5
		# The hook is what greys the real sky; without it the water stays with what is there.
		var shown := _set_overcast if _atmosphere != null and _atmosphere.has_method(&"overcast") else 0.0
		if puddles != null:
			MirrorSky.feed(puddles.material, _atmosphere, height, shown)
		if sea != null:
			MirrorSky.feed(sea.material, _atmosphere, height, shown)


func _fall(delta: float, blowing: Vector3) -> void:
	var rain_way := Vector3(blowing.x * 0.5, -RAIN_FALL, blowing.z * 0.5)
	var snow_way := Vector3(blowing.x * 0.45, -SNOW_FALL, blowing.z * 0.45)
	for name_: StringName in _layers:
		var layer: MultiMeshInstance3D = _layers[name_]
		var material := layer.material_override as ShaderMaterial
		var falling := String(name_).begins_with("snow")
		var amount := snow_now if falling else rain_now
		if name_ == &"splash" and not _detail:
			amount = 0.0
		var share := clampf(amount, 0.0, 1.0)
		if not falling:
			share = pow(share, 1.7)
		var count := int(layer.multimesh.instance_count * share)
		if _warm > 0:
			count = maxi(count, 1)
		layer.visible = count > 0
		if count == 0:
			continue
		layer.multimesh.visible_instance_count = count
		if name_ != &"splash":
			var box: Vector3 = material.get_shader_parameter(&"box")
			var travel: Vector3 = _travel.get(name_, Vector3.ZERO) + (snow_way if falling else rain_way) * delta
			travel = travel.posmodv(box * 20.0)
			_travel[name_] = travel
			material.set_shader_parameter(&"travel", travel)
		if not falling and name_ != &"splash":
			material.set_shader_parameter(&"way", rain_way.normalized())
			material.set_shader_parameter(&"streak", (0.55 if name_ == &"rain_near" else 1.5) * (0.45 + 0.85 * rain_now))
			material.set_shader_parameter(&"opacity", (0.55 if name_ == &"rain_near" else 0.3) * (0.45 + 0.85 * rain_now))
			material.set_shader_parameter(&"width", (0.0075 if name_ == &"rain_near" else 0.022) * (0.75 + 0.5 * rain_now))
		if name_ == &"splash":
			material.set_shader_parameter(&"opacity", 0.3 * (0.5 + 0.6 * rain_now))
		material.set_shader_parameter(&"now", _clock)


## Wet ground and lying snow, for the ground and wall shaders, where the project has them.
func _globals() -> void:
	if ProjectSettings.has_setting("shader_globals/weather_wet"):
		RenderingServer.global_shader_parameter_set(&"weather_wet", wet)
		RenderingServer.global_shader_parameter_set(&"weather_snow", lying)


func _details(delta: float, gust: float, blowing: Vector3) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	_wait[&"vent"] -= delta
	if _wait[&"vent"] <= 0.0:
		_wait[&"vent"] = 0.14
		for at in _vents:
			if at.distance_squared_to(eye) < 45.0 * 45.0:
				_puff(at, blowing * 0.25 + Vector3(_random.randf_range(-0.2, 0.2), _random.randf_range(0.8, 1.3), _random.randf_range(-0.2, 0.2)),
						_random.randf_range(1.4, 2.4), -0.15, 1.2, 0.1, _random.randf_range(0.6, 1.0), Color(0.66, 0.68, 0.7, 0.2), Textures.PUFF_A)
	_wait[&"drip"] -= delta
	if _wait[&"drip"] <= 0.0 and bits != null and not _drips.is_empty():
		# Roof edges drip while it rains and for a while after; a little even when dry.
		_wait[&"drip"] = _random.randf_range(0.5, 1.5) / (0.7 + wet * 14.0 + rain_now * 14.0)
		var edge: Array = _drips[_random.randi() % _drips.size()]
		var at: Vector3 = (edge[0] as Vector3).lerp(edge[1], _random.randf())
		if at.distance_squared_to(eye) < 25.0 * 25.0:
			_drip(at)
	for point: Dictionary in _surf:
		_break(point, delta, eye)
	# Wind lifting dust off bare ground, upwind of the player.
	_wait[&"dust"] -= delta
	if _wait[&"dust"] <= 0.0 and gust > 0.55 and wet < 0.4 and lying < 0.3:
		_wait[&"dust"] = _random.randf_range(0.12, 0.35)
		var ahead := -camera.global_basis.z
		var at := eye + Vector3(ahead.x, 0.0, ahead.z).normalized() * _random.randf_range(5.0, 20.0)
		at += Vector3(_random.randf_range(-8.0, 8.0), 0.0, _random.randf_range(-8.0, 8.0)) - blowing * 1.2
		var floor_y := height.at(at.x, at.z)
		if floor_y > -0.3 and floor_y < 0.015:
			at.y = floor_y + 0.15
			_puff(at, blowing * _random.randf_range(0.8, 1.2) + Vector3.UP * 0.15, _random.randf_range(2.0, 3.4), 0.0, 0.15,
					0.4, _random.randf_range(1.6, 3.0), Color(0.62, 0.52, 0.36, (gust - 0.5) * 0.5), Textures.PUFF_B, -2.0)
	# Rockets and the like raise dust and leaves as they pass.
	if Engine.get_process_frames() % 3 == 0:
		for thing: Node in get_tree().get_nodes_in_group(&"projectiles"):
			var rocket := thing as Node3D
			if rocket == null:
				continue
			var at := rocket.global_position
			litter.push(at, 2.5, 2.0)
			if at.y - height.at(at.x, at.z) < 2.0:
				_puff(Vector3(at.x, height.at(at.x, at.z) + 0.15, at.z), Vector3(_random.randf_range(-0.7, 0.7), 0.3, _random.randf_range(-0.7, 0.7)),
						1.4, 0.0, 1.5, 0.25, 1.1, Color(0.58, 0.49, 0.35, 0.3), Textures.PUFF_A, -2.0)
	# Breath in the cold.
	_wait[&"breath"] -= delta
	if _wait[&"breath"] <= 0.0:
		_wait[&"breath"] = 3.4
		if snow_now > 0.1 and is_instance_valid(_player) and not _player.down and _player.aim < 0.3 and _clock - _fired_at > 1.0:
			var view := camera.global_transform
			var mouth := view * Vector3(0.0, -0.22, -0.4)
			var light_ := 0.62 if height.open_sky(eye) else 0.38
			for i in 2:
				_puff(mouth, -view.basis.z * (0.5 - i * 0.12) + Vector3.DOWN * 0.04, 0.9 + i * 0.2, -0.05, 2.8, 0.03,
						0.13 + i * 0.03, Color(light_, light_ * 1.03, light_ * 1.08, 0.055), Textures.PUFF_A)


## A drop off a roof edge: it falls to whatever is under it and breaks there.
func _drip(at: Vector3) -> void:
	var floor_y := 0.02
	var query := PhysicsRayQueryParameters3D.create(at + Vector3.DOWN * 0.2, at + Vector3.DOWN * 6.0, 1)
	var found := get_world_3d().direct_space_state.intersect_ray(query)
	if not found.is_empty():
		floor_y = found.position.y
	var fall := sqrt(2.0 * maxf(at.y - floor_y, 0.1) / 9.8)
	bits.emit(Bits.Kind.DROP, at, Vector3(0.0, -0.1, 0.0), fall, 0.008, 0.0, floor_y)
	for i in 3:
		bits.emit(Bits.Kind.DROP, Vector3(at.x, floor_y + 0.02, at.z),
				Vector3(_random.randf_range(-0.6, 0.6), _random.randf_range(0.5, 1.1), _random.randf_range(-0.6, 0.6)), 0.16, 0.004, fall)


## A wave reaching a rock: a white burst and drops thrown up.
func _break(point: Dictionary, delta: float, eye: Vector3) -> void:
	point.rest -= delta
	var at: Vector3 = point.at
	if sea == null or at.distance_squared_to(eye) > 90.0 * 90.0:
		return
	var high: bool = sea.height(at) > 0.11
	if high and not point.high and point.rest <= 0.0:
		point.rest = _random.randf_range(2.0, 4.5)
		for i in 6:
			var out := Vector3(_random.randf_range(-1.0, 1.0), _random.randf_range(2.2, 4.8), _random.randf_range(-1.0, 1.0))
			_puff(at + Vector3(_random.randf_range(-1.2, 1.2), 0.1, _random.randf_range(-1.2, 1.2)), out,
					_random.randf_range(0.8, 1.5), 4.0, 0.8, 0.35, _random.randf_range(1.2, 2.4), Color(0.5, 0.55, 0.6, 0.17).darkened(overcast * 0.35),
					Textures.PUFF_A if i % 2 == 0 else Textures.PUFF_B)
		if bits != null:
			for i in 24:
				bits.emit(Bits.Kind.DROP, at + Vector3(_random.randf_range(-1.0, 1.0), 0.15, _random.randf_range(-1.0, 1.0)),
						Vector3(_random.randf_range(-2.0, 2.0), _random.randf_range(2.0, 5.0), _random.randf_range(-2.0, 2.0)), 1.0, 0.035)
	point.high = high


## One soft sprite of dust, steam or spray, drawn with the game's other smoke.
func _puff(at: Vector3, velocity: Vector3, life: float, gravity: float, drag: float, size_from: float,
		size_to: float, colour: Color, cell: int, mode: float = 0.0) -> void:
	Fx._read_light()
	Fx.puffs.emit(Fx.now, at, velocity, life, gravity, drag, size_from, size_to, colour,
			Color(cell + 16 * 256, _random.randf_range(-0.3, 0.3), mode, 0.0))


func _shelter(delta: float) -> void:
	var camera := get_viewport().get_camera_3d()
	if camera == null:
		return
	var eye := camera.global_position
	var under := not height.open_sky(eye)
	_wait[&"sheltered"] -= delta
	if under != _sheltered or _wait[&"sheltered"] <= 0.0:
		_sheltered = under
		_wait[&"sheltered"] = 0.5
		ambience.emit(rain_now, snow_now, under)
	var scoped := is_instance_valid(_player) and _player.weapon != null and _player.weapon.data.scoped and _player.aim > 0.9
	_lens.visible = (scoped and rain_now > 0.02 and not under) or _warm > 0
	if _lens.visible:
		_lens_material.set_shader_parameter(&"amount", rain_now)
		_lens_material.set_shader_parameter(&"now", _clock)
		_lens_material.set_shader_parameter(&"aspect", _lens.size.x / maxf(_lens.size.y, 1.0))


func _on_baked() -> void:
	for name_: StringName in _layers:
		var material := (_layers[name_] as MultiMeshInstance3D).material_override as ShaderMaterial
		material.set_shader_parameter(&"heights", height.texture)
		material.set_shader_parameter(&"area", height.rect())
	if ProjectSettings.has_setting("shader_globals/weather_heights"):
		RenderingServer.global_shader_parameter_set(&"weather_heights", height.texture)
		RenderingServer.global_shader_parameter_set(&"weather_area", height.rect())


func _on_player(player: Player) -> void:
	_player = player
	player.footstep.connect(_on_footstep)
	player.fired.connect(_on_fired)


func _on_footstep(_surface: StringName, loudness: float) -> void:
	if puddles == null or not puddles.wet_at(_player.global_position):
		return
	var at := _player.global_position
	puddles.disturb(at, 0.5 + loudness * 0.5)
	if bits != null and _detail:
		for i in 7:
			bits.emit(Bits.Kind.DROP, at + Vector3(_random.randf_range(-0.15, 0.15), 0.03, _random.randf_range(-0.15, 0.15)),
					Vector3(_random.randf_range(-0.8, 0.8), _random.randf_range(0.7, 1.7), _random.randf_range(-0.8, 0.8)), 0.35, 0.006)


## Lying down, the blast of the muzzle lifts the dust in front.
func _on_fired(_shot: int, _end: Vector3) -> void:
	_fired_at = _clock
	if not _detail or _player.prone < 0.7 or wet > 0.5:
		return
	var view := _player.view()
	var at := view.origin - view.basis.z * 0.95
	var floor_y := height.at(at.x, at.z)
	if view.origin.y - floor_y > 0.9 or floor_y > view.origin.y:
		return
	at.y = floor_y + 0.06
	for i in 2:
		var out := Vector3(_random.randf_range(-1.0, 1.0), 0.25, _random.randf_range(-1.0, 1.0)) - view.basis.z * 0.8
		_puff(at, out, _random.randf_range(0.9, 1.6), 0.0, 3.0, 0.15, _random.randf_range(0.6, 1.0), Color(0.6, 0.5, 0.35, 0.3), Textures.PUFF_B, -2.0)
	litter.push(at, 1.2, 1.0)


func _on_setting(key: StringName) -> void:
	if key == &"weather_detail":
		_detail = Settings.values.get(&"weather_detail", true)
		litter.visible = _detail


func _add_layer(name_: StringName, shader: String, count: int, mesh: Mesh) -> void:
	var material := ShaderMaterial.new()
	material.shader = load("res://fx/weather/%s.gdshader" % shader)
	material.render_priority = 3
	var multi := MultiMesh.new()
	multi.transform_format = MultiMesh.TRANSFORM_3D
	multi.use_custom_data = true
	multi.mesh = mesh
	multi.instance_count = count
	var random := RandomNumberGenerator.new()
	random.seed = hash(name_)
	for i in count:
		multi.set_instance_transform(i, Transform3D.IDENTITY)
		multi.set_instance_custom_data(i, Color(random.randf(), random.randf(), random.randf(), random.randf()))
	# Placed by the shader round the eye, so never cull them.
	multi.custom_aabb = AABB(Vector3.ONE * -4000.0, Vector3.ONE * 8000.0)
	var view := MultiMeshInstance3D.new()
	view.name = String(name_).to_pascal_case()
	view.multimesh = multi
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	add_child(view)
	_layers[name_] = view


func _tune(layer: StringName, values: Dictionary) -> void:
	var material := (_layers[layer] as MultiMeshInstance3D).material_override as ShaderMaterial
	for key: StringName in values:
		material.set_shader_parameter(key, values[key])


func _strip() -> Mesh:
	var quad := QuadMesh.new()
	quad.size = Vector2.ONE
	return quad


## Two cards for a splash: the ring on the ground (UV2.x 0) and the crown (1).
func _splash_mesh() -> ArrayMesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	for card in 2:
		for index: int in [0, 1, 2, 0, 2, 3]:
			var corner: Vector2 = [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 1)][index]
			tool.set_uv(corner)
			tool.set_uv2(Vector2(card, 0.0))
			tool.add_vertex(Vector3(corner.x - 0.5, 0.5 - corner.y, 0.0))
	return tool.commit()
