extends Node3D
## The muzzle flash: a new picture, turn and size every shot for a frame or two, a warm light
## on near walls, a glow on the gun and hands, and smoke that curls up once a burst is over.
## Sits at the muzzle, -Z along the barrel. Call update() every frame.

const T := preload("res://fx/textures.gd")
const FLASH := preload("res://fx/muzzle.gdshader")
const SMOKE := preload("res://fx/muzzle_smoke.gdshader")

## Sizes by WeaponData.Group: rifle, SMG, machine gun, sniper, shotgun, pistol, launcher, special.
const SIZES: Array[float] = [1.0, 0.8, 1.2, 1.5, 1.6, 0.65, 1.3, 0.0]

const FLASH_SECONDS := 0.034
const LIGHT_SECONDS := 0.052
const LIGHT_ENERGY := 2.8
## The gun and hands are drawn on this layer. The lamp skips them: it would gild the whole gun.
const HELD_LAYER := 2
const WISPS := 10
const WISP_SECONDS := 1.1

## Where smoke lives, so it drifts free of the gun.
var smoke_parent: Node3D

var _front: MeshInstance3D
var _sides: Array[MeshInstance3D] = []
var _light := OmniLight3D.new()
var _wisps: Array[MeshInstance3D] = []
var _age_of := PackedFloat32Array()
var _move := PackedVector3Array()
var _fade := PackedFloat32Array()
var _size := PackedFloat32Array()
var _next := 0
var _age := 99.0
var _fresh := false
var _glowing := false
## A muzzle brake throws the flame out to both sides.
var side_jets := false
var _jets: Array[MeshInstance3D] = []
var _strength := 1.0
## Builds with each shot; after the last one it is spent as smoke.
var _heat := 0.0
var _wait := 0.0
var _rng := RandomNumberGenerator.new()


static func size_for(group: int) -> float:
	return SIZES[group]


func _ready() -> void:
	_front = _card(_quad(false), _material(FLASH, T.MUZZLE), self)
	for i in 2:
		var side := _card(_quad(true), _material(FLASH, T.MUZZLE), self)
		(side.material_override as ShaderMaterial).set_shader_parameter(&"edge_fade", 1.0)
		_sides.append(side)
	for i in 2:
		var jet := _card(_quad(true), _material(FLASH, T.MUZZLE), self)
		(jet.material_override as ShaderMaterial).set_shader_parameter(&"edge_fade", 1.0)
		_jets.append(jet)
	_light.light_color = Color(1.0, 0.66, 0.32)
	_light.omni_attenuation = 1.5
	_light.light_specular = 0.35
	_light.shadow_enabled = false
	_light.light_cull_mask = 0xFFFFF & ~HELD_LAYER
	_light.position = Vector3(-0.04, 0.06, -0.06)
	_light.visible = false
	add_child(_light)
	for i in WISPS:
		_wisps.append(_card(_quad(false), _material(SMOKE, T.SPRITES), smoke_parent if smoke_parent else self))
	_age_of.resize(WISPS)
	_move.resize(WISPS)
	_fade.resize(WISPS)
	_size.resize(WISPS)
	_age_of.fill(WISP_SECONDS)


## The weapon's field of view, if it is not the shader's own default.
func set_view_fov(fov: float) -> void:
	var cards: Array[MeshInstance3D] = [_front]
	cards.append_array(_sides)
	cards.append_array(_jets)
	cards.append_array(_wisps)
	for card in cards:
		(card.material_override as ShaderMaterial).set_shader_parameter(&"view_fov", fov)


## A shot. size comes from size_for(); aim (0 to 1) shrinks it so the target stays visible.
func fire(size: float, aim: float) -> void:
	if size <= 0.0:
		return
	_age = 0.0
	_fresh = true
	_strength = lerpf(1.0, 0.55, aim)
	var scale_now := size * lerpf(1.0, 0.5, aim) * _rng.randf_range(0.8, 1.2)
	# Aimed, the flame stays under the sight line: the man being shot at must not be hidden by it.
	var lift := -0.022 * aim
	_front.position = Vector3(0.0, lift, -0.04 * size)
	_front.rotation.z = _rng.randf() * TAU
	_front.scale = Vector3.ONE * 0.25 * scale_now
	_show_cell(_front, _rng.randi() % 16)
	var roll := _rng.randf_range(-0.4, 0.4)
	for i in 2:
		var side := _sides[i]
		side.position = Vector3(0.0, lift, 0.0)
		side.rotation = Vector3(0.0, 0.0, roll + PI * 0.5 * i)
		var long := 0.35 * scale_now * _rng.randf_range(0.8, 1.3)
		side.scale = Vector3(0.25 * scale_now, 0.25 * scale_now, long)
		_show_cell(side, 16 + _rng.randi() % 16)
	for i in 2:
		var jet := _jets[i]
		jet.position = Vector3(0.0, lift, -0.01)
		jet.rotation = Vector3(0.0, (1.25 if i == 0 else -1.25), _rng.randf_range(-0.3, 0.3))
		jet.scale = Vector3(0.18, 0.18, 0.24 * _rng.randf_range(0.8, 1.25)) * scale_now
		_show_cell(jet, 16 + _rng.randi() % 16)
	_light.omni_range = 4.5 * sqrt(size)
	_heat = minf(_heat + size, 24.0)
	_wait = 0.14
	# A breath of gas thrown forward.
	_spawn(Vector3(_rng.randf_range(-0.05, 0.05), 0.07, _rng.randf_range(-0.5, -0.25)), 0.12 * size, lerpf(0.16, 0.05, aim),
			T.PUFF_A)


func update(delta: float) -> void:
	# The first frame after a shot always shows, however long it took.
	if _fresh:
		_fresh = false
	else:
		_age += delta
	var on := _age < FLASH_SECONDS
	_front.visible = on
	for side in _sides:
		side.visible = on
	for jet in _jets:
		jet.visible = on and side_jets
		(jet.material_override as ShaderMaterial).set_shader_parameter(&"strength", _strength)
	(_front.material_override as ShaderMaterial).set_shader_parameter(&"strength", _strength * 1.25)
	for side in _sides:
		(side.material_override as ShaderMaterial).set_shader_parameter(&"strength", _strength)
	_light.visible = _age < LIGHT_SECONDS
	var left := _strength * clampf(1.0 - 0.7 * _age / LIGHT_SECONDS, 0.0, 1.0)
	_light.light_energy = LIGHT_ENERGY * left
	if _light.visible or _glowing:
		_glowing = _light.visible
		RenderingServer.global_shader_parameter_set(&"muzzle_glow", left if _glowing else 0.0)
		if smoke_parent:
			RenderingServer.global_shader_parameter_set(&"muzzle_at", smoke_parent.to_local(global_position))

	# The barrel smokes after the burst, longer after a longer one.
	_wait -= delta
	if _wait <= 0.0 and _heat > 0.0:
		if _heat >= 3.0:
			_spawn(Vector3(_rng.randf_range(-0.012, 0.012), _rng.randf_range(0.07, 0.11), -0.02), 0.16,
					0.3 + minf(_heat, 16.0) * 0.03, T.WISP)
		_heat = maxf(_heat - 2.2, 0.0)
		_wait = 0.19
	for i in WISPS:
		_age_of[i] = minf(_age_of[i] + delta, WISP_SECONDS)
		var life := _age_of[i] / WISP_SECONDS
		var wisp := _wisps[i]
		wisp.visible = life < 1.0
		if not wisp.visible:
			continue
		wisp.position += _move[i] * delta
		_move[i] *= exp(-2.0 * delta)
		_move[i].y += 0.09 * delta
		wisp.scale = Vector3.ONE * _size[i] * (0.5 + 1.6 * sqrt(life))
		var material := wisp.material_override as ShaderMaterial
		material.set_shader_parameter(&"strength", _fade[i] * (1.0 - life) * minf(life * 10.0, 1.0))
		material.set_shader_parameter(&"cell", float(int(material.get_meta(&"row")) + mini(int(life * 16.0), 15)))


func _spawn(velocity: Vector3, size: float, fade: float, row: int) -> void:
	var wisp := _wisps[_next]
	var parent := wisp.get_parent() as Node3D
	_age_of[_next] = 0.0
	_move[_next] = velocity
	_fade[_next] = fade
	_size[_next] = size
	wisp.position = parent.to_local(global_position) + Vector3(0.0, size * 0.3 if row == T.WISP else 0.0, -0.03)
	wisp.rotation.z = _rng.randf_range(-0.3, 0.3) if row == T.WISP else _rng.randf() * TAU
	(wisp.material_override as ShaderMaterial).set_meta(&"row", row)
	_next = (_next + 1) % WISPS


func _show_cell(card: MeshInstance3D, cell: int) -> void:
	(card.material_override as ShaderMaterial).set_shader_parameter(&"cell", float(cell))


func _material(shader: Shader, picture: Texture2D) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = shader
	material.set_shader_parameter(&"atlas", picture)
	material.set_meta(&"row", T.PUFF_A)
	return material


func _card(mesh: Mesh, material: Material, parent: Node3D) -> MeshInstance3D:
	var card := MeshInstance3D.new()
	card.mesh = mesh
	card.material_override = material
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.extra_cull_margin = 2.0
	card.visible = false
	parent.add_child(card)
	return card


## A unit square: facing the eye, or lying along the barrel with the picture's left at the muzzle.
func _quad(along: bool) -> ArrayMesh:
	var verts := PackedVector3Array()
	var uvs := PackedVector2Array()
	var normals := PackedVector3Array()
	for uv: Vector2 in [Vector2(0, 0), Vector2(1, 0), Vector2(1, 1), Vector2(0, 0), Vector2(1, 1), Vector2(0, 1)]:
		verts.append(Vector3(0.0, 0.5 - uv.y, -uv.x) if along else Vector3(uv.x - 0.5, 0.5 - uv.y, 0.0))
		uvs.append(uv)
		normals.append(Vector3.RIGHT if along else Vector3.BACK)
	var arrays := []
	arrays.resize(Mesh.ARRAY_MAX)
	arrays[Mesh.ARRAY_VERTEX] = verts
	arrays[Mesh.ARRAY_TEX_UV] = uvs
	arrays[Mesh.ARRAY_NORMAL] = normals
	var mesh := ArrayMesh.new()
	mesh.add_surface_from_arrays(Mesh.PRIMITIVE_TRIANGLES, arrays)
	return mesh
