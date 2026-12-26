class_name DrydockData
extends Object
## What matches and bots need to know: where people appear, the bomb sites, the zones and the
## cover chosen by hand (more is found by cover_finder when the map is baked).

const COVERS := "res://maps/drydock/covers.res"
## Feet, then the way they look (degrees; 0 is north).
const WEST := [[-28.6, -12.0, -90.0], [-28.6, -4.0, -90.0], [-28.0, 0.8, -90.0], [-29.0, 4.6, -90.0],
		[-25.6, 9.6, -90.0], [-28.0, 12.4, -90.0], [-25.6, 19.6, -90.0], [-29.0, -19.6, -90.0]]
const EAST := [[28.6, -10.6, 90.0], [28.6, -4.0, 90.0], [28.0, 0.8, 90.0], [29.0, 4.6, 90.0],
		[25.8, 9.6, 90.0], [29.0, 12.4, 90.0], [22.6, 19.6, 90.0], [29.0, -19.6, 90.0]]
const ANYWHERE := [[-7.0, 17.2, 0.0], [9.9, 11.6, 0.0], [-2.0, -20.6, 180.0], [12.2, -16.6, 180.0]]
## Feet, the way the danger lies, low or tall, and where to lean out to.
const BY_HAND := [
	[-17.5, -11.6, 0.0, 1.0, true], [-6.5, -9.8, 0.0, -1.0, true], [6.8, -17.5, 0.0, 1.0, true], [-7.0, -17.1, 0.0, 1.0, false],
	[17.0, -11.8, 0.0, -1.0, false], [-2.6, -12.0, 1.0, 0.0, false], [4.6, -12.0, -1.0, 0.0, false], [-23.6, -11.4, 1.0, 0.0, false],
	[23.6, -11.4, -1.0, 0.0, false], [-23.6, 2.6, 1.0, 0.0, false], [23.6, 2.6, -1.0, 0.0, false], [-9.0, 8.2, 0.0, -1.0, true],
	[4.6, 9.7, 0.0, -1.0, false], [-3.6, 8.6, 0.0, -1.0, true], [-14.6, 9.0, 0.0, -1.0, true], [-26.0, -6.7, 0.0, -1.0, false],
	[26.0, -6.7, 0.0, -1.0, false], [1.0, -1.0, -1.0, 0.0, false], [-2.6, -1.0, 1.0, 0.0, false],
]


static func fill(map: Drydock) -> void:
	for pair: Array in [[WEST, Teams.LANTERN], [EAST, Teams.CORVANE], [ANYWHERE, Teams.NONE]]:
		for spot: Array in pair[0]:
			var spawn := BattleMap.Spawn.new()
			spawn.at = Transform3D(Basis(Vector3.UP, deg_to_rad(spot[2])), Vector3(spot[0], 0.05, spot[1]))
			spawn.side = pair[1]
			map.spawns.append(spawn)
	# Both sites lie nearer the east, where the defending side starts.
	map.sites = [_area("A", Vector3(16.0, 0.0, -15.6), Vector3(5.0, 3.0, 4.0)), _area("B", Vector3(15.6, 0.0, 14.0), Vector3(4.0, 3.0, 3.6))]
	map.zones = [_area("Hull", Vector3(1.0, -1.2, -1.0), Vector3(12.0, 3.0, 5.6)), _area("Crane", Vector3(1.0, 0.0, -15.4), Vector3(8.0, 3.0, 7.0)),
			_area("Office", Vector3(-2.6, 0.0, 14.0), Vector3(6.4, 2.8, 7.0)), _area("Gate", Vector3(-20.0, 0.0, 8.0), Vector3(7.0, 3.0, 7.0))]
	for row: Array in BY_HAND:
		var cover := BattleMap.Cover.new()
		var floor_y := -1.2 if absf(row[0]) < 9.0 and row[1] > -3.6 and row[1] < 1.6 else 0.0
		cover.at = Vector3(row[0], floor_y, row[1])
		cover.faces = Vector3(row[2], 0.0, row[3])
		cover.low = row[4]
		cover.peek = cover.at + cover.faces.cross(Vector3.UP) * 0.9
		map.covers.append(cover)
	if ResourceLoader.exists(COVERS) and ResourceLoader.exists("res://maps/common/cover_finder.gd"):
		var finder: GDScript = load("res://maps/common/cover_finder.gd")
		map.covers.append_array(finder.call(&"load_covers", COVERS))


static func _area(title: String, at: Vector3, size: Vector3) -> BattleMap.Area:
	var area := BattleMap.Area.new()
	area.title = title
	area.at = at
	area.size = size
	return area
