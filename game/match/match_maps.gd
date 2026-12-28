class_name MatchMaps
extends Object
## The maps a match can be played on, and how to load one. A map can be chosen as soon as its file is there.

## Name, line about it, and where it may be: the first file that exists is used.
const LIST: Array[Dictionary] = [
	{"title": "Drydock", "about": "A small repair yard at dawn",
		"paths": ["res://maps/drydock/drydock.tscn", "res://maps/drydock/drydock.gd", "res://tests/arena.gd"]},
	{"title": "Switchyard", "about": "A rail depot at noon, lanes between the wagons",
		"paths": ["res://maps/switchyard/switchyard.tscn"]},
	{"title": "Relay", "about": "A radio station on a snowy ridge at dusk",
		"paths": ["res://maps/relay/relay.tscn"]},
]


static func is_there(index: int) -> bool:
	return index >= 0 and index < LIST.size() and LIST[index].paths.any(func(path: String) -> bool: return ResourceLoader.exists(path))


## The next map that can be played, forwards or backwards.
static func step(from: int, by: int) -> int:
	for i in range(1, LIST.size() + 1):
		var index := posmod(from + i * signi(by), LIST.size())
		if is_there(index):
			return index
	return from


static func load_map(index: int) -> BattleMap:
	for path: String in LIST[index].paths:
		if not ResourceLoader.exists(path):
			continue
		var found: Resource = load(path)
		var made: Node = (found as PackedScene).instantiate() if found is PackedScene else (found as GDScript).new()
		return made as BattleMap
	return null
