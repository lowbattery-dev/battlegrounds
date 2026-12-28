class_name SwitchyardData
extends Object
## What matches, bots and tests need to know: starts, bomb sites, zones, cover, and the places the
## pictures are taken from.

## Feet, then the way they look (degrees; 0 is north, -90 east).
const WEST := [[-28.6, -19.0, -90.0], [-28.6, -14.4, -90.0], [-28.6, -8.6, -106.0], [-28.6, -3.4, -90.0],
		[-28.4, 1.8, -90.0], [-28.6, 6.6, -90.0], [-28.4, 12.0, -75.0], [-28.6, 17.8, -76.0]]
const EAST := [[28.8, -10.6, 75.0], [28.6, -5.4, 90.0], [28.6, -0.6, 90.0], [28.6, 3.0, 75.0],
		[28.6, 7.8, 90.0], [28.8, 13.0, 75.0], [28.6, 16.8, 90.0], [28.6, 20.3, 75.0]]
const ANYWHERE := [[-9.0, -19.4, -90.0], [9.0, -19.4, 90.0], [-7.8, 19.2, -90.0], [-9.0, 8.0, -90.0], [16.0, -4.4, 90.0], [-19.0, 19.4, 0.0]]
## Feet, the way the danger lies, low or tall.
const BY_HAND := [
	[-4.0, -10.8, 0.0, 1.0, true], [13.0, -11.5, 0.0, 1.0, true], [-18.5, 0.3, 0.0, -1.0, false], [8.5, 6.6, 0.0, -1.0, true],
]
## Name, feet, facing and pitch.
const PLACES := [
	["01_west_start", Vector3(-28.5, 0.05, -5.0), -92.0, 3.0], ["02_lane_a", Vector3(-19.0, 0.05, -11.8), -88.0, 2.0],
	["03_lane_b", Vector3(-21.0, 0.05, -2.2), -90.0, 4.0], ["04_cabin_front", Vector3(-8.0, 0.05, 6.8), -52.0, 14.0],
	["05_boxcar_door", Vector3(-12.6, 0.05, 8.0), 0.0, 4.0], ["06_lane_c", Vector3(-20.0, 0.05, 7.0), -90.0, 2.0],
	["07_cabin_up", Vector3(1.0, 2.85, -1.2), 145.0, -10.0], ["08_cabin_below", Vector3(-3.0, 0.05, -0.4), -35.0, 0.0],
	["09_tanks", Vector3(2.0, 0.05, -10.4), -48.0, 8.0], ["10_tank_close", Vector3(14.0, 0.05, -13.2), -20.0, 12.0],
	["11_engine_shed", Vector3(15.0, 0.05, -9.5), -55.0, 6.0], ["12_platform", Vector3(-13.0, 1.05, 10.9), -90.0, 0.0],
	["13_shed_inside", Vector3(-9.0, 1.05, 14.0), -95.0, 3.0], ["14_shed_east", Vector3(18.6, 1.05, 18.6), 70.0, 0.0],
	["15_east_start", Vector3(28.5, 0.05, -2.0), 92.0, 3.0], ["16_under_wagon", Vector3(-9.0, 0.05, -4.0), 0.0, 0.0],
	["17_west_landmark", Vector3(-12.0, 0.05, -3.5), 58.0, 8.0], ["18_north_path", Vector3(-27.0, 0.05, -19.3), -90.0, 2.0],
]
const VIEWS := [[Vector3(-27.0, 9.0, 9.0), Vector3(0.0, 1.5, -5.0)], [Vector3(-19.0, 2.2, -11.8), Vector3(0.0, 2.6, -8.0)],
		[Vector3(19.0, 3.4, 7.6), Vector3(0.0, 2.6, -3.0)]]
const ROUTES := [["north lane", Vector3(0, 0, -11)], ["cabin", Vector3(0, 0, -1)], ["goods shed", Vector3(0, 1.0, 16)]]


static func fill(map: Switchyard) -> void:
	for pair: Array in [[WEST, Teams.LANTERN], [EAST, Teams.CORVANE], [ANYWHERE, Teams.NONE]]:
		for spot: Array in pair[0]:
			var high := 1.0 if spot[1] > 12.4 and spot[0] > -13.8 and spot[0] < 19.8 else 0.0
			map.spawn_at(Vector3(spot[0], high, spot[1]), spot[2], pair[1])
	# Both sites lie nearer the east, where the defending side starts.
	map.sites = [BuiltMap.area("A", Vector3(14.0, 0.0, -12.0), Vector3(5.0, 3.0, 4.0)), BuiltMap.area("B", Vector3(16.6, 1.0, 16.4), Vector3(4.6, 3.0, 4.4))]
	map.zones = [BuiltMap.area("Cabin", Vector3(0.0, 0.0, -2.1), Vector3(8.0, 2.7, 5.0)), BuiltMap.area("Goods shed", Vector3(-1.0, 1.0, 15.8), Vector3(8.0, 3.0, 6.0)),
			BuiltMap.area("Tank cars", Vector3(9.0, 0.0, -12.2), Vector3(8.0, 3.0, 6.0)), BuiltMap.area("Timber", Vector3(-14.0, 0.0, -11.0), Vector3(8.0, 3.0, 6.0))]
	for row: Array in BY_HAND:
		map.cover_at(Vector3(row[0], 0.0, row[1]), Vector3(row[2], 0.0, row[3]), row[4])
	map.load_covers()
