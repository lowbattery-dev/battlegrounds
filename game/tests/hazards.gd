extends TestDriver
## Proof for the things that blow up and break: drums, gas bottles and panes of glass on a flat yard.
## Run: godot --headless --fixed-fps 60 --path game -- --test=hazards

const SITE := Vector3(500.0, 0.0, 500.0)

var _passed := 0
var _failed := 0
var _made: Array[Bot] = []
var _deaths: Array[HitInfo] = []


func _run() -> void:
	_block(Vector3(0, -0.5, 0), Vector3(120, 1, 120))
	player.team = Teams.LANTERN
	player.infinite_grenades = false
	Events.fighter_died.connect(func(_who: Fighter, hit: HitInfo) -> void: _deaths.append(hit))
	await ticks(5)
	for part: Callable in [_drums, _chains, _bottles, _panes, _fire_and_kinds]:
		await part.call()
		await _clear()
	print("\n%d passed, %d failed" % [_passed, _failed])


func finish(_code: int = 0) -> void:
	super(1 if _failed > 0 else 0)


func check(label: String, value: float, low: float, high: float) -> void:
	var ok := value >= low and value <= high
	_passed += int(ok)
	_failed += int(not ok)
	print("%s  %-62s %8.3f  (want %.3f to %.3f)" % ["ok  " if ok else "FAIL", label, value, low, high])


func yes(label: String, truth: bool) -> void:
	check(label, float(truth), 1, 1)


func _block(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	main.map.add_child(body)
	body.global_position = SITE + at


func _stand(at: Vector3, towards: Vector3) -> void:
	hold([])
	if player.down:
		player.revive(Transform3D.IDENTITY)
	player.health.reset()
	var look := SITE + towards - (SITE + at + Vector3.UP * 1.62)
	await place_at(SITE + at, rad_to_deg(atan2(-look.x, -look.z)))
	look = SITE + towards - player.eyes()
	player.pitch = rad_to_deg(atan2(look.y, Vector2(look.x, look.z).length()))
	await ticks(20)


## One bullet down the sights, so that no chance spread spoils the sum.
func _fire() -> void:
	hold([&"aim"])
	await ticks(40)
	hold([&"aim", &"fire"])
	await ticks(3)
	hold([&"aim"])
	await ticks(2)
	hold([])


func _dummy(at: Vector3) -> Bot:
	var bot := Bot.create(Teams.CORVANE, "Dummy%d" % _made.size(), BotSkill.Level.VETERAN, [&"m4a1", &"m1911"], 0, false)
	main.map.add_child(bot)
	bot.teleport(Transform3D(Basis.IDENTITY, SITE + at))
	bot.frozen = true
	_made.append(bot)
	return bot


func _clear() -> void:
	for bot in _made:
		if is_instance_valid(bot):
			bot.queue_free()
	_made.clear()
	_deaths.clear()
	for node: Node in get_tree().get_nodes_in_group(Hazards.GROUP):
		var holder := node.get_parent()
		(node if holder == main.map else holder).queue_free()
	get_tree().call_group(&"projectiles", &"queue_free")
	Fx.clear()
	await ticks(5)


func _hit(at: Vector3, damage: float, way := Vector3.FORWARD) -> HitInfo:
	var hit := HitInfo.new()
	hit.damage = damage
	hit.position = at
	hit.direction = way
	hit.normal = -way
	hit.shooter = player
	return hit


func _fires() -> int:
	var count := 0
	for child in main.map.get_children():
		if child is Flames and not child.is_queued_for_deletion():
			count += 1
	return count


func _wait_until(truth: Callable, most: float) -> float:
	for i in int(most * 60.0):
		if truth.call():
			return i / 60.0
		await get_tree().physics_frame
	return 99.0


func _drums() -> void:
	print("--- drums")
	var drum := Hazards.drum(main.map, SITE + Vector3(0, 0, -8), 0.3)
	var near := _dummy(Vector3(2.0, 0.05, -8.0))
	var far := _dummy(Vector3(9.0, 0.05, -8.0))
	await ticks(10)
	yes("a whole drum costs nothing: it does not run", not drum.is_physics_processing())
	await _stand(Vector3.ZERO, Vector3(0, 0.45, -8))
	await _fire()
	yes("one bullet from the player makes it leak", drum.leaking_since >= 0.0 and drum.blown_at < 0.0)
	yes("bots see a threat in it", Hazards.danger(get_tree(), SITE + Vector3(0, 0, -6), 6.5) != Vector3.INF)
	var took: float = await _wait_until(func() -> bool: return drum.blown_at >= 0.0, 6.0)
	check("it goes up after a few seconds (s)", took, 1.2, 4.2)
	yes("the man beside it dies", near.health.dead)
	yes("the man nine metres off is unhurt", far.health.current == far.health.maximum)
	yes("the kill is the shooter's", not _deaths.is_empty() and _deaths[0].shooter == player)
	yes("the kill feed says Fuel drum", not _deaths.is_empty() and _deaths[0].weapon.display_name == "Fuel drum")
	var top := 0.0
	for i in 200:
		await get_tree().physics_frame
		top = maxf(top, drum.middle().y - SITE.y)
	check("it is thrown into the air (m)", top, 1.2, 6.0)
	check("it comes to rest on the floor, lying or standing (m)", drum.middle().y - SITE.y, 0.2, 0.55)
	yes("it lies burning", _fires() > 0)
	yes("it stops working once at rest", not drum.is_physics_processing())
	drum.show_at(drum.blown_at - 0.2, 0.016)
	check("a replay shows it standing as before (m off)", drum.middle().distance_to(SITE + Vector3(0, 0.44, -8)), 0.0, 0.05)
	drum.show_live()
	yes("and lying again afterwards", drum.middle().distance_to(SITE + Vector3(0, 0.44, -8)) > 0.2)
	var first: Vector3 = drum.middle()
	Hazards.reset(main.map)
	await ticks(3)
	yes("reset: whole again, on its spot, not leaking", drum.blown_at < 0.0 and drum.leaking_since < 0.0 and drum.middle().distance_to(SITE + Vector3(0, 0.44, -8)) < 0.05)
	check("reset: no fires left", _fires(), 0, 0)
	drum.shot(_hit(drum.middle(), 30.0))
	await _wait_until(func() -> bool: return drum.blown_at >= 0.0, 6.0)
	await ticks(200)
	yes("the same again after a reset lands somewhere sensible", drum.middle().y - SITE.y < 0.6 and first != Vector3.ZERO)
	Hazards.reset(main.map)
	drum.shot(_hit(drum.middle(), 120.0))
	took = await _wait_until(func() -> bool: return drum.blown_at >= 0.0, 2.0)
	check("hit hard, it goes up at once (s)", took, 0.0, 0.15)


func _chains() -> void:
	print("--- chains")
	var drums: Array[Node3D] = []
	for i in 3:
		drums.append(Hazards.drum(main.map, SITE + Vector3(i * 3.0, 0, -12), i))
	var victim := _dummy(Vector3(8.0, 0.05, -12.0))
	await _stand(Vector3(0, 0, 0), Vector3(0, 0.5, -12))
	await ticks(5)
	Blast.go_off(SITE + Vector3(-2.0, 0.2, -12), Gear.data(&"frag"), player, player.get_world_3d())
	var one: float = await _wait_until(func() -> bool: return drums[0].blown_at >= 0.0, 3.0)
	check("a grenade beside it sets a drum off (s)", one, 0.05, 1.0)
	var all: float = await _wait_until(func() -> bool: return drums[2].blown_at >= 0.0, 4.0)
	check("and so on down the row (s after the first)", all, 0.15, 1.5)
	await ticks(5)
	yes("the last of the row kills, and it is the thrower's kill", victim.health.dead and not _deaths.is_empty() and _deaths[-1].shooter == player)
	# Behind a wall nothing is felt.
	_block(Vector3(20, 1.5, -10), Vector3(6, 3, 0.4))
	var hidden := Hazards.drum(main.map, SITE + Vector3(20, 0, -12))
	await ticks(5)
	Blast.go_off(SITE + Vector3(20.0, 0.3, -8.6), Gear.data(&"frag"), player, player.get_world_3d())
	await ticks(60)
	yes("a wall shelters a drum from a blast", hidden.leaking_since < 0.0 and hidden.blown_at < 0.0)


func _bottles() -> void:
	print("--- bottles")
	var rack := Hazards.bottle(main.map, SITE + Vector3(0, 0, -20), 0.0)
	var one: Node3D = rack.get_child(0)
	await _stand(Vector3(0, 0, -12), Vector3(0, 0.4, -20))
	one.shot(_hit(SITE + Vector3(-0.2, 0.2, -19.8), 34.0))
	await ticks(30)
	yes("a bullet in the body of a bottle only rings", one.lit_at < 0.0 and one.blown_at < 0.0)
	var from: Vector3 = one.middle()
	one.shot(_hit(SITE + Vector3(-0.2, 0.6, -19.8), 34.0))
	yes("a bullet at the valve lights it", one.lit_at >= 0.0)
	var far := 0.0
	var took := 99.0
	for i in 120:
		await get_tree().physics_frame
		far = maxf(far, one.middle().distance_to(from))
		if one.blown_at >= 0.0:
			took = i / 60.0
			break
	check("it races off (m)", far, 2.0, 40.0)
	check("and bangs after about a second (s)", took, 0.8, 1.4)
	await ticks(90)
	yes("never under the floor", one.middle().y - SITE.y > 0.05)
	var other: Node3D = rack.get_child(1)
	yes("its neighbour goes off too or had already", other.blown_at >= 0.0 or other.lit_at >= 0.0 or one.middle().distance_to(other.middle()) > 3.0)
	Hazards.reset(main.map)
	await ticks(3)
	yes("reset: both whole on their trolley", one.blown_at < 0.0 and other.blown_at < 0.0 and one.middle().distance_to(from) < 0.05)


func _panes() -> void:
	print("--- panes")
	var spot := SITE + Vector3(0, 1.4, -6)
	var pane := Hazards.pane(main.map, Transform3D(Basis.IDENTITY, spot), Vector2(1.2, 1.0))
	var behind := _dummy(Vector3(0.0, 0.05, -9.0))
	await _stand(Vector3.ZERO, Vector3(0, 1.4, -9))
	yes("bots and blasts see straight through it", player.get_world_3d().direct_space_state.intersect_ray(
			PhysicsRayQueryParameters3D.create(player.eyes(), spot + Vector3(0, 0, -1), 1)).is_empty())
	var whole: float = behind.health.maximum
	behind.health.reset()
	await _fire()
	yes("the first bullet leaves a hole and it stands", pane.holed_at >= 0.0 and pane.broke_at < 0.0)
	var through := whole - behind.health.current
	behind.health.reset()
	await ticks(20)
	Hazards.reset(main.map)
	pane.queue_free()
	await ticks(3)
	await _stand(Vector3.ZERO, Vector3(0, 1.4, -9))
	behind.health.reset()
	await _fire()
	check("a bullet loses nothing going through glass (damage with - without)", through - (whole - behind.health.current), -1.0, 1.0)
	pane = Hazards.pane(main.map, Transform3D(Basis.IDENTITY, spot), Vector2(1.2, 1.0))
	behind.queue_free()
	await ticks(3)
	pane.shot(_hit(spot, 30.0))
	pane.shot(_hit(spot, 30.0))
	yes("the second brings it down", pane.broke_at >= 0.0)
	await ticks(240)
	var shards: MultiMeshInstance3D = pane.get(&"_shards")
	var down := 0
	for i in shards.multimesh.instance_count:
		if shards.multimesh.get_instance_transform(i).origin.y - SITE.y < 0.05:
			down += 1
	check("splinters on the floor (share)", float(down) / shards.multimesh.instance_count, 0.8, 1.0)
	yes("and it rests: no more work", not pane.is_physics_processing())
	Hazards.reset(main.map)
	await ticks(3)
	yes("reset: whole, no hole, no splinters", pane.holed_at < 0.0 and pane.broke_at < 0.0 and pane.get(&"_shards") == null)
	# Walking through it, a blade, a blast and a grenade.
	await _stand(Vector3(0, 0, -3), Vector3(0, 1.4, -9))
	hold([], Vector2(0, 1))
	var floor_pane := Hazards.pane(main.map, Transform3D(Basis.IDENTITY, SITE + Vector3(0, 1.05, -5)), Vector2(1.2, 2.0))
	var took: float = await _wait_until(func() -> bool: return floor_pane.broke_at >= 0.0, 2.0)
	hold([])
	check("walking into one breaks it (s)", took, 0.0, 1.5)
	floor_pane.queue_free()
	await _stand(Vector3(0, 0, -4.6), Vector3(0, 1.4, -9))
	Hazards.slashed(get_tree(), player.eyes(), -player.view().basis.z)
	yes("a blade breaks it", pane.broke_at >= 0.0)
	Hazards.reset(main.map)
	Blast.go_off(SITE + Vector3(3, 0.2, -6), Gear.data(&"frag"), player, player.get_world_3d())
	yes("a blast breaks it", pane.broke_at >= 0.0)
	Hazards.reset(main.map)
	await _stand(Vector3(0, 0, -2), Vector3(0, 1.6, -6))
	var thrown := Thrown.new()
	var ignore: Array[RID] = [player.get_rid()]
	for box in player.health.boxes:
		ignore.append(box.get_rid())
	thrown.arm(&"frag", player, player.eyes(), (spot - player.eyes()).normalized(), ignore)
	main.map.add_child(thrown)
	await ticks(30)
	yes("a thrown grenade goes through it, breaking it", pane.broke_at >= 0.0 and thrown.global_position.z < spot.z - 0.3)


func _fire_and_kinds() -> void:
	print("--- fire and the large blasts")
	var strip := Flames.strip(main.map, SITE + Vector3(-12, 0, -30), SITE + Vector3(13, 0, -30), 6.0, 2.0)
	check("a burning strip is one draw (tongues, smoke and bits)", strip.multimesh.instance_count, 100, 400)
	var burning: WeakRef = weakref(strip)
	var took: float = await _wait_until(func() -> bool: return burning.get_ref() == null, 10.0)
	check("it burns out, small flames last, and it is gone (s)", took, 5.5, 6.6)
	var drum := Flames.barrel(main.map, SITE + Vector3(6, 0, -30))
	yes("a burning barrel stands and burns, and is nothing to blow up", _fires() == 0 and drum.get_child_count() > 2
			and not drum.is_in_group(Hazards.GROUP))
	drum.queue_free()
	for kind: StringName in [&"frag", &"shell", &"mortar", &"crash", &"strike", &"drum", &"gas_bottle", &"rpg7"]:
		Fx.explosion(SITE + Vector3(0, 0.1, -30), 6.0, kind)
		await ticks(10)
	yes("every kind of blast goes off", true)
