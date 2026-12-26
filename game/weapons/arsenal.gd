class_name Arsenal
extends Object
## Every gun in the game, in the order the armoury shows them.

const FOLDER := "res://weapons/data/"
const IDS: Array[StringName] = [
	&"m4a1", &"m16", &"enfield", &"m14", &"famas", &"galil", &"aug", &"fnfal", &"ak47", &"commando", &"g11", &"scarh",
	&"mp5k", &"skorpion", &"mac11", &"ak74u", &"uzi", &"pm63", &"mpl", &"spectre", &"kiparis", &"mp40",
	&"hk21", &"rpk", &"m60", &"stoner63",
	&"dragunov", &"wa2000", &"l96a1", &"psg1", &"intervention", &"barrett", &"kar98k",
	&"olympia", &"stakeout", &"spas12", &"hs10",
	&"asp", &"m1911", &"makarov", &"python", &"cz75",
	&"m72law", &"rpg7", &"strela3", &"chinalake",
	&"ballistic_knife", &"crossbow",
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
