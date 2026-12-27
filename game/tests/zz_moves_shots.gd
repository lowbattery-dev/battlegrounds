extends TestDriver
## Scratch: pictures of the slide and the knife. Not for committing.

var body: SoldierBody
var health: Health
var state := BodyState.new()
var other: Camera3D


func _run() -> void:
	Settings.put(&"render_scale", 1.0)
	player.give(0, Arsenal.data(&"m4a1"))
	var spawn: Transform3D = (main.map.get_node("PlayerSpawn") as Node3D).global_transform
	var at := spawn.origin
	var yaw := rad_to_deg(spawn.basis.get_euler().y)
	var fwd := -Basis(Vector3.UP, deg_to_rad(yaw)).z
	at += fwd * 5.0
	await place_at(at, yaw)
	await ticks(30)
	# ---- slide from the eyes
	hold([&"sprint"], Vector2(0, 1))
	await ticks(36)
	await snap("s00")
	hold([&"sprint", &"crouch"], Vector2(0, 1))
	await ticks(2)
	hold([&"sprint"], Vector2(0, 1))
	for i in range(1, 13):
		await ticks(4)
		await snap("s%02d" % i)
	hold([])
	await ticks(60)
	# ---- the slide seen from the side
	await place_at(at, yaw)
	body = SoldierBody.new()
	add_child(body)
	health = Health.new()
	add_child(health)
	body.setup(Teams.LANTERN, health)
	other = Camera3D.new()
	other.fov = 45.0
	add_child(other)
	hold([&"sprint"], Vector2(0, 1))
	await ticks(36)
	hold([&"sprint", &"crouch"], Vector2(0, 1))
	var side := Basis(Vector3.UP, deg_to_rad(yaw)).x
	for i in 16:
		await get_tree().physics_frame
		state.copy_from(player.state)
		body.show_state(state, 1.0 / 60.0)
	other.global_position = state.at + side * 2.8 + Vector3.UP * 0.9 + fwd * 0.9
	other.look_at(state.at + Vector3.UP * 0.6 + fwd * 0.3)
	other.current = true
	player.viewmodel.visible = false
	state.velocity = state.velocity
	body.show_state(state, 1.0 / 60.0)
	await snap("t_side")
	other.global_position = state.at + side * 1.2 + Vector3.UP * 1.1 + fwd * 2.6
	other.look_at(state.at + Vector3.UP * 0.6)
	await snap("t_front")
	other.current = false
	player.camera.current = true
	body.queue_free()
	hold([])
	await ticks(90)
	# ---- the quick knife on a man
	await place_at(at, yaw)
	await _man(at + fwd * 1.5, yaw + 180.0)
	await snap("k00")
	hold([&"melee"])
	for i in range(1, 25):
		await ticks(2)
		hold([])
		_show()
		if i <= 12 or i % 3 == 0:
			await snap("k%02d" % i)
	body.queue_free()
	health.queue_free()
	await ticks(30)
	# ---- knife in hand
	hold([&"weapon_3"])
	await ticks(2)
	hold([])
	for i in range(1, 7):
		await ticks(5)
		await snap("d%02d" % i)
	await ticks(40)
	await snap("h_idle")
	hold([&"fire"])
	await ticks(1)
	hold([])
	for i in range(1, 9):
		await ticks(3)
		await snap("h_slash%d" % i)
	await ticks(30)
	hold([&"fire"])
	await ticks(1)
	hold([])
	for i in range(1, 9):
		await ticks(3)
		await snap("h_back%d" % i)
	await ticks(30)
	hold([&"aim"])
	await ticks(1)
	hold([])
	for i in range(1, 8):
		await ticks(7)
		await snap("h_stab%d" % i)
	await ticks(60)
	hold([&"sprint"], Vector2(0, 1))
	await ticks(40)
	await snap("h_run")
	hold([&"sprint", &"crouch"], Vector2(0, 1))
	await ticks(20)
	await snap("h_slide")
	hold([])
	await ticks(60)
	hold([&"weapon_1"])
	await ticks(2)
	hold([])
	await ticks(60)
	hold([&"aim"])
	await ticks(40)
	await snap("a_aim")
	await _blur()


func _man(where: Vector3, yaw: float) -> void:
	body = SoldierBody.new()
	add_child(body)
	health = Health.new()
	add_child(health)
	body.setup(Teams.CORVANE, health)
	state = BodyState.new()
	state.at = where
	state.yaw = yaw
	health.died.connect(func(hit: HitInfo) -> void:
		state.down = true
		state.hit_way = hit.direction
		state.hit_zone = hit.zone
		state.hit_force = 1.5)
	for i in 30:
		await get_tree().physics_frame
		_show()


func _show() -> void:
	body.show_state(state, 2.0 / 60.0)


func _blur() -> void:
	Settings.put(&"aim_blur", false)
	await ticks(3)
	await snap("a_sharp")
	Settings.put(&"aim_blur", true)
	await ticks(3)
	await snap("a_soft")
