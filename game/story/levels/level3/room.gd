extends Node3D
## What level 3 adds to the control building: Pell's set and cable, cards and tea, two guns lying
## ready, the ammunition, the two ways of blocking a door and the raiders' ladder.

const Make := preload("res://story/levels/level3/make.gd")
const SignalSet := preload("res://story/levels/level3/signal_set.gd")
const PROPS := "res://art/story/level3/"
const UP := RelayStation.UP

const SET_AT := Vector3(-1.75, UP + 0.77, 4.24)
## Where the cable runs out: a junction box on the trench wall below the south windows.
const PLUG := Vector3(-2.9, -1.0, 9.7)
const AMMO_AT := Vector3(-3.55, UP + 0.96, 0.55)
const M14_AT := Vector3(-4.55, UP + 1.03, 0.05)
const M60_AT := Vector3(-1.0, UP + 1.03, -4.98)
const LADDER_FOOT := Vector3(6.95, 0.0, -3.1)
const LADDER_TOP := Vector3(6.04, UP + 1.2, -3.1)

var screen: SignalSet
var shutter: Node3D
var stack: Node3D
var ladder: Node3D
var guns := {}

var _map: BattleMap
var _walls: ShaderMaterial
var _whole_mesh: NavigationMesh
## One movement at a time for each thing: what to move it with, by name.
var _moves := {}
var _junction_lamp: MeshInstance3D


func build(map: BattleMap, walls: ShaderMaterial) -> void:
	_map = map
	_walls = walls
	_whole_mesh = map.region.navigation_mesh
	screen = SignalSet.new()
	add_child(screen)
	screen.position = SET_AT
	screen.build(walls)
	var kit := Make.kit(self)
	_cable(kit)
	_clutter(kit)
	Make.finish(kit, walls)
	_junction_lamp = Make.glint(self, PLUG + Vector3(0.08, 0.14, 0.0), Color(0.3, 1.0, 0.4), 0.09)
	for row: Array in [[&"m14", M14_AT, 112.0], [&"m60", M60_AT, -88.0]]:
		var gun := SoldierGun.new()
		add_child(gun)
		gun.take(SoldierHold.of(row[0]).model)
		gun.transform = Transform3D(Basis(Vector3.UP, deg_to_rad(row[2])) * Basis(Vector3.BACK, deg_to_rad(90.0 if row[0] == &"m14" else 0.0)), row[1])
		guns[row[0]] = gun
	var ammo := _prop("crate", AMMO_AT + Vector3(0.0, -0.004, 0.0), 14.0)
	ammo.scale = Vector3.ONE * 0.48
	for spot: Vector3 in [Vector3(0.42, 0.0, -0.12), Vector3(0.45, 0.0, 0.1)]:
		_prop("ammo", AMMO_AT + spot, 70.0 + spot.z * 90.0)
	shutter = _shutter()
	stack = _stack()
	ladder = _ladder()


## The thick cable from the set, along the floor, down the outside wall and into the trench.
func _cable(kit: SiteKit) -> void:
	var rubber := Color(0.035, 0.035, 0.04)
	var run := [SET_AT + Vector3(0.0, 0.05, 0.22), Vector3(-1.75, UP + 0.02, 4.9), Vector3(-2.7, UP + 0.03, 5.02),
			Vector3(-2.75, UP + 1.0, 5.08), Vector3(-2.8, UP + 0.98, 5.7), Vector3(-2.84, 0.3, 5.66), Vector3(-2.9, 0.035, 6.4),
			Vector3(-2.96, 0.07, 8.9), Vector3(-2.93, -0.35, 9.5), PLUG]
	for i in run.size() - 1:
		kit.bar(run[i], run[i + 1], 0.04, rubber, &"", MapKit.Kind.MATTE)
	kit.surf = MapSurf.PAINT_CHIPPED
	kit.box(PLUG, Vector3(0.14, 0.34, 0.3), Color(0.55, 0.42, 0.08), &"", 0.0, 0.02, MapKit.Kind.METAL)
	kit.surf = MapSurf.STEEL
	for dz: float in [-0.08, 0.06]:
		kit.cylinder(Transform3D(Basis(Vector3.BACK, PI * 0.5), PLUG + Vector3(0.09, -0.05, dz)), 0.035, 0.05, Color(0.5, 0.5, 0.5), &"", 12, MapKit.Kind.METAL)


## Cards, mugs and a spare magazine on the plotting table; Bas's tea on the desk.
func _clutter(kit: SiteKit) -> void:
	var top := UP + 0.955
	kit.surf = DrydockSurf.PAPER
	for i in 11:
		var spot := Vector3(-4.3 + 0.16 * sin(i * 2.7) - (i % 3) * 0.12, top + 0.0015 * i, 0.5 - 0.13 * cos(i * 1.9) + (0.2 if i > 7 else 0.0))
		kit.box(spot, Vector3(0.062, 0.002, 0.09), Color(0.85, 0.83, 0.76), &"", i * 41.0, 0.0)
	kit.surf = MapSurf.SMOOTH
	for at: Vector3 in [Vector3(-3.75, top, -0.1), Vector3(-4.95, top, 0.35), Vector3(-1.45, UP + 0.77, 4.05)]:
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.055), 0.045, 0.11, Color(0.3, 0.36, 0.33), &"", 16, MapKit.Kind.METAL)
		kit.cylinder(Transform3D(Basis.IDENTITY, at + Vector3.UP * 0.106), 0.038, 0.008, Color(0.16, 0.09, 0.04), &"", 16)
		for y: float in [0.03, 0.08]:
			kit.box(at + Vector3(0.056, y, 0.0), Vector3(0.028, 0.012, 0.012), Color(0.3, 0.36, 0.33), &"", 0.0, 0.0, MapKit.Kind.METAL)
		kit.box(at + Vector3(0.068, 0.055, 0.0), Vector3(0.012, 0.062, 0.012), Color(0.3, 0.36, 0.33), &"", 0.0, 0.0, MapKit.Kind.METAL)


func _prop(name: String, at: Vector3, turn: float, into: Node3D = self) -> Node3D:
	var made := (load(PROPS + name + ".glb") as PackedScene).instantiate() as Node3D
	into.add_child(made)
	made.position = at
	made.rotation.y = deg_to_rad(turn)
	return made


## The steel shutter over the door to the trench, rolled up until it is dropped.
func _shutter() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = Vector3(-2.0, 0.0, 5.02)
	var kit := Make.kit(root)
	kit.surf = MapSurf.PAINT_CHIPPED
	var steel := Color(0.26, 0.31, 0.3)
	for i in 17:
		kit.box(Vector3(0, 0.07 + i * 0.14, 0), Vector3(1.62, 0.132, 0.045), steel, &"", 0.0, 0.016, MapKit.Kind.METAL)
	kit.surf = MapSurf.STEEL
	kit.box(Vector3(0, 0.035, 0), Vector3(1.66, 0.07, 0.085), Color(0.12, 0.13, 0.14), &"", 0.0, 0.01, MapKit.Kind.METAL)
	kit.box(Vector3(0, 0.14, -0.05), Vector3(0.22, 0.04, 0.05), Color(0.6, 0.45, 0.1), &"", 0.0, 0.008, MapKit.Kind.METAL)
	Make.finish(kit, _walls)
	var body := Make.wall(root, Vector3(0, 1.2, 0), Vector3(1.62, 2.4, 0.08))
	body.set_meta(&"surface", &"metal")
	root.set_meta(&"body", body)
	# The drum it rolls from, and its guides, stay put.
	var fixed := Make.kit(self)
	fixed.surf = MapSurf.PAINT_CHIPPED
	fixed.cylinder(Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(-2.0, 2.5, 4.98)), 0.13, 1.76, Color(0.2, 0.25, 0.23), &"", 14, MapKit.Kind.METAL)
	for x: float in [-2.83, -1.17]:
		fixed.box(Vector3(x, 1.2, 5.03), Vector3(0.06, 2.45, 0.1), Color(0.16, 0.18, 0.19), &"", 0.0, 0.008, MapKit.Kind.METAL)
	Make.finish(fixed, _walls)
	return root


## Two army crates and a steel locker beside the west door, to be shoved across it.
func _stack() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	var kit := Make.kit(root)
	kit.surf = MapSurf.PAINT_CHIPPED
	var paint := Color(0.23, 0.28, 0.25)
	kit.box(Vector3(0, 1.0, -0.36), Vector3(0.55, 2.0, 0.7), paint, &"", 0.0, 0.02, MapKit.Kind.METAL)
	kit.box(Vector3(0, 1.0, 0.36), Vector3(0.55, 2.0, 0.7), paint.darkened(0.06), &"", 0.0, 0.02, MapKit.Kind.METAL)
	kit.surf = MapSurf.STEEL
	for z: float in [-0.36, 0.36]:
		for y: float in [1.72, 1.66, 1.6, 0.4, 0.34, 0.28]:
			kit.box(Vector3(0.28, y, z), Vector3(0.012, 0.022, 0.4), Color(0.06, 0.07, 0.07), &"", 0.0, 0.0, MapKit.Kind.METAL)
		kit.box(Vector3(0.29, 1.05, z - signf(z) * 0.27), Vector3(0.025, 0.14, 0.03), Color(0.6, 0.62, 0.62), &"", 0.0, 0.006, MapKit.Kind.METAL)
	Make.finish(kit, _walls)
	for i in 3:
		_prop("crate", Vector3(0.52, 0.462 * i, [0.02, -0.06, 0.05][i]), [91.0, 86.0, 94.0][i], root)
	var body := Make.wall(root, Vector3(0.12, 1.05, 0), Vector3(0.9, 2.1, 1.45))
	body.set_meta(&"surface", &"metal")
	return root


## The raiders' ladder against the east wall, up to the control room window: two rails and rungs, lashed.
func _ladder() -> Node3D:
	var root := Node3D.new()
	add_child(root)
	root.position = LADDER_FOOT
	var run := LADDER_TOP - LADDER_FOOT
	var long := run.length()
	# Built upright, then leant: so it topples from its foot.
	var lean := Node3D.new()
	root.add_child(lean)
	var kit := Make.kit(lean)
	kit.surf = MapSurf.PLANKS
	for side: float in [-0.24, 0.24]:
		kit.box(Vector3(0.0, long * 0.5, side), Vector3(0.075, long, 0.045), Color(0.33, 0.25, 0.16), &"", 0.0, 0.012)
	var y := 0.3
	var i := 0
	while y < long - 0.1:
		kit.box(Vector3(0.0, y + 0.008 * sin(i * 2.1), 0.0), Vector3(0.036, 0.034, 0.52), Color(0.38, 0.29, 0.19).darkened(0.12 * absf(sin(i * 1.7))), &"", 0.0, 0.01)
		y += 0.29
		i += 1
	kit.surf = MapSurf.SACK
	for at: float in [1.2, 3.4]:
		for side: float in [-0.24, 0.24]:
			kit.box(Vector3(0.0, at, side), Vector3(0.095, 0.11, 0.065), Color(0.45, 0.4, 0.27), &"", 0.0, 0.02)
	Make.finish(kit, _walls)
	root.basis = Basis(Vector3.BACK, atan2(-run.x, run.y))
	root.visible = false
	return root


# ---------------------------------------------------------------- doors, navigation and the ladder

## Put the doors as they should be: "" both open, &"west" or &"trench" blocked. With "over" they move.
func block(which: StringName, over: float = 0.0) -> void:
	_shut(which == &"trench", over if which == &"trench" else 0.0)
	var across := Vector3(-9.3, 0.0, 1.5)
	var aside := Vector3(-9.2, 0.0, 3.2)
	_slide(stack, across if which == &"west" else aside, over if which == &"west" else 0.0)
	var holes: Array[AABB] = []
	if which == &"trench":
		holes.append(AABB(Vector3(-2.9, -0.5, 4.5), Vector3(1.8, 1.5, 1.6)))
	elif which == &"west":
		holes.append(AABB(Vector3(-10.4, -0.5, 0.6), Vector3(1.6, 1.5, 1.8)))
	_cut_navigation(holes)


## The shutter runs down out of its drum: rolled up it is not there at all.
func _shut(down: bool, over: float) -> void:
	_moves.erase(&"shutter")
	if over <= 0.0:
		_rolled(1.0 if down else 0.0)
		return
	_moves[&"shutter"] = _roll.bind([0.0], over)


func _roll(delta: float, age: Array, over: float) -> bool:
	age[0] += delta
	_rolled(smoothstep(0.0, 1.0, age[0] / over))
	return age[0] < over


func _rolled(share: float) -> void:
	shutter.visible = share > 0.02
	shutter.scale.y = maxf(share, 0.02)
	shutter.position.y = 2.38 * (1.0 - shutter.scale.y)
	(shutter.get_meta(&"body") as StaticBody3D).collision_layer = 1 if share > 0.6 else 0


## Take the walkable ground out of the blocked doorways, so nobody tries to come through.
func _cut_navigation(holes: Array[AABB]) -> void:
	if holes.is_empty():
		_map.region.navigation_mesh = _whole_mesh
		return
	var mesh := _whole_mesh.duplicate() as NavigationMesh
	var points := _whole_mesh.get_vertices()
	mesh.clear_polygons()
	for i in _whole_mesh.get_polygon_count():
		var polygon := _whole_mesh.get_polygon(i)
		var low := points[polygon[0]]
		var high := low
		for index in polygon:
			low = low.min(points[index])
			high = high.max(points[index])
		var area := AABB(low, high - low).grow(0.01)
		if not holes.any(func(hole: AABB) -> bool: return hole.intersects(area)):
			mesh.add_polygon(polygon)
	_map.region.navigation_mesh = mesh


func _slide(thing: Node3D, to: Vector3, over: float) -> void:
	_moves.erase(thing)
	if over <= 0.0:
		thing.position = to
		return
	_moves[thing] = _move.bind(thing, thing.position, to, over, [0.0])


func _move(delta: float, thing: Node3D, from: Vector3, to: Vector3, over: float, age: Array) -> bool:
	age[0] += delta
	thing.position = from.lerp(to, smoothstep(0.0, 1.0, age[0] / over))
	return age[0] < over


## The ladder topples away from the wall and lies in the snow.
func push_ladder() -> void:
	var age := [0.0]
	var from := ladder.basis
	var fall := func(delta: float) -> bool:
		age[0] += delta
		var t := clampf(age[0] / 1.3, 0.0, 1.0)
		ladder.basis = Basis(Vector3.BACK, -ease(t, 2.4) * deg_to_rad(105.0)) * from
		return t < 1.0
	_moves[&"ladder"] = fall


func stand_ladder(shown: bool) -> void:
	_moves.erase(&"ladder")
	var run := LADDER_TOP - LADDER_FOOT
	ladder.basis = Basis(Vector3.BACK, atan2(-run.x, run.y))
	ladder.visible = shown


func connected(yes: bool) -> void:
	_junction_lamp.visible = yes
	screen.lost = not yes


func _physics_process(delta: float) -> void:
	for key: Variant in _moves.keys():
		if not (_moves[key] as Callable).call(delta):
			_moves.erase(key)
