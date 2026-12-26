class_name MatchMaps
extends Object
## The maps a match can be played on, and how to load one.

## Name, line about it, and where it may be: the first file that exists is used.
const LIST: Array[Dictionary] = [
	{"title": "Drydock", "about": "A small repair yard at dawn",
		"paths": ["res://maps/drydock/drydock.tscn", "res://maps/drydock/drydock.gd", "res://tests/arena.gd"]},
]


static func load_map(index: int) -> BattleMap:
	for path: String in LIST[index].paths:
		if not ResourceLoader.exists(path):
			continue
		var found: Resource = load(path)
		var made: Node = (found as PackedScene).instantiate() if found is PackedScene else (found as GDScript).new()
		return made as BattleMap
	return null
