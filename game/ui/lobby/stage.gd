extends Control
## The studio on screen: a dark floor and wall, soft lamps and a real depth of field, and on it either
## the soldier standing with the chosen gun in his hands or one gun large on its own, for the workshop.

const Studio := preload("res://ui/gun_studio.gd")
const AttachModels := preload("res://weapons/attachments/attach_models.gd")
const BACKDROP := "res://ui/lobby/backdrop.gdshaderinc"
const WALL := preload("res://ui/lobby/wall.gdshader")
const FLOOR := preload("res://ui/lobby/floor.gdshader")
const DOF := preload("res://ui/lobby/dof.gdshader")
const SOLDIER_FOV := 24.0
const GUN_FOV := 26.0
## The picture is never drawn wider than this, however large the screen: menus need no more.
const WIDEST := 1920.0
const GLIDE := 0.4
## Muzzle to the right of the screen.
const SIDE := -PI * 0.5
const DRAG := 0.01
## Where the lamps stand, as in softbox.gdshaderinc, with their colour, strength and whether they
## cast the shadow. The second one is the big box again from a little further round: a softer edge.
const LAMPS := [
	[Vector3(-0.52, 0.56, 0.64), Color(1.0, 0.94, 0.86), 0.95, true],
	[Vector3(-0.8, 0.45, 0.4), Color(1.0, 0.94, 0.86), 0.3, false],
	[Vector3(0.1, 0.75, -0.65), Color(0.92, 0.96, 1.0), 1.5, false],
	[Vector3(0.82, 0.2, -0.54), Color(0.5, 0.66, 1.0), 1.1, false],
]

var viewport := SubViewport.new()
var camera := Camera3D.new()
var _picture := TextureRect.new()
var _wall := MeshInstance3D.new()
var _wall_material := ShaderMaterial.new()
var _floor := MeshInstance3D.new()
var _floor_material := ShaderMaterial.new()
var _dof := MeshInstance3D.new()
var _dof_material := ShaderMaterial.new()
var _spin := Node3D.new()
var _model := Node3D.new()
var _soldier: SoldierBody
var _state := BodyState.new()
var _dressed: Node3D
var _gun: WeaponData
var _box := AABB()
## Where the camera is, what it looks at, the gun's turn and tilt; and the same for where a glide began
## and where it is going.
var _now := {"from": Vector3(0.0, 0.0, 2.0), "to": Vector3.ZERO, "yaw": SIDE, "tilt": 0.0, "fov": GUN_FOV}
var _was := {}
var _want := {}
var _glide := 1.0
var _by_hand := Vector2.ZERO


func _ready() -> void:
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	_picture.mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_picture)
	viewport.own_world_3d = true
	viewport.msaa_3d = Viewport.MSAA_4X
	add_child(viewport)
	_picture.texture = viewport.get_texture()
	_build_world()
	viewport.add_child(camera)
	camera.near = 0.05
	camera.far = 40.0
	_behind_camera(_wall, _quad(Vector2(60.0, 40.0)), _wall_material, WALL, Vector3(0.0, 0.0, -24.0))
	_behind_camera(_dof, _quad(Vector2(2.0, 2.0)), _dof_material, DOF, Vector3(0.0, 0.0, -1.0))
	_dof_material.render_priority = 100
	_dof.custom_aabb = AABB(Vector3.ONE * -50.0, Vector3.ONE * 100.0)
	_spin.add_child(_model)
	viewport.add_child(_spin)
	resized.connect(_fit)
	visibility_changed.connect(_on_visibility)
	_fit()
	_on_visibility()


func _build_world() -> void:
	var air := Environment.new()
	air.background_mode = Environment.BG_COLOR
	air.background_color = Color.BLACK
	air.ambient_light_source = Environment.AMBIENT_SOURCE_COLOR
	air.ambient_light_color = Color(0.55, 0.62, 0.75)
	air.ambient_light_energy = 0.45
	# Linear: the depth of field reads the finished picture and writes it again, and a curve would be
	# laid on twice. The guns roll off their own glints.
	air.tonemap_mode = Environment.TONE_MAPPER_LINEAR
	var world := WorldEnvironment.new()
	world.environment = air
	viewport.add_child(world)
	for entry: Array in LAMPS:
		var lamp := DirectionalLight3D.new()
		lamp.basis = Basis.looking_at(-(entry[0] as Vector3).normalized())
		lamp.light_color = entry[1]
		lamp.light_energy = entry[2]
		lamp.shadow_enabled = entry[3]
		lamp.directional_shadow_mode = DirectionalLight3D.SHADOW_ORTHOGONAL
		lamp.directional_shadow_max_distance = 9.0
		lamp.shadow_blur = 2.0
		# The blue lamps behind leave the floor alone, or it gleams like water.
		if not entry[3] and (entry[0] as Vector3).z < 0.0:
			lamp.light_cull_mask = 1
		viewport.add_child(lamp)
	var plane := PlaneMesh.new()
	plane.size = Vector2(9.0, 9.0)
	_floor_material.shader = FLOOR
	_floor.mesh = plane
	_floor.material_override = _floor_material
	_floor.layers = 2
	viewport.add_child(_floor)


func _quad(size_of: Vector2) -> QuadMesh:
	var quad := QuadMesh.new()
	quad.size = size_of
	return quad


func _behind_camera(node: MeshInstance3D, mesh: Mesh, material: ShaderMaterial, shader: Shader, at: Vector3) -> void:
	material.shader = shader
	node.mesh = mesh
	node.material_override = material
	node.position = at
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	camera.add_child(node)


## Where the pool of light on the wall falls, as a share of the picture, and how wide.
func pool(at: Vector2, size_of: float = 1.0) -> void:
	for material: ShaderMaterial in [_wall_material, _floor_material]:
		material.set_shader_parameter(&"pool_at", at)
		material.set_shader_parameter(&"pool_size", size_of)


# ---------------------------------------------------------------- the soldier

## The soldier standing with this gun. "shift" moves him right of the middle, as a share of the width.
func show_soldier(gun: WeaponData, shift: float) -> void:
	_gun = gun
	_spin.visible = false
	if _soldier == null:
		_soldier = SoldierBody.new()
		viewport.add_child(_soldier)
		_soldier.setup(Teams.LANTERN)
		_state.on_ground = true
		# Turned a little from the camera, so that the gun is seen from its side.
		_state.yaw = 138.0
	_soldier.visible = true
	_state.gun = gun.key
	_floor.position.y = 0.0
	_floor_material.set_shader_parameter(&"reach", 2.6)
	_floor_material.set_shader_parameter(&"contact_a", Vector4(-0.12, 0.05, 0.04, 0.75))
	_floor_material.set_shader_parameter(&"contact_b", Vector4(0.14, -0.06, 0.04, 0.75))
	_floor_material.set_shader_parameter(&"contact_width", 0.16)
	var far := 5.35
	var aside := -shift * 2.0 * far * tan(deg_to_rad(SOLDIER_FOV) * 0.5) * _aspect()
	_go({"from": Vector3(aside, 1.2, far), "to": Vector3(aside, 0.85, 0.0), "yaw": SIDE, "tilt": 0.0, "fov": SOLDIER_FOV}, false)
	_dof_material.set_shader_parameter(&"sharp", 0.55)
	_dof_material.set_shader_parameter(&"falloff", 2.4)
	_dof_material.set_shader_parameter(&"blur", 0.007)
	_soldier.show_state(_state, 0.016)
	_hand_gun()


## The body carries a plain gun cut down for the distance; here it is close, so it gets every part of
## the real one and everything mounted on it.
func _hand_gun() -> void:
	for child in _soldier.get_children():
		if not child is SoldierGun:
			continue
		var held := child as SoldierGun
		if is_instance_valid(_dressed) and _dressed.get_meta(&"key") == _gun.key and _dressed.get_parent() == held:
			return
		if is_instance_valid(_dressed):
			_dressed.queue_free()
		for piece in held.get_children():
			(piece as Node3D).visible = false
		_dressed = Node3D.new()
		_dressed.set_meta(&"key", _gun.key)
		held.add_child(_dressed)
		Studio.dress(_dressed, Viewmodel.model_for(_gun))
		_dressed.position = Vector3.ZERO


# ---------------------------------------------------------------- the gun

## One gun on its own. Call look_at_part() or look_whole() to place the camera.
func show_gun(gun: WeaponData) -> void:
	var fresh := _gun == null or not _spin.visible or String(_gun.id) != String(gun.id)
	_gun = gun
	if _soldier:
		_soldier.visible = false
	_spin.visible = true
	_box = Studio.dress(_model, Viewmodel.model_for(gun))
	_floor.position.y = -0.3
	_floor_material.set_shader_parameter(&"reach", 1.7)
	_floor_material.set_shader_parameter(&"contact_width", 0.11)
	_floor_material.set_shader_parameter(&"contact_b", Vector4.ZERO)
	if fresh:
		_by_hand = Vector2.ZERO


## The whole gun, filling this share of the picture's width, its middle moved by "shift" (shares of the
## picture, right and up).
func look_whole(fills: float, shift: Vector2, soft: bool = true) -> void:
	var long := maxf(_box.size.z, 0.34)
	var across := tan(deg_to_rad(GUN_FOV) * 0.5) * _aspect()
	var far := long * 0.5 / (across * fills) + _box.size.x
	_frame(Vector3.ZERO, far, SIDE + 0.32, 0.1, shift, soft)
	_dof_material.set_shader_parameter(&"sharp", maxf(long * 0.26, 0.12))
	_dof_material.set_shader_parameter(&"falloff", 0.6)


## Glide to a place on the gun and turn the gun so that it is well seen there.
func look_at_part(point: Vector3, yaw: float, tilt: float, far: float, shift: Vector2) -> void:
	var turned := Basis(Vector3.RIGHT, tilt) * Basis(Vector3.UP, yaw)
	_frame(turned * (point + _model.position), far, yaw, tilt, shift, true)
	_dof_material.set_shader_parameter(&"sharp", 0.075)
	_dof_material.set_shader_parameter(&"falloff", 0.4)


func _frame(point: Vector3, far: float, yaw: float, tilt: float, shift: Vector2, soft: bool) -> void:
	var up := tan(deg_to_rad(GUN_FOV) * 0.5)
	var aside := Vector3(-shift.x * 2.0 * far * up * _aspect(), -shift.y * 2.0 * far * up, 0.0)
	_dof_material.set_shader_parameter(&"blur", 0.011 if soft else 0.0)
	_go({"from": point + aside + Vector3(0.0, far * 0.16, far), "to": point + aside, "yaw": yaw, "tilt": tilt,
			"fov": GUN_FOV}, true)


func _go(to: Dictionary, glide: bool) -> void:
	_want = to
	_was = _now.duplicate()
	_glide = 0.0 if glide and is_visible_in_tree() else 1.0
	_step(0.0)


## True once the camera has arrived.
func is_still() -> bool:
	return _glide >= 1.0


## Jump to where the glide is going.
func arrive() -> void:
	_glide = 1.0
	_step(0.0)


## Where a point of the gun (in its own space) is on this control.
func on_screen(point: Vector3) -> Vector2:
	var at := _model.global_transform * point
	return camera.unproject_position(at) * size / Vector2(viewport.size)


func _step(delta: float) -> void:
	if _want.is_empty():
		return
	_glide = minf(_glide + delta / GLIDE, 1.0)
	var t := _glide * _glide * (3.0 - 2.0 * _glide)
	_now.from = (_was.from as Vector3).lerp(_want.from, t)
	_now.to = (_was.to as Vector3).lerp(_want.to, t)
	_now.yaw = lerp_angle(_was.yaw, _want.yaw, t)
	_now.tilt = lerpf(_was.tilt, _want.tilt, t)
	_now.fov = lerpf(_was.fov, _want.fov, t)
	camera.fov = _now.fov
	camera.position = _now.from
	camera.basis = Basis.looking_at((_now.to as Vector3) - (_now.from as Vector3))
	_dof_material.set_shader_parameter(&"focus", (_now.from as Vector3).distance_to(_now.to))


func _process(delta: float) -> void:
	if not is_visible_in_tree():
		return
	_step(delta)
	if _spin.visible:
		# It breathes a little, so the lamps' shapes move on the steel.
		var sway := sin(Time.get_ticks_msec() * 0.0004) * 0.045
		_spin.basis = Basis(Vector3.RIGHT, _now.tilt + _by_hand.y) * Basis(Vector3.UP, _now.yaw + _by_hand.x + sway)
		var half := _box.size.z * 0.5 * absf(sin(_spin.basis.get_euler().y))
		_floor_material.set_shader_parameter(&"contact_a", Vector4(0.0, 0.0, maxf(half - 0.06, 0.0), 0.5))
	elif _soldier:
		_soldier.show_state(_state, delta)
		_hand_gun()


# ---------------------------------------------------------------- the screen

func _aspect() -> float:
	return size.x / maxf(size.y, 1.0)


## Drawn at the screen's own sharpness, not at the 1280x720 the menus are laid out in.
func _fit() -> void:
	if size.x < 1.0 or size.y < 1.0:
		return
	var scale_to := get_screen_transform().get_scale().x if is_inside_tree() else 1.0
	scale_to = clampf(scale_to, 0.5, WIDEST / size.x)
	viewport.size = Vector2i(size * scale_to)
	for material: ShaderMaterial in [_wall_material, _floor_material]:
		material.set_shader_parameter(&"screen_aspect", _aspect())


func _on_visibility() -> void:
	viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS if is_visible_in_tree() else SubViewport.UPDATE_DISABLED


## Turn the gun on show by hand, by this much mouse movement.
func turn(by: Vector2) -> void:
	_by_hand.x += by.x * DRAG
	_by_hand.y = clampf(_by_hand.y + by.y * DRAG * 0.5, -0.5, 0.5)


## Put the gun back the way the workshop set it.
func let_go() -> void:
	_by_hand = Vector2.ZERO
