class_name DrydockYard
extends Object
## The two end yards where teams start, and the open strip between the dock and the sheds.

const Props := preload("res://maps/common/map_props.gd")
const M := MapMaterials.Kind.METAL
const BLUE := Color("3f6f8f")
const RUST := Color("8a4f36")
const OLIVE := Color("4b5344")
const GREY := Color("8c8f7e")


static func build(_map: Drydock, kit: DrydockKit) -> void:
	_ends(kit)
	_dockside(kit)


## Screens of containers so neither end can see into the other.
static func _ends(kit: DrydockKit) -> void:
	kit.container(Vector3(-22.0, 0, 2.6), 90.0, GREY)
	kit.container(Vector3(-18.6, 0, -3.4), 90.0, OLIVE)
	kit.container(Vector3(-22.6, 0, 9.6), 90.0, BLUE)
	kit.container(Vector3(22.0, 0, 2.6), 90.0, RUST)
	kit.container(Vector3(18.6, 0, -3.4), 90.0, BLUE)
	kit.container(Vector3(22.6, 0, 9.6), 90.0, OLIVE)
	for side: float in [-1.0, 1.0]:
		kit.crate_stack(Vector3(side * 26.0, 0, -7.6), Vector3(2.4, 1.65, 1.2), 0.0, OLIVE)
		kit.crate_stack(Vector3(side * 26.5, 0, 6.4), Vector3(1.2, 1.1, 2.0), 0.0)
		kit.crate_stack(Vector3(side * 18.4, 0, 8.6), Vector3(1.8, 1.1, 1.0), 10.0 * side)
		Props.sandbags(kit, Vector3(side * 19.0, 0, -9.4), Vector3(side * 17.0, 0, -9.0), 5)
		for k in 3:
			kit.drum(Vector3(side * (29.6 - k * 0.7), 0, 19.8), [Color("d9782d"), Color("4a5258"), BLUE][k])
	Props.truck(kit, Vector3(-27.0, 0, 16.5), 12.0)
	kit.container(Vector3(28.4, 0, 16.4), 90.0, GREY)
	kit.sign_board(Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-30.85, 1.7, -4.0)), ["GATE 1", "REPORT TO OFFICE"], 1.6, 0.9, Color("26455a"))
	kit.sign_board(Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(30.85, 1.7, 1.0)), ["GATE 2", "NO ENTRY"], 1.6, 0.9)
	for x: float in [-29.5, 29.5]:
		Props.lamp(kit, Vector3(x, 0, 8.0), 0.0 if x < 0.0 else 180.0)
		kit.lamps.append([Vector3(x - signf(x) * 0.8, 4.5, 8.0), Color("ffb060"), 8.0, 0.6])


## The strip between the dock and the sheds: the SMG player's way round.
static func _dockside(kit: DrydockKit) -> void:
	kit.crate_stack(Vector3(-9.0, 0, 7.4), Vector3(1.8, 1.1, 1.0), -8.0)
	kit.crate_stack(Vector3(4.6, 0, 8.8), Vector3(1.6, 1.65, 1.2), 5.0, OLIVE)
	kit.crate_stack(Vector3(12.0, 0, 7.6), Vector3(1.2, 1.0, 1.2), 25.0)
	# The yard's capstan and a pump.
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(-3.6, 0.45, 7.8)), 0.45, 0.9, Color("24282b"), &"metal", 16, M, 0.3)
	kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(-3.6, 0.98, 7.8)), 0.52, 0.16, RUST, &"", 16, M)
	kit.box(Vector3(-14.6, 0.55, 8.2), Vector3(1.6, 1.1, 0.9), Color("3f6f8f"), &"metal", 0.0, 0.12, M)
	Props.pipe(kit, [Vector3(-14.6, 0.9, 7.7), Vector3(-14.6, 0.9, 6.3), Vector3(-14.6, -1.4, 6.0)], 0.11, RUST)
	Props.valve(kit, Transform3D(Basis(Vector3.UP, PI * 0.5), Vector3(-13.78, 0.7, 8.2)), 0.18)
	# Gas bottles in their trolley and the grinder left running.
	var was := kit.surf
	for k in 3:
		var x := 8.6 + k * 0.32
		var paint: Color = [Color("6e3a30"), Color("2f3d49"), Color("454a3c")][k]
		kit.surf = MapSurf.PAINT_CHIPPED
		kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(x, 0.63, 9.45)), 0.13, 1.26, paint, &"metal", 12)
		# The shoulder, the neck ring and the brass valve on top.
		kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(x, 1.3, 9.45)), 0.13, 0.08, paint.darkened(0.15), &"", 12, MapMaterials.Kind.MATTE, 0.05)
		kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(x, 1.36, 9.45)), 0.05, 0.05, Color("3a3d3e"), &"", 8, M)
		kit.cylinder(Transform3D(Basis.IDENTITY, Vector3(x, 1.41, 9.45)), 0.022, 0.07, Color("8a7448"), &"", 8, M)
	kit.surf = was
	kit.box(Vector3(-1.9, 0.45, 9.3), Vector3(1.1, 0.9, 0.6), OLIVE, &"metal", 0.0, 0.05, M)
	kit.cylinder(Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(-1.9, 1.05, 9.3)), 0.16, 0.07, Color("93968e"), &"", 16, M)
