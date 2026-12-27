extends Object
## Puts what a kit holds onto the lobby's cards, the same way wherever they are shown.

const Card := preload("res://ui/lobby/card.gd")
const Thumbs := preload("res://ui/gun_thumbs.gd")
const KNIFE := preload("res://ui/icons/knife.svg")
const PERK_TAGS: Array[String] = ["PERK 1  BODY", "PERK 2  HANDS", "PERK 3  SENSES"]


## The parts of a gun in words.
static func parts_words(parts: Array[StringName]) -> String:
	if parts.is_empty():
		return "Nothing mounted"
	var words := PackedStringArray()
	for part in parts:
		words.append(Attachments.title(part))
	return ", ".join(words)


static func gun(card: Card, tag: String, carried: WeaponData) -> void:
	card.tag = tag
	card.picture_wide = 132.0
	card.title_size = 24
	card.say(carried.display_name.to_upper(), parts_words(carried.fitted), Thumbs.picture(carried.key))


static func knife(card: Card) -> void:
	card.tag = "KNIFE"
	card.icon_tall = 22.0
	card.say("COMBAT KNIFE", "Always with you", KNIFE)


## A grenade, gadget or perk; an empty name is an empty place.
static func thing(card: Card, tag: String, id: StringName, with_line: bool) -> void:
	card.tag = tag
	card.icon_tall = 28.0
	var about := Gear.about(id)
	if about.is_empty():
		card.say("NOTHING", "" if not with_line else "Empty", null)
		return
	card.say((about.title as String).to_upper(), about.line if with_line else "", Gear.icon(id))
