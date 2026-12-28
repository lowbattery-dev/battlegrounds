class_name SwitchyardWagons
extends Object
## The wagons: where they stand and what is solid about each kind. A wagon's place is the middle of
## its track on the ground, its long side along x.

## Kind, x, z, turned about, paint.
const STOCK := [
	["boxcar", -21.0, -16.5, false, "56604a"], ["boxcar", -8.75, -16.5, true, "7a3a2b"], ["tank", 3.25, -16.5, false, "454a48"],
	["tank", 14.75, -16.5, true, "354032"], ["shunter", 24.6, -16.5, false, "1f3b2e"],
	["flat", -15.0, -7.2, false, "ffffff"], ["hopper", 10.5, -7.2, false, "8f9089"], ["hopper", 20.5, -7.2, true, "73756f"],
	["boxcar_open", -13.0, 3.2, false, "7c382a"], ["boxcar_open", 11.0, 3.2, true, "44566a"], ["van", 21.6, 3.2, false, "59644c"],
]
const MODELS := "res://art/switchyard/wagons/"
## How far off the light copy takes over (metres).
const NEAR := 15.0
## The floor of a boxcar, the deck of a flat wagon.
const FLOOR := 1.15
## Lowest hanging part between the wheels: room to crawl under.
const CLEAR := 0.74


static func build(_map: Switchyard, kit: SiteKit) -> void:
	for stock: Array in STOCK:
		_solids(kit, stock[0], _place(stock))


static func _place(stock: Array) -> Transform3D:
	return Transform3D(Basis(Vector3.UP, PI if stock[3] else 0.0), Vector3(stock[1], 0.0, stock[2]))


## The models themselves: the full one near, a light copy from NEAR metres on, and the light copy
## again as the only thing that throws a shadow.
static func dress(map: Switchyard) -> void:
	var made := {}
	for stock: Array in STOCK:
		var kind: String = stock[0]
		var key: String = kind + stock[4]
		if not made.has(key):
			made[key] = _paint(map, kind, Color(stock[4] as String))
		var full := _view(map, kind, _place(stock), made[key])
		full.visibility_range_end = NEAR
		full.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
		var light := _view(map, kind + "_far", _place(stock), made[key])
		light.visibility_range_begin = NEAR
		light.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	_shadows(map)


## All the wagons' shadows from one mesh of the light copies: one draw for the lot.
static func _shadows(map: Switchyard) -> void:
	var tool := SurfaceTool.new()
	for stock: Array in STOCK:
		var view := _view(map, str(stock[0]) + "_far", _place(stock), null)
		tool.append_from(view.mesh, 0, view.transform)
		view.free()
	var shade := MeshInstance3D.new()
	shade.mesh = tool.commit()
	shade.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_SHADOWS_ONLY
	map.add_child(shade)


static func _view(map: Switchyard, name: String, at: Transform3D, paint: Material) -> MeshInstance3D:
	var scene := (load(MODELS + name + ".glb") as PackedScene).instantiate()
	var view := MeshInstance3D.new()
	view.mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	view.material_override = paint
	view.transform = at
	map.add_child(view)
	scene.free()
	return view


static func _paint(map: Switchyard, kind: String, tint: Color) -> ShaderMaterial:
	var material := ShaderMaterial.new()
	material.shader = preload("res://maps/switchyard/wagon.gdshader")
	material.set_shader_parameter(&"wear", load(MODELS + kind + "_wear.jpg"))
	material.set_shader_parameter(&"paint_tex", load("res://art/switchyard/paint.jpg"))
	material.set_shader_parameter(&"rust_tex", load("res://art/switchyard/rust.jpg"))
	material.set_shader_parameter(&"wood_tex", load("res://art/switchyard/wood.jpg"))
	material.set_shader_parameter(&"tint", tint)
	map.light(material)
	return material


static func _solid(kit: SiteKit, xf: Transform3D, from: Vector3, to: Vector3, surface: StringName = &"metal") -> void:
	kit.collide_box(xf.translated_local((from + to) * 0.5), (to - from).abs(), surface)


## Half the length of a wagon over its frame.
static func half_of(kind: String) -> float:
	return {"boxcar": 4.6, "boxcar_open": 4.6, "tank": 4.4, "flat": 5.0, "hopper": 4.3, "van": 3.5, "shunter": 3.2}[kind]


static func _solids(kit: SiteKit, kind: String, xf: Transform3D) -> void:
	var half := half_of(kind)
	# The wheel sets, their springs and axle boxes: all that reaches the ground.
	for end: float in [-1.0, 1.0]:
		var x := end * (half - 1.45)
		_solid(kit, xf, Vector3(x - 0.62, 0.0, -1.05), Vector3(x + 0.62, CLEAR + 0.1, 1.05))
		# Buffers.
		for z: float in [-0.87, 0.87]:
			_solid(kit, xf, Vector3(end * half, 0.93, z - 0.18), Vector3(end * (half + 0.6), 1.17, z + 0.18))
	match kind:
		"boxcar":
			_solid(kit, xf, Vector3(-half, CLEAR, -1.4), Vector3(half, 3.75, 1.4))
			_solid(kit, xf, Vector3(-half, 3.75, -1.05), Vector3(half, 3.95, 1.05))
		"boxcar_open":
			_solid(kit, xf, Vector3(-half, CLEAR, -1.4), Vector3(half, FLOOR, 1.4), &"wood")
			for end: float in [-1.0, 1.0]:
				_solid(kit, xf, Vector3(end * half, FLOOR, -1.4), Vector3(end * (half - 0.1), 3.7, 1.4), &"wood")
				for z: float in [-1.4, 1.3]:
					_solid(kit, xf, Vector3(end * half, FLOOR, z), Vector3(end * DOOR_HALF, 3.55, z + 0.1), &"wood")
			_solid(kit, xf, Vector3(-half, 3.55, -1.4), Vector3(half, 3.8, 1.4))
			# Ramps to both doors: heavy planks laid from the ground to the floor.
			for side: float in [-1.0, 1.0]:
				var foot := xf * Vector3(side * 0.3, 0.0, side * 3.3)
				kit.slope(foot, xf.basis * Vector3(0.0, 0.0, -side), FLOOR, 1.9, 1.5, &"wood")
		"flat":
			_solid(kit, xf, Vector3(-half, CLEAR, -1.38), Vector3(half, FLOOR, 1.38), &"wood")
			# A load of sawn timber on one half, and a lower stack on the other.
			_solid(kit, xf, Vector3(-4.6, FLOOR, -1.2), Vector3(-0.6, 2.25, 1.2), &"wood")
			_solid(kit, xf, Vector3(1.8, FLOOR, -1.15), Vector3(4.4, 1.7, 1.15), &"wood")
		"tank":
			_solid(kit, xf, Vector3(-half, CLEAR, -1.25), Vector3(half, 1.25, 1.25))
			var points := PackedVector3Array()
			for x: float in [-3.9, 3.9]:
				for i in 10:
					var a := TAU * (i + 0.5) / 10.0
					points.append(xf * Vector3(x, 2.45 + sin(a) * 1.24, cos(a) * 1.24))
			kit.collide_convex(points, &"metal")
			_solid(kit, xf, Vector3(-0.55, 3.6, -0.55), Vector3(0.55, 4.0, 0.55))
		"hopper":
			_solid(kit, xf, Vector3(-half, CLEAR, -1.0), Vector3(half, 1.35, 1.0))
			var points := PackedVector3Array()
			for end: float in [-1.0, 1.0]:
				for z: float in [-1.0, 1.0]:
					points.append(xf * Vector3(end * 2.9, 1.3, z * 0.75))
					points.append(xf * Vector3(end * 4.1, 2.5, z * 1.45))
					points.append(xf * Vector3(end * 4.1, 3.45, z * 1.45))
			kit.collide_convex(points, &"metal")
		"van":
			_solid(kit, xf, Vector3(-2.45, CLEAR, -1.35), Vector3(2.45, 3.75, 1.35))
			for end: float in [-1.0, 1.0]:
				_solid(kit, xf, Vector3(end * 2.45, CLEAR, -1.35), Vector3(end * half, FLOOR, 1.35), &"wood")
				for z: float in [-1.3, 1.3]:
					_solid(kit, xf, Vector3(end * (half - 0.06), FLOOR, z - 0.04), Vector3(end * half, 2.15, z + 0.04))
				_solid(kit, xf, Vector3(end * (half - 0.04), 2.1, -1.3), Vector3(end * half, 2.16, 1.3))
		"shunter":
			_solid(kit, xf, Vector3(-half, CLEAR, -1.35), Vector3(half, 1.3, 1.35))
			_solid(kit, xf, Vector3(-half + 0.3, 1.3, -0.95), Vector3(0.7, 2.75, 0.95))
			_solid(kit, xf, Vector3(0.7, 1.3, -1.35), Vector3(half - 0.2, 3.7, 1.35))


## Half the width of a boxcar's door opening.
const DOOR_HALF := 1.2
