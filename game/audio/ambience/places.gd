extends Object
## What is heard where, map by map. Levels are what is heard close by (dB, loudest tenth of a
## second): beds about -37, things at hand -35, far things lower. A shot is near -16 and the
## player's own walking step near -27.


static func drydock(a: Ambience) -> void:
	a.outdoor(&"harbour_dawn", -37.0)
	# Sheds and offices to the south, the hull in the dock, the fuel hut on the quay.
	a.room(AABB(Vector3(-20, -0.5, 10), Vector3(12, 4.0, 11)), &"room_shed", -40.0, 0.7, 0.55, 0.45, true)
	a.room(AABB(Vector3(-6, -0.5, 10), Vector3(14, 3.5, 11)), &"room_office", -43.0, 0.75, 0.4, 0.25)
	a.room(AABB(Vector3(-6, 3.0, 10), Vector3(14, 3.2, 11)), &"room_office", -43.0, 0.65, 0.4, 0.3, true)
	a.room(AABB(Vector3(10.5, -0.5, 10), Vector3(10.5, 4.0, 11)), &"room_shed", -40.0, 0.7, 0.55, 0.45, true)
	a.room(AABB(Vector3(-10, -1.7, -4), Vector3(19, 3.4, 6)), &"room_hull", -37.0, 0.75, 0.8, 0.6)
	a.room(AABB(Vector3(21.5, -0.5, -21), Vector3(5, 3.3, 3)), &"room_shed", -41.0, 0.55, 0.35, 0.2, true)
	for x: float in [-18.0, 2.0, 20.0]:
		a.loop(&"quay_water", Vector3(x, -1.2, -22.6), -35.0, 3.0)
	a.loop(&"transformer", Vector3(-7.8, 1.4, 16.0), -39.0, 1.5)
	a.loop(&"lamp_hum", Vector3(-17.0, 2.8, 16.0), -44.0, 1.2)
	a.loop(&"lamp_hum", Vector3(4.0, 2.7, 15.0), -45.0, 1.2)
	a.loop(&"lamp_hum", Vector3(-5.5, -0.7, -1.0), -44.0, 1.2)
	a.loop(&"clock", Vector3(1.0, 2.6, 10.3), -40.0, 1.5)
	# Where the steam already rises.
	a.loop(&"steam", Vector3(14.6, -1.3, -7.6), -38.0, 1.5)
	a.loop(&"steam", Vector3(-9.6, 3.4, 12.0), -40.0, 1.5)
	a.loop(&"generator", Vector3(27.4, 0.5, -19.5), -37.0, 2.0)
	a.single(&"weld", [Vector3(-1.75, 1.07, 9.3)], Vector2(5.0, 16.0), -36.0, 2.5)
	a.single(&"gull", [Vector3(-20, 14, -30), Vector3(10, 18, -28), Vector3(30, 14, 6), Vector3(-30, 12, 8), Vector3(2, 16, 24)], Vector2(8.0, 22.0), -36.0, 14.0)
	a.single(&"halyard", [Vector3(7.0, 6.5, -1.0), Vector3(-8.6, 7.2, -1.0)], Vector2(4.0, 13.0), -39.0, 4.0)
	a.single(&"creak_crane", [Vector3(1.0, 9.0, -15.4), Vector3(-3.0, 13.0, -8.0), Vector3(1.0, 8.2, -11.2)], Vector2(9.0, 24.0), -37.0, 8.0)
	a.single(&"creak_hull", [Vector3(-9.0, 0.5, -1.0), Vector3(0.0, 1.6, -3.5), Vector3(8.0, 0.0, 1.5)], Vector2(8.0, 22.0), -37.0, 4.0)
	a.single(&"tin_sheet", [Vector3(-12.0, 3.3, 11.0), Vector3(16.0, 3.3, 20.0), Vector3(24.0, 2.8, -19.5)], Vector2(11.0, 30.0), -38.0, 5.0)
	a.single(&"drip", [Vector3(-7.0, 0.0, 14.0), Vector3(9.6, 0.0, 12.0), Vector3(-4.0, -1.2, -3.0), Vector3(3.0, -1.2, 1.0), Vector3(-19.0, 0.0, 12.0)], Vector2(3.0, 11.0), -40.0, 2.0)
	a.single(&"horn", [Vector3(-180, 3, -90), Vector3(60, 3, -220)], Vector2(45.0, 110.0), -39.0, 40.0)
	a.single(&"bell", [Vector3(10, 14, -90)], Vector2(70.0, 160.0), -43.0, 20.0)
	a.single(&"dog", [Vector3(-90, 3, 60), Vector3(40, 3, -90)], Vector2(30.0, 90.0), -43.0, 20.0)


static func switchyard(a: Ambience) -> void:
	# A winter noon inland: wind through bare birches, iron ticking in the sun, far things.
	a.outdoor(&"wind_soft", -37.0)
	# The goods shed, its office, the signal cabin below and above, the engine shed.
	a.room(AABB(Vector3(-14, 0.5, 12.3), Vector3(34, 4.2, 8.3)), &"room_shed", -40.0, 0.65, 0.6, 0.55, true)
	a.room(AABB(Vector3(-13.8, 0.5, 16.6), Vector3(4.4, 2.8, 4.0)), &"room_office", -43.0, 0.75, 0.35, 0.2)
	a.room(AABB(Vector3(-4, -0.5, -4.6), Vector3(8, 3.2, 5.0)), &"room_office", -43.0, 0.6, 0.35, 0.2)
	a.room(AABB(Vector3(-4, 2.7, -4.6), Vector3(8, 2.9, 5.0)), &"room_office", -44.0, 0.45, 0.3, 0.2, true)
	a.room(AABB(Vector3(24.5, -0.5, -20.6), Vector3(5.5, 5.5, 7.4)), &"room_shed", -40.0, 0.55, 0.55, 0.45, true)
	a.loop(&"clock", Vector3(0.0, 4.9, -4.4), -41.0, 1.5)
	a.loop(&"lamp_hum", Vector3(3.0, 4.0, 16.4), -45.0, 1.2)
	a.loop(&"transformer", Vector3(20.6, 1.2, -11.4), -40.0, 1.5)
	a.loop(&"generator", Vector3(26.0, 0.8, -16.5), -39.0, 2.0)
	a.single(&"creak_hull", [Vector3(-21.0, 2.0, -16.5), Vector3(3.0, 2.0, -16.5), Vector3(11.0, 1.5, 3.2), Vector3(-15.0, 1.0, -7.2), Vector3(20.0, 2.0, -7.2)], Vector2(7.0, 20.0), -39.0, 4.0)
	a.single(&"tin_sheet", [Vector3(-12.0, 2.0, 21.3), Vector3(16.0, 2.0, 21.3), Vector3(27.0, 5.5, -16.9), Vector3(3.0, 5.0, 16.0)], Vector2(10.0, 28.0), -38.0, 5.0)
	a.single(&"halyard", [Vector3(-30.0, 6.0, -23.4), Vector3(11.0, 6.0, -23.4)], Vector2(6.0, 18.0), -41.0, 4.0)
	a.single(&"drip", [Vector3(-7.0, 1.0, 19.0), Vector3(9.0, 1.0, 13.0), Vector3(27.0, 0.0, -18.0)], Vector2(5.0, 14.0), -41.0, 2.0)
	# Crows in the birches, and the rails ticking as the sun warms them.
	a.single(&"crow", [Vector3(-55, 9, -35), Vector3(48, 11, -42), Vector3(-30, 8, 45), Vector3(60, 10, 25)], Vector2(9.0, 28.0), -37.0, 16.0)
	a.single(&"rail_tick", [Vector3(-14.0, 0.2, -16.5), Vector3(6.0, 0.2, -16.5), Vector3(18.0, 0.2, 3.2), Vector3(-10.0, 0.2, -7.2)], Vector2(3.0, 10.0), -40.0, 3.0)
	a.single(&"bell", [Vector3(-90, 6, -10)], Vector2(60.0, 140.0), -41.0, 20.0)
	a.single(&"horn", [Vector3(-220, 3, -40), Vector3(180, 3, 30)], Vector2(50.0, 120.0), -38.0, 40.0)
	a.single(&"dog", [Vector3(-60, 3, -70), Vector3(70, 3, 50)], Vector2(35.0, 100.0), -43.0, 20.0)


static func firing_range(a: Ambience) -> void:
	a.outdoor(&"wind_soft", -39.0)
	a.outdoor(&"sea_open", -41.0)
	# The yard's two roofed corners, and the roof over the firing line, open all round.
	a.room(AABB(Vector3(18.9, -0.5, 2.7), Vector3(9.3, 3.7, 10.5)), &"room_shed", -42.0, 0.5, 0.45, 0.4, true)
	a.room(AABB(Vector3(9.8, -0.5, 17.0), Vector3(9.3, 3.7, 6.4)), &"room_shed", -42.0, 0.4, 0.4, 0.35, true)
	a.room(AABB(Vector3(-7.2, -0.5, -1.3), Vector3(14.4, 3.8, 5.6)), &"room_shed", -48.0, 0.15, 0.15, 0.2, true)
	a.loop(&"generator", Vector3(21.0, 0.5, -10.6), -38.0, 2.0)
	a.loop(&"lamp_hum", Vector3(23.5, 2.9, 7.9), -44.0, 1.2)
	a.single(&"gull", [Vector3(-55, 14, -60), Vector3(-45, 10, -10), Vector3(-40, 18, 20), Vector3(10, 24, -90), Vector3(40, 16, -40)], Vector2(5.0, 17.0), -37.0, 16.0)
	# The windsock's pole.
	a.single(&"halyard", [Vector3(-24.0, 5.0, -12.0)], Vector2(5.0, 15.0), -38.0, 4.0)
	a.single(&"tin_sheet", [Vector3(20.0, 3.0, -13.0), Vector3(23.5, 3.2, 9.0), Vector3(14.0, 3.2, 20.0)], Vector2(12.0, 32.0), -39.0, 5.0)
	a.single(&"creak_hull", [Vector3(-23.0, 3.0, -12.0), Vector3(-34.7, 5.0, 0.0)], Vector2(20.0, 45.0), -42.0, 4.0)
	a.single(&"horn", [Vector3(-250, 3, -150), Vector3(-200, 3, 60)], Vector2(60.0, 130.0), -40.0, 40.0)


# The two places of the story only: the open air; what stands where is added when they are built.
static func glasshouse(a: Ambience) -> void:
	a.outdoor(&"wind_soft", -40.0)
	a.outdoor(&"harbour_dawn", -44.0)


static func breakwater(a: Ambience) -> void:
	a.outdoor(&"sea_storm", -34.0)
	a.outdoor(&"wind_soft", -38.0)


static func relay(a: Ambience) -> void:
	a.outdoor(&"wind_snow", -37.0)
	a.outdoor(&"wind_soft", -42.0)
	# The station below and above, and the huts.
	a.room(AABB(Vector3(-9.6, -0.5, -5.1), Vector3(15.2, 3.7, 10.2)), &"room_shed", -39.0, 0.75, 0.5, 0.35)
	a.room(AABB(Vector3(-9.6, 3.2, -5.1), Vector3(15.2, 3.2, 10.2)), &"room_office", -40.0, 0.6, 0.4, 0.3)
	a.room(AABB(Vector3(10.0, -0.5, 0.0), Vector3(5.2, 3.2, 4.6)), &"room_shed", -41.0, 0.55, 0.35, 0.2)
	a.room(AABB(Vector3(-31.2, -0.5, -2.6), Vector3(3.4, 3.2, 4.8)), &"room_shed", -42.0, 0.5, 0.3, 0.2, true)
	a.room(AABB(Vector3(26.6, -0.5, -1.4), Vector3(3.8, 3.1, 4.0)), &"room_shed", -42.0, 0.5, 0.3, 0.2, true)
	# The diesel, the racks of valves, the mast's transmitter, the clocks upstairs and the lamps.
	a.loop(&"generator", Vector3(1.8, 0.8, 1.4), -36.0, 2.5)
	for x: float in [-7.6, -5.4]:
		a.loop(&"lamp_hum", Vector3(x, 1.4, -0.9), -42.0, 1.2)
	a.loop(&"transformer", Vector3(21.6, 1.4, -20.2), -38.0, 2.0)
	a.loop(&"clock", Vector3(5.4, 5.7, -2.4), -40.0, 1.5)
	# The stove in the station, and the guy wires of the mast singing.
	a.loop(&"stove", Vector3(-8.2, 0.8, 4.0), -36.0, 1.8)
	for guy: Vector3 in [Vector3(30.0, 5.0, -22.0), Vector3(3.6, 5.0, -22.4)]:
		a.loop(&"wire_sing", guy, -41.0, 4.0)
	a.loop(&"lamp_hum", Vector3(-10.2, 2.6, 1.5), -45.0, 1.0)
	# Wires and lattice in the wind, loose sheet metal, and far down the valley a dog and the church.
	a.single(&"halyard", [Vector3(16.5, 9.0, -19.6), Vector3(3.6, 1.0, -22.4), Vector3(30.0, 1.0, -22.0)], Vector2(5.0, 15.0), -39.0, 5.0)
	a.single(&"creak_crane", [Vector3(16.5, 16.0, -19.6), Vector3(-20.5, 6.0, -16.6), Vector3(-10.4, 5.0, -19.4)], Vector2(8.0, 22.0), -38.0, 7.0)
	a.single(&"tin_sheet", [Vector3(-21.6, 2.7, 6.0), Vector3(23.6, 2.7, 3.0), Vector3(12.6, 3.0, 2.3)], Vector2(10.0, 28.0), -39.0, 5.0)
	a.single(&"creak_hull", [Vector3(21.6, 1.5, 7.8), Vector3(-6.0, 7.0, -1.6)], Vector2(12.0, 30.0), -41.0, 4.0)
	a.single(&"bell", [Vector3(-32, -48, 231)], Vector2(60.0, 140.0), -43.0, 40.0)
	a.single(&"dog", [Vector3(-60, -46, 220), Vector3(150, -30, 190)], Vector2(30.0, 90.0), -44.0, 40.0)
