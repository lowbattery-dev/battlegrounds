class_name Firewall
extends StreakThing
## A jet comes over low from far off, two canisters tumble from it, and a wave of burning petrol runs the
## length of the strip in under a second. The ground burns for ten seconds and dies down to small flames.

const LENGTH := 25.0
const WIDTH := 6.0
## Seconds from the call until the jet is over the near end.
const PASS := 4.2
const SPEED := 130.0
const LOW := 17.0
## The canisters fall this long.
const FALL := 0.85
const WAVE := 0.8
const BURNS := 10.0
const EMBERS := 4.0
const CLUMPS := 9
const TICK := 0.2
const BURN := 19.0
const CATCH := 45.0
## The pass is loudest this far into its sound.
const LOUDEST := 2.2

var centre := Vector3.ZERO
var way := Vector3.FORWARD
var _age := 0.0
var _lit := 0
var _tick := 0.0
var _smoke_in := 0.0
var _jet: Node3D
var _shadow: MeshInstance3D
var _cans: Array[Node3D] = []
var _points := PackedVector3Array()
var _fires: Array[Node3D] = []
var _roar: AudioStreamPlayer3D
var _loops: Array[AudioStreamPlayer3D] = []


func _init(of: Streaks, caller: Fighter, spot: Vector3, along: Vector3) -> void:
	super(of, caller)
	centre = spot
	way = Vector3(along.x, 0.0, along.z).normalized()
	if way.length() < 0.5:
		way = Vector3.FORWARD


func _build() -> void:
	for i in CLUMPS:
		var along := (float(i) / (CLUMPS - 1) - 0.5) * (LENGTH - 2.0)
		var across := way.cross(Vector3.UP) * ((i % 3) - 1) * WIDTH * 0.2
		_points.append(keeper.ground(centre + way * along + across))
	_jet = StreakModels.make(&"jet")
	body.add_child(_jet)
	_shadow = MeshInstance3D.new()
	_shadow.mesh = _jet_shadow()
	_shadow.top_level = true
	body.add_child(_shadow)
	for i in 2:
		var can := StreakModels.make(&"canister")
		body.add_child(can)
		_cans.append(can)
	_roar = AudioStreamPlayer3D.new()
	_roar.stream = StreakSound.stream(&"jet_pass")
	_roar.bus = &"World"
	_roar.unit_size = 45.0
	_roar.max_distance = 900.0
	_roar.volume_db = -4.0
	_jet.add_child(_roar)
	at = _flight(0.0)


func threatens() -> bool:
	return _age < PASS + FALL + BURNS


func flying() -> bool:
	return gone == INF and _age < PASS + 2.0


## Cut short, the fire goes out with it.
func retire() -> void:
	for loop in _loops:
		loop.stop()
	for fire in _fires:
		if is_instance_valid(fire):
			fire.queue_free()
	_fires.clear()
	super()


## Over the near end of the strip at PASS, low, then pulling up and away.
func _flight(age: float) -> Transform3D:
	var over := centre - way * (LENGTH * 0.5 + 14.0)
	var along := (age - PASS + 0.35) * SPEED
	var climb := pow(maxf(along - 25.0, 0.0), 1.5) * 0.02 + pow(maxf(-along - 60.0, 0.0), 1.25) * 0.05
	var here := Vector3(over.x, LOW + climb, over.z) + way * along
	var nose := clampf(along * 0.001, -0.08, 0.35)
	var basis := Basis.looking_at(way).rotated(way.cross(Vector3.UP), nose)
	return Transform3D(basis.rotated(way, smoothstep(30.0, 200.0, along) * 0.9), here)


func _step(delta: float) -> void:
	var before := _age
	_age += delta
	at = _flight(_age)
	if before < PASS - LOUDEST and _age >= PASS - LOUDEST:
		_roar.play()
	if _age >= PASS - 0.35 + FALL and _lit == 0:
		StreakSound.at(&"fire_burst", centre + Vector3.UP, -1.0, 22.0)
		for i in [0, CLUMPS - 2]:
			var loop := AudioStreamPlayer3D.new()
			loop.stream = StreakSound.stream(&"fire_loop")
			loop.bus = &"World"
			loop.unit_size = 9.0
			loop.max_distance = 120.0
			loop.position = _points[i] + Vector3.UP
			add_child(loop)
			loop.play()
			_loops.append(loop)
	var front := (_age - (PASS - 0.35 + FALL)) / WAVE * CLUMPS
	while _lit < CLUMPS and _lit <= front:
		_light(_lit)
		_lit += 1
	var burning := _age - (PASS - 0.35 + FALL)
	if burning > 0.0 and burning < BURNS:
		_burn(delta)
		_smoke(delta)
	for loop in _loops:
		loop.volume_db = linear_to_db(clampf((BURNS + EMBERS - burning) / (EMBERS + 2.0), 0.02, 1.0))
	if burning > BURNS + EMBERS:
		retire()


func _light(i: int) -> void:
	var where := _points[i]
	Fx.explosion(where + Vector3.UP * 0.7, 3.4, &"bottle")
	keeper.game.recorder.note_boom(where + Vector3.UP * 0.7, 3.4)
	var across := way.cross(Vector3.UP)
	var tall := Flames.make(keeper, where, 2.1 + randf() * 0.7, BURNS)
	# A few lamps light the whole strip; more would cost too much.
	(tall.get_child(0) as Node3D).visible = i % 3 == 1
	_fires.append(tall)
	# The first rush stands taller than a house and falls back within a couple of seconds.
	if i % 2 == 0:
		var rush := Flames.make(keeper, where, 3.8, 2.8)
		(rush.get_child(0) as Node3D).visible = false
		_fires.append(rush)
	for side: float in [-1.0, 1.0]:
		var spot := keeper.ground(where + across * side * randf_range(1.2, 2.4) + way * randf_range(-1.4, 1.4))
		var low := Flames.make(keeper, spot, 0.9 + randf() * 0.6, BURNS - 1.0 - randf() * 2.0)
		(low.get_child(0) as Node3D).visible = false
		_fires.append(low)
		var ember := Flames.make(keeper, spot + way * randf_range(-1.0, 1.0), 0.32 + randf() * 0.2, BURNS + EMBERS - randf() * 2.0)
		(ember.get_child(0) as Node3D).visible = false
		_fires.append(ember)
	for who in keeper.enemies_of(team) + [by]:
		if is_instance_valid(who) and not who.down and who.global_position.distance_to(where) < 3.0:
			_hurt(who, CATCH)


## Who stands in it burns.
func _burn(delta: float) -> void:
	_tick -= delta
	if _tick > 0.0:
		return
	_tick = TICK
	var across := way.cross(Vector3.UP)
	for who: Fighter in keeper.game.fighters:
		if who.down or (who.team == team and who != by):
			continue
		var off := who.global_position - centre
		if absf(off.dot(way)) > LENGTH * 0.5 or absf(off.dot(across)) > WIDTH * 0.5 + 0.3:
			continue
		var i := clampi(roundi((off.dot(way) / (LENGTH - 2.0) + 0.5) * (CLUMPS - 1)), 0, CLUMPS - 1)
		if i < _lit and absf(who.global_position.y - _points[i].y) < 2.2:
			_hurt(who, BURN)


func _hurt(who: Fighter, amount: float) -> void:
	var hit := HitInfo.new()
	hit.damage = amount
	hit.position = who.global_position + Vector3.UP
	hit.direction = way
	hit.shooter = by
	hit.weapon = StreakList.weapon(&"firewall")
	hit.zone = &"chest"
	var result := who.health.apply(hit)
	if result != Health.Result.NONE and by == keeper.game.player and who != by:
		Events.player_hit.emit(result, hit)


## Black rolling smoke over the strip.
func _smoke(delta: float) -> void:
	_smoke_in -= delta
	if _smoke_in > 0.0:
		return
	_smoke_in = 0.09
	var i := randi() % maxi(_lit, 1)
	Fx.puff(_points[i] + Vector3(randf_range(-1.5, 1.5), randf_range(1.6, 3.0), randf_range(-1.5, 1.5)),
			Vector3(0.3, 1.0, 0.12), randf_range(2.6, 4.2), Color(0.025, 0.022, 0.02, 0.72))


func _dress(age: float, _delta: float, _value: float) -> void:
	_jet.global_transform = body.global_transform
	var here := body.global_position
	# Its shadow runs over the ground, cast from high behind it.
	var under := here + Vector3(-here.y * 0.35, 0.0, -here.y * 0.2)
	_shadow.visible = here.y < 45.0 and keeper.game.map.plan_rect.grow(14.0).has_point(Vector2(under.x, under.z))
	if _shadow.visible:
		var floor_there := keeper.ground(Vector3(under.x, 0.0, under.z))
		_shadow.global_transform = Transform3D(Basis.looking_at(way), floor_there + Vector3.UP * 0.12)
	# The canisters leave the wings and tumble to the near end of the strip.
	var share := (age - (PASS - 0.35)) / FALL
	for i in 2:
		var can := _cans[i]
		can.visible = share >= 0.0 and share < 1.0
		if not can.visible:
			continue
		var start := _flight(PASS - 0.35) * Vector3((i * 2 - 1) * 3.9, -0.55, 1.7)
		var land := _points[i + 1] + Vector3.UP * 0.3
		var spot := start.lerp(land, share)
		spot.y = lerpf(start.y, land.y, share * share)
		can.global_transform = Transform3D(Basis.looking_at(way).rotated(way.cross(Vector3.UP), -share * (7.0 + i * 2.5)), spot)


## The jet's outline, dark and flat on the ground.
func _jet_shadow() -> Mesh:
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	var half: Array[Vector2] = [Vector2(0.0, -8.6), Vector2(0.8, -4.6), Vector2(1.2, -2.4), Vector2(6.3, 1.9),
			Vector2(6.3, 3.2), Vector2(1.1, 1.9), Vector2(0.9, 5.8), Vector2(3.0, 7.3), Vector2(3.0, 8.0), Vector2(0.0, 7.6)]
	for side: float in [-1.0, 1.0]:
		for i in half.size() - 1:
			for point: Vector2 in [Vector2(0.0, half[i].y), half[i], half[i + 1], Vector2(0.0, half[i].y), half[i + 1], Vector2(0.0, half[i + 1].y)]:
				tool.add_vertex(Vector3(point.x * side, 0.0, point.y))
	var dark := StandardMaterial3D.new()
	dark.shading_mode = BaseMaterial3D.SHADING_MODE_UNSHADED
	dark.transparency = BaseMaterial3D.TRANSPARENCY_ALPHA
	dark.cull_mode = BaseMaterial3D.CULL_DISABLED
	dark.albedo_color = Color(0.0, 0.0, 0.0, 0.42)
	tool.set_material(dark)
	return tool.commit()
