extends Control
## Small white shapes of the guns for the kill feed and the death card, made from the armoury's gun pictures.

const Thumbs := preload("res://ui/gun_thumbs.gd")
const FRAG := preload("res://ui/icons/frag.svg")
const KNIFE := preload("res://ui/icons/knife.svg")

var _thumbs := Thumbs.new()
var _marks := {}


func _ready() -> void:
	mouse_filter = Control.MOUSE_FILTER_IGNORE
	add_child(_thumbs)


func want(guns: Array[WeaponData]) -> void:
	_thumbs.want_later(guns)


## The shape for a death, or nothing while its picture is still to be made.
func of(notice: KillNotice) -> Texture2D:
	# The bomb of Bomb mode is no gun: the feed says its name instead.
	if notice.how == &"charge":
		return null
	if notice.how == &"streak":
		return StreakList.icon(notice.weapon.id)
	if notice.weapon and Gear.about(notice.weapon.id) and notice.weapon.id != &"frag":
		return Gear.icon(notice.weapon.id)
	if notice.how == &"knife":
		return KNIFE
	if notice.how == &"grenade":
		return FRAG
	if notice.weapon == null:
		return null
	var id := notice.weapon.id
	if _marks.has(id):
		return _marks[id]
	var picture: Texture2D = Thumbs.picture(id)
	if picture == null:
		_thumbs.want([Arsenal.data(id)])
		return null
	var image := picture.get_image()
	image.clear_mipmaps()
	image.convert(Image.FORMAT_RGBA8)
	image = image.get_region(image.get_used_rect())
	var data := image.get_data()
	for i in range(0, data.size(), 4):
		data[i] = 255
		data[i + 1] = 255
		data[i + 2] = 255
		data[i + 3] = mini(data[i + 3] * 2, 255)
	var white := Image.create_from_data(image.get_width(), image.get_height(), false, Image.FORMAT_RGBA8, data)
	white.generate_mipmaps()
	_marks[id] = ImageTexture.create_from_image(white)
	return _marks[id]
