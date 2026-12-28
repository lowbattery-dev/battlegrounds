extends Node3D
## What you see while arming or defusing: your own two hands bring the charge up, set it down and press
## its keys until the display is lit, or work its wires until it goes dark. It borrows the arms of the
## view-model, which has put the gun away, and draws the case with the same field of view.

const Charge := preload("res://match/modes/bomb_charge.gd")
const GunView := preload("res://weapons/viewmodel/gun_view.gd")
const Hands := preload("res://weapons/viewmodel/hands.gd")
const S := Hands.Shape

## Where the case is held in front of the eye, below it, and tipped towards it.
const HELD := Vector3(0.0, -0.218, -0.535)
const BELOW_VIEW := Vector3(0.02, -0.62, -0.42)
const SET_DOWN := Vector3(0.0, -0.248, -0.565)
const TIP := 34.0
## Seconds to come up, and the share of the whole job spent on it.
const RISE := 0.45
## Key presses a second, and how far a finger goes down.
const PRESSES := 3.2
const PRESS_DEEP := 0.014

var _mode: BombMode
var _case: Node3D
var _screen: ShaderMaterial
var _lamp := MeshInstance3D.new()
var _lamp_material := ShaderMaterial.new()
var _clock := 0.0
var _last_key := -1


func _init(of: BombMode) -> void:
	_mode = of
	# After the player has posed its own view-model.
	process_priority = 200


func _build(view: Node3D) -> void:
	_case = Node3D.new()
	view.add_child(_case)
	var body := Charge._case()
	if ResourceLoader.exists(Charge.MODEL):
		# The view's own field of view, as for the guns.
		body.material_override = (load(Charge.MODEL) as GunModel).skin
	body.layers = GunView.HELD_LAYER
	body.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	body.extra_cull_margin = 2.0
	_case.add_child(body)
	_screen = Charge.screen(_case, true)
	_case.visible = false


func _working() -> Usable:
	var thing := _mode.player.using
	return thing if thing != null and thing.kneel and not _mode.player.down and _mode.player.camera.current else null


func _process(delta: float) -> void:
	var view: Node3D = _mode.player.viewmodel
	var thing := _working()
	if thing == null:
		if _case and _case.visible:
			_case.visible = false
			_clock = 0.0
			_last_key = -1
		return
	if _case == null:
		_build(view)
	_clock += delta
	_case.visible = true
	var defusing := _mode.round_state == BombMode.Round.PLANTED
	var done := thing.progress
	var up := smoothstep(0.0, 1.0, clampf(_clock / RISE, 0.0, 1.0))
	var at := BELOW_VIEW.lerp(HELD, up).lerp(SET_DOWN, smoothstep(0.12, 0.2, done))
	var place := Transform3D(Basis(Vector3.RIGHT, deg_to_rad(TIP)), at)
	_case.transform = place
	_pose(view, place, done, defusing)
	_show_figures(done, defusing)


func _show_figures(done: float, defusing: bool) -> void:
	var shown := Vector4i(-1, -1, -1, -1)
	if defusing:
		shown = Charge.clock_figures(_mode.fuse_left)
	elif done > 0.82:
		shown = Vector4i(0, 0, 4, 5)
	else:
		# The code goes in figure by figure.
		var typed := int(clampf((done - 0.24) / 0.55, 0.0, 1.0) * 4.0)
		var code := [7, 3, 5, 9]
		for i in typed:
			shown[i] = code[i]
	_screen.set_shader_parameter(&"figures", shown)


## Where on the case each hand is, in the case's own space.
func _pose(view: Node3D, place: Transform3D, done: float, defusing: bool) -> void:
	var arms: Node3D = view._arms
	var left_side := Vector3(-0.18, 0.07, 0.03)
	var right_side := Vector3(0.18, 0.07, 0.03)
	var left_shape := S.BELOW
	var right_shape := S.BELOW
	var left := left_side
	var right := right_side
	if done > 0.19:
		# The left holds the case while the right works.
		left_shape = S.GRIP
		left = Vector3(-0.17, 0.085, 0.055)
		right_shape = S.PINCH if defusing else S.PUSH
		right = _wire_at(done) if defusing else _key_at(done)
	elif _clock < RISE:
		left = left_side + Vector3(-0.02, -0.02, 0.02)
		right = right_side + Vector3(0.02, -0.02, 0.02)
	var turn := Quaternion(Basis.from_euler(Vector3(deg_to_rad(-TIP * 0.4), 0.0, 0.0)))
	arms.pose(0, place, Hands.wrist(left_shape, left), turn, left_shape, 0.0, 0.0, place * Hands.wrist(left_shape, left))
	arms.pose(1, place, Hands.wrist(right_shape, right, true), turn, right_shape, 0.0, 0.0, place * Hands.wrist(right_shape, right, true))


## One key after another, each pressed down and let up; at the end, the arming switch.
func _key_at(done: float) -> Vector3:
	if done > 0.84:
		var flick := smoothstep(0.88, 0.93, done)
		return Vector3(0.05, 0.168, 0.095 + 0.016 * flick)
	var beat := _clock * PRESSES
	var key := int(beat)
	var order := [0, 4, 8, 2, 7, 3, 10, 5, 1, 9, 6, 11]
	var from: int = order[key % order.size()]
	var into: int = order[(key + 1) % order.size()]
	var share := smoothstep(0.55, 1.0, beat - key)
	var at := _key_place(from).lerp(_key_place(into), share)
	var down := sin(clampf((beat - key) / 0.55, 0.0, 1.0) * PI)
	if key != _last_key and down > 0.8:
		_last_key = key
		Sfx.play(&"ui_move")
	return at + Vector3.UP * (0.02 - down * (0.02 + PRESS_DEEP * 0.3))


func _key_place(key: int) -> Vector3:
	return Vector3(0.052 + (key % 3) * 0.027, 0.147, 0.006 + (key / 3) * 0.022)


## Feeling along the wires, a tug at each.
func _wire_at(done: float) -> Vector3:
	var places := [Vector3(0.02, 0.155, -0.075), Vector3(0.12, 0.14, 0.11), Vector3(-0.01, 0.16, -0.1), Vector3(0.09, 0.165, 0.03)]
	var along := clampf((done - 0.19) / 0.8, 0.0, 0.999) * places.size()
	var i := int(along)
	var from: Vector3 = places[i]
	var into: Vector3 = places[(i + 1) % places.size()]
	var share := smoothstep(0.7, 1.0, along - i)
	var tug := maxf(0.0, sin((along - i) * TAU * 1.5)) * 0.012
	return from.lerp(into, share) + Vector3(tug, tug, 0.0)
