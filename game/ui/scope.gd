extends HudWidget
## Looking through a telescopic sight: the dark tube all round, one round glass with the rifle's
## own reticle, and a thin breath line for holding it steady. Mounted sights look through here too: the
## four-times scope, the variable zoom (the wheel changes it) and the heat sight, which paints warm bodies.

const Gadgets := preload("res://weapons/attachments/gadgets.gd")
const SHADER := preload("res://ui/scope.gdshader")
## Which reticle each rifle has; see the shader.
const RETICLES := {&"dragunov": 0, &"wa2000": 1, &"l96a1": 2, &"psg1": 3, &"intervention": 1, &"barrett": 2}
## And each mounted one.
const MOUNTED := {&"scope4x": 4, &"vzoom": 5, &"heat": 6}
const HEAT := preload("res://weapons/attachments/heat_body.gdshader")
## The glass comes in once the eye is this far into aiming.
const AT := 0.85
const FADE := 0.08
const METER := Vector2(150.0, 2.0)
## How far the eyepiece shadow trails a swing, and how fast it settles back.
const TRAIL := 0.012
const SETTLE := 7.0
const Hints := preload("res://ui/controls_hint.gd")

var _glass := ColorRect.new()
var _meter := Control.new()
var _material := ShaderMaterial.new()
var _shown := 0.0
var _looking := false
var _winded := false
var _drawn := []
var _eye := Vector2.ZERO
var _last_look := Vector2.ZERO
## Which of the two magnifications a variable sight is at.
var _close := false
var _heat := ShaderMaterial.new()
var _warm: Array[MeshInstance3D] = []
## 0 the rifle's own tube, 1 a mounted sight's round eyepiece, 2 the heat sight's square one.
var _frame := 0
var _label := ""
var _gadgets: Node3D


func _ready() -> void:
	_gadgets = Gadgets.new()
	add_child(_gadgets)
	# After the player, so the gun it shows again every frame stays hidden behind the glass.
	process_priority = 100
	_material.shader = SHADER
	_heat.shader = HEAT
	_heat.render_priority = 1
	for part: Control in [_glass, _meter]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(part)
	_glass.material = _material
	_glass.visible = false
	_meter.draw.connect(_draw_meter)


func _process(delta: float) -> void:
	_gadgets.player = player if has_player() else null
	var looking := has_player() and player.weapon.data.scoped and player.aim > AT
	if looking != _looking:
		_looking = looking
		if looking:
			_last_look = Vector2(player.yaw, player.pitch)
			var mark := _reticle(player.weapon.data)
			_material.set_shader_parameter(&"reticle", mark)
			_close = false
			_label = ""
			_frame = _frame_of(player.weapon.data)
			_material.set_shader_parameter(&"frame", _frame)
			if mark == MOUNTED[&"vzoom"]:
				_zoom(false)
		Sfx.play(&"scope_in" if looking else &"scope_out")
	_shown = move_toward(_shown, 1.0 if looking else 0.0, delta / FADE)
	# The heat sight cuts in and out: its paint is a flat colour that must never be seen bare.
	var heat: bool = _material.get_shader_parameter(&"reticle") == MOUNTED[&"heat"]
	if heat:
		_shown = 1.0 if looking else 0.0
	if heat and looking:
		if not get_tree().node_added.is_connected(_on_node_added):
			_warm_up()
	else:
		_cool_down()
	_glass.visible = _shown > 0.0
	_glass.modulate.a = _shown
	if looking and _shown >= 1.0:
		player.viewmodel.visible = false
	if looking:
		var look := Vector2(player.yaw, player.pitch)
		_eye = (_eye + (look - _last_look) * TRAIL).limit_length(0.12).lerp(Vector2.ZERO, 1.0 - exp(-SETTLE * delta))
		_last_look = look
		_material.set_shader_parameter(&"eye", _eye)
		if player.holding_breath:
			Hints.mark(&"breath")
	var now := []
	if looking:
		var share := clampf(player.breath / Player.BREATH_SECONDS, 0.0, 1.0)
		# Out of breath until half is back, as the player counts it.
		_winded = share <= 0.0 or (_winded and share <= 0.5)
		now = [snappedf(share, 0.005), player.holding_breath, _winded, not Hints.is_done(&"breath")]
	if looking and player.weapon.data.sway <= 0.0:
		now = []
	if _label != "" and looking:
		now = now if not now.is_empty() else [1.0, false, false, false]
		now.append(_label)
	if now != _drawn:
		_drawn = now
		_meter.queue_redraw()


## A rifle's own telescope fills the screen with its tube; a sight clamped on leaves the sides in view.
static func _frame_of(data: WeaponData) -> int:
	var mounted := _reticle(data)
	# A heat sight or zoom ring sits on a sniper rifle's own telescope; a 4x takes its place.
	if mounted < MOUNTED[&"scope4x"] or Arsenal.data(data.id).scoped and mounted != MOUNTED[&"scope4x"]:
		return 0
	return 2 if _reticle(data) == MOUNTED[&"heat"] else 1


static func _reticle(data: WeaponData) -> int:
	for part: StringName in MOUNTED:
		if part in data.fitted:
			return MOUNTED[part]
	return RETICLES.get(data.id, 0)


## The wheel turns the zoom ring instead of changing guns while the eye is at a variable sight.
func _input(event: InputEvent) -> void:
	if not _looking or not has_player() or player.scripted or not &"vzoom" in player.weapon.data.fitted:
		return
	if event.is_action_pressed(&"weapon_next") or event.is_action_pressed(&"weapon_previous"):
		_zoom(event.is_action_pressed(&"weapon_next"))
		get_viewport().set_input_as_handled()


func _zoom(close: bool) -> void:
	var data := player.weapon.data
	var steps := Attachments.zoom_steps(data)
	if close != _close:
		Sfx.play(&"aim_in")
	_close = close
	data.aim_zoom = steps[1 if close else 0]
	_label = "%.0fx" % (0.9 / data.aim_zoom)
	_material.set_shader_parameter(&"close", 1.0 if close else 0.0)


## Every soldier's body, however far, gets the warm paint for as long as the sight is at the eye,
## and so does anyone who turns up meanwhile.
func _warm_up() -> void:
	get_tree().node_added.connect(_on_node_added)
	for body in get_tree().root.find_children("*", "Node3D", true, false):
		if body is SoldierBody:
			for mesh in body.find_children("*", "MeshInstance3D", true, false):
				_paint(mesh)


func _on_node_added(node: Node) -> void:
	if node is MeshInstance3D:
		# Its skin and its parents are only all in place a moment later.
		_paint.call_deferred(node)


## Only the skinned meshes of a soldier: the man, not what he carries.
func _paint(mesh: MeshInstance3D) -> void:
	if not is_instance_valid(mesh) or mesh.skin == null or not get_tree().node_added.is_connected(_on_node_added):
		return
	var above := mesh.get_parent()
	while above and not above is SoldierBody:
		above = above.get_parent()
	if above:
		mesh.material_overlay = _heat
		_warm.append(mesh)


func _cool_down() -> void:
	if get_tree().node_added.is_connected(_on_node_added):
		get_tree().node_added.disconnect(_on_node_added)
	for mesh in _warm:
		if is_instance_valid(mesh):
			mesh.material_overlay = null
	_warm.clear()


func _exit_tree() -> void:
	_cool_down()


func rehearse(step: int) -> void:
	_material.set_shader_parameter(&"reticle", step % 4)
	_material.set_shader_parameter(&"frame", step % 3)
	_glass.visible = true
	_glass.modulate.a = 1.0


func end_rehearsal() -> void:
	_glass.visible = false


## A hairline under the glass that shortens as the breath runs out, only while it matters.
func _draw_meter() -> void:
	if _drawn.is_empty():
		return
	var share: float = _drawn[0]
	var holding: bool = _drawn[1]
	var winded: bool = _drawn[2]
	var at := Vector2(roundf((size.x - METER.x) * 0.5), roundf(size.y * 0.885))
	if _drawn.size() > 4:
		HudStyle.text(_meter, Vector2(size.x * 0.5 + size.y * 0.3, size.y * 0.5 + size.y * 0.3), _drawn[4], 16, HudStyle.WHITE, HORIZONTAL_ALIGNMENT_CENTER)
	var hint: bool = _drawn[3] and not holding and not winded
	if holding or winded or share < 1.0:
		var colour := HudStyle.RED if winded else HudStyle.WHITE
		HudStyle.bar(_meter, Rect2(at, METER), Color(HudStyle.WHITE, 0.2))
		_meter.draw_rect(Rect2(at + Vector2(METER.x * (1.0 - share) * 0.5, 0.0), Vector2(METER.x * share, METER.y)), colour)
		if winded:
			HudStyle.text(_meter, at + Vector2(METER.x * 0.5, 20.0), "Out of breath", 13, colour, HORIZONTAL_ALIGNMENT_CENTER)
	if hint:
		var wide := HudStyle.key_width("Shift", 11) + 7.0 + HudStyle.width("Hold breath", 14)
		var x := roundf((size.x - wide) * 0.5)
		x += HudStyle.key_cap(_meter, Vector2(x, at.y + 24.0), "Shift", 11) + 7.0
		HudStyle.text(_meter, Vector2(x, at.y + 24.0), "Hold breath", 14, HudStyle.WHITE)
