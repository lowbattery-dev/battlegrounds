class_name GearScreen
extends CanvasLayer
## What happens to the player's own eyes and ears: the white of a flash and the picture burnt into it,
## the blur of a stun, gas and smoke around the head, Last Word, and a Tinkerer's marks on enemy gadgets.
## It lies over the world and under the read-outs.

const SHADER := preload("res://gear/screen.gdshader")
const BUSES: Array[StringName] = [&"World", &"Weapons", &"PlayerGun"]

var player: Player
var _veil := ColorRect.new()
var _marks := Control.new()
var _material := ShaderMaterial.new()
var _flashes: int = 0
var _muffle: Array[AudioEffectLowPassFilter] = []
var _cough_in: float = 0.0
var _clock: float = 0.0


func _init(for_player: Player) -> void:
	player = for_player
	layer = 0


func _ready() -> void:
	_material.shader = SHADER
	_veil.material = _material
	for part: Control in [_veil, _marks]:
		part.mouse_filter = Control.MOUSE_FILTER_IGNORE
		part.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		add_child(part)
	_veil.visible = false
	_marks.draw.connect(_draw_marks)


func _exit_tree() -> void:
	_set_muffle(0.0)


func _process(delta: float) -> void:
	_clock += delta
	var effects := player.gear.effects
	if effects.flashes > _flashes:
		_flashes = effects.flashes
		_burn()
	var haze := 0.0
	var haze_colour := Color(0.5, 0.52, 0.54)
	var eye := player.camera.global_position
	for cloud in GearCloud.live:
		var thick := cloud.thickness(eye)
		if thick > haze:
			haze = thick
			haze_colour = cloud.KINDS[cloud.kind].colour * 0.75
	var daze := 0.0 if player.down else effects.daze()
	var choke := 0.0 if player.down else effects.choke_now()
	var blind := 0.0 if player.down else effects.blind()
	var stand := 1.0 if player.gear.last_stand else 0.0
	_veil.visible = blind > 0.0 or daze > 0.0 or choke > 0.0 or haze > 0.0 or stand > 0.0
	if _veil.visible:
		# White at first; the burnt picture shows through as it clears.
		_material.set_shader_parameter(&"white", smoothstep(0.45, 1.0, blind))
		_material.set_shader_parameter(&"burnt", smoothstep(0.0, 0.75, blind))
		_material.set_shader_parameter(&"blur", maxf(daze, choke * 0.7))
		_material.set_shader_parameter(&"gas", choke)
		_material.set_shader_parameter(&"haze", Color(haze_colour.r, haze_colour.g, haze_colour.b, haze * (0.62 if haze_colour.g > haze_colour.b * 1.3 else 0.94)))
		_material.set_shader_parameter(&"stand", stand * (0.7 + 0.3 * sin(_clock * 5.0)))
		_material.set_shader_parameter(&"clock", _clock)
	_set_muffle(maxf(blind, daze))
	_cough_in -= delta
	if choke > 0.5 and _cough_in <= 0.0:
		_cough_in = randf_range(1.0, 1.6)
		GearSound.play(StringName("cough_%d" % (1 + randi() % 3)), -4.0)
	_marks.queue_redraw()


## Keep the last thing seen, and set the ears ringing.
func _burn() -> void:
	GearSound.play(&"ring", -5.0)
	if DisplayServer.get_name() == "headless":
		return
	var picture := get_viewport().get_texture().get_image()
	if picture and not picture.is_empty():
		picture.shrink_x2()
		_material.set_shader_parameter(&"picture", ImageTexture.create_from_image(picture))


## Turn the world's sound dull, as through blocked ears.
func _set_muffle(amount: float) -> void:
	if _muffle.is_empty():
		if amount <= 0.0:
			return
		for bus in BUSES:
			var filter := AudioEffectLowPassFilter.new()
			AudioServer.add_bus_effect(AudioServer.get_bus_index(bus), filter)
			_muffle.append(filter)
	if amount <= 0.0:
		for i in BUSES.size():
			var index := AudioServer.get_bus_index(BUSES[i])
			for k in range(AudioServer.get_bus_effect_count(index) - 1, -1, -1):
				if AudioServer.get_bus_effect(index, k) == _muffle[i]:
					AudioServer.remove_bus_effect(index, k)
		_muffle.clear()
		return
	for filter in _muffle:
		filter.cutoff_hz = 18000.0 * pow(450.0 / 18000.0, amount)


## A small sign over what belongs to the player's side, and over their own axe where it lies.
func _mark_own(camera: Camera3D) -> void:
	for gadget: Gadget in get_tree().get_nodes_in_group(Gadget.GROUP):
		if not gadget.is_enemy(player):
			_mark(camera, gadget.global_position + Vector3.UP * 0.35, Gear.icon(gadget.kind), Teams.OWN_COLOR, 14.0)
	for thing: Node3D in get_tree().get_nodes_in_group(&"projectiles"):
		var axe := thing as Thrown
		if axe and axe.lies and axe.shooter == player:
			_mark(camera, axe.global_position + Vector3.UP * 0.25, Gear.icon(&"axe"), HudStyle.AMBER, 18.0)


## Fades with distance and close to the sights, so it never sits on what one aims at.
func _mark(camera: Camera3D, at: Vector3, picture: Texture2D, colour: Color, seen_from: float) -> void:
	var far := camera.global_position.distance_to(at)
	if far > seen_from or camera.is_position_behind(at):
		return
	var spot := camera.unproject_position(at)
	var clear := smoothstep(40.0, 120.0, spot.distance_to(_marks.size * 0.5))
	var alpha := (1.0 - smoothstep(seen_from * 0.6, seen_from, far)) * lerpf(0.15, 0.8, clear)
	HudStyle.icon(_marks, picture, spot, 17.0, Color(colour, alpha))


func _draw_marks() -> void:
	if player.down:
		return
	var size := _marks.size
	if player.gear.last_stand:
		var at := Vector2(size.x * 0.5, size.y * 0.68)
		HudStyle.text(_marks, at, "LAST WORD", 22, HudStyle.AMBER, HORIZONTAL_ALIGNMENT_CENTER, Type.caps())
		HudStyle.text(_marks, at + Vector2(0.0, 22.0), "One kill gets you up", 14, HudStyle.DIM, HORIZONTAL_ALIGNMENT_CENTER)
		HudStyle.bar(_marks, Rect2(at.x - 80.0, at.y + 32.0, 160.0, 4.0), Color(HudStyle.WHITE, 0.2))
		_marks.draw_rect(Rect2(at.x - 80.0, at.y + 32.0, 160.0 * player.gear.bleed / FighterGear.LAST_SECONDS, 4.0), HudStyle.RED)
	var camera := player.camera
	_mark_own(camera)
	if not player.has_perk(&"tinkerer"):
		return
	for gadget: Gadget in get_tree().get_nodes_in_group(Gadget.GROUP):
		var at := gadget.global_position + Vector3.UP * 0.15
		if not gadget.is_enemy(player) or camera.is_position_behind(at) or camera.global_position.distance_to(at) > 25.0:
			continue
		var spot := camera.unproject_position(at)
		var shape := PackedVector2Array([Vector2(0, -15), Vector2(15, 0), Vector2(0, 15), Vector2(-15, 0), Vector2(0, -15)])
		_marks.draw_polyline(Transform2D(0.0, spot) * shape, Color(Teams.ENEMY_COLOR, 0.9), 1.6, true)
		HudStyle.icon(_marks, Gear.icon(gadget.kind), spot, 17.0, Teams.ENEMY_COLOR)
