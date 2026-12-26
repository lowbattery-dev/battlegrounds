extends TestDriver
## Runs wild over the whole map to look for ways out, holes and places to get stuck.
## Run: godot --headless --fixed-fps 60 --path game -- --test=roam

const RUNS := 24
const TICKS := 1500
## Places with something to climb or get caught in: the wire, the armoury, the pit, the bay.
const EXTRA: Array[Vector3] = [Vector3(-22.3, 0.05, 14.5), Vector3(3.9, 0.05, 2.4), Vector3(10.0, 0.05, -31.8), Vector3(-11.8, 0.05, -11.0)]

var _escapes := 0
var _stuck := 0


func _run() -> void:
	var rng := RandomNumberGenerator.new()
	var spawn: Vector3 = (main.map.get_node("PlayerSpawn") as Node3D).global_position
	var starts: Array[Vector3] = [spawn]
	for spot: Node3D in get_tree().get_nodes_in_group(&"perf_view"):
		starts.append(spot.global_position)
	starts.append_array(EXTRA)
	for run in RUNS:
		rng.seed = run + 1
		await place_at(starts[run % starts.size()], rng.randf_range(-180.0, 180.0))
		await _wander(rng, run)
	print("%d runs, %d escapes, %d times stuck" % [RUNS, _escapes, _stuck])


func finish(_code: int = 0) -> void:
	super(1 if _escapes + _stuck > 0 else 0)


func _wander(rng: RandomNumberGenerator, run: int) -> void:
	var still := 0
	var last := player.global_position
	var tick := 0
	while tick < TICKS:
		var length := rng.randi_range(15, 80)
		var buttons: Array = []
		if rng.randf() < 0.45:
			buttons.append(&"sprint")
		if rng.randf() < 0.5:
			buttons.append(&"jump")
		if rng.randf() < 0.12:
			buttons.append(&"crouch")
		if rng.randf() < 0.06:
			buttons.append(&"prone")
		player.yaw = wrapf(player.yaw + rng.randf_range(-110.0, 110.0), -180.0, 180.0)
		hold(buttons, Vector2(rng.randf_range(-0.4, 0.4), 1.0))
		var from := player.global_position
		for i in length:
			await get_tree().physics_frame
			if player.global_position.y < -0.6:
				_escapes += 1
				print("run %d: out of the map near %s" % [run, last.snappedf(0.1)])
				return
			last = player.global_position
		tick += length
		# Pushing for a while in many directions without getting anywhere means stuck.
		still = still + 1 if player.global_position.distance_to(from) < 0.05 else 0
		if still >= 8:
			_stuck += 1
			print("run %d: stuck at %s" % [run, last.snappedf(0.1)])
			return
