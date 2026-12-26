extends TestDriver
## Checks what bullets, blasts, rockets and bolts do to people and walls.
## Run: godot --headless --fixed-fps 60 --path game -- --test=ballistics

const SITE := Vector3(500.0, 0.0, 500.0)

var _failed := 0
var _passed := 0
var _things: Array[Node] = []


func _run() -> void:
	_wall(Vector3(0, -0.5, 0), Vector3(80, 1, 300), &"dirt", true)
	await _through_walls()
	await _body_parts()
	await _blasts()
	await _flying()
	await _locking()
	print("\n%d passed, %d failed" % [_passed, _failed])


func finish(_code: int = 0) -> void:
	super(1 if _failed > 0 else 0)


func check(label: String, value: float, low: float, high: float) -> void:
	var ok := value >= low and value <= high
	_passed += int(ok)
	_failed += int(not ok)
	print("%s  %-58s %7.1f  (want %.1f to %.1f)" % ["ok  " if ok else "FAIL", label, value, low, high])


func _through_walls() -> void:
	check("rifle, open air", await _hurt_through(&"ak47", 0.0, &"wood"), 40, 40)
	check("rifle, 3 cm of wood", await _hurt_through(&"ak47", 0.03, &"wood"), 30, 39.5)
	check("rifle, 2 cm of steel", await _hurt_through(&"ak47", 0.02, &"metal"), 25, 38)
	check("rifle, 40 cm of concrete", await _hurt_through(&"ak47", 0.4, &"concrete"), 0, 0)
	check("machine gun, 20 cm of concrete", await _hurt_through(&"hk21", 0.2, &"concrete"), 10, 35)
	check("submachine gun, 20 cm of concrete", await _hurt_through(&"uzi", 0.2, &"concrete"), 0, 0)
	check("shotgun, 3 cm of wood", await _hurt_through(&"stakeout", 0.03, &"wood", 4.0), 10, 100)
	# One bullet, two people in a row: the second gets half.
	await _ready_gun(&"ak47")
	var first := _person(6.0)
	var second := _person(8.0)
	await _shoot()
	check("bullet, first person", 100.0 - first.current, 40, 40)
	check("bullet, person behind", 100.0 - second.current, 19, 21)
	_clear()


func _body_parts() -> void:
	for part: Array in [[&"l96a1", &"chest", 100.0], [&"l96a1", &"stomach", 70.0], [&"l96a1", &"limb", 70.0], [&"psg1", &"stomach", 100.0], [&"dragunov", &"head", 100.0], [&"ak47", &"head", 56.0]]:
		await _ready_gun(part[0])
		var health := _person(20.0, 0.0, part[1])
		await _shoot()
		check("%s to the %s" % [part[0], part[1]], 100.0 - health.current, part[2] - 0.5, part[2] + 0.5)
		_clear()


func _blasts() -> void:
	var gun := Arsenal.data(&"rpg7")
	for distance: float in [1.0, 3.6, 4.6, 5.5, 6.5]:
		var health := _person(distance)
		await ticks(2)
		Blast.go_off(SITE + Vector3(0, 1.3, 0), gun, null, player.get_world_3d())
		check("rocket blast at %.1f m" % distance, 100.0 - health.current, minf(100.0, gun.blast_at(distance)) - 0.5, minf(100.0, gun.blast_at(distance)) + 0.5)
		_clear()
	var hidden := _person(3.0)
	_wall(Vector3(0, 1.5, -1.5), Vector3(4, 3, 0.2), &"concrete")
	await ticks(2)
	Blast.go_off(SITE + Vector3(0, 1.3, 0), gun, null, player.get_world_3d())
	check("blast from behind a wall", 100.0 - hidden.current, 0, 0)
	_clear()


func _flying() -> void:
	await _ready_gun(&"rpg7")
	var far := _person(25.0)
	await _shoot(90)
	check("rocket hits at 25 m", 100.0 - far.current, 100, 100)
	_clear()
	await _ready_gun(&"rpg7")
	var close := _person(2.0)
	await _shoot(60)
	check("rocket too close to arm only knocks", 100.0 - close.current, 40, 60)
	_clear()
	await _ready_gun(&"crossbow")
	var stuck := _person(15.0)
	await _shoot(30)
	check("bolt sticks and hurts", 100.0 - stuck.current, 50, 50)
	await ticks(80)
	check("then it explodes", float(stuck.dead), 1, 1)
	_clear()
	await _ready_gun(&"ballistic_knife")
	var stabbed := _person(12.0)
	player.pitch = 0.8
	await _shoot(60)
	check("fired blade kills at 12 m", float(stabbed.dead), 1, 1)
	_clear()
	await _ready_gun(&"chinalake")
	player.pitch = 6.0
	var lobbed := _person(38.0, -0.4)
	await _shoot(200)
	check("lobbed grenade reaches 38 m", 100.0 - lobbed.current, 60, 100)
	_clear()


func _locking() -> void:
	var craft := _person(70.0, 14.0)
	var body := craft.get_parent() as Node3D
	body.add_to_group(&"aircraft")
	await _ready_gun(&"strela3")
	await _shoot(20)
	check("will not fire without a lock", player.weapon.ammo, 1, 1)
	player.pitch = rad_to_deg(atan2(13.7, 70.0))
	await ticks(100)
	check("locked on", player.weapon.lock_progress, 1, 1)
	player.weapon.pull_trigger()
	for i in 150:
		# It keeps flying sideways, so only a rocket that follows can hit it.
		body.global_position.x += 0.12
		await get_tree().physics_frame
	check("the rocket follows and hits", float(craft.dead), 1, 1)
	_clear()


func _hurt_through(id: StringName, thick: float, surface: StringName, distance: float = 10.0) -> float:
	await _ready_gun(id)
	var health := _person(distance)
	if thick > 0.0:
		_wall(Vector3(0, 1.5, -distance * 0.5), Vector3(4, 3, thick), surface)
	await ticks(2)
	await _shoot()
	var hurt := 100.0 - health.current
	_clear()
	return hurt


func _ready_gun(id: StringName) -> void:
	# The blasts of the checks before may have killed the player.
	if player.down:
		player.revive(Transform3D(Basis.IDENTITY, SITE))
	var gun := Arsenal.data(id)
	var slot := int(Arsenal.is_secondary(gun))
	player.slot = slot
	player.give(slot, gun)
	await place_at(SITE)
	player.weapon.state = Weapon.State.READY
	hold([&"aim", &"sprint"] if gun.scoped else [&"aim"])
	while player.aim < 1.0:
		await get_tree().physics_frame
	await ticks(40)


func _shoot(wait: int = 6) -> void:
	# New bodies only exist for rays after a tick or two.
	await ticks(2)
	player.weapon.pull_trigger()
	await ticks(wait)


func _person(distance: float, lift: float = 0.0, zone: StringName = &"chest") -> Health:
	var holder := Node3D.new()
	var health := Health.new()
	holder.add_child(health)
	var box := Hitbox.new()
	box.zone = zone
	box.health = health
	var shape := CollisionShape3D.new()
	var form := BoxShape3D.new()
	form.size = Vector3(1.0, 1.6, 0.3)
	shape.shape = form
	box.add_child(shape)
	holder.add_child(box)
	add_child(holder)
	holder.global_position = SITE + Vector3(0, 1.3 + lift, -distance)
	_things.append(holder)
	return health


func _wall(at: Vector3, size: Vector3, surface: StringName, stays: bool = false) -> void:
	var body := StaticBody3D.new()
	body.set_meta(&"surface", surface)
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	add_child(body)
	body.global_position = SITE + at
	if not stays:
		_things.append(body)


func _clear() -> void:
	for thing in _things:
		thing.free()
	_things.clear()
	hold([])
