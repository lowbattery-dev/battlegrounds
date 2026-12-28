class_name Loadout
extends Object
## The player's own five sets of guns and gear, and which one is chosen. Kept on this PC.
## Everything can be picked from the first start: nothing is locked and nothing has a price.

const COUNT := 5
const PATH := "user://loadout.cfg"
const NAME_LENGTH := 16

## Tests point this at a file of their own.
static var path := PATH
static var _kits: Array[Kit] = []
static var _chosen := 0


static func kits() -> Array[Kit]:
	if _kits.is_empty():
		_read()
	return _kits


static func chosen() -> int:
	kits()
	return _chosen


## The chosen set itself: change it, then call save().
static func current() -> Kit:
	return kits()[_chosen]


## A copy of the chosen set, to take into a fight.
static func kit() -> Kit:
	return current().copy()


static func primary() -> WeaponData:
	return current().first()


static func secondary() -> WeaponData:
	return current().second()


static func select(index: int) -> void:
	_chosen = clampi(index, 0, kits().size() - 1)
	save()


## Take this gun into the chosen set. What was mounted stays on as far as the new gun can carry it.
static func choose(gun: WeaponData) -> void:
	var into := current()
	var id := StringName(String(gun.id).get_slice("+", 0))
	var second := Arsenal.is_secondary(gun)
	var parts: Array[StringName] = into.secondary_parts if second else into.primary_parts
	var parts_now := Attachments.allowed(Arsenal.data(id), parts)
	if second:
		into.secondary = id
		into.secondary_parts = parts_now
	else:
		into.primary = id
		into.primary_parts = parts_now
	save()


static func rename(title: String) -> void:
	var clean := title.strip_edges().left(NAME_LENGTH)
	if clean != "":
		current().title = clean
		save()


static func save() -> void:
	if not _keeps():
		return
	var file := ConfigFile.new()
	file.set_value("kits", "chosen", _chosen)
	for i in _kits.size():
		file.set_value("kits", "kit%d" % i, _kits[i].store())
	file.save(path)


## Read again from disk at the next question.
static func forget() -> void:
	_kits.clear()
	_chosen = 0


## Test runs never touch the player's own file.
static func _keeps() -> bool:
	return not Settings.read_only or path != PATH


static func _read() -> void:
	_kits = defaults()
	_chosen = 0
	var file := ConfigFile.new()
	if not _keeps() or file.load(path) != OK:
		return
	# The file of earlier days held only two guns: they go into the first set.
	for slot: String in ["primary", "secondary"]:
		var old := StringName(str(file.get_value("loadout", slot, "")))
		if old in Arsenal.IDS and Arsenal.is_secondary(Arsenal.data(old)) == (slot == "secondary"):
			_kits[0].set(slot, old)
			_kits[0].set(slot + "_parts", [] as Array[StringName])
	for i in COUNT:
		var stored: Variant = file.get_value("kits", "kit%d" % i, null)
		if stored is Dictionary:
			_kits[i] = _checked(Kit.from(stored), _kits[i])
	_chosen = clampi(int(file.get_value("kits", "chosen", 0)), 0, COUNT - 1)


## A saved set with anything the game no longer knows put right.
static func _checked(saved: Kit, standard: Kit) -> Kit:
	if saved.primary not in Arsenal.IDS or Arsenal.is_secondary(Arsenal.data(saved.primary)):
		saved.primary = standard.primary
	if saved.secondary not in Arsenal.IDS or not Arsenal.is_secondary(Arsenal.data(saved.secondary)):
		saved.secondary = standard.secondary
	saved.primary_parts = Attachments.allowed(Arsenal.data(saved.primary), saved.primary_parts)
	saved.secondary_parts = Attachments.allowed(Arsenal.data(saved.secondary), saved.secondary_parts)
	if saved.lethal != &"" and saved.lethal not in Gear.LETHAL:
		saved.lethal = standard.lethal
	if saved.tactical != &"" and saved.tactical not in Gear.TACTICAL:
		saved.tactical = standard.tactical
	if saved.gadget != &"" and not Gear.GADGETS.has(saved.gadget):
		saved.gadget = standard.gadget
	saved.perks.resize(3)
	for i in 3:
		if saved.perks[i] == null or saved.perks[i] not in Gear.PERK_GROUPS[i]:
			saved.perks[i] = standard.perks[i]
	saved.streaks.assign(saved.streaks.filter(func(id: StringName) -> bool: return id in StreakList.IDS).slice(0, StreakList.PICKS))
	if saved.streaks.is_empty():
		saved.streaks = standard.streaks.duplicate()
	if saved.title.strip_edges() == "":
		saved.title = standard.title
	return saved


## The five sets a new player starts with.
static func defaults() -> Array[Kit]:
	return [
		_made("Assault", &"m4a1", [&"red_dot"], &"m1911", [], &"frag", &"flash", &"tripwire", [&"pack_mule", &"deep_cut", &"clear_head"]),
		_made("Quiet", &"ak74u", [&"silencer"], &"asp", [&"silencer"], &"axe", &"smoke", &"sensor", [&"low_profile", &"deep_cut", &"soft_soles"]),
		_made("Close", &"spas12", [], &"python", [], &"sticky", &"stun", &"charge", [&"light_kit", &"quick_hands", &"long_legs"]),
		_made("Long shot", &"l96a1", [&"vzoom"], &"cz75", [], &"frag", &"decoy", &"beacon", [&"low_profile", &"long_breath", &"soft_soles"]),
		_made("Support", &"m60", [&"reflex"], &"rpg7", [], &"frag", &"gas", &"charge", [&"padding", &"steady_grip", &"tinkerer"]),
	]


static func _made(title: String, primary_gun: StringName, primary_parts: Array, secondary_gun: StringName,
		secondary_parts: Array, lethal: StringName, tactical: StringName, gadget: StringName, perks: Array) -> Kit:
	var out := Kit.new()
	out.title = title
	out.primary = primary_gun
	out.primary_parts.assign(primary_parts)
	out.primary_parts = Attachments.allowed(Arsenal.data(primary_gun), out.primary_parts)
	out.secondary = secondary_gun
	out.secondary_parts.assign(secondary_parts)
	out.secondary_parts = Attachments.allowed(Arsenal.data(secondary_gun), out.secondary_parts)
	out.lethal = lethal
	out.tactical = tactical
	out.gadget = gadget
	out.perks.assign(perks)
	out.streaks.assign(StreakList.DEFAULT)
	return out
