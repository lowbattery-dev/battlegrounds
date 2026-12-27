extends Node3D
## The attachments that do something while a fight runs: every laser's beam and dot and every lamp's
## light, the player's and the enemy's, the bipod's legs, and the side flames of a muzzle brake.
## One of these hangs under the telescope widget, so it lives exactly as long as a match's screen.

const AttachModels := preload("res://weapons/attachments/attach_models.gd")
const GunView := preload("res://weapons/viewmodel/gun_view.gd")
const LASER_REACH := 80.0
## Laser rays see the world and bodies, as bullets do.
const LASER_MASK := 0b101
const BEAM_COLOUR := Color(1.0, 0.06, 0.03)
## Only the nearest few enemy lamps are lit: each light costs the little graphics chip.
const LAMPS := 3
## Where a lamp or laser sits on a fighter whose gun is not on screen: right, down and ahead of the eyes.
const HELD_AT := Vector3(0.13, -0.17, -0.45)
## Seconds for bipod legs to swing down or back.
const LEGS := 0.22

var player: Player

var _lasers: Array[Array] = []
var _lamps: Array[SpotLight3D] = []
var _dot_look := _glow(1.0)
var _beam_look := _glow(0.10)
var _legs := 0.0
var _holed: Array[ShaderMaterial] = []
var _holed_for := &""


func _ready() -> void:
	process_priority = 110


func _process(delta: float) -> void:
	var lasers := 0
	var lamps := 0
	for node in get_tree().get_nodes_in_group(&"fighters"):
		var fighter := node as Fighter
		if fighter == null or not _is_up(fighter):
			continue
		var fitted := fighter.weapon.data.fitted
		if &"laser" in fitted:
			_show_laser(fighter, lasers)
			lasers += 1
		if &"lamp" in fitted and lamps < LAMPS:
			_show_lamp(fighter, lamps)
			lamps += 1
	for i in range(lasers, _lasers.size()):
		for part: MeshInstance3D in _lasers[i]:
			part.visible = false
	for i in range(lamps, _lamps.size()):
		_lamps[i].visible = false
	if is_instance_valid(player) and player.weapon.data:
		_swing_legs(delta)
		_open_glass()
		var muzzle: Variant = player.viewmodel.get("_muzzle")
		if muzzle:
			muzzle.side_jets = &"brake" in player.weapon.data.fitted


## Alive, with the gun in the hands and not on its way out or in.
func _is_up(fighter: Fighter) -> bool:
	if fighter.weapon == null or fighter.weapon.data == null or fighter.health.dead or not fighter.is_inside_tree():
		return false
	return not fighter.weapon.state in [Weapon.State.LOWERING, Weapon.State.RAISING]


## Where the thing on this fighter's gun is, and which way it points.
func _from(fighter: Fighter) -> Transform3D:
	var ray: Transform3D = fighter.weapon.get_muzzle_ray.call()
	var at := ray * HELD_AT
	if fighter == player:
		var emit := _on_screen()
		if emit != Vector3.ZERO:
			at = emit
	elif fighter.get("body") is SoldierBody:
		at = (fighter.get("body") as SoldierBody).muzzle()
	return Transform3D(ray.basis, at)


## The player's gun is drawn with its own field of view: where its laser or lamp appears to be in the world.
func _on_screen() -> Vector3:
	var gun: Node3D = player.viewmodel.get("_gun")
	var model := AttachModels.model(player.weapon.data)
	if gun == null or not model.hinges.has(&"emit") or not player.viewmodel.visible:
		return Vector3.ZERO
	var seen: Vector3 = gun.transform * (model.hinges[&"emit"] as Vector3)
	var widen := tan(deg_to_rad(player.camera.fov) * 0.5) / tan(deg_to_rad(Viewmodel.VIEW_FOV) * 0.5)
	return player.camera.global_transform * Vector3(seen.x * widen, seen.y * widen, seen.z)


func _show_laser(fighter: Fighter, index: int) -> void:
	while _lasers.size() <= index:
		var dot := _card(QuadMesh.new(), _dot_look)
		var beam := _card(BoxMesh.new(), _beam_look)
		_lasers.append([dot, beam])
	var ray: Transform3D = fighter.weapon.get_muzzle_ray.call()
	var aim := -ray.basis.z
	var query := PhysicsRayQueryParameters3D.create(ray.origin, ray.origin + aim * LASER_REACH, LASER_MASK, [fighter.get_rid()])
	var found := get_world_3d().direct_space_state.intersect_ray(query)
	var end: Vector3 = found.position - aim * 0.02 if found else ray.origin + aim * LASER_REACH
	var start := _from(fighter).origin
	var dot: MeshInstance3D = _lasers[index][0]
	var beam: MeshInstance3D = _lasers[index][1]
	var camera := get_viewport().get_camera_3d()
	# The dot keeps a size the eye can find near and far.
	var size := 0.012 + camera.global_position.distance_to(end) * 0.0016
	dot.visible = not found.is_empty()
	dot.global_transform = Transform3D(camera.global_basis.scaled_local(Vector3(size, size, 1.0)), end)
	var along := end - start
	var long := along.length()
	beam.visible = long > 0.4 and not fighter.sprinting
	if beam.visible:
		var basis := Basis.looking_at(along, Vector3.UP if absf(along.normalized().y) < 0.99 else Vector3.RIGHT)
		beam.global_transform = Transform3D(basis.scaled_local(Vector3(0.0022, 0.0022, long)), start + along * 0.5)


func _show_lamp(fighter: Fighter, index: int) -> void:
	while _lamps.size() <= index:
		var light := SpotLight3D.new()
		light.light_color = Color(1.0, 0.95, 0.85)
		light.spot_range = 22.0
		light.spot_angle = 24.0
		light.spot_angle_attenuation = 0.7
		light.spot_attenuation = 0.8
		light.light_energy = 5.0
		light.shadow_enabled = false
		# Not on the hands and gun: it would bleach them.
		light.light_cull_mask = 0xFFFFF & ~GunView.HELD_LAYER
		add_child(light)
		_lamps.append(light)
	_lamps[index].visible = true
	var from := _from(fighter)
	# Just ahead of the muzzle, so the gun's own owner is never in the cone.
	_lamps[index].global_transform = Transform3D(from.basis, from.origin - from.basis.z * 0.15)


func _swing_legs(delta: float) -> void:
	var view: Variant = player.viewmodel.get("_view")
	if view == null or not view.parts.has(&"bipod_l"):
		_legs = 0.0
		return
	_legs = move_toward(_legs, 1.0 if Attachments.bipod_stands(player) else 0.0, delta / LEGS)
	var pivot: Vector3 = view.model.hinges.get(&"bipod_pivot", Vector3.ZERO)
	var share := smoothstep(0.0, 1.0, _legs)
	for side: Array in [[&"bipod_l", -1.0], [&"bipod_r", 1.0]]:
		# Down and a little forward, and apart from each other.
		var turn := Basis(Vector3.BACK, 0.28 * side[1] * share) * Basis(Vector3.RIGHT, 1.72 * share)
		var at := pivot + Vector3(0.0215 * side[1], 0.0, 0.0)
		(view.parts[side[0]] as Node3D).transform = Transform3D(turn, at - turn * at)


## With the eye in a short scope, nothing further off than the scope is drawn inside its glass: not
## the gun, not the hand under it (see skin.gdshader).
func _open_glass() -> void:
	var fitted := player.weapon.data.fitted
	var looking := player.aim > 0.9 and (&"scope2x" in fitted or &"scope3x" in fitted)
	var held := player.weapon.data.key if looking else &""
	if held == _holed_for:
		return
	_holed_for = held
	_close_glass()
	if not looking:
		return
	# The eyepiece as seen, and everything past the front of the scope.
	var hole := Vector2(0.2, AttachModels.model(player.weapon.data).eye_relief + 0.1)
	for node: MeshInstance3D in player.viewmodel.find_children("*", "MeshInstance3D", true, false):
		var skin := node.material_override as ShaderMaterial
		if skin and skin not in _holed:
			skin.set_shader_parameter(&"scope_hole", hole)
			_holed.append(skin)


func _close_glass() -> void:
	for skin in _holed:
		skin.set_shader_parameter(&"scope_hole", Vector2.ZERO)
	_holed.clear()


func _exit_tree() -> void:
	_close_glass()


func _card(mesh: Mesh, look: Material) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = look
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	node.extra_cull_margin = 2.0
	add_child(node)
	return node


static func _glow(strength: float) -> StandardMaterial3D:
	var look := StandardMaterial3D.new()
	look.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	look.albedo_color = Color(BEAM_COLOUR, strength)
	look.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	look.blend_mode = BaseMaterial3D.BLEND_MODE_ADD
	look.cull_mode = BaseMaterial3D.CULL_DISABLED
	look.disable_fog = true
	return look
