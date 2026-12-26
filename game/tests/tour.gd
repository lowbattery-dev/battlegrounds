extends TestDriver
## Takes a picture of every important view, so a person can check how the game looks.
## Run: godot --fixed-fps 60 --position 4000,4000 --path game -- --test=tour --out=C:/some/folder


func _run() -> void:
	Settings.put(&"render_scale", 1.0)
	var spawn: Vector3 = (main.map.get_node("PlayerSpawn") as Node3D).global_position
	await place_at(spawn)
	await ticks(60)
	await snap("01_hip")
	hold([&"aim"])
	await ticks(40)
	await snap("02_aim")
	hold([&"aim", &"fire"])
	for i in 4:
		await ticks(3)
		await snap("03_aim_fire_%d" % i)
	hold([])
	await ticks(60)
	hold([&"fire"])
	for i in 4:
		await ticks(3)
		await snap("04_hip_fire_%d" % i)
	hold([&"reload"])
	for i in 8:
		await ticks(17)
		await snap("05_reload_%d" % i)
	hold([&"sprint"], Vector2(0, 1))
	await ticks(35)
	await snap("06_sprint")
	await place_at(spawn, 180.0)
	await snap("07_behind")
	await place_at(spawn, -90.0)
	await snap("08_right")
	await place_at(spawn, 90.0)
	await snap("09_left")
