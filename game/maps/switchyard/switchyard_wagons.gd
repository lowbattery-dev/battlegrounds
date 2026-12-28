class_name SwitchyardWagons
extends Object
## The wagons: where they stand and what is solid about each kind. A wagon's place is the middle of
## its track on the ground, its long side along x.

## Kind, x, z, turned about.
const STOCK := [
	["boxcar", -21.0, -16.5, false], ["boxcar", -8.75, -16.5, true], ["tank", 3.25, -16.5, false], ["tank", 14.75, -16.5, true],
	["shunter", 24.6, -16.5, false],
	["flat", -15.0, -7.2, false], ["hopper", 10.5, -7.2, false], ["hopper", 20.5, -7.2, true],
	["boxcar_open", -13.0, 3.2, false], ["boxcar_open", 11.0, 3.2, true], ["van", 21.6, 3.2, false],
]
## The floor of a boxcar, the deck of a flat wagon.
const FLOOR := 1.15
## Lowest hanging part between the wheels: room to crawl under.
const CLEAR := 0.74


static func build(_map: Switchyard, kit: SiteKit) -> void:
	for stock: Array in STOCK:
		var kind: String = stock[0]
		var xf := Transform3D(Basis(Vector3.UP, PI if stock[3] else 0.0), Vector3(stock[1], 0.0, stock[2]))
		_solids(kit, kind, xf)
		_placeholder(kit, kind, xf)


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


## Plain shapes where the models are not made yet.
static func _placeholder(kit: SiteKit, kind: String, xf: Transform3D) -> void:
	var half := half_of(kind)
	var colour: Color = {"boxcar": Color("6e3b30"), "boxcar_open": Color("6e3b30"), "tank": Color("8c8f8a"),
			"flat": Color("665849"), "hopper": Color("4f5a5e"), "van": Color("5a5f48"), "shunter": Color("7d6a2e")}[kind]
	for end: float in [-1.0, 1.0]:
		var x := end * (half - 1.45)
		for z: float in [-0.72, 0.72]:
			for dx: float in [-0.45, 0.45]:
				kit.cylinder(xf * Transform3D(Basis(Vector3.RIGHT, PI * 0.5), Vector3(x + dx, 0.45, z)), 0.45, 0.12, Color("2b2e30"), &"", 12)
	match kind:
		"boxcar", "van":
			kit.box_xf(xf.translated_local(Vector3(0, 2.3, 0)), Vector3(half * 2.0, 3.0, 2.8), colour)
		"boxcar_open":
			kit.box_xf(xf.translated_local(Vector3(0, 0.95, 0)), Vector3(half * 2.0, 0.4, 2.8), colour.darkened(0.3))
			for end: float in [-1.0, 1.0]:
				for z: float in [-1.35, 1.35]:
					kit.box_xf(xf.translated_local(Vector3(end * (half + DOOR_HALF) * 0.5, 2.35, z)), Vector3(half - DOOR_HALF, 2.4, 0.1), colour)
				kit.box_xf(xf.translated_local(Vector3(end * (half - 0.05), 2.4, 0)), Vector3(0.1, 2.5, 2.8), colour)
			kit.box_xf(xf.translated_local(Vector3(0, 3.67, 0)), Vector3(half * 2.0, 0.25, 2.8), colour.darkened(0.2))
			for side: float in [-1.0, 1.0]:
				var top := xf * Vector3(side * 0.3, FLOOR, side * 1.4)
				var foot := xf * Vector3(side * 0.3, 0.02, side * 3.3)
				var run := top - foot
				var x := run.normalized()
				var across := x.cross(Vector3.UP).normalized()
				kit.box_xf(Transform3D(Basis(x, across.cross(x), across), (top + foot) * 0.5), Vector3(run.length(), 0.08, 1.5), Color("665849"), &"", 0.0)
		"flat":
			kit.box_xf(xf.translated_local(Vector3(0, 0.95, 0)), Vector3(half * 2.0, 0.4, 2.76), colour)
			kit.box_xf(xf.translated_local(Vector3(-2.6, 1.7, 0)), Vector3(4.0, 1.1, 2.4), Color("a39072"))
			kit.box_xf(xf.translated_local(Vector3(3.1, 1.42, 0)), Vector3(2.6, 0.55, 2.3), Color("a39072"))
		"tank":
			kit.box_xf(xf.translated_local(Vector3(0, 1.0, 0)), Vector3(half * 2.0, 0.45, 2.5), Color("2b2e30"))
			kit.cylinder(xf * Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(0, 2.45, 0)), 1.24, 7.8, colour, &"", 20, MapKit.Kind.METAL)
			kit.cylinder(xf.translated_local(Vector3(0, 3.8, 0)), 0.5, 0.4, colour.darkened(0.3), &"", 12)
		"hopper":
			kit.box_xf(xf.translated_local(Vector3(0, 1.05, 0)), Vector3(half * 2.0, 0.55, 2.0), Color("2b2e30"))
			kit.box_xf(xf.translated_local(Vector3(0, 2.4, 0)), Vector3(8.0, 2.1, 2.7), colour)
		"shunter":
			kit.box_xf(xf.translated_local(Vector3(0, 1.05, 0)), Vector3(half * 2.0, 0.5, 2.7), Color("2b2e30"))
			kit.box_xf(xf.translated_local(Vector3(-1.1, 2.0, 0)), Vector3(3.6, 1.45, 1.9), colour)
			kit.box_xf(xf.translated_local(Vector3(1.85, 2.5, 0)), Vector3(2.3, 2.4, 2.7), colour.darkened(0.15))
