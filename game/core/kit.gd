class_name Kit
extends RefCounted
## What someone takes into a fight: two guns with what is mounted on them, something lethal and something
## tactical to throw, a gadget, one perk from each group, and the killstreaks to earn. An empty name is an
## empty place. The player's own sets are kept by Loadout; bots are handed theirs.

const KEYS: Array[String] = ["title", "primary", "primary_parts", "secondary", "secondary_parts", "lethal", "tactical",
	"gadget", "perks", "streaks"]

var title: String = ""
var primary: StringName = &"m4a1"
var secondary: StringName = &"m1911"
## Attachments, by name.
var primary_parts: Array[StringName] = []
var secondary_parts: Array[StringName] = []
var lethal: StringName = &"frag"
var tactical: StringName = &""
var gadget: StringName = &""
## Body, hands, senses.
var perks: Array[StringName] = [&"", &"", &""]
var streaks: Array[StringName] = []


func first() -> WeaponData:
	return Arsenal.fitted(primary, primary_parts)


func second() -> WeaponData:
	return Arsenal.fitted(secondary, secondary_parts)


func has_perk(perk: StringName) -> bool:
	return perk in perks


func copy() -> Kit:
	return Kit.from(store())


## As plain values, for a settings file.
func store() -> Dictionary:
	var out := {}
	for key in KEYS:
		var value: Variant = get(key)
		out[key] = value.duplicate() if value is Array else value
	return out


static func from(stored: Dictionary) -> Kit:
	var kit := Kit.new()
	for key in KEYS:
		if not stored.has(key):
			continue
		var value: Variant = stored[key]
		if kit.get(key) is Array:
			var names: Array[StringName] = []
			for name: Variant in value:
				names.append(StringName(str(name)))
			kit.set(key, names)
		else:
			kit.set(key, value)
	return kit
