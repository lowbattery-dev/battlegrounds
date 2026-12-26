class_name BotPersona
extends RefCounted
## Who a bot is: its call sign, its habits and the guns those habits reach for.

enum Temper { RUSHER, HOLDER, FLANKER, SNIPER }

const NAMES: Array[String] = [
	"Vega", "Osprey", "Kestrel", "Marlow", "Tamsin", "Idris", "Noor", "Sable", "Ferro", "Anvil",
	"Bramble", "Cinder", "Dunlin", "Ember", "Fjord", "Gannet", "Harrier", "Isko", "Juno", "Kaito",
	"Lumen", "Mistral", "Nkemi", "Onyx", "Petrel", "Quill", "Rook", "Saffron", "Teal", "Ulric",
	"Vesper", "Wren", "Yarrow", "Zephyr", "Basalt", "Corvid", "Dakar", "Halcyon", "Mako", "Sorrel",
]

const PRIMARIES := [
	[&"mp5k", &"ak74u", &"mac11", &"uzi", &"spectre", &"mpl", &"kiparis", &"mp5k", &"ak74u", &"m4a1"],
	[&"hk21", &"rpk", &"stoner63", &"m16", &"fnfal", &"aug", &"famas", &"galil"],
	[&"m4a1", &"commando", &"galil", &"ak47", &"enfield", &"famas", &"mp5k", &"ak74u"],
	[&"l96a1", &"psg1", &"dragunov", &"wa2000"],
]
const SECONDARIES: Array[StringName] = [&"m1911", &"makarov", &"asp", &"cz75", &"python"]


## A call sign nobody in "taken" has.
static func pick_name(taken: Array, rng: RandomNumberGenerator) -> String:
	var free := NAMES.filter(func(name: String) -> bool: return not taken.has(name))
	if free.is_empty():
		return "%s %d" % [NAMES[rng.randi() % NAMES.size()], taken.size()]
	return free[rng.randi() % free.size()]


## Habits for the next bot of a team, so that a side gets a mix: one sniper at most in six.
static func temper_for(index: int) -> Temper:
	const ORDER: Array[Temper] = [Temper.RUSHER, Temper.FLANKER, Temper.HOLDER, Temper.RUSHER, Temper.FLANKER, Temper.SNIPER]
	return ORDER[index % ORDER.size()]


static func guns_for(temper: Temper, rng: RandomNumberGenerator) -> Array[WeaponData]:
	var mains: Array = PRIMARIES[temper]
	return [Arsenal.data(mains[rng.randi() % mains.size()]), Arsenal.data(SECONDARIES[rng.randi() % SECONDARIES.size()])]
