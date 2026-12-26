extends Node3D
## The test range on the island: builds the place, puts the targets up, runs the yard
## course and the drone, and resets everything on the reset key.

const BOUNDS_LAYER := 5
## Nobody should ever get this low. If they do, put them back.
const TOO_LOW := -8.0

var targets: Array[RangeTarget] = []
var stats := RangeStats.new()
var yard := YardRun.new()
var _player: Player
var _plates: RangePlates
var _drone := RangeDrone.new()


func _ready() -> void:
	var atmosphere := MapAtmosphere.new()
	add_child(atmosphere)
	# The grade: a little cool in the shade, warm in the sun, nothing crushed.
	add_child(Grade.new({&"saturation": 0.93}))
	var kit := MapKit.new()
	add_child(kit)
	kit.cached("main")
	RangeScenery.build(self, kit)
	RangeLine.build(kit)
	RangeCourse.build(kit)
	RangeYard.build(kit)
	_plates = RangeArsenal.build(self, kit)
	_drone.name = "Drone"
	add_child(_drone)
	stats.name = "Stats"
	add_child(stats)
	_place_targets()
	_build_yard_run()
	_gather_targets()
	for target in targets:
		if target.rail_speed <= 0.0:
			RangeTarget.add_stand(kit, target.transform)
			kit.contact(target.position, Vector2(0.8, 0.25), target.rotation.y, 0.45, 0.25)
	kit.finish()
	add_child(preload("res://fx/weather/range_set.gd").new())
	Events.player_spawned.connect(_on_player_spawned)


func _physics_process(_delta: float) -> void:
	if is_instance_valid(_player) and _player.global_position.y < TOO_LOW:
		reset_range()


func _unhandled_input(event: InputEvent) -> void:
	if event.is_action_pressed(&"reset_range"):
		reset_range()


## Every target up, marks cleared, the player back at the start.
func reset_range() -> void:
	yard.cancel()
	for target in targets:
		target.reset()
	_plates.reset()
	_drone.reset()
	stats.clear()
	Fx.clear()
	get_tree().call_group(&"projectiles", &"queue_free")
	if _player:
		_player.teleport(($PlayerSpawn as Node3D).global_transform)


func _on_player_spawned(player: Player) -> void:
	_player = player
	player.set_collision_mask_value(BOUNDS_LAYER, true)
	stats.follow(player)
	yard.player = player


func _place_targets() -> void:
	for i in RangeLine.LANE_X.size():
		_target(Vector3(RangeLine.LANE_X[i], 0.0, -float(RangeLine.DISTANCES[i])))
	# Two movers on rails, going different ways at different speeds.
	var near := _target(Vector3(-18.0, RangeLine.RAIL_TOP, -28.0), 0.0, false, Vector3(-9.0, RangeLine.RAIL_TOP, -28.0), 2.0)
	near.name = "MoverNear"
	var far := _target(Vector3(-9.0, RangeLine.RAIL_TOP, -32.0), 0.0, false, Vector3(-18.0, RangeLine.RAIL_TOP, -32.0), 3.4)
	far.name = "MoverFar"
	for spot in RangeArsenal.PIT_SPOTS:
		_target(Vector3(spot.x, 0.0, spot.y))


func _target(at: Vector3, turn: float = 0.0, popup: bool = false, rail_to: Vector3 = Vector3.ZERO, rail_speed: float = 0.0) -> RangeTarget:
	var target := RangeTarget.new()
	target.popup = popup
	target.rail_to = rail_to
	target.rail_speed = rail_speed
	target.position = at
	target.rotation.y = turn
	add_child(target)
	targets.append(target)
	target.killed.connect(stats.on_killed)
	return target


## Targets are drawn by the handful: the lanes, the pit (too sunk for shadows to show) and the yard.
func _gather_targets() -> void:
	var lanes := RangeLine.LANE_X.size() + 2
	var pit := lanes + RangeArsenal.PIT_SPOTS.size()
	add_child(RangeTargetCrowd.new(targets.slice(0, lanes)))
	add_child(RangeTargetCrowd.new(targets.slice(lanes, pit), false))
	add_child(RangeTargetCrowd.new(targets.slice(pit)))


func _build_yard_run() -> void:
	for spot: Array in RangeYard.TARGETS:
		var at := Vector3(spot[0], RangeYard.FLOOR, spot[1])
		# Each one looks towards where the player will first see it from.
		var turn := atan2(spot[2] - spot[0], spot[3] - spot[1])
		yard.targets.append(_target(at, turn, true))
	yard.pad = RangeYard.PAD
	yard.stats = stats
	add_child(yard)
