extends Control
## A page's window on the boathouse behind the menus: it says where this page looks from and whether
## the soldier or one gun is on show, and it shows the picture. The place itself (place/theatre.gd) is
## shared, so that the camera glides from one page to the next. Nothing is loaded before a page is
## really seen: the pause menu of every match holds such pages.
##
## The soldier stands in the middle of the floor at the slip's edge, looking toward the camera (+z),
## his eyes 1.62 up; the soft box is up to his front left (-0.52, 0.56, 0.64).

const Theatre := preload("res://ui/lobby/place/theatre.gd")
## Muzzle to the right of the screen.
const SIDE := Theatre.SIDE
const DRAG := 0.01

## The place as last built, shared by every page that stands.
static var _shared: Theatre

var _theatre: Theatre
var _picture := TextureRect.new()
## The soldier or the gun, sharp, over the hall's picture.
var _star := TextureRect.new()
var _place: StringName = &"main"
var _soldier_gun: WeaponData
var _gun: WeaponData
## How the gun on show was last framed, to be done again when another page had the camera.
var _framing := Callable()


func _ready() -> void:
	for sheet: TextureRect in [_picture, _star]:
		sheet.set_anchors_and_offsets_preset(Control.PRESET_FULL_RECT)
		sheet.expand_mode = TextureRect.EXPAND_IGNORE_SIZE
		sheet.mouse_filter = Control.MOUSE_FILTER_IGNORE
		sheet.modulate.a = 0.0
		add_child(sheet)
	var grade := ShaderMaterial.new()
	grade.shader = preload("res://ui/lobby/place/star.gdshader")
	_star.material = grade
	visibility_changed.connect(_take_over)
	# A page may have said where it looks from before it stood in the tree.
	_take_over()


## The place, built now if it does not stand.
func _place_of() -> Theatre:
	if not _standing(_shared):
		_shared = Theatre.new()
		add_child(_shared)
	if not is_instance_valid(_theatre) or _theatre != _shared:
		_theatre = _shared
		_theatre.join(self)
		_picture.texture = _theatre.viewport.get_texture()
		_star.texture = _theatre.star.get_texture()
	return _theatre


## Whether this one can still be looked into: not thrown away with the screen that built it.
func _standing(theatre: Variant) -> bool:
	if not is_instance_valid(theatre) or not theatre.is_inside_tree():
		return false
	var node: Node = theatre
	while node:
		if node.is_queued_for_deletion():
			return false
		node = node.get_parent()
	return true


func _exit_tree() -> void:
	if is_instance_valid(_theatre):
		_theatre.leave(self)


## Seen again: put the place back the way this page had it.
func _take_over() -> void:
	if not is_visible_in_tree():
		return
	if _framing.is_valid():
		_place_of().show_gun(_gun)
		_framing.call()
	else:
		_place_of().show_place(_place)
		if _soldier_gun:
			_place_of().show_soldier(_soldier_gun)


func _process(_delta: float) -> void:
	if is_visible_in_tree():
		_picture.modulate.a = _place_of().shown
		_star.modulate.a = _picture.modulate.a
		_star.visible = _theatre.star.render_target_update_mode != SubViewport.UPDATE_DISABLED


## Where this page looks from: &"main", &"play", &"kit", &"settings", &"story" or &"rewards".
func show_place(place: StringName) -> void:
	_place = place
	_framing = Callable()
	if is_visible_in_tree():
		_place_of().show_place(place)


## The soldier standing with this gun.
func show_soldier(gun: WeaponData) -> void:
	_soldier_gun = gun
	_framing = Callable()
	if is_visible_in_tree():
		_place_of().show_soldier(gun)


## One gun on its own. Call look_at_part() or look_whole() to place the camera.
func show_gun(gun: WeaponData) -> void:
	_gun = gun
	_place_of().show_gun(gun)


## The whole gun, filling this share of the picture's width, its middle moved by "shift" (shares of the
## picture, right and up).
func look_whole(fills: float, shift: Vector2, soft: bool = true) -> void:
	_framing = func() -> void: _place_of().look_whole(fills, shift, soft, _aspect())
	_framing.call()


## Glide to a place on the gun and turn the gun so that it is well seen there.
func look_at_part(point: Vector3, yaw: float, tilt: float, far: float, shift: Vector2) -> void:
	_framing = func() -> void: _place_of().look_at_part(point, yaw, tilt, far, shift, _aspect())
	_framing.call()


## True once the camera has arrived.
func is_still() -> bool:
	return _place_of().is_still()


## Where a point of the gun (in its own space) is on this control.
func on_screen(point: Vector3) -> Vector2:
	return _place_of().on_picture(point) * size


## Turn the gun on show by hand, by this much mouse movement.
func turn(by: Vector2) -> void:
	_place_of().turn(by * DRAG)


## Put the gun back the way the workshop set it.
func let_go() -> void:
	_place_of().let_go()


func _aspect() -> float:
	return size.x / maxf(size.y, 1.0)
