class_name Loadout
extends Object
## Which two guns the player carries. Remembered on this PC.

const PATH := "user://loadout.cfg"
const FIRST := &"m4a1"
const SECOND := &"m1911"

static var _ids := {}


static func primary() -> WeaponData:
	return Arsenal.data(_id("primary", FIRST))


static func secondary() -> WeaponData:
	return Arsenal.data(_id("secondary", SECOND))


## Everything the player carries. The guns are their choice; until there is a page to choose the rest, it is this.
## The perks here leave the handling of the guns alone, so that every gun feels the way it was tuned.
static func kit() -> Kit:
	var chosen := Kit.new()
	chosen.primary = primary().id
	chosen.secondary = secondary().id
	chosen.tactical = &"flash"
	chosen.gadget = &"tripwire"
	chosen.perks = [&"pack_mule", &"deep_cut", &"clear_head"]
	return chosen


static func choose(gun: WeaponData) -> void:
	var key := "secondary" if Arsenal.is_secondary(gun) else "primary"
	_id(key, FIRST)
	_ids[key] = gun.id
	if Settings.read_only:
		return
	var file := ConfigFile.new()
	for name: String in _ids:
		file.set_value("loadout", name, String(_ids[name]))
	file.save(PATH)


static func _id(key: String, otherwise: StringName) -> StringName:
	if _ids.is_empty():
		_ids = {"primary": FIRST, "secondary": SECOND}
		var file := ConfigFile.new()
		if not Settings.read_only and file.load(PATH) == OK:
			for name: String in _ids.keys():
				var saved := StringName(str(file.get_value("loadout", name, _ids[name])))
				if saved in Arsenal.IDS:
					_ids[name] = saved
	return _ids.get(key, otherwise)
