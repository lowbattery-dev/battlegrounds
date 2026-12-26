class_name RangeCourse
extends Object
## The movement course: crates to climb, a gap to crouch under, a mat to dive on and
## wire to crawl under, stairs up to a metal walkway and a ramp back down.

const Props := preload("res://maps/common/map_props.gd")
const DECK := 1.75
const GAP_HEIGHT := 1.35
## Clear height under the wire: enough lying down, not enough crouched.
const CRAWL_HEIGHT := 0.75
const CRAWL := Vector3(-22.3, 0.0, 11.7)
const CRAWL_SIZE := Vector2(2.2, 3.0)
const DIVE_MAT := Vector3(-21.7, 0.0, 18.8)
const TEXT := Color("e9e4d2")


static func build(kit: MapKit) -> void:
	_crates(kit)
	_crouch_gap(kit)
	_walkway(kit)
	_dressing(kit)


## Three heights to climb, one after another, walking towards -z.
static func _crates(kit: MapKit) -> void:
	var steps := [[14.0, 0.9, "0.9"], [9.5, 1.2, "1.2"], [5.0, 1.6, "1.6"]]
	for step: Array in steps:
		var z: float = step[0]
		var height: float = step[1]
		Props.crate(kit, Vector3(-17.6, 0, z), Vector3(1.4, height, 1.5), 0.0)
		Props.crate(kit, Vector3(-16.2, 0, z), Vector3(1.4, height, 1.5), 0.0, Props.TAN)
		kit.text(Transform3D(Basis.IDENTITY, Vector3(-17.6, height * 0.5, z + 0.79)), str(step[2]), 0.3, TEXT, 0.18)
		# Posts at the ends make this the way to go.
		for x: float in [-18.55, -15.25]:
			kit.box(Vector3(x, 0.8, z), Vector3(0.18, 1.6, 0.18), Props.ORANGE, &"metal", 0.0, 0.03)
	_floor_word(kit, Vector3(-16.9, 0, 16.6), "CLIMB")


static func _crouch_gap(kit: MapKit) -> void:
	var x := -22.3
	var z := 6.0
	for side: float in [-1.35, 1.35]:
		kit.box(Vector3(x + side, 1.2, z), Vector3(0.3, 2.4, 2.4), Props.DARK_CONCRETE, &"concrete", 0.0, 0.05)
	kit.box(Vector3(x, GAP_HEIGHT + 0.45, z), Vector3(2.4, 0.9, 2.4), Props.CONCRETE, &"concrete", 0.0, 0.06)
	for i in 6:
		var stripe := Color("23262a") if i % 2 == 0 else Props.ORANGE.lightened(0.1)
		for face: float in [-1.215, 1.215]:
			kit.box(Vector3(x - 1.0 + i * 0.4, GAP_HEIGHT + 0.08, z + face), Vector3(0.4, 0.14, 0.02), stripe, &"", 0.0, 0.0)
	kit.text(Transform3D(Basis.IDENTITY, Vector3(x, GAP_HEIGHT + 0.52, z + 1.215)), "CROUCH", 0.3, TEXT)
	kit.text(Transform3D(Basis(Vector3.UP, PI), Vector3(x, GAP_HEIGHT + 0.52, z - 1.215)), "CROUCH", 0.3, TEXT)


## A low net of wire on posts. It stops people, and lets bullets through as wire does.
static func crawl_wire(kit: MapKit) -> void:
	var half := CRAWL_SIZE * 0.5
	for side: float in [-half.x, half.x]:
		for end: float in [-half.y, 0.0, half.y]:
			kit.box(CRAWL + Vector3(side, 0.45, end), Vector3(0.12, 0.9, 0.12), Props.DARK_WOOD, &"wood", 0.0, 0.0)
		kit.box(CRAWL + Vector3(side, CRAWL_HEIGHT + 0.05, 0), Vector3(0.05, 0.05, CRAWL_SIZE.y), Props.STEEL, &"", 0.0, 0.0, MapMaterials.Kind.METAL)
	for i in 7:
		var z := -half.y + i * CRAWL_SIZE.y / 6.0
		kit.box(CRAWL + Vector3(0, CRAWL_HEIGHT + 0.03, z), Vector3(CRAWL_SIZE.x, 0.022, 0.022), Props.STEEL, &"", 0.0, 0.0, MapMaterials.Kind.METAL)
		# Rags tied to the wire, so it is seen before it is walked into.
		for k in 2:
			kit.box(CRAWL + Vector3(-0.55 + k * 0.9 + (i % 2) * 0.2, CRAWL_HEIGHT + 0.01, z), Vector3(0.16, 0.07, 0.035), Props.ORANGE, &"", 0.0, 0.0)
	# Up to above a jump, so nobody walks over the top.
	var tall := 2.0 - CRAWL_HEIGHT
	kit.collide_people(Transform3D(Basis.IDENTITY, CRAWL + Vector3.UP * (CRAWL_HEIGHT + tall * 0.5)), Vector3(CRAWL_SIZE.x, tall, CRAWL_SIZE.y))
	_floor_word(kit, CRAWL + Vector3(0, 0, half.y + 0.75), "CRAWL")


## Loose sand held in by boards, just before the wire: run at it and dive.
static func dive_mat(kit: MapKit) -> void:
	kit.paint(Transform3D(Basis.IDENTITY, DIVE_MAT + Vector3.UP * 0.018), Vector2(2.0, 3.0), Color("94855f"))
	for side: float in [-1.06, 1.06]:
		kit.box(DIVE_MAT + Vector3(side, 0.035, 0), Vector3(0.12, 0.07, 3.1), Props.WOOD, &"", 0.0, 0.0)
	for end: float in [-1.56, 1.56]:
		kit.box(DIVE_MAT + Vector3(0, 0.035, end), Vector3(2.24, 0.07, 0.12), Props.WOOD, &"", 0.0, 0.0)
	kit.text(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), DIVE_MAT + Vector3.UP * 0.026), "DIVE", 0.55, Color("2b3238"), 0.2)


## Stairs climbing south, a deck along the fence, and a ramp down at the far end.
static func _walkway(kit: MapKit) -> void:
	var x := -27.5
	var rise := DECK / 7.0
	Props.stairs(kit, Vector3(x, 0, 5.2), 180.0, 1.8, 7, rise, 0.4, Props.CONCRETE, &"concrete")
	var start := 8.0
	var end := 17.0
	var middle := (start + end) * 0.5
	kit.box(Vector3(x, DECK - 0.06, middle), Vector3(1.9, 0.12, end - start), Color("59646c"), &"metal", 0.0, 0.015, MapMaterials.Kind.METAL)
	# Ribs of the grating.
	var z := start + 0.2
	while z < end:
		kit.box(Vector3(x, DECK + 0.006, z), Vector3(1.7, 0.012, 0.07), Color("7d8a93"), &"", 0.0, 0.0, MapMaterials.Kind.METAL)
		z += 0.34
	for post_z: float in [start + 0.1, middle, end - 0.1]:
		for side: float in [-0.88, 0.88]:
			kit.box(Vector3(x + side, (DECK - 0.1) * 0.5, post_z), Vector3(0.14, DECK - 0.1, 0.14), Props.STEEL, &"metal", 0.0, 0.02, MapMaterials.Kind.METAL)
			kit.box(Vector3(x + side, DECK + 0.5, post_z), Vector3(0.06, 1.0, 0.06), Props.ORANGE, &"metal", 0.0, 0.012, MapMaterials.Kind.METAL)
	for side: float in [-0.92, 0.92]:
		for y: float in [0.55, 1.0]:
			kit.box(Vector3(x + side, DECK + y, middle), Vector3(0.06, 0.06, end - start - 0.14), Props.ORANGE, &"metal", 0.0, 0.012, MapMaterials.Kind.METAL)
		kit.collide_people(Transform3D(Basis.IDENTITY, Vector3(x + side, DECK + 0.52, middle)), Vector3(0.07, 1.04, end - start))
	Props.ramp(kit, Vector3(x, 0, end + 5.0), 0.0, 1.9, 5.0, DECK, Color("59646c"), &"metal")
	_floor_word(kit, Vector3(x, 0, 3.8), "STAIRS")


static func _dressing(kit: MapKit) -> void:
	Props.container(kit, Vector3(-30.9, 0, 0.0), 90.0, Props.BLUE)
	Props.container(kit, Vector3(-22.0, 0, -4.0), 3.0, Props.RUST)
	Props.sandbags(kit, Vector3(-20.5, 0, 17.0), Vector3(-20.5, 0, 12.0), 4)
	Props.barrel(kit, Vector3(-24.6, 0, 16.0), Props.ORANGE)
	Props.barrel(kit, Vector3(-24.0, 0, 16.5), Props.BLUE)
	Props.crate(kit, Vector3(-23.5, 0, 21.0), Vector3(1.2, 1.1, 1.2), 20.0)
	Props.lamp(kit, Vector3(-19.5, 0, 22.0), 150.0)
	# A board at the start of the course.
	for x: float in [-15.1, -13.1]:
		kit.box(Vector3(x, 1.0, 17.5), Vector3(0.11, 2.0, 0.11), Props.DARK_WOOD, &"wood", 0.0, 0.02)
	kit.box(Vector3(-14.1, 1.85, 17.55), Vector3(2.5, 0.7, 0.08), Color("2b3238"), &"wood", 0.0, 0.015)
	kit.text(Transform3D(Basis.IDENTITY, Vector3(-14.1, 1.85, 17.6)), "COURSE", 0.34, Color("ffd23c"))
	kit.text(Transform3D(Basis(Vector3.UP, PI), Vector3(-14.1, 1.85, 17.5)), "COURSE", 0.34, Color("ffd23c"))


static func _floor_word(kit: MapKit, at: Vector3, word: String) -> void:
	kit.text(Transform3D(Basis(Vector3.RIGHT, -PI * 0.5), at + Vector3.UP * 0.02), word, 0.45, TEXT)
