extends Node3D
## Muzzle flash, its brief warm light, and the wisps of smoke that follow. Sits at the muzzle.

const FLASH_SHADER := preload("res://weapons/viewmodel/flash.gdshader")
const SOFT_SHADER := preload("res://weapons/viewmodel/soft.gdshader")
const STARS: Array[Mesh] = [
	preload("res://weapons/viewmodel/meshes/flash_star.res"),
	preload("res://weapons/viewmodel/meshes/flash_cross.res"),
	preload("res://weapons/viewmodel/meshes/flash_burst.res"),
]
const PLUME := preload("res://weapons/viewmodel/meshes/flash_plume.res")
const CARD := preload("res://weapons/viewmodel/meshes/card.res")

const FLASH_SECONDS := 0.035
const LIGHT_SECONDS := 0.06
const LIGHT_ENERGY := 2.4
const PUFFS := 6
const PUFF_SECONDS := 0.55

## Where puffs live, so they drift free of the gun.
var smoke_parent: Node3D

var _material := ShaderMaterial.new()
var _stars: Array[MeshInstance3D] = []
var _plume: MeshInstance3D
var _light := OmniLight3D.new()
var _puffs: Array[MeshInstance3D] = []
var _puff_age := PackedFloat32Array()
var _puff_velocity := PackedVector3Array()
var _puff_fade := PackedFloat32Array()
var _next := 0
var _age := 99.0
var _fresh := false
var _strength := 1.0
var _rng := RandomNumberGenerator.new()


func _ready() -> void:
	_material.shader = FLASH_SHADER
	for i in 2:
		_stars.append(_card(STARS[i], _material, self))
	_plume = _card(PLUME, _material, self)
	_light.light_color = Color(1.0, 0.68, 0.34)
	_light.omni_range = 4.5
	_light.omni_attenuation = 1.4
	_light.light_specular = 0.3
	_light.shadow_enabled = false
	_light.position = Vector3(-0.04, 0.05, -0.05)
	add_child(_light)
	for i in PUFFS:
		var material := ShaderMaterial.new()
		material.shader = SOFT_SHADER
		material.set_shader_parameter(&"puff", 1.0)
		material.set_shader_parameter(&"seed", i * 7.3)
		_puffs.append(_card(CARD, material, smoke_parent))
	_puff_age.resize(PUFFS)
	_puff_velocity.resize(PUFFS)
	_puff_fade.resize(PUFFS)
	_puff_age.fill(PUFF_SECONDS)
	_show(false)
	_light.visible = false


func _card(mesh: Mesh, material: Material, parent: Node3D) -> MeshInstance3D:
	var card := MeshInstance3D.new()
	card.mesh = mesh
	card.material_override = material
	card.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	card.extra_cull_margin = 2.0
	card.visible = false
	parent.add_child(card)
	return card


## A new flash. aim shrinks it, so it does not hide the target.
func fire(aim: float) -> void:
	_age = 0.0
	_fresh = true
	_strength = lerpf(1.0, 0.55, aim)
	var size := lerpf(1.0, 0.85, aim) * _rng.randf_range(0.8, 1.2)
	# Aimed, the flame licks up round the front sight so it can still be seen.
	var lift := 0.034 * aim
	var first := _rng.randi() % STARS.size()
	for i in _stars.size():
		var star := _stars[i]
		star.mesh = STARS[(first + i) % STARS.size()]
		star.position = Vector3(0.0, lift, -0.015 - 0.045 * i)
		star.rotation = Vector3(_rng.randf_range(-0.3, 0.3), _rng.randf_range(-0.3, 0.3), _rng.randf() * TAU)
		star.scale = Vector3.ONE * size * (1.0 if i == 0 else 0.6)
	_plume.rotation.z = _rng.randf() * TAU
	_plume.scale = Vector3(size, size, size * _rng.randf_range(0.7, 1.35))
	_puff(aim)


func _puff(aim: float) -> void:
	var puff := _puffs[_next]
	_puff_age[_next] = 0.0
	_puff_fade[_next] = lerpf(0.2, 0.07, aim)
	_puff_velocity[_next] = Vector3(_rng.randf_range(-0.05, 0.05), _rng.randf_range(0.05, 0.12), _rng.randf_range(-0.22, -0.1))
	puff.position = smoke_parent.to_local(global_position) + Vector3(0.0, 0.0, -0.04)
	puff.rotation.z = _rng.randf() * TAU
	_next = (_next + 1) % PUFFS


func update(delta: float) -> void:
	# The first frame after a shot always shows, however long it took.
	if _fresh:
		_fresh = false
	else:
		_age += delta
	_show(_age < FLASH_SECONDS)
	_material.set_shader_parameter(&"strength", _strength)
	_light.visible = _age < LIGHT_SECONDS
	_light.light_energy = LIGHT_ENERGY * _strength * clampf(1.0 - _age / LIGHT_SECONDS, 0.0, 1.0)
	for i in PUFFS:
		var puff := _puffs[i]
		_puff_age[i] = minf(_puff_age[i] + delta, PUFF_SECONDS)
		var life := _puff_age[i] / PUFF_SECONDS
		puff.visible = life < 1.0
		if puff.visible:
			puff.position += _puff_velocity[i] * delta
			puff.scale = Vector3.ONE * lerpf(0.04, 0.19, sqrt(life))
			var fade := _puff_fade[i] * (1.0 - life) * minf(life * 8.0, 1.0)
			(puff.material_override as ShaderMaterial).set_shader_parameter(&"strength", fade)


func _show(on: bool) -> void:
	for star in _stars:
		star.visible = on
	_plume.visible = on


## Draw everything once, unseen, so the first real shot does not stall while shaders compile.
func warm_up() -> void:
	_age = 0.0
	_fresh = true
	_strength = 0.002
	_puff(0.0)
	_puff_fade[_next - 1] = 0.002
