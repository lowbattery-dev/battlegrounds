extends Object
## A plain grey gun for a weapon whose model has not been built, so nothing ever breaks.

const Kit := preload("res://weapons/viewmodel/mesh_kit.gd")


static func model(data: WeaponData) -> GunModel:
	var m := GunModel.new()
	var pistol := data.group == WeaponData.Group.PISTOL
	var launcher := data.group == WeaponData.Group.LAUNCHER
	var front := -0.16 if pistol else -0.5
	var back := 0.07 if pistol else 0.27
	var k := Kit.new(61)
	k.metal(Kit.GREY)
	k.box(Vector3(0.0, 0.035, (front * 0.55 + 0.06) * 0.5), Vector3(0.042, 0.06, 0.06 - front * 0.55), 0.008)
	k.rod(Vector3(0.0, 0.044, front * 0.5), Vector3(0.0, 0.044, front), 0.028 if launcher else 0.011)
	k.metal(Kit.BLACK)
	k.box(Vector3(0.0, -0.05, 0.035), Vector3(0.03, 0.1, 0.045), 0.008, Basis(Vector3.RIGHT, -0.25))
	if not pistol:
		k.box(Vector3(0.0, 0.02, (back + 0.06) * 0.5), Vector3(0.03, 0.05, back - 0.06), 0.008)
		k.box(Vector3(0.0, 0.035, -0.29), Vector3(0.05, 0.052, 0.17), 0.012)
	for z: float in [0.04, front + 0.02]:
		k.box(Vector3(0.0, 0.084, z), Vector3(0.006, 0.04, 0.01), 0.001)
	m.parts[&"body"] = k.mesh()
	m.sight_height = 0.104
	m.rear_sight_z = 0.04
	m.front_sight_z = front + 0.02
	m.muzzle = Vector3(0.0, 0.044, front)
	m.brass = 1 if pistol else 0
	if pistol:
		m.hold = GunModel.Hold.PISTOL
		m.feed = GunModel.Feed.GRIP
		m.chamber = GunModel.Chamber.SLIDE
		m.load_point = Vector3(0.0, -0.11, 0.05)
		m.handle = Vector3(0.0, 0.07, 0.04)
		m.handle_pull = Vector3(0.0, 0.0, 0.04)
		m.bolt_travel = 0.03
		m.eye_relief = 0.34
	var load := Kit.new(62)
	load.metal(Kit.STEEL)
	if launcher:
		m.hold = GunModel.Hold.TUBE
		m.feed = GunModel.Feed.MUZZLE
		m.chamber = GunModel.Chamber.NONE
		load.rod(Vector3(0.0, 0.044, front + 0.08), Vector3(0.0, 0.044, front - 0.1), 0.03, 10)
		m.parts[&"projectile"] = load.mesh()
		m.load_point = Vector3(0.0, 0.012, front - 0.03)
		m.port = Vector3(INF, INF, INF)
	elif not pistol and data.reload_style == WeaponData.Reload.ROUNDS:
		m.feed = GunModel.Feed.SHELLS
		m.load_point = Vector3(0.0, 0.0, -0.08)
		load.rod(Vector3(0.0, 0.0, 0.03), Vector3(0.0, 0.0, -0.03), 0.01)
		m.parts[&"round"] = load.mesh()
	else:
		load.box(Vector3(0.0, -0.06, 0.05) if pistol else Vector3(0.0, -0.07, -0.09), Vector3(0.024, 0.09 if pistol else 0.12, 0.04), 0.004)
		m.parts[&"magazine"] = load.mesh()
	return m
