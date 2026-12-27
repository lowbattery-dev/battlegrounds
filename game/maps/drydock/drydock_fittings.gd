class_name DrydockFittings
extends Object
## The things in and round the buildings: desks with their lamps and papers, cabinets, a work lamp
## on its stand, a tube that stutters, clocks, extinguishers, bins, sacks and worn tyres in corners.

const Props := preload("res://maps/common/map_props.gd")
const M := MapMaterials.Kind.METAL
const TUBE_AT := Vector3(-17.0, 2.8, 11.7)


static func build(map: Drydock, kit: DrydockKit) -> void:
	_work_lamp(map, kit)
	_tube_tray(kit)
	_indoors(kit)
	_corners(kit)


## What moves cannot be baked: the two tubes over the shed's near door.
static func live(map: Drydock) -> void:
	var material := ShaderMaterial.new()
	material.shader = preload("res://maps/drydock/drydock_tube.gdshader")
	for z: float in [-0.07, 0.07]:
		var tube := MeshInstance3D.new()
		var shape := BoxMesh.new()
		shape.size = Vector3(0.92, 0.035, 0.045)
		tube.mesh = shape
		tube.material_override = material
		tube.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		tube.position = TUBE_AT + Vector3(0, 0.02, z)
		map.add_child(tube)


static func _tube_tray(kit: DrydockKit) -> void:
	kit.box(TUBE_AT + Vector3.UP * 0.07, Vector3(1.04, 0.05, 0.26), Color("8c8f7e"), &"", 0.0, 0.0, M)
	for x: float in [-0.49, 0.49]:
		kit.box(TUBE_AT + Vector3(x, 0.028, 0), Vector3(0.05, 0.065, 0.22), Color("4a5258"), &"", 0.0, 0.0, M)
	for x: float in [-0.4, 0.4]:
		Props.tube(kit, TUBE_AT + Vector3(x, 0.09, 0), TUBE_AT + Vector3(x, 0.42, 0), 0.008, Color("24282b"), 5)


## A lamp on a stand, left on in the spray bay.
static func _work_lamp(map: Drydock, kit: DrydockKit) -> void:
	var at := Vector3(-18.9, 0.0, 19.9)
	var top := at + Vector3.UP * 1.45
	for i in 3:
		var a := TAU * i / 3.0 + 0.4
		Props.tube(kit, at + Vector3(cos(a) * 0.34, 0.01, sin(a) * 0.34), at + Vector3.UP * 0.6, 0.016, Color("c08a2a"), 6)
	Props.tube(kit, at + Vector3.UP * 0.55, top, 0.022, Color("c08a2a"), 8)
	var head := Transform3D(Basis(Vector3.UP, deg_to_rad(145.0)) * Basis(Vector3.RIGHT, 0.25), top)
	kit.box_xf(head, Vector3(0.38, 0.27, 0.11), Color("2b2e30"), &"", 0.0, M)
	kit.box_xf(head.translated_local(Vector3(0, 0, 0.06)), Vector3(0.3, 0.19, 0.012), Color("fff2d0"), &"", 0.0, MapMaterials.Kind.GLOW)
	for y: float in [-0.06, 0.0, 0.06]:
		kit.box_xf(head.translated_local(Vector3(0, y, 0.072)), Vector3(0.33, 0.008, 0.008), Color("24282b"), &"", 0.0, M)
	Props.cable(kit, at + Vector3(0, 0.55, 0), Vector3(-19.8, 0.02, 18.6), 0.04, 0.012)
	map.lamps.append([head * Vector3(0, 0, 0.35), Color("ffe6b8"), 4.5, 1.1])


## A desk as big as before, and as solid: a real steel desk, a lamp with a jointed arm, forms and a
## chair pushed in.
static func desk(kit: DrydockKit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var xf := Transform3D(turn, at)
	kit.collide_box(xf.translated_local(Vector3(0, 0.76, 0)), Vector3(1.6, 0.06, 0.75), &"wood")
	for x: float in [-0.55, 0.55]:
		kit.collide_box(xf.translated_local(Vector3(x, 0.37, 0)), Vector3(0.42, 0.72, 0.68), &"wood")
	var scan := MapModels.size("yd_desk")
	var keep := kit.keep
	kit.keep = true
	kit.model("yd_desk", Transform3D(turn * Basis.from_scale(Vector3(1.6 / scan.x, 0.79 / scan.y, 0.75 / scan.z)), at))
	var random := RandomNumberGenerator.new()
	random.seed = int(at.x * 17.0 + at.z * 3.0 + at.y * 11.0) + 300
	for i in 5:
		var spot := Vector3(random.randf_range(-0.45, 0.35), 0.793 + i * 0.0014, random.randf_range(-0.12, 0.22))
		var flat := Basis(Vector3.UP, random.randf_range(-0.5, 0.5)) * Basis(Vector3.RIGHT, -PI * 0.5)
		kit.sheet(xf * Transform3D(flat, spot), Vector2(0.21, 0.297), random.randi() % 16)
	var lamp := xf.translated_local(Vector3(0.58, 0.79, -0.2)) * Transform3D(Basis(Vector3.UP, -0.7).scaled(Vector3.ONE * 0.62), Vector3.ZERO)
	kit.fine.model("yd_desk_lamp", lamp, Color(0.16, 0.24, 0.2))
	kit.box_xf(lamp * Transform3D(Basis.IDENTITY, Vector3(0, 0.6, 0.23)), Vector3(0.045, 0.012, 0.045), Color("ffe2b0"), &"", 0.0, MapMaterials.Kind.GLOW)
	kit.lamps.append([xf * Vector3(0.42, 1.05, 0.0), Color("ffb050"), 2.4, 0.75])
	if random.randf() < 0.55:
		kit.fine.model("yd_radio", xf * Transform3D(Basis(Vector3.UP, 0.3).scaled(Vector3.ONE * 0.6), Vector3(-0.52, 0.79, -0.15)))
	else:
		kit.fine.model("yd_carton", xf * Transform3D(Basis(Vector3.UP, 0.4).scaled(Vector3.ONE * 0.6), Vector3(-0.52, 0.79, -0.12)))
	kit.fine.model("yd_chair", xf * Transform3D(Basis(Vector3.UP, PI + random.randf_range(-0.35, 0.35)).scaled(Vector3.ONE * 0.92), Vector3(random.randf_range(-0.1, 0.1), 0.0, 0.2)))
	kit.keep = keep
	kit.contact(at, Vector2(1.6, 0.75), turn.get_euler().y)


## A steel drawer cabinet, as solid as the box it replaces.
static func cabinet(kit: DrydockKit, at: Vector3, yaw: float) -> void:
	var turn := Basis(Vector3.UP, deg_to_rad(yaw))
	var xf := Transform3D(turn, at)
	kit.collide_box(xf.translated_local(Vector3(0, 0.7, 0)), Vector3(0.75, 1.4, 0.55), &"metal")
	var scan := MapModels.size("yd_drawers")
	kit.model("yd_drawers", Transform3D(turn * Basis.from_scale(Vector3(0.75 / scan.x, 1.4 / scan.y, 0.55 / scan.z)), at))
	kit.fine.model("yd_carton", xf * Transform3D(Basis(Vector3.UP, 0.3).scaled(Vector3.ONE * 0.8), Vector3(0.1, 1.4, 0.0)))
	kit.contact(at, Vector2(0.75, 0.55), turn.get_euler().y)


static func _indoors(kit: DrydockKit) -> void:
	var keep := kit.keep
	kit.keep = true
	# Clocks over the doors inside, extinguishers beside them.
	for spot: Array in [[Vector3(-14.0, 2.45, 20.86), PI], [Vector3(10.64, 2.4, 14.2), PI * 0.5], [Vector3(2.8, 2.5, 20.86), PI]]:
		kit.fine.model("yd_wall_clock", Transform3D(Basis(Vector3.UP, spot[1]).scaled(Vector3.ONE * 1.2), spot[0]))
	for spot: Array in [[Vector3(-18.9, 0.35, 10.34), 0.0], [Vector3(14.0, 0.35, 10.34), 0.0], [Vector3(-5.66, 0.35, 14.3), PI * 0.5],
			[Vector3(-8.34, 0.35, 11.7), -PI * 0.5]]:
		var turn := Basis(Vector3.UP, spot[1])
		kit.fine.model("yd_extinguisher", Transform3D(turn, spot[0]))
		kit.box((spot[0] as Vector3) + Vector3.UP * 0.33 - turn.z * 0.12, Vector3(0.2, 0.3, 0.02), Color("a8432f"), &"", rad_to_deg(spot[1]), 0.0)
	# Cartons and gas bottles on the shelves' ends and by the benches.
	for spot: Array in [[Vector3(-11.0, 0.9, 18.7), 0.9], [Vector3(17.6, 0.9, 12.6), 0.8], [Vector3(11.3, 0.9, 18.4), 0.7]]:
		kit.fine.model("yd_gas_bottle", Transform3D(Basis(Vector3.UP, 0.7).scaled(Vector3.ONE * float(spot[1])), spot[0]))
	_stack(kit, Vector3(20.55, 0, 14.3), &"metal", Vector3(0.5, 1.3, 0.55))
	kit.model("yd_hand_truck", Transform3D(Basis(Vector3.UP, -PI * 0.5), Vector3(20.52, 0, 14.3)))
	kit.keep = keep


## A thing big enough to bump into: the collider goes with it.
static func _stack(kit: DrydockKit, at: Vector3, surface: StringName, size: Vector3) -> void:
	kit.collide_box(Transform3D(Basis.IDENTITY, at + Vector3.UP * size.y * 0.5), size, surface)
	kit.contact(at, Vector2(size.x, size.z), 0.0, 0.45, 0.25)


## Where rubbish ends up: the far corners and the backs of the alleys.
static func _corners(kit: DrydockKit) -> void:
	var keep := kit.keep
	kit.keep = true
	var random := RandomNumberGenerator.new()
	random.seed = 77
	# Old tyres, three high.
	for at: Vector2 in [Vector2(-30.3, 20.6), Vector2(-29.5, 20.7), Vector2(30.3, -20.9), Vector2(20.5, 20.7), Vector2(-30.4, -20.9), Vector2(9.0, 20.6)]:
		var high := random.randi_range(2, 4)
		_stack(kit, Vector3(at.x, 0, at.y), &"dirt", Vector3(0.6, high * 0.17, 0.6))
		for i in high:
			var flat := Basis(Vector3.UP, random.randf() * TAU) * Basis(Vector3.RIGHT, PI * 0.5)
			kit.model("yd_tyre", Transform3D(flat, Vector3(at.x + random.randf_range(-0.05, 0.05), 0.085 + i * 0.165, at.y - 0.3 + random.randf_range(-0.05, 0.05))))
	# Sacks of rubbish and the bins they missed.
	for at: Vector2 in [Vector2(-7.5, 18.4), Vector2(-6.5, 20.7), Vector2(10.0, 20.6), Vector2(-21.0, 20.8), Vector2(22.0, 20.8)]:
		_stack(kit, Vector3(at.x, 0, at.y), &"dirt", Vector3(0.55, 0.6, 0.55))
		kit.model("yd_trash_bag", Transform3D(Basis(Vector3.UP, random.randf() * TAU), Vector3(at.x, 0, at.y)),
				Color(0.5, 0.52, 0.55))
		kit.fine.model("yd_carton", Transform3D(Basis(Vector3.UP, random.randf() * TAU).scaled(Vector3.ONE * 0.55), Vector3(at.x + 0.4, 0, at.y + 0.1)))
	for at: Vector2 in [Vector2(-20.6, 17.0), Vector2(21.6, 18.9), Vector2(-5.7, 20.6)]:
		_stack(kit, Vector3(at.x, 0, at.y), &"metal", Vector3(0.6, 0.9, 0.6))
		kit.model("yd_bin", Transform3D(Basis(Vector3.UP, random.randf() * TAU), Vector3(at.x, 0, at.y)))
	# Gas bottles by the fuel hut.
	for i in 3:
		var at := Vector3(20.9 + i * 0.02, 0, -18.5 - i * 0.38)
		_stack(kit, at, &"metal", Vector3(0.34, 0.55, 0.34))
		kit.model("yd_gas_bottle", Transform3D(Basis(Vector3.UP, i * 1.9), at))
	kit.keep = keep
