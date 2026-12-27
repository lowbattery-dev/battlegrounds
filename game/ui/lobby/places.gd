extends Object
## Where things go on a gun, for the workshop. The answers come from weapons/attachments.gd; where an
## older copy of it has no places yet, they are worked out from the groups in its table.

const AttachModels := preload("res://weapons/attachments/attach_models.gd")
const NAMES := {&"sight": "Sight", &"muzzle": "Muzzle", &"barrel": "Barrel", &"under": "Under the barrel",
	&"side": "Side", &"magazine": "Magazine", &"stock": "Stock", &"trigger": "Trigger"}
## Groups of the table that are shown in another place.
const SAME := {&"loader": &"magazine", &"akimbo": &"trigger"}

static var _api: Script = preload("res://weapons/attachments.gd")
static var _has := {}


static func _can(method: String) -> bool:
	if not _has.has(method):
		_has[method] = _api.get_script_method_list().any(func(m: Dictionary) -> bool: return m.name == method)
	return _has[method]


static func title(place: StringName) -> String:
	var names: Dictionary = _api.get_script_constant_map().get("PLACES", NAMES)
	return names.get(place, String(place).capitalize())


## The places of this gun that have something for it, in the order shown.
static func of(gun: WeaponData) -> Array[StringName]:
	var out: Array[StringName] = []
	if _can("places"):
		out.assign(_api.call("places", gun))
		return out
	for place: StringName in NAMES:
		if not parts(gun, place).is_empty():
			out.append(place)
	return out


static func parts(gun: WeaponData, place: StringName) -> Array[StringName]:
	var out: Array[StringName] = []
	if _can("for_place"):
		out.assign(_api.call("for_place", gun, place))
		return out
	for part in Attachments.for_gun(gun):
		var group: StringName = Attachments.TABLE[part][2]
		if SAME.get(group, group) == place:
			out.append(part)
	return out


## Where the place is on the model, in gun space.
static func point(gun: WeaponData, place: StringName) -> Vector3:
	if _can("point"):
		return _api.call("point", gun, place)
	var model := Viewmodel.model_for(gun)
	var plain: GunModel = model.plain if model.plain else model
	match place:
		&"sight": return Vector3(0.0, plain.sight_height, -0.05)
		&"muzzle": return plain.muzzle
		&"barrel": return Vector3(0.0, plain.muzzle.y, plain.muzzle.z * 0.72)
		&"under": return plain.support
		&"side": return Vector3(-0.025, plain.muzzle.y, plain.muzzle.z * 0.55)
		&"magazine": return plain.load_point
		&"stock": return Vector3(0.0, plain.grip.y + 0.06, 0.24)
	return plain.trigger_pivot


## The part of this set that sits in the place, or nothing.
static func at(gun: WeaponData, fitted: Array[StringName], place: StringName) -> StringName:
	var here := parts(gun, place)
	for part in fitted:
		if part in here:
			return part
	return &""


## The fitted parts with this one in the place (or the place emptied, for nothing).
static func with(gun: WeaponData, fitted: Array[StringName], place: StringName, part: StringName) -> Array[StringName]:
	var here := parts(gun, place)
	var out: Array[StringName] = []
	# The new one goes first: where two cannot share a gun, it is the one that stays.
	if part != &"":
		out.append(part)
	for other in fitted:
		if other not in here and other != part and not Attachments.excludes(part, other):
			out.append(other)
	return Attachments.allowed(gun, out)
