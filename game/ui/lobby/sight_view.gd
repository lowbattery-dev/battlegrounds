extends Control
## The workshop's look through the sight: the real aim picture, hands, gun, glass and telescope as in a
## fight, before a wall of the range with targets at ten and twenty-five metres.

const Puppet := preload("res://match/puppet.gd")
const Scope := preload("res://ui/scope.gd")
const WALL := preload("res://ui/lobby/range_wall.gdshader")

var _viewport := SubViewport.new()
var _picture := TextureRect.new()
var _holder: Player
var _scope: HudWidget
var _state := BodyState.new()


func _ready() -> void:
	set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	mouse_filter = Control.MOUSE_FILTER_STOP
	_picture.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
	_picture.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
	add_child(_picture)
	_viewport.own_world_3d = true
	_viewport.msaa_3d = Viewport.MSAA_2X
	add_child(_viewport)
	_picture.texture = _viewport.get_texture()
	_build_wall()


func _build_wall() -> void:
	var sky := ProceduralSkyMaterial.new()
	sky.sky_top_color = Color(0.3, 0.45, 0.68)
	sky.sky_horizon_color = Color(0.72, 0.68, 0.62)
	sky.ground_horizon_color = Color(0.45, 0.4, 0.34)
	sky.ground_bottom_color = Color(0.2, 0.18, 0.15)
	var around := Sky.new()
	around.sky_material = sky
	var air := Environment.new()
	air.background_mode = Environment.BG_SKY
	air.sky = around
	air.ambient_light_source = Environment.AMBIENT_SOURCE_SKY
	air.tonemap_mode = Environment.TONE_MAPPER_FILMIC
	var world := WorldEnvironment.new()
	world.environment = air
	_viewport.add_child(world)
	var sun := DirectionalLight3D.new()
	sun.rotation_degrees = Vector3(-38.0, -32.0, 0.0)
	sun.light_color = Color(1.0, 0.94, 0.84)
	sun.light_energy = 1.2
	_viewport.add_child(sun)
	_surface(Vector2(36.0, 7.0), Vector3(0.0, 3.5, -25.0), Basis.IDENTITY, 0)
	_surface(Vector2(36.0, 30.0), Vector3(0.0, 0.0, -10.0), Basis(Vector3.RIGHT, -PI * 0.5), 1)
	# A man-sized plate ten metres out, and three at the wall.
	for at: Vector3 in [Vector3(2.1, 0.0, -10.0), Vector3(-3.0, 0.0, -24.8), Vector3(0.0, 0.0, -24.8), Vector3(3.4, 0.0, -24.8)]:
		_surface(Vector2(0.55, 1.75), at + Vector3(0.0, 0.875, 0.0), Basis.IDENTITY, 2)


func _surface(size_of: Vector2, at: Vector3, turned: Basis, kind: int) -> void:
	var quad := QuadMesh.new()
	quad.size = size_of
	var material := ShaderMaterial.new()
	material.shader = WALL
	material.set_shader_parameter(&"kind", kind)
	material.set_shader_parameter(&"size_of", size_of)
	var node := MeshInstance3D.new()
	node.mesh = quad
	node.material_override = material
	node.transform = Transform3D(turned, at)
	_viewport.add_child(node)


## Raise the sights of this gun.
func open(gun: WeaponData) -> void:
	_fit()
	if _holder == null:
		_holder = Puppet.make()
		_viewport.add_child(_holder)
		_holder.camera.current = true
		_scope = Scope.new()
		add_child(_scope)
		_scope.bind(_holder)
	var slot := 1 if Arsenal.is_secondary(gun) else 0
	_holder.give(slot, gun)
	_holder.draw_now(slot)
	_state.gun = gun.key
	_state.aim = 0.0
	_state.at = Vector3.ZERO
	_state.on_ground = true
	_state.gun_state = Weapon.State.READY
	_holder.pose(_state, 0.016)
	_viewport.render_target_update_mode = SubViewport.UPDATE_ALWAYS


func shut() -> void:
	_viewport.render_target_update_mode = SubViewport.UPDATE_DISABLED


func _fit() -> void:
	var scale_to := clampf(get_screen_transform().get_scale().x, 0.5, 1920.0 / maxf(size.x, 1.0))
	_viewport.size = Vector2i(size * scale_to)


func _process(delta: float) -> void:
	if not is_visible_in_tree() or _holder == null:
		return
	# Up into the aim as fast as this gun really comes up, after a moment to see it from the hip.
	_state.aim = move_toward(_state.aim, 1.0, delta / maxf(minf(_holder.weapon.data.aim_time, 1.0), 0.1))
	_holder.aim = _state.aim
	_holder.pose(_state, delta)


func _draw() -> void:
	draw_rect(Rect2(Vector2.ZERO, size), HudStyle.INK)
