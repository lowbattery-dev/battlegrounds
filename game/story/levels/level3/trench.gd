extends Object
## The covered cable trench of beat 1: concrete lids, rusty sheets and planks laid across it, with gaps
## that show the sky, the mast lamps and the boots of the sentries walking above.

const Make := preload("res://story/levels/level3/make.gd")
## The underside of the lids: a crouched man passes, a standing one does not.
const UNDER := 0.07
## Lengths of trench to cover: from x, to x, middle z, width.
const RUNS := [[-24.6, -14.0, 13.0, 2.0], [-14.0, -12.0, 12.5, 3.0], [-12.0, -3.0, 12.0, 2.0], [-1.0, 0.6, 12.0, 2.0]]
## Where the gaps are, as [from x, to x]: the rest is covered. Chosen so that each sentry stands by one.
const GAPS := [[-22.9, -22.45], [-20.3, -16.9], [-15.2, -14.7], [-11.6, -10.9], [-8.2, -7.75], [-5.1, -4.3]]


static func build(into: Node3D, walls: ShaderMaterial) -> Node3D:
	var root := Node3D.new()
	into.add_child(root)
	var kit := Make.kit(root)
	var rng := RandomNumberGenerator.new()
	rng.seed = 33
	for run: Array in RUNS:
		var x: float = run[0]
		var end: float = run[1]
		var z: float = run[2]
		var wide: float = run[3] + 0.5
		while x < end - 0.05:
			var gap := _gap_at(x)
			if gap.y > x:
				x = gap.y
				continue
			var long := minf(rng.randf_range(0.7, 1.35), end - x)
			var next_gap := _next_gap(x)
			long = minf(long, next_gap - x)
			if long < 0.12:
				x = next_gap
				continue
			var pick := rng.randi() % 5
			if pick <= 1:
				_slab(kit, rng, x, long, z, wide)
			elif pick == 2:
				_sheet(kit, rng, x, long, z, wide)
			else:
				_planks(kit, rng, x, long, z, wide)
			x += long
		Make.wall(root, Vector3((run[0] + end) * 0.5, UNDER + 0.09, z), Vector3(end - float(run[0]), 0.18, run[3] + 0.3), true)
	# The branch north to the control building, covered for its first stretch.
	for i in 2:
		var at_z := 10.55 - i * 0.9
		_branch_slab(kit, rng, at_z)
	Make.wall(root, Vector3(-2.0, UNDER + 0.09, 10.1), Vector3(2.3, 0.18, 1.85), true)
	Make.finish(kit, walls)
	return root


static func _gap_at(x: float) -> Vector2:
	for gap: Array in GAPS:
		if x >= float(gap[0]) - 0.02 and x < float(gap[1]) - 0.02:
			return Vector2(gap[0], gap[1])
	return Vector2(-1000.0, -1000.0)


static func _next_gap(x: float) -> float:
	var near := 1000.0
	for gap: Array in GAPS:
		if float(gap[0]) > x:
			near = minf(near, gap[0])
	return near


## A precast concrete lid with its lifting slots.
static func _slab(kit: SiteKit, rng: RandomNumberGenerator, x: float, long: float, z: float, wide: float) -> void:
	kit.surf = MapSurf.CONCRETE_DIRTY
	var y := 0.14 + rng.randf_range(-0.012, 0.02)
	var turn := rng.randf_range(-1.6, 1.6)
	var shift := rng.randf_range(-0.1, 0.1)
	var tone := Color(0.46, 0.46, 0.45).darkened(rng.randf_range(0.0, 0.14))
	kit.box(Vector3(x + long * 0.5, y, z + shift), Vector3(long - 0.04, 0.12, wide), tone, &"", turn, 0.02)
	kit.surf = MapSurf.STEEL
	for side: float in [-0.42, 0.42]:
		kit.box(Vector3(x + long * 0.5, y + 0.062, z + shift + wide * side * 0.8), Vector3(0.12, 0.006, 0.035), Color(0.06, 0.06, 0.06), &"", turn, 0.0, MapKit.Kind.METAL)


## A rusty corrugated sheet, weighted with a stone.
static func _sheet(kit: SiteKit, rng: RandomNumberGenerator, x: float, long: float, z: float, wide: float) -> void:
	kit.surf = MapSurf.CORRUGATED_RUST
	var turn := rng.randf_range(-4.0, 4.0)
	var middle := Vector3(x + long * 0.5, 0.11, z + rng.randf_range(-0.12, 0.12))
	var basis := Basis(Vector3.UP, deg_to_rad(turn))
	kit.box(middle, Vector3(long + 0.02, 0.025, wide + 0.15), Color(0.42, 0.3, 0.22), &"", turn, 0.0, MapKit.Kind.METAL)
	var ribs := int(long / 0.18)
	for i in ribs:
		var off := basis * Vector3(-long * 0.5 + 0.1 + i * 0.18, 0.025, 0.0)
		kit.box(middle + off, Vector3(0.06, 0.03, wide + 0.13), Color(0.36, 0.25, 0.2), &"", turn, 0.012, MapKit.Kind.METAL)
	kit.surf = MapSurf.ROCK
	kit.box(middle + Vector3(rng.randf_range(-0.2, 0.2), 0.1, wide * 0.38), Vector3(0.3, 0.14, 0.22), Color(0.3, 0.3, 0.31), &"", rng.randf() * 90.0, 0.05)


## Old planks side by side, not quite touching.
static func _planks(kit: SiteKit, rng: RandomNumberGenerator, x: float, long: float, z: float, wide: float) -> void:
	kit.surf = MapSurf.PLANKS
	var count := maxi(1, roundi(long / 0.25))
	var each := long / count
	for i in count:
		var tone := Color(0.34, 0.27, 0.19).darkened(rng.randf_range(0.0, 0.3))
		kit.box(Vector3(x + each * (i + 0.5), 0.12 + rng.randf_range(-0.008, 0.01), z + rng.randf_range(-0.08, 0.08)),
				Vector3(each - rng.randf_range(0.015, 0.04), 0.06, wide + rng.randf_range(-0.1, 0.22)), tone, &"", rng.randf_range(-1.5, 1.5), 0.008)


static func _branch_slab(kit: SiteKit, rng: RandomNumberGenerator, z: float) -> void:
	kit.surf = MapSurf.CONCRETE_DIRTY
	kit.box(Vector3(-2.0, 0.14, z), Vector3(2.5, 0.12, 0.84), Color(0.42, 0.42, 0.41), &"", rng.randf_range(-2.0, 2.0), 0.02)
