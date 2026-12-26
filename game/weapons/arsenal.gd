class_name Arsenal
extends Object
## Every gun in the game, in the order the armoury shows them.

const FOLDER := "res://weapons/data/"
const IDS: Array[StringName] = [
	&"kestrel", &"harrier", &"merlin", &"goshawk", &"lanner", &"saker", &"osprey", &"buzzard", &"vulture", &"peregrine", &"gyrfalcon",
	&"shrike", &"swift", &"martin", &"starling", &"jay", &"plover", &"nightjar", &"skylark", &"kingfisher",
	&"condor", &"albatross", &"cassowary", &"gannet",
	&"egret", &"ibis", &"heron", &"crane",
	&"grouse", &"bittern", &"ptarmigan", &"corncrake",
	&"finch", &"robin", &"wren", &"raven", &"rook",
	&"petrel", &"skua", &"fulmar", &"puffin",
	&"talon", &"crossbill",
]


static func data(id: StringName) -> WeaponData:
	return load(FOLDER + id + ".tres") as WeaponData


static func in_group(group: WeaponData.Group) -> Array[WeaponData]:
	var found: Array[WeaponData] = []
	for id in IDS:
		var gun := data(id)
		if gun.group == group:
			found.append(gun)
	return found


## Pistols, launchers and special weapons ride in the second slot. Everything else is a main weapon.
static func is_secondary(gun: WeaponData) -> bool:
	return gun.group in [WeaponData.Group.PISTOL, WeaponData.Group.LAUNCHER, WeaponData.Group.SPECIAL]
