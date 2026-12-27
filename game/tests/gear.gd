extends TestDriver
## Proof for the gear: plays every thrown thing, gadget and perk on a flat yard and checks what it does in
## numbers, watches bots use and answer it, and films it.
## Run: godot --headless --fixed-fps 60 --path game -- --test=gear [--part=thrown|gadgets|perks|bots]
## Pictures: --part=film_throws|film_effects|film_gadgets (needs a window and --out=).

const SITE := Vector3(500.0, 0.0, 500.0)
const AT_BOTS := Vector3(-500.0, 0.0, -500.0)

var _passed := 0
var _failed := 0
var _made: Array[Bot] = []


func _run() -> void:
	var part := "all"
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--part="):
			part = argument.trim_prefix("--part=")
	_build()
	player.team = Teams.LANTERN
	player.infinite_grenades = false
	player.health.regenerates = true
	for one in ["thrown", "gadgets", "perks", "bots"] if part == "all" else [part]:
		print("--- ", one)
		await call("_part_" + one)
	print("\n%d passed, %d failed" % [_passed, _failed])


func finish(_code: int = 0) -> void:
	super(1 if _failed > 0 else 0)


func check(label: String, value: float, low: float, high: float) -> void:
	var ok := value >= low and value <= high
	_passed += int(ok)
	_failed += int(not ok)
	print("%s  %-58s %8.3f  (want %.3f to %.3f)" % ["ok  " if ok else "FAIL", label, value, low, high])


func yes(label: String, truth: bool) -> void:
	check(label, float(truth), 1, 1)


# ---------------------------------------------------------------- the yard

func _build() -> void:
	_block(Vector3(0, -0.5, 0), Vector3(120, 1, 120))
	_block(Vector3(30, 1.5, -6.0), Vector3(8, 3, 0.6))


func _block(at: Vector3, size: Vector3) -> void:
	var body := StaticBody3D.new()
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = size
	shape.shape = box
	body.add_child(shape)
	var view := MeshInstance3D.new()
	var mesh := BoxMesh.new()
	mesh.size = size
	view.mesh = mesh
	var paint := StandardMaterial3D.new()
	paint.albedo_color = Color(0.4, 0.38, 0.34)
	view.material_override = paint
	body.add_child(view)
	main.map.add_child(body)
	body.global_position = SITE + at


## The player, alive and fresh, with this kit.
func ready_up(lethal: StringName = &"frag", tactical: StringName = &"", gadget: StringName = &"", perks: Array = [],
		at := Vector3.ZERO, facing: float = 0.0) -> void:
	_clear()
	var kit := Kit.new()
	kit.lethal = lethal
	kit.tactical = tactical
	kit.gadget = gadget
	for i in perks.size():
		kit.perks[Gear.PERK_GROUPS.find(Gear.PERK_GROUPS.filter(func(group: Array) -> bool: return perks[i] in group)[0])] = perks[i]
	hold([])
	if player.down:
		player.revive(Transform3D.IDENTITY)
	player.equip(kit)
	player.health.reset()
	player.gear.effects.clear()
	player.switch_to(0)
	await place_at(SITE + at, facing)


func dummy(at: Vector3, facing: float = 180.0, team: int = Teams.CORVANE, frozen := true) -> Bot:
	var bot := Bot.create(team, "Dummy%d" % _made.size(), BotSkill.Level.VETERAN, [&"m4a1", &"m1911"], 0, false)
	main.map.add_child(bot)
	bot.teleport(Transform3D(Basis(Vector3.UP, deg_to_rad(facing)), SITE + at))
	bot.frozen = frozen
	_made.append(bot)
	return bot


func _clear() -> void:
	for bot in _made:
		if is_instance_valid(bot):
			bot.queue_free()
	_made.clear()
	for group: StringName in [&"projectiles", &"gadgets", &"decoys", &"ammo_packs"]:
		get_tree().call_group(group, &"queue_free")
	for cloud in GearCloud.live.duplicate():
		cloud.queue_free()


## Press a throwing key and let go. Returns what left the hand.
func toss(button: StringName, held_for: int = 26, pitch: float = 0.0) -> Thrown:
	player.pitch = pitch
	await ticks(2)
	hold([button])
	await ticks(held_for)
	hold([])
	await ticks(3)
	var all := get_tree().get_nodes_in_group(&"projectiles")
	return all.back() as Thrown if not all.is_empty() else null


## Wait until a thrown thing is about to go off.
func wait_fuse(thing: Thrown, left: float = 0.05) -> void:
	while is_instance_valid(thing) and thing.fuse > left:
		await get_tree().physics_frame


func _speed() -> float:
	return Vector2(player.velocity.x, player.velocity.z).length()


# ---------------------------------------------------------------- thrown

func _part_thrown() -> void:
	# Frag.
	await ready_up()
	var foe := dummy(Vector3(0, 0, -30))
	var thing := await toss(&"grenade")
	check("frag: one fewer after a throw", player.grenades, 1, 1)
	await wait_fuse(thing)
	foe.teleport(Transform3D(Basis.IDENTITY, thing.global_position * Vector3(1, 0, 1) + Vector3(1.5, 0.05, 0)))
	await ticks(10)
	yes("frag: kills beside where it goes off", foe.down)

	# Sticky.
	await ready_up(&"sticky")
	foe = dummy(Vector3(0, 0, -6))
	await ticks(10)
	thing = await toss(&"grenade", 24, 0.0)
	await ticks(30)
	yes("sticky: holds on to the body it hits", is_instance_valid(thing) and thing._stuck_to is Hitbox)
	foe.teleport(Transform3D(Basis.IDENTITY, SITE + Vector3(8, 0.05, -14)))
	await ticks(5)
	check("sticky: rides along with them", thing.global_position.distance_to(foe.global_position), 0.0, 2.0)
	await ticks(150)
	yes("sticky: kills the one it is on", foe.down)

	# Axe.
	await ready_up(&"axe")
	foe = dummy(Vector3(0, 0, -6))
	await ticks(10)
	thing = await toss(&"grenade", 24, -1.0)
	await ticks(40)
	yes("axe: one hit kills", foe.down)
	check("axe: gone from the belt", player.grenades, 0, 0)
	yes("axe: lies where it fell", is_instance_valid(thing) and thing.lies)
	await place_at(thing.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 0.3))
	check("axe: walking over it takes it back", player.grenades, 1, 1)
	# High in the end wall of the yard, further up than a hand held out.
	await place_at(SITE + Vector3(30, 0.05, -3.5))
	thing = await toss(&"grenade", 24, 22.0)
	await ticks(30)
	check("axe: stuck this high, m", thing.global_position.y - SITE.y if is_instance_valid(thing) else 0.0, 1.9, 2.9)
	await place_at(SITE + Vector3(30, 0.05, -5.1))
	check("axe: pulled out of the wall from below", player.grenades, 1, 1)

	# Flash.
	await ready_up(&"frag", &"flash")
	foe = dummy(Vector3(0, 0, -40), 180.0)
	var other := dummy(Vector3(4, 0, -40), 0.0)
	thing = await toss(&"tactical")
	check("flash: one fewer after a throw", player.gear.tacticals, 1, 1)
	await wait_fuse(thing)
	var spot := thing.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 0)
	# One looks at it, one away.
	foe.teleport(Transform3D(Basis(Vector3.UP, 0.0), spot + Vector3(0, 0, 5)))
	other.teleport(Transform3D(Basis(Vector3.UP, PI), spot + Vector3(1.5, 0, 5)))
	await ticks(6)
	check("flash: seconds blind, looking at it", foe.gear.effects.blind_left, 3.2, 4.2)
	check("flash: seconds blind, back turned", other.gear.effects.blind_left, 0.4, 1.4)
	yes("flash: shows in what others see", foe.state.blind > 0.9)
	await ready_up()
	player.gear.effects.flash(1.0)
	await ticks(2)
	check("flash: the player's screen whites out", player.gear.effects.blind(), 1.0, 1.0)
	await ticks(int(Afflictions.BLIND_SECONDS * 60) + 6)
	check("flash: and clears again", player.gear.effects.blind(), 0.0, 0.0)

	# Stun.
	await ready_up(&"frag", &"stun")
	foe = dummy(Vector3(0, 0, -40))
	thing = await toss(&"tactical")
	await wait_fuse(thing)
	foe.teleport(Transform3D(Basis.IDENTITY, thing.global_position * Vector3(1, 0, 1) + Vector3(2, 0.05, 0)))
	await ticks(6)
	check("stun: seconds reeling", foe.gear.effects.daze_left, 3.2, 4.5)
	player.gear.effects.stun(1.0)
	hold([&"sprint"], Vector2(0, 1))
	await ticks(60)
	check("stun: walking speed, m/s (4.6 is normal)", _speed(), 1.8, 2.4)
	yes("stun: no sprinting", not player.sprinting)
	check("stun: share of turning speed", player.gear.effects.turn_share(), 0.3, 0.35)

	# Smoke.
	await ready_up(&"frag", &"smoke")
	thing = await toss(&"tactical")
	await wait_fuse(thing)
	var centre := thing.global_position
	await ticks(150)
	yes("smoke: a cloud stands", GearCloud.live.size() == 1)
	yes("smoke: nothing is seen through it", GearCloud.blocks(centre + Vector3(-10, 1.6, 0), centre + Vector3(10, 1.2, 0)))
	yes("smoke: and everything past it", not GearCloud.blocks(centre + Vector3(-10, 1.6, 8), centre + Vector3(10, 1.2, 8)))
	await ticks(int(14.0 * 60))
	yes("smoke: gone after a quarter of a minute", GearCloud.live.is_empty())
	# Behind the wall: it must stay there, for the eye, for the haze and for the lungs.
	var beyond := GearCloud.make(main.map, SITE + Vector3(30, 0.1, -7.6), &"smoke", player)
	await ticks(180)
	check("smoke: haze on the other side of a wall", beyond.thickness(SITE + Vector3(30, 1.6, -4.9)), 0.0, 0.0)
	yes("smoke: hides nobody on the other side of a wall", not GearCloud.blocks(SITE + Vector3(26, 1.6, -4.9), SITE + Vector3(34, 1.4, -4.9)))
	yes("smoke: hides them on its own side", GearCloud.blocks(SITE + Vector3(25, 1.6, -8.2), SITE + Vector3(35, 1.4, -8.2)))
	beyond.queue_free()
	await ready_up()
	foe = dummy(Vector3(30, 0, -5.0))
	beyond = GearCloud.make(main.map, SITE + Vector3(30, 0.1, -7.6), &"gas", player)
	await ticks(180)
	check("gas: seconds of choking through a wall", foe.gear.effects.choke_left, 0.0, 0.0)
	beyond.queue_free()

	# Gas.
	await ready_up(&"frag", &"gas")
	foe = dummy(Vector3(0, 0, -40))
	thing = await toss(&"tactical")
	await wait_fuse(thing)
	spot = thing.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 0)
	foe.teleport(Transform3D(Basis.IDENTITY, spot))
	await ticks(120)
	yes("gas: chokes whoever stands in it", foe.gear.effects.choke_left > 0.5)
	await place_at(spot)
	hold([], Vector2(0, 1))
	await ticks(12)
	check("gas: walking speed inside, m/s", _speed(), 2.5, 3.5)
	await ticks(600)
	check("gas: wears off", player.gear.effects.choke_left, 0.0, 0.0)

	# Decoy.
	await ready_up(&"frag", &"decoy")
	var heard := [0, Vector3.ZERO]
	var listen := func(_who: Node, from: Vector3, _loud: float) -> void:
		heard[0] += 1
		heard[1] = from
	var fired := [0]
	var count := func(_who: Node, _from: Vector3, _loud: float) -> void: fired[0] += 1
	Events.decoy_fired.connect(listen)
	Events.shot_fired.connect(count)
	thing = await toss(&"tactical")
	await wait_fuse(thing)
	var lies := thing.global_position
	await ticks(400)
	Events.decoy_fired.disconnect(listen)
	Events.shot_fired.disconnect(count)
	check("decoy: real shots, which would flash at the owner's gun", fired[0], 0, 0)
	check("decoy: fake shots heard", heard[0], 8, 60)
	check("decoy: from where it lies, m off", (heard[1] as Vector3).distance_to(lies), 0.0, 1.0)


# ---------------------------------------------------------------- gadgets

## Hold the gadget key looking at the ground, then let go.
func put(pitch: float = -55.0) -> void:
	player.pitch = pitch
	await ticks(2)
	hold([&"gadget"])
	await ticks(24)
	hold([])
	await ticks(45)


func out_now(kind: StringName) -> Array[Gadget]:
	return Gadget.of_owner(player, kind)


func _part_gadgets() -> void:
	# Tripwire.
	await ready_up(&"frag", &"", &"tripwire")
	player.pitch = -55.0
	hold([&"gadget"])
	await ticks(30)
	yes("preview: shows where it fits", player.gear._ghost != null and player.gear._ghost.visible and player.gear._spot.ok)
	hold([])
	await ticks(45)
	check("tripwire: placed", out_now(&"tripwire").size(), 1, 1)
	check("tripwire: one fewer to carry", player.gear.gadgets, 1, 1)
	var mine := out_now(&"tripwire")[0]
	var friend := dummy(Vector3(8, 0, 0), 0.0, Teams.LANTERN)
	await ticks(60)
	friend.teleport(Transform3D(Basis.IDENTITY, mine.global_position + Vector3(0.35, 0.05, -0.9)))
	await ticks(30)
	yes("tripwire: a friend walks past", is_instance_valid(mine))
	friend.queue_free()
	var foe := dummy(Vector3(8, 0, -5))
	await ticks(5)
	# Back out of the way of the blast.
	await place_at(mine.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 9))
	foe.teleport(Transform3D(Basis.IDENTITY, mine.global_position + Vector3(0.45, 0.05, -1.1)))
	await ticks(30)
	yes("tripwire: an enemy in the beam sets it off", not is_instance_valid(mine) and foe.down)
	await ready_up(&"frag", &"", &"tripwire", [], Vector3(30, 0, -4.9), 0.0)
	await put(0.0)
	check("preview: will not fit against a wall", out_now(&"tripwire").size(), 0, 0)

	# Two at most, picked up with F, shot to pieces.
	await ready_up(&"frag", &"", &"tripwire")
	player.infinite_grenades = true
	for turn: float in [0.0, 90.0, 180.0]:
		player.yaw = turn
		await put()
	player.infinite_grenades = false
	check("gadgets: at most two out", out_now(&"tripwire").size(), 2, 2)
	await ready_up(&"frag", &"", &"tripwire")
	await put()
	mine = out_now(&"tripwire")[0]
	_look_at(mine.global_position + Vector3.UP * 0.1)
	await ticks(5)
	hold([&"interact"])
	await ticks(60)
	hold([])
	yes("gadgets: hold F picks it up", not is_instance_valid(mine))
	check("gadgets: and it is carried again", player.gear.gadgets, 2, 2)
	await put()
	mine = out_now(&"tripwire")[0]
	player.teleport(Transform3D(Basis.IDENTITY, mine.global_position + Vector3(0, 0.05, 4)))
	await ticks(30)
	_look_at(mine.global_position + Vector3.UP * 0.09)
	hold([&"aim"])
	await ticks(30)
	hold([&"aim", &"fire"])
	await ticks(4)
	hold([])
	await ticks(5)
	yes("gadgets: a bullet breaks it", not is_instance_valid(mine))

	# Remote charge.
	await ready_up(&"frag", &"", &"charge")
	await put()
	yes("charge: placed", out_now(&"charge").size() == 1)
	var charge := out_now(&"charge")[0]
	await place_at(charge.global_position * Vector3(1, 0, 1) + Vector3(0, 0.05, 10))
	foe = dummy(Vector3(8, 0, -5))
	await ticks(3)
	foe.teleport(Transform3D(Basis.IDENTITY, charge.global_position + Vector3(1.5, 0.05, 0)))
	hold([&"gadget"])
	await ticks(4)
	hold([])
	await ticks(40)
	yes("charge: one tap does not set it off", is_instance_valid(charge))
	for i in 2:
		hold([&"gadget"])
		await ticks(4)
		hold([])
		await ticks(5)
	await ticks(30)
	yes("charge: a double tap does", not is_instance_valid(charge) and foe.down)
	await ready_up(&"frag", &"", &"charge")
	for turn: float in [0.0, 120.0]:
		player.yaw = turn
		await put()
	check("charge: both placed", out_now(&"charge").size(), 2, 2)
	await place_at(SITE + Vector3(0, 0.05, 12))
	hold([&"gadget"])
	await ticks(4)
	hold([])
	await ticks(40)
	check("charge: with none left, one press does it", out_now(&"charge").size(), 0, 0)

	# Motion sensor.
	await ready_up(&"frag", &"", &"sensor")
	await put()
	foe = dummy(Vector3(3, 0, -5))
	await ticks(120)
	check("sensor: a still enemy is not shown", foe.gear.sensed, 0, 0)
	for i in 120:
		foe.velocity = Vector3(3, 0, 0)
		await get_tree().physics_frame
	check("sensor: pings on a moving one in two seconds", foe.gear.sensed, 3, 5)
	foe.kit = Kit.from({"perks": ["low_profile", "", ""]})
	foe.gear.sensed = 0
	for i in 90:
		foe.velocity = Vector3(3, 0, 0)
		await get_tree().physics_frame
	check("sensor: Low Profile walks by unseen", foe.gear.sensed, 0, 0)

	# Spawn beacon.
	await ready_up(&"frag", &"", &"beacon")
	await put()
	var beacon := out_now(&"beacon")[0]
	var there := beacon.global_position
	player.teleport(Transform3D(Basis.IDENTITY, SITE + Vector3(20, 0.05, 20)))
	await ticks(10)
	player.revive(Transform3D(Basis.IDENTITY, SITE + Vector3(15, 0.05, 15)))
	check("beacon: you come back at it, m off", player.global_position.distance_to(there), 0.0, 0.3)
	foe = dummy(Vector3(3, 0, -5))
	await ticks(3)
	foe.teleport(Transform3D(Basis.IDENTITY, there + Vector3(2, 0.05, 0)))
	await ticks(3)
	player.revive(Transform3D(Basis.IDENTITY, SITE + Vector3(15, 0.05, 15)))
	check("beacon: not while an enemy stands over it", player.global_position.distance_to(there), 10.0, 40.0)


func _look_at(point: Vector3) -> void:
	var to := point - player.camera.global_position
	player.yaw = rad_to_deg(atan2(-to.x, -to.z))
	player.pitch = rad_to_deg(atan2(to.y, Vector2(to.x, to.z).length()))


# ---------------------------------------------------------------- perks

func _walk(seconds: float, sprint := false) -> float:
	hold([&"sprint"] if sprint else [], Vector2(0, 1))
	await ticks(int(seconds * 60))
	var speed := _speed()
	hold([])
	return speed


func _part_perks() -> void:
	await ready_up()
	var plain_speed := await _walk(1.0)
	var plain := player.weapon.data
	await ready_up(&"frag", &"", &"", [&"light_kit"])
	check("Light Kit: walking pace, times normal", await _walk(1.0) / plain_speed, 1.07, 1.09)

	await ready_up(&"frag", &"", &"", [&"pack_mule"])
	player.weapon.reserve = 10
	player.grenades = 0
	player.weapon.infinite_reserve = false
	AmmoPack.drop(main.map, dummy(Vector3(0, 0, -0.8)))
	await ticks(5)
	check("Pack Mule: rounds from the fallen", player.weapon.reserve, 40, 40)
	check("Pack Mule: and a grenade", player.grenades, 1, 1)
	await ready_up()
	player.weapon.reserve = 10
	AmmoPack.drop(main.map, dummy(Vector3(0, 0, -0.8)))
	await ticks(5)
	check("without it nothing is picked up", player.weapon.reserve, 10, 10)
	check("and no pouches lie about", get_tree().get_nodes_in_group(&"ammo_packs").size(), 0, 0)

	await ready_up(&"frag", &"", &"sensor", [&"pack_mule"])
	Gadget.place(player, &"sensor", Transform3D(Basis.IDENTITY, SITE + Vector3(0, 0, -3)))
	player.gear.gadgets = 0
	player.gear.resupply()
	check("a gadget that stands somewhere is not handed out again", player.gear.gadgets, 0, 0)
	player.gear.take_back(&"sensor")
	player.gear.take_back(&"sensor")
	check("never more gadgets than one can carry", player.gear.gadgets, 1, 1)

	await ready_up(&"frag", &"", &"", [&"low_profile"])
	yes("Low Profile: machines do not find them", not Gear.shows_to_machines(player))

	await ready_up()
	var took := _blast_beside()
	check("a frag 5.5 m off, no Padding: health lost", took, 40, 99.9)
	await ready_up(&"frag", &"", &"", [&"padding"])
	check("Padding: share of that", _blast_beside() / took, 0.64, 0.66)

	await ready_up(&"frag", &"", &"", [&"head_start"])
	check("Head Start: a 5 kill reward needs", Gear.streak_cost(player, 5), 4, 4)

	await ready_up(&"frag", &"", &"", [&"deep_cut"])
	check("Deep Cut: metres of wood, times normal", player.weapon.data.penetration / plain.penetration, 1.79, 1.81)
	await ready_up(&"frag", &"", &"", [&"long_breath"])
	player.give(0, Arsenal.data(&"l96a1"))
	check("Long Breath: scope sway, times normal", player.weapon.data.sway / Arsenal.data(&"l96a1").sway, 0.44, 0.46)
	await ready_up(&"frag", &"", &"", [&"steady_grip"])
	check("Steady Grip: hip spread, times normal", player.weapon.data.hip_spread / plain.hip_spread, 0.64, 0.66)
	yes("perk numbers leave the plain gun alone", Arsenal.data(&"m4a1").hip_spread == plain.hip_spread)

	await ready_up(&"frag", &"", &"", [&"quick_hands"])
	player.weapon.ammo = 5
	hold([&"reload"])
	await ticks(2)
	hold([])
	var frames := 0
	while player.weapon.state == Weapon.State.RELOADING and frames < 300:
		frames += 1
		await get_tree().physics_frame
	check("Quick Hands: seconds to reload", frames / 60.0, plain.reload_time * 0.42, plain.reload_time * 0.56)

	var kit := Kit.new()
	kit.primary_parts = [&"red_dot", &"silencer"]
	player.equip(kit)
	check("without Kitted Out: attachments on the gun", player.weapon.data.fitted.size(), 0, 1)
	kit.perks = [&"", &"kitted_out", &""]
	player.equip(kit)
	check("Kitted Out: attachments on the gun", player.weapon.data.fitted.size(), Attachments.fit(Arsenal.data(&"m4a1"), [&"red_dot", &"silencer"]).fitted.size(), 2)

	await ready_up(&"frag", &"", &"", [&"clear_head"])
	player.gear.effects.flash(1.0)
	player.gear.effects.stun(1.0)
	player.gear.effects.choke()
	check("Clear Head: seconds blind, times normal", player.gear.effects.blind_left / Afflictions.BLIND_SECONDS, 0.44, 0.46)
	check("Clear Head: pace when stunned and gassed", player.gear.effects.move_share(), 0.6, 0.75)

	await ready_up(&"frag", &"", &"", [&"long_legs"])
	hold([&"sprint"], Vector2(0, 1))
	var sprinted := 0
	while sprinted < 700 and (sprinted < 30 or player.sprinting):
		sprinted += 1
		await get_tree().physics_frame
	check("Long Legs: seconds of sprint (4 is normal)", sprinted / 60.0, 7.7, 8.3)

	var steps := [0]
	var count := func(_surface: StringName, _loud: float) -> void: steps[0] += 1
	player.footstep.connect(count)
	await ready_up()
	await _walk(2.0)
	check("plain boots: steps others hear", steps[0], 3, 9)
	steps[0] = 0
	await ready_up(&"frag", &"", &"", [&"soft_soles"])
	await _walk(2.0)
	check("Soft Soles: steps others hear", steps[0], 0, 0)
	player.footstep.disconnect(count)

	await _last_word()

	await ready_up(&"frag", &"", &"", [&"tinkerer"])
	var foe := dummy(Vector3(3, 0, 0))
	var theirs := Gadget.place(foe, &"charge", Transform3D(Basis.IDENTITY, SITE + Vector3(0, 0, -1.2)))
	await ticks(3)
	_look_at(theirs.global_position + Vector3.UP * 0.05)
	await ticks(3)
	yes("Tinkerer: may disarm an enemy's", player.usable != null and player.usable.words == "disarm")
	hold([&"interact"])
	await ticks(60)
	hold([])
	yes("Tinkerer: and it is gone", not is_instance_valid(theirs))


func _blast_beside() -> float:
	Blast.go_off(player.global_position + Vector3(5.5, 0.3, 0), Fighter.FRAG, null, player.get_world_3d())
	var lost := player.health.maximum - player.health.current
	player.health.reset()
	return lost


func _shot_from(foe: Bot, damage: float, zone: StringName = &"chest") -> void:
	var hit := HitInfo.new()
	hit.damage = damage
	hit.zone = zone
	hit.shooter = foe
	hit.weapon = Arsenal.data(&"m4a1")
	player.health.apply(hit)


func _last_word() -> void:
	await ready_up(&"frag", &"", &"", [&"last_word"])
	var foe := dummy(Vector3(0, 0, -6))
	await ticks(5)
	_shot_from(foe, 120.0)
	await ticks(60)
	yes("Last Word: down but not dead", player.gear.last_stand and not player.down)
	yes("Last Word: a pistol in hand", player.weapon.data.group == WeaponData.Group.PISTOL)
	check("Last Word: flat on the ground", player.level, 2.0, 2.0)
	var from := player.global_position
	hold([&"jump", &"sprint"], Vector2(0, 1))
	await ticks(60)
	check("Last Word: cannot get away", player.global_position.distance_to(from), 0.0, 0.1)
	hold([])
	var hit := HitInfo.new()
	hit.damage = 500.0
	hit.shooter = player
	hit.weapon = player.weapon.data
	foe.health.apply(hit)
	await ticks(5)
	yes("Last Word: a kill gets you up", not player.gear.last_stand and player.health.current >= 40.0)
	_shot_from(foe, 120.0)
	yes("Last Word: once a life", player.down)
	await ready_up(&"frag", &"", &"", [&"last_word"])
	foe = dummy(Vector3(0, 0, -6))
	await ticks(5)
	var killers := []
	var note := func(victim: Fighter, last: HitInfo) -> void:
		if victim == player:
			killers.append(last.shooter)
	Events.fighter_died.connect(note)
	_shot_from(foe, 120.0)
	await ticks(int(FighterGear.LAST_SECONDS * 60) + 10)
	Events.fighter_died.disconnect(note)
	yes("Last Word: bleeds out, credited to the shooter", player.down and killers == [foe])
	await ready_up(&"frag", &"", &"", [&"last_word"])
	_shot_from(dummy(Vector3(0, 0, -6)), 120.0, &"head")
	yes("Last Word: not from a head shot", player.down)


# ---------------------------------------------------------------- bots

func _part_bots() -> void:
	_clear()
	player.teleport(Transform3D(Basis.IDENTITY, SITE))
	var ground := ProvingGround.new()
	ground.position = AT_BOTS
	main.map.add_child(ground)
	await ticks(30)
	var world := BotWorld.of(self)
	await ticks(5)
	world.use_map(ground)
	await ticks(30)
	# A blind bot loses you; a smoke in the way hides you.
	await ready_up()
	var foe := dummy(Vector3.ZERO, 0.0, Teams.CORVANE, false)
	_open_lane(foe)
	await ticks(90)
	yes("bot: sees you across open ground", foe.brain.target != null and foe.brain.target.visible)
	foe.gear.effects.flash(1.0)
	await ticks(20)
	yes("bot: flashed, it loses you", foe.brain.target == null)
	await ticks(400)
	foe.gear.effects.clear()
	var cloud := GearCloud.make(main.map, AT_BOTS + Vector3(0, 0.1, -16.5), &"smoke", player)
	_open_lane(foe)
	foe.senses.clear()
	foe.brain.reset()
	await ticks(150)
	var sees := false
	for who in foe.senses.contacts:
		sees = sees or foe.senses.contacts[who].visible
	yes("bot: cannot see through smoke", not sees)
	cloud.queue_free()
	# A gadget in view is shot out.
	await ready_up()
	player.teleport(Transform3D(Basis.IDENTITY, SITE))
	foe = dummy(Vector3.ZERO, 0.0, Teams.CORVANE, false)
	foe.kit = Kit.from({"perks": ["", "", "tinkerer"]})
	foe.teleport(Transform3D(Basis(Vector3.UP, -PI * 0.5), AT_BOTS + Vector3(-9, 0.05, -18)))
	var theirs := Gadget.place(player, &"sensor", Transform3D(Basis.IDENTITY, AT_BOTS + Vector3(-1, 0, -18)))
	var waited := 0
	while is_instance_valid(theirs) and waited < 600:
		foe.wish = Vector3.ZERO
		waited += 1
		await get_tree().physics_frame
	yes("bot: shoots your gadget (%.1f s)" % (waited / 60.0), not is_instance_valid(theirs))
	# Bots using their things, by skill.
	for level: int in [BotSkill.Level.RECRUIT, BotSkill.Level.ELITE]:
		await ready_up()
		var used := await _skirmish(level)
		print("      %s: %d throws, %d gadgets placed in 60 s, 3 a side" % [BotSkill.NAMES[level], used.x, used.y])
		if level == BotSkill.Level.ELITE:
			check("bots (elite): throws in a fight", used.x, 3, 200)
			check("bots (elite): gadgets placed", used.y, 1, 60)
	ground.queue_free()


func _open_lane(foe: Bot) -> void:
	foe.teleport(Transform3D(Basis(Vector3.UP, PI * 0.5), AT_BOTS + Vector3(10, 0.05, -16.5)))
	player.teleport(Transform3D(Basis(Vector3.UP, -PI * 0.5), AT_BOTS + Vector3(-10, 0.05, -16.5)))
	player.health.reset()


## Three bots a side, each with a tactical and a gadget, coming back when they fall.
func _skirmish(level: int) -> Vector2i:
	_clear()
	player.teleport(Transform3D(Basis.IDENTITY, SITE))
	var used := Vector2i.ZERO
	var tacticals: Array[StringName] = [&"flash", &"smoke", &"stun"]
	var gadgets: Array[StringName] = [&"tripwire", &"charge", &"sensor"]
	for i in 6:
		var side := Teams.LANTERN if i < 3 else Teams.CORVANE
		var bot := Bot.create(side, "Skirmish%d" % i, level, [], i % 4, false)
		main.map.add_child(bot)
		var kit := Kit.new()
		kit.tactical = tacticals[i % 3]
		kit.gadget = gadgets[i % 3]
		bot.kit = kit
		bot.gear.refill()
		bot.teleport(Transform3D(Basis.IDENTITY, AT_BOTS + Vector3(-24.0 if i < 3 else 24.0, 0.05, (i % 3) * 8.0 - 8.0)))
		_made.append(bot)
	var seen := {}
	for tick in 60 * 60:
		await get_tree().physics_frame
		for thing in get_tree().get_nodes_in_group(&"projectiles") + get_tree().get_nodes_in_group(&"gadgets"):
			if not seen.has(thing.get_instance_id()):
				seen[thing.get_instance_id()] = true
				if thing is Thrown:
					used.x += 1
				elif thing is Gadget:
					used.y += 1
		for bot in _made:
			if bot.down and tick % 180 == 0:
				bot.revive(Transform3D(Basis.IDENTITY, AT_BOTS + Vector3(-24.0 if bot.team == Teams.LANTERN else 24.0, 0.05, 0.0)))
	return used


# ---------------------------------------------------------------- films

## Something to look at: crates at different distances.
func _dress_yard() -> void:
	for spot: Vector3 in [Vector3(-4, 0.6, -10), Vector3(5, 0.6, -13), Vector3(-7, 0.6, -20), Vector3(2, 0.6, -24)]:
		_block(spot, Vector3(1.6, 1.2, 1.6))
	_block(Vector3(0, 1.6, -30), Vector3(30, 3.2, 1))


func _part_film_throws() -> void:
	_dress_yard()
	for id: StringName in Gear.THROWN:
		var lethal: bool = id in Gear.LETHAL
		await ready_up(id if lethal else &"frag", &"" if lethal else id)
		var button: StringName = &"grenade" if lethal else &"tactical"
		player.pitch = -2.0
		await ticks(20)
		hold([button])
		await ticks(9)
		await snap("%s_1" % id)
		await ticks(22)
		await snap("%s_2" % id)
		hold([])
		await ticks(5)
		await snap("%s_3" % id)
		await ticks(5)
		await snap("%s_4" % id)
		await ticks(12)
		await snap("%s_5" % id)


func _part_film_effects() -> void:
	_dress_yard()
	# What the thrower sees: the thing going off by an enemy, and what it does to them.
	for id: StringName in [&"frag", &"sticky", &"axe", &"flash", &"stun", &"smoke", &"gas", &"decoy"]:
		var lethal: bool = id in Gear.LETHAL
		await ready_up(id if lethal else &"frag", &"" if lethal else id)
		var foe := dummy(Vector3(0.6, 0, -8 if id != &"smoke" else -16))
		player.pitch = -1.0 if id != &"smoke" else 3.0
		await ticks(10)
		var thing := await toss(&"grenade" if lethal else &"tactical", 24, player.pitch)
		if id == &"axe":
			await ticks(30)
		else:
			while is_instance_valid(thing) and thing.fuse > 0.02:
				if id == &"sticky" and thing._stuck_to:
					thing.fuse = minf(thing.fuse, 0.3)
				await get_tree().physics_frame
		if id == &"sticky":
			await snap("seen_sticky_0")
		await ticks(4)
		await snap("seen_%s_1" % id)
		await ticks(50)
		await snap("seen_%s_2" % id)
		if id in [&"smoke", &"gas", &"stun", &"flash"]:
			await ticks(120)
			await snap("seen_%s_3" % id)
		foe.queue_free()


func _part_film_felt() -> void:
	_dress_yard()
	# What the victim sees.
	for id: StringName in [&"flash", &"stun", &"gas", &"smoke"]:
		await ready_up()
		var foe := dummy(Vector3(1.0, 0, -7))
		player.pitch = -3.0
		await ticks(20)
		await snap("felt_%s_0" % id)
		match id:
			&"flash": player.gear.effects.flash(1.0)
			&"stun": player.gear.effects.stun(1.0)
			_: GearCloud.make(main.map, player.global_position + Vector3(0, 0.1, -2.0 if id == &"smoke" else 0.0), id, foe)
		var moments := [8, 120, 190, 240] if id == &"flash" else [45, 110, 200]
		var passed_ticks := 0
		for i in moments.size():
			await ticks(moments[i] - passed_ticks)
			passed_ticks = moments[i]
			await snap("felt_%s_%d" % [id, i + 1])
			if id == &"flash" and i == 0:
				player.yaw += 24.0
		foe.queue_free()
	# Others, seen reeling and blind.
	await ready_up()
	var blind := dummy(Vector3(-0.9, 0, -3.2), 165.0)
	var reeling := dummy(Vector3(0.9, 0, -3.2), 195.0)
	player.pitch = -10.0
	await ticks(20)
	await snap("others_0")
	blind.gear.effects.flash(1.0)
	reeling.gear.effects.stun(1.0)
	await ticks(40)
	await snap("others_1")
	await ticks(50)
	await snap("others_2")
	# Last Word.
	await ready_up(&"frag", &"", &"", [&"last_word"])
	var foe := dummy(Vector3(0.5, 0, -7))
	_shot_from(foe, 120.0)
	await ticks(20)
	await snap("laststand_1")
	await ticks(70)
	await snap("laststand_2")
	await ready_up()
	var downed := dummy(Vector3(0, 0, -3.5), 110.0)
	downed.kit = Kit.from({"perks": ["", "", "last_word"]})
	var hit := HitInfo.new()
	hit.damage = 120.0
	hit.shooter = player
	hit.weapon = player.weapon.data
	downed.health.apply(hit)
	player.pitch = -18.0
	await ticks(60)
	await snap("laststand_3")


func _part_film_gadgets() -> void:
	_dress_yard()
	for kind: StringName in Gear.GADGETS:
		await ready_up(&"frag", &"", kind)
		player.pitch = -38.0
		await ticks(10)
		hold([&"gadget"])
		await ticks(34)
		await snap("%s_1preview" % kind)
		hold([])
		await ticks(12)
		await snap("%s_2putting" % kind)
		await ticks(90)
		await snap("%s_3placed" % kind)
		var out := out_now(kind)
		if not out.is_empty():
			# Close up, from the front and a little above.
			var at := out[0].global_position
			await place_at(at * Vector3(1, 0, 1) + Vector3(0.5, 0.05, -0.75), 146.0)
			_look_at(at + Vector3.UP * 0.1)
			await ticks(10)
			await snap("%s_4close" % kind)
	# The detonator.
	await ready_up(&"frag", &"", &"charge")
	await put()
	await place_at(SITE + Vector3(0, 0.05, 16))
	hold([&"gadget"])
	await ticks(4)
	hold([])
	await ticks(5)
	hold([&"gadget"])
	await ticks(4)
	hold([])
	await ticks(9)
	await snap("clacker_1")
	await ticks(14)
	await snap("clacker_2")
	# A tinkerer's view of an enemy's mine, and the pouch of the fallen.
	await ready_up(&"frag", &"", &"", [&"tinkerer"])
	var foe := dummy(Vector3(9, 0, 0))
	Gadget.place(foe, &"tripwire", Transform3D(Basis(Vector3.UP, PI), SITE + Vector3(-0.6, 0, -3.5)))
	player.pitch = -24.0
	await ticks(90)
	await snap("tinkerer_1")
	await ticks(1)


# ---------------------------------------------------------------- cost

## Frame times with vsync off, at the window's size. Needs a window.
func _part_perf() -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	_dress_yard()
	await ready_up()
	await _frame_cost("empty yard")
	var cloud := GearCloud.make(main.map, SITE + Vector3(0, 0.1, -9), &"smoke", player)
	await ticks(120)
	await _frame_cost("smoke 9 m ahead")
	cloud.queue_free()
	cloud = GearCloud.make(main.map, SITE + Vector3(0, 0.1, 0), &"smoke", player)
	await ticks(120)
	await _frame_cost("standing in smoke")
	cloud.queue_free()
	player.gear.effects.stun(1.0)
	await ticks(30)
	await _frame_cost("stunned (screen blur)")
	await ready_up()
	var bots: Array[Bot] = []
	for i in 11:
		bots.append(dummy(Vector3(i - 5.0, 0, -15)))
	await ticks(10)
	var began := Time.get_ticks_usec()
	for i in 600:
		for bot in bots:
			bot.gear.tick(1.0 / 60.0)
			bot.gear.tick_throwing(1.0 / 60.0)
			bot.gear.tick_gadget(1.0 / 60.0)
	print("gear for 11 fighters: %.3f ms a tick" % ((Time.get_ticks_usec() - began) / 600000.0))


func _frame_cost(label: String) -> void:
	var last := Time.get_ticks_usec()
	var times := PackedFloat32Array()
	for i in 90:
		await get_tree().process_frame
		var now := Time.get_ticks_usec()
		times.append((now - last) / 1000.0)
		last = now
	times.sort()
	print("%-28s median %.1f ms a frame, %d draws" % [label, times[45], RenderingServer.get_rendering_info(RenderingServer.RENDERING_INFO_TOTAL_DRAW_CALLS_IN_FRAME)])
