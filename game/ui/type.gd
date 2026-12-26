class_name Type
extends Object
## The one place the game's lettering comes from: Bahnschrift, the road-sign face on every
## Windows PC, in three cuts. Screen display, menus and signs in the world all ask here.

const NAMES: PackedStringArray = ["Bahnschrift", "DIN Alternate", "Segoe UI"]

static var _fonts := {}


## Heavy and condensed: titles, names of things, signs.
static func sign() -> Font:
	return _cut(&"sign", 700, 78, 0)


## Figures that are all one width, so a counting number does not jiggle.
static func number() -> Font:
	return _cut(&"number", 600, 82, 0, {"tnum": 1})


## Plain reading text, a touch open so small sizes stay clear.
static func label() -> Font:
	return _cut(&"label", 500, 92, 0)


## The label cut with letters spread, for small capitals over a figure or a list.
static func caps() -> Font:
	return _cut(&"caps", 600, 82, 2)


## Lets the engine free the fonts when the game closes.
static func release() -> void:
	_fonts.clear()


static func _cut(key: StringName, weight: int, stretch: int, spacing: int, features: Dictionary = {}) -> Font:
	if not _fonts.has(key):
		var face := SystemFont.new()
		face.font_names = NAMES
		face.font_weight = weight
		face.font_stretch = stretch
		face.antialiasing = TextServer.FONT_ANTIALIASING_GRAY
		face.hinting = TextServer.HINTING_LIGHT
		face.subpixel_positioning = TextServer.SUBPIXEL_POSITIONING_AUTO
		face.multichannel_signed_distance_field = false
		var cut := FontVariation.new()
		cut.base_font = face
		var axes := TextServerManager.get_primary_interface()
		cut.variation_opentype = {axes.name_to_tag("wght"): weight, axes.name_to_tag("wdth"): stretch}
		cut.opentype_features = features
		cut.spacing_glyph = spacing
		_fonts[key] = cut
	return _fonts[key]
