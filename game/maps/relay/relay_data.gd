class_name RelayData
extends Object
## What matches and bots need to know about the ridge: where people appear, the bomb sites (A at the
## mast, B by the stone hut and the fuel tanks, both nearer CORVANE in the east), the four zones and
## the cover chosen by hand (more is found when the map is baked).

## Feet, then the way they look (degrees; 0 is north, -90 east).
const WEST := [[-31.0, -7.0, -90.0], [-30.0, -3.4, -90.0], [-31.2, 4.6, -90.0], [-28.0, 5.8, -30.0],
		[-24.2, -0.6, -90.0], [-25.0, 7.6, -20.0], [-30.0, 8.6, -70.0], [-31.0, -11.6, -100.0]]
const EAST := [[31.0, -8.0, 90.0], [29.6, -5.6, 80.0], [31.2, 3.4, 40.0], [28.2, 6.6, 30.0],
		[26.0, -9.2, 30.0], [25.6, -3.4, 10.0], [31.0, 7.6, 70.0], [28.4, -12.4, 82.0]]
const ANYWHERE := [[-12.0, 17.0, 0.0], [6.0, 17.2, 0.0], [-6.0, -20.6, 180.0], [23.6, -13.0, 120.0],
		[-28.0, -21.4, -150.0], [16.0, 17.6, 40.0]]
## Feet, the way the danger lies (x, z), low or tall.
const BY_HAND := [
	[-4.0, -17.0, -1, 0, true], [-4.0, -18.0, 1, 0, true], [9.0, -10.4, -1, 0, true], [-24.0, -8.4, 1, 0, true],
	[-6.0, -9.2, -1, 0, false], [-6.0, -11.0, 1, 0, false], [2.6, -14.0, -1, 0, false], [0.6, -13.0, 1, 0, false],
	[10.4, -17.0, -1, 0, false], [8.6, -17.0, 1, 0, false], [-15.0, -8.0, 0, -1, true], [18.6, 9.4, -1, 0, true],
	[-17.0, 6.4, 1, 0, true], [-5.0, 8.0, 0, 1, true], [8.6, 7.8, -1, 0, true], [-22.0, 2.0, 1, 0, false],
	[22.0, -3.0, -1, 0, false],
]


static func fill(map: Relay) -> void:
	for pair: Array in [[WEST, Teams.LANTERN], [EAST, Teams.CORVANE], [ANYWHERE, Teams.NONE]]:
		for spot: Array in pair[0]:
			map.spawn_at(Vector3(spot[0], 0.0, spot[1]), spot[2], pair[1])
	map.sites = [BuiltMap.area("A", Vector3(12.6, 0.0, -15.6), Vector3(5.0, 3.0, 4.4)),
			BuiltMap.area("B", Vector3(15.0, 0.0, 8.0), Vector3(4.6, 3.0, 4.0))]
	map.zones = [BuiltMap.area("Control room", Vector3(-2.0, 0.0, 0.6), Vector3(8.0, 2.8, 6.0)),
			BuiltMap.area("Mast", Vector3(13.0, 0.0, -17.0), Vector3(8.0, 3.0, 7.0)),
			BuiltMap.area("Dishes", Vector3(-15.0, 0.0, -16.0), Vector3(8.0, 3.0, 7.0)),
			BuiltMap.area("Trench bridge", Vector3(9.0, -1.65, 13.1), Vector3(6.0, 3.8, 4.2))]
	for row: Array in BY_HAND:
		map.cover_at(Vector3(row[0], 0.0, row[1]), Vector3(row[2], 0.0, row[3]), row[4])
	map.load_covers()
