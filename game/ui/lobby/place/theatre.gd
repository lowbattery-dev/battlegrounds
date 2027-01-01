extends Node
## The one boathouse every page looks into: the picture, the camera and its glide from page to page,
## the soldier or the one gun in it, the lamps on them, and everything that moves (water, mirror,
## beam, steam, rain). The pages reach it through ui/lobby/stage.gd.

const Studio := preload("res://ui/gun_studio.gd")
const Framings := preload("res://ui/lobby/place/framings.gd")
const Hero := preload("res://ui/lobby/hero.gd")
const Hall := preload("res://ui/lobby/place/hall.gd")
const Outside := preload("res://ui/lobby/place/outside.gd")
const Scatter := preload("res://ui/lobby/place/scatter.gd")
const Mirror := preload("res://ui/lobby/place/mirror.gd")
const Star := preload("res://ui/lobby/place/star.gd")
const WATER := preload("res://ui/lobby/place/water.gdshader")
const STEAM := preload("res://ui/lobby/place/steam.gdshader")
const PICTURE := preload("res://ui/lobby/place/picture.gdshader")
const STUDIO_SKY := preload("res://ui/lobby/place/studio_sky.gdshader")
const STEAM_FILM := "res://art/lobby/tex/steam.png"

## Where one gun on its own hangs: over the work bench.
const GUN_AT := Vector3(2.3, 1.34, -1.45)
const GUN_FOV := 26.0
## Muzzle to the right of the screen.
const SIDE := -PI * 0.5
const GLIDE := 0.6
## The picture is drawn no wider than this and this share as sharp as the screen.
const WIDEST := 1280.0
const SHARPNESS := 0.76
const BEAM_TURN := 9.0
## The soldier's lamps: toward them, colour, strength. The first is the soft box from the front left
## and casts his shadow; the others are its wider side, the blue of the sea behind and the warm lamp.
const LAMPS := [
	[Vector3(-0.52, 0.56, 0.64), Color(1.0, 0.93, 0.85), 1.05],
	[Vector3(-0.8, 0.42, 0.4), Color(1.0, 0.93, 0.85), 0.28],
	[Vector3(-0.5, 0.34, -0.8), Color(0.45, 0.65, 1.0), 1.9],
	[Vector3(0.86, 0.22, -0.4), Color(1.0, 0.62, 0.3), 1.15],
]

var viewport := SubViewport.new()
var camera := Camera3D.new()
## The soldier or the gun, in a sharp picture of his own.
var star: Star
## Rises from 0 to 1 once the hall stands, for the pages to fade it in.
var shown := 0.0

var _views: Array[Control] = []
var _hall: Hall
var _built := false
var _materials: Array[ShaderMaterial] = []
var _outside := Outside.new()
var _mirror := Mirror.new(true, 1 | 16 | Star.LAYER)
var _below := Mirror.new(false, Hall.UNDER_WATER)
var _water := ShaderMaterial.new()
var _picture := ShaderMaterial.new()
var _key_lamps: Array[DirectionalLight3D] = []
var _beam_lamp: DirectionalLight3D
var _spin := Node3D.new()
var _model := Node3D.new()
var _soldier: Hero
var _gun: WeaponData
var _box := AABB()
var _fore: Node3D
var _plumes: Array[MeshInstance3D] = []
var _noise := NoiseTexture2D.new()
var _waves := NoiseTexture2D.new()
var _place: StringName = &"main"
var _gun_mode := false
## Where the camera is and how the picture is set; where a glide began and where it is going.
var _now := {}
var _was := {}
var _want := {}
var _glide := 1.0
var _by_hand := Vector2.ZERO
var _time := 0.0
var _lean := Vector2.ZERO
var _turn_of := false
## The hall is drawn every second picture while the camera stands: is it this one's turn?
var _hall_turn := false


func _init() -> void:
	# The pause menu's pages stand in a stopped game.
	process_mode = Node.PROCESS_MODE_ALWAYS
	viewport.own_world_3d = true
	add_child(viewport)
	camera.near = 0.05
	camera.far = 400.0
	camera.cull_mask = 0xFFFFF & ~Hall.UNDER_WATER & ~Star.LAYER
	viewport.add_child(camera)
	viewport.add_child(_mirror)
	viewport.add_child(_below)
	_noise = _noise_of(0.012, 5, false)
	_waves = _noise_of(0.02, 4, true)
	_build_air()
	_build_picture()
	_spin.add_child(_model)
	_spin.visible = false
	_spin.position = GUN_AT
	viewport.add_child(_spin)
	_hall = Hall.new()
	viewport.add_child(_hall)
	_want = _framing(&"main")
	_now = _want.duplicate()


func _noise_of(frequency: float, octaves: int, relief: bool) -> NoiseTexture2D:
	var source := FastNoiseLite.new()
	source.noise_type = FastNoiseLite.TYPE_SIMPLEX_SMOOTH
	source.frequency = frequency
	source.fractal_octaves = octaves
	source.seed = 41 if relief else 7
	var made := NoiseTexture2D.new()
	made.width = 256
	made.height = 256
	made.seamless = true
	made.as_normal_map = relief
	made.bump_strength = 6.0
	made.generate_mipmaps = true
	made.noise = source
	return made


func _build_air() -> void:
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color.BLACK
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.4, 0.5, 0.75)
	air.ambient_light_energy = 0.32
	var sky := Sky.new()
	var material := ShaderMaterial.new()
	material.shader = STUDIO_SKY
	sky.sky_material = material
	sky.radiance_size = Sky.RADIANCE_SIZE_128
	air.sky = sky
	air.reflected_light_source = Environment.REFLECTION_SOURCE_SKY
	# Linear: the hall lays its own film curve on, and the last pass must not lay a second.
	air.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.environment = air
	star = Star.new(viewport.find_world_3d(), air)
	add_child(star)
	viewport.add_child(world)
	for i in LAMPS.size():
		var lamp := _lamp(LAMPS[i][0], LAMPS[i][1], LAMPS[i][2])
		lamp.shadow_enabled = i == 0
		lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		lamp.directional_shadow_max_distance = 9.0
		lamp.shadow_blur = 2.0
		# Only the soft box reaches the floor, or the blue ones behind make it gleam like water.
		lamp.light_cull_mask = (1 | Hall.ON_FLOOR if i == 0 else 1) | Star.LAYER
		_key_lamps.append(lamp)
	_beam_lamp = _lamp(Vector3(0.0, 0.2, -1.0), Color(0.75, 0.86, 1.0), 0.0)
	_beam_lamp.light_cull_mask = 1 | Star.LAYER


func _lamp(from: Vector3, colour: Color, energy: float) -> DirectionalLight3D:
	var lamp := DirectionalLight3D.new()
	lamp.basis = Basis.looking_at(-from.normalized())
	lamp.light_color = colour
	lamp.light_energy = energy
	# A lamp lights only the pictures whose camera sees one of its own layers.
	lamp.layers = 1 | Star.LAYER
	viewport.add_child(lamp)
	return lamp


## The last pass, on a sheet in front of the camera.
func _build_picture() -> void:
	var quad := QuadMesh.new()
	quad.size = Vector2(2.0, 2.0)
	var sheet := MeshInstance3D.new()
	sheet.mesh = quad
	_picture.shader = PICTURE
	_picture.render_priority = 100
	sheet.material_override = _picture
	sheet.position.z = -1.0
	sheet.layers = 1 << 19
	sheet.custom_aabb = AABB(Vector3.ONE * -50.0, Vector3.ONE * 100.0)
	sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(sheet)


## Once the hall's files have arrived: the sea and sky, the water, the small things and the steam.
func _finish_building() -> void:
	var meta := _hall.meta
	_outside.build(_materials, _vector(meta.lighthouse))
	viewport.add_child(_outside)
	_build_water()
	var scatter := Scatter.new()
	viewport.add_child(scatter)
	scatter.build(_materials, Hall.FloorLight.new(_hall.floor_mesh, _hall.light_picture, meta.range))
	_build_steam(Vector3(2.02, 1.1, -3.56), Vector2(0.52, 1.0), 0.3, 0.1, 0.0)
	_build_steam(Vector3(2.0, 1.08, -3.6), Vector2(0.4, 0.75), 0.22, -0.08, 0.4)
	_build_steam(Vector3(1.6, 0.98, -4.4), Vector2(0.95, 1.7), 0.32, -0.6, 0.2)
	_build_steam(Vector3(1.56, 0.96, -4.38), Vector2(0.7, 1.1), 0.24, -0.85, 0.7)
	_rack_guns()
	_fore = _hall.find_child("Fore", true, false)
	var lamps := _hall.lamps(8)
	_materials.append(_picture)
	for material in _materials:
		material.set_shader_parameter(&"lamp_at", lamps[0])
		material.set_shader_parameter(&"lamp_power", lamps[1])
		material.set_shader_parameter(&"noise_map", _noise)
	_halos()
	_built = true


func _vector(row: Array) -> Vector3:
	return Vector3(row[0], row[1], row[2])


## The lamps that are seen to glow in the wet air.
func _halos() -> void:
	var at := PackedVector3Array()
	var colour := PackedVector3Array()
	for row: Array in [
		[Vector3(2.1, 2.4, -4.72), Vector3(1.0, 0.55, 0.22), 0.0035],
		[Vector3(3.55, 2.55, -6.2), Vector3(1.0, 0.55, 0.22), 0.003],
		[Vector3(1.28, 2.55, -12.55), Vector3(1.0, 0.05, 0.02), 0.009],
		[Vector3(2.9, 3.3, -12.4), Vector3(1.0, 0.45, 0.14), 0.006],
	]:
		at.append(row[0])
		colour.append((row[1] as Vector3) * (row[2] as float))
	_picture.set_shader_parameter(&"halo_at", at)
	_picture.set_shader_parameter(&"halo_colour", colour)


func _build_water() -> void:
	_water.shader = WATER
	_water.set_shader_parameter(&"wave_map", _waves)
	_water.set_shader_parameter(&"mirror_map", _mirror.get_texture())
	_water.set_shader_parameter(&"below_map", _below.get_texture())
	_materials.append(_water)
	var level: float = _hall.meta.water
	# The slip, and the sea from the doors out.
	for rect: Rect2 in [Rect2(-5.6, -12.8, 6.75, 11.55), Rect2(-110.0, -220.0, 220.0, 207.2)]:
		var plane := PlaneMesh.new()
		plane.size = rect.size
		var sheet := MeshInstance3D.new()
		sheet.mesh = plane
		sheet.material_override = _water
		sheet.position = Vector3(rect.get_center().x, level, rect.get_center().y)
		sheet.layers = 8
		sheet.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		viewport.add_child(sheet)


func _build_steam(foot: Vector3, size: Vector2, strength: float, lean: float, phase: float) -> void:
	var quad := QuadMesh.new()
	quad.size = size
	quad.center_offset = Vector3(0.0, size.y * 0.5, 0.0)
	var material := ShaderMaterial.new()
	material.shader = STEAM
	material.render_priority = 120
	material.set_shader_parameter(&"film_of", load(STEAM_FILM))
	material.set_shader_parameter(&"strength", strength)
	material.set_shader_parameter(&"lean", lean)
	material.set_shader_parameter(&"phase", phase)
	var plume := MeshInstance3D.new()
	plume.mesh = quad
	plume.material_override = material
	plume.position = foot
	plume.layers = 16
	plume.extra_cull_margin = 1.0
	plume.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	viewport.add_child(plume)
	_plumes.append(plume)


## Our own guns on the pegs of the rack, dim in the lamp light.
func _rack_guns() -> void:
	var rows := [[&"m4a1", 1.9], [&"ak47", 1.5], [&"mp5", 1.1]]
	for row: Array in rows:
		var data := Arsenal.data(row[0])
		if data == null:
			continue
		var hold := Node3D.new()
		var model := Node3D.new()
		hold.add_child(model)
		viewport.add_child(hold)
		Studio.dress(model, Viewmodel.model_for(data))
		hold.position = Vector3(4.82, row[1] + 0.05, -6.27)
		hold.rotation.y = SIDE
		_expose(model, 0.7)


## Give a dressed gun its own strength of light.
func _expose(model: Node3D, amount: float) -> void:
	for part in model.get_children():
		var own := (part as MeshInstance3D).material_override.duplicate() as ShaderMaterial
		own.set_shader_parameter(&"exposure", amount)
		(part as MeshInstance3D).material_override = own


# ---------------------------------------------------------------- the views

func join(view: Control) -> void:
	_views.append(view)


func leave(view: Control) -> void:
	_views.erase(view)


func _seen_by() -> Control:
	for view in _views:
		if view.is_visible_in_tree():
			return view
	return null


# ---------------------------------------------------------------- pages, soldier and gun

func _framing(place: StringName) -> Dictionary:
	var row: Dictionary = Framings.PLACES[place]
	var far: float = (row.eye as Vector3).distance_to(row.look)
	var aside := Vector3(-row.shift * 2.0 * far * tan(deg_to_rad(row.fov) * 0.5) * 16.0 / 9.0, 0.0, 0.0)
	return {"from": (row.eye as Vector3) + aside, "to": (row.look as Vector3) + aside, "fov": row.fov,
			"yaw": SIDE, "tilt": 0.0, "focus_at": far, "sharp": row.sharp, "falloff": row.falloff, "blur": row.blur,
			"shade": row.shade, "glass_a": row.get("glass_a", Vector4.ZERO), "glass_b": row.get("glass_b", Vector4.ZERO)}


## Look from where this page looks. The camera glides there.
func show_place(place: StringName) -> void:
	_place = place
	_gun_mode = false
	_spin.visible = false
	_go(_framing(place))


## The soldier standing with this gun.
func show_soldier(gun: WeaponData) -> void:
	_gun = gun
	if _soldier == null:
		_soldier = Hero.new()
		viewport.add_child(_soldier)
	_soldier.show_kit(Loadout.current())


## One gun on its own. Call look_at_part() or look_whole() to place the camera.
func show_gun(gun: WeaponData) -> void:
	var fresh := _gun == null or not _gun_mode or String(_gun.id) != String(gun.id)
	_gun = gun
	_gun_mode = true
	_spin.visible = true
	_box = Studio.dress(_model, Viewmodel.model_for(gun))
	# Against the lit bench the steel needs more of the soft box than it did against black.
	_expose(_model, 2.1)
	Star.take(_model)
	if fresh:
		_by_hand = Vector2.ZERO


## The whole gun, filling this share of the picture's width, its middle moved by "shift" (shares of the
## picture, right and up).
func look_whole(fills: float, shift: Vector2, soft: bool, aspect: float) -> void:
	var long := maxf(_box.size.z, 0.34)
	var across := tan(deg_to_rad(GUN_FOV) * 0.5) * aspect
	var far := long * 0.5 / (across * fills) + _box.size.x
	_frame(Vector3.ZERO, far, SIDE + 0.32, 0.1, shift, soft, aspect, maxf(long * 0.3, 0.14), 0.8)


## Glide to a place on the gun and turn the gun so that it is well seen there.
func look_at_part(point: Vector3, yaw: float, tilt: float, far: float, shift: Vector2, aspect: float) -> void:
	var turned := Basis(Vector3.RIGHT, tilt) * Basis(Vector3.UP, yaw)
	_frame(turned * (point + _model.position), far, yaw, tilt, shift, true, aspect, 0.09, 0.6)


func _frame(point: Vector3, far: float, yaw: float, tilt: float, shift: Vector2, soft: bool, aspect: float,
		sharp: float, falloff: float) -> void:
	var up := tan(deg_to_rad(GUN_FOV) * 0.5)
	var aside := Vector3(-shift.x * 2.0 * far * up * aspect, -shift.y * 2.0 * far * up, 0.0)
	var at := GUN_AT + point + aside
	_go({"from": at + Vector3(0.0, far * 0.16, far), "to": at, "fov": GUN_FOV, "yaw": yaw, "tilt": tilt, "focus_at": far,
			"sharp": sharp, "falloff": falloff, "blur": 0.012 if soft else 0.005, "shade": Vector4(0.7, 0.55, 0.3, 0.55),
			"glass_a": Vector4.ZERO, "glass_b": Vector4.ZERO})


func _go(to: Dictionary) -> void:
	_want = to
	_was = _now.duplicate()
	_glide = 0.0 if _seen_by() != null and shown > 0.0 else 1.0
	_step(0.0)


func is_still() -> bool:
	return _glide >= 1.0


## Where a point of the gun (in its own space) is in the picture, as shares of it.
func on_picture(point: Vector3) -> Vector2:
	return camera.unproject_position(_model.global_transform * point) / Vector2(viewport.size)


func turn(by: Vector2) -> void:
	_by_hand.x += by.x
	_by_hand.y = clampf(_by_hand.y + by.y * 0.5, -0.5, 0.5)


func let_go() -> void:
	_by_hand = Vector2.ZERO


func _step(delta: float) -> void:
	_glide = minf(_glide + delta / GLIDE, 1.0)
	var t := _glide * _glide * (3.0 - 2.0 * _glide)
	for key: String in _want:
		if key == "yaw":
			_now[key] = lerp_angle(_was.get(key, _want[key]), _want[key], t)
		else:
			_now[key] = lerp(_was.get(key, _want[key]), _want[key], t)
	var from: Vector3 = _now.from
	var to: Vector3 = _now.to
	# A breath of drift and a hint of the mouse; the gun stays still, its labels point at it.
	if not _gun_mode:
		from += Vector3(sin(_time * 0.23) * 0.018 + _lean.x * 0.07, sin(_time * 0.17) * 0.011 - _lean.y * 0.035, 0.0)
	camera.fov = _now.fov
	camera.position = from
	camera.basis = Basis.looking_at(to - from)
	_picture.set_shader_parameter(&"focus", _now.focus_at)
	for key: StringName in [&"sharp", &"falloff", &"blur", &"shade", &"glass_a", &"glass_b"]:
		_picture.set_shader_parameter(key, _now[String(key)])


# ---------------------------------------------------------------- every frame

func _process(delta: float) -> void:
	var view := _seen_by()
	# Closed over a running match (the pause menu): the hall goes, the fight needs the memory.
	if view == null and get_tree().root.get_camera_3d() != null:
		queue_free()
		return
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if view != null else SubViewport.UPDATE_DISABLED
	if view == null:
		star.follow(camera, star.size, false)
	if not _built:
		if _hall.poll(_materials):
			_finish_building()
		return
	if view == null:
		return
	shown = minf(shown + delta * 2.5, 1.0)
	_time += delta
	var mouse := view.get_viewport().get_mouse_position() / view.get_viewport().get_visible_rect().size
	var leant := _lean
	_lean = _lean.lerp((mouse - Vector2(0.5, 0.5)).clamp(Vector2(-0.5, -0.5), Vector2(0.5, 0.5)), minf(delta * 2.0, 1.0))
	_step(delta)
	_size_to(view)
	_beam()
	# Nothing in the hall moves fast: half its pictures are enough while the camera stands. The soldier or the
	# gun in front is drawn every time.
	var calm := is_still() and leant.distance_to(_lean) < 0.0015
	_hall_turn = not _hall_turn or not calm
	if calm:
		viewport.render_target_update_mode = SubViewport.UPDATE_ONCE if _hall_turn else SubViewport.UPDATE_DISABLED
	if not calm or not _hall_turn:
		_second_eyes()
	_floor()
	if _fore:
		_fore.visible = _place == &"main" and not _gun_mode
	if _soldier:
		_soldier.visible = not _gun_mode and Framings.PLACES[_place].soldier
	if _gun_mode:
		# It breathes a little, so the lamps' shapes move on the steel.
		var sway := sin(_time * 0.4) * 0.045
		_spin.basis = Basis(Vector3.RIGHT, _now.tilt + _by_hand.y) * Basis(Vector3.UP, _now.yaw + _by_hand.x + sway)
	elif _soldier and _soldier.visible:
		_soldier.look_at_eye(camera.position)
	star.follow(camera, _full_size(view), _gun_mode or _soldier != null and _soldier.visible)


## As many dots as the page has on the screen.
func _full_size(view: Control) -> Vector2i:
	return Vector2i((view.size * view.get_screen_transform().get_scale()).round()).max(Vector2i(2, 2))


func _size_to(view: Control) -> void:
	var scale_to := view.get_screen_transform().get_scale().x
	var wide := minf(view.size.x * scale_to, WIDEST) * SHARPNESS
	var size_of := Vector2i(Vector2(wide, wide * view.size.y / maxf(view.size.x, 1.0)).round())
	if viewport.size != size_of and size_of.x > 0 and size_of.y > 0:
		viewport.size = size_of


## The lighthouse comes round every nine seconds; while it looks in, its light crosses the hall.
func _beam() -> void:
	var round_of := fposmod(_time / BEAM_TURN, 1.0)
	var pass_of := clampf(round_of / 0.45, 0.0, 1.0)
	var power := 2.0 * pow(sin(pass_of * PI), 1.6)
	var azimuth := lerpf(-0.55, 0.55, pass_of)
	var from := Vector3(sin(azimuth) * 0.97, 0.23, -cos(azimuth) * 0.97)
	for material in _materials:
		material.set_shader_parameter(&"beam_from", from)
		material.set_shader_parameter(&"beam_power", power)
	_beam_lamp.basis = Basis.looking_at(-from)
	_beam_lamp.light_energy = power * 0.55
	var turned := (round_of - 0.225) * TAU
	_outside.turn(turned, pow(maxf(cos(turned), 0.0), 8.0))


## The mirror and the eye under water take turns, for the camera moves too little for it to show;
## while it glides both look every frame. A mirror switched off does not look at all.
func _second_eyes() -> void:
	_turn_of = not _turn_of
	var eyes: Array[Mirror] = [_mirror, _below]
	for i in eyes.size():
		if (i == int(_turn_of) or not is_still()) and (eyes[i] != _mirror or Settings.on(&"reflections")):
			eyes[i].follow(camera, viewport.size * 2 / 5)
			eyes[i].render_target_update_mode = SubViewport.UPDATE_ONCE


## The mirror and the steam go when reflections are switched off; the feet keep their shade on the floor.
func _floor() -> void:
	var mirrored := Settings.on(&"reflections")
	for plume in _plumes:
		plume.visible = mirrored
	_hall.floor_material.set_shader_parameter(&"mirrored", mirrored)
	_water.set_shader_parameter(&"mirrored", mirrored)
	_hall.floor_material.set_shader_parameter(&"mirror_map", _mirror.get_texture())
	var on := 1.0 if _soldier and _soldier.visible else 0.0
	for side in 2:
		var foot := _soldier.foot(side) if _soldier else Vector3.ZERO
		_hall.floor_material.set_shader_parameter(&"foot_a" if side == 0 else &"foot_b", Vector4(foot.x, foot.z, 0.6 * on, 0.17))
