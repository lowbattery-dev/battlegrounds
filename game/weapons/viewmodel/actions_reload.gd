extends RefCounted
## Every way of loading a gun, built from the model's points and stretched to its times.
## whole() makes a magazine-style reload; phase() makes one step of a round-at-a-time one.

const Hands := preload("res://weapons/viewmodel/hands.gd")
const Action := preload("res://weapons/viewmodel/action.gd")
const Rest := preload("res://weapons/viewmodel/rest.gd")
const Chamber := preload("res://weapons/viewmodel/actions_chamber.gd")

const E := Action.Ease
const L := Action.LEFT
const R := Action.RIGHT
const S := Hands.Shape


## A reload that runs on one timeline. A model made for single rounds is treated as a magazine gun.
static func whole(rest: Rest, data: WeaponData, from_empty: bool) -> Action:
	var seconds := data.reload_empty_time if from_empty else data.reload_time
	match rest.model.feed:
		GunModel.Feed.GRIP: return _grip(rest, data, from_empty, seconds)
		GunModel.Feed.BREAK: return _break(rest, data, seconds)
		GunModel.Feed.BELT: return _belt(rest, data, seconds)
		GunModel.Feed.MUZZLE: return _muzzle(rest, data, seconds)
		GunModel.Feed.SWAP: return _swap(rest, data, seconds)
		GunModel.Feed.STRING: return _string(rest, data, seconds)
		GunModel.Feed.BLADE: return _blade(rest, data, seconds)
	return _box(rest, data, from_empty, seconds)


## One step of loading single rounds. A model made for magazines is treated as tube fed.
static func phase(rest: Rest, data: WeaponData, step: Weapon.Phase, from_empty: bool, seconds: float) -> Action:
	var revolver := rest.model.feed == GunModel.Feed.CYLINDER
	var a: Action
	match step:
		Weapon.Phase.FIRST:
			a = _cylinder_first(rest) if revolver else _shell_first(rest)
		Weapon.Phase.NEXT:
			a = _cylinder_next(rest) if revolver else _shell_next(rest, Action.new(), 0.0)
		_:
			a = _cylinder_finish(rest) if revolver else _shell_finish(rest, from_empty)
	a.stretch([seconds], [a.length])
	return a


static func _still(a: Action, time: float) -> void:
	a.gun(time, Vector3.ZERO, Vector3.ZERO)


# ---------------------------------------------------------------- a magazine

## Out it rocks or slides, away to the pouch, back with a fresh one, seated with a slap.
static func _box(rest: Rest, data: WeaponData, from_empty: bool, seconds: float) -> Action:
	var model := rest.model
	var a := Action.new()
	var way := model.load_way.normalized()
	var down := way.y < -0.9
	var on_top := way.y > 0.5
	var swing := Quaternion.IDENTITY if down or on_top else Quaternion(Vector3.DOWN, way)
	var shape: int = S.OVERHAND if on_top else S.MAG
	var m := Hands.wrist(shape, model.load_point)
	var pivot := rest.place(&"magazine", model.load_point + Vector3(0.0, 0.07, -0.035))
	var rock := Basis(Vector3.RIGHT, deg_to_rad(model.load_rock))
	var tip := Vector3(model.load_rock, 0.0, 0.0)
	# Close to the gun the path follows the way out; far off it is always down to the pouch.
	var near := func(offset: Vector3) -> Vector3:
		if on_top:
			return m + Vector3(offset.x, -offset.y, offset.z)
		return m + swing * offset
	var rocked := func(offset: Vector3, share: float) -> Vector3:
		var at: Vector3 = near.call(offset)
		return pivot + Basis.IDENTITY.slerp(rock, share) * (at - pivot)

	var chambers := from_empty and model.chamber != GunModel.Chamber.NONE
	var late := 0.11 if from_empty else 0.0
	var seat := 1.53 + late

	rest.home(a, L, 0.0)
	rest.home(a, L, 0.1, Vector3(-0.035, -0.025, 0.015), E.IN)
	a.hand(L, 0.28, near.call(Vector3(-0.04, -0.012, 0.012)), shape, Vector3(-8, 0, 10))
	a.hand(L, 0.38, m, shape, Vector3.ZERO, E.OUT)
	a.hand(L, 0.45, near.call(Vector3(0.0, 0.006, 0.0)), shape, Vector3(-4, 0, -3))
	a.hand(L, 0.53, rocked.call(Vector3(-0.002, -0.038, -0.006), 1.0), shape, Vector3(8, 0, 4) + tip, E.IN)
	a.hand(L, 0.66 + late * 0.2, rocked.call(Vector3(-0.035, -0.13, 0.015), 1.0), shape, Vector3(22, 0, 18) + tip)
	a.hand(L, 0.85 + late * 0.45, m + Vector3(-0.13, -0.26, 0.05), shape, Vector3(38, 0, 34))
	a.hand(L, 1.05 + late * 0.9, m + Vector3(-0.11, -0.22, 0.02), shape, Vector3(28, 0, 24))
	a.hand(L, 1.3 + late * 1.27, rocked.call(Vector3(-0.018, -0.08, -0.016), 0.7), shape, Vector3(-9, 0, -7) + tip * 0.7, E.OUT)
	a.hand(L, 1.41 + late * 1.36, rocked.call(Vector3(-0.002, -0.034, -0.006), 1.0), shape, Vector3(-6, 0, -2) + tip)
	a.hand(L, seat + late * 0.36, m + (near.call(Vector3(0.0, 0.005, 0.001)) - m), shape, Vector3.ZERO, E.IN)
	a.hand(L, 1.64 + late * 1.27, near.call(Vector3(0.0, -0.002, 0.0)), shape)
	var carried_to := 1.66 + late * 1.27
	a.carry(&"magazine", 0.42, carried_to, L, Action.anchor_at(m))

	# A bullpup or a side magazine wants the gun held differently.
	var behind := clampf((model.load_point.z + 0.02) * 6.0, 0.0, 1.0)
	var lift := Vector3(-0.075, 0.095, -0.13) * behind
	var swung := Vector3(-9.0, -10.0, -12.0) * behind
	var cant := Vector3.ONE
	if on_top:
		cant = Vector3(0.4, 0.8, 0.35)
		lift += Vector3(0.0, -0.075, -0.05)
	elif not down:
		cant = Vector3(0.6, 1.0, 0.55)
	var pose := func(time: float, move: Vector3, turn: Vector3, ease_in: int) -> void:
		a.gun(time, move + lift, turn * cant + swung, ease_in)
	_still(a, 0.0)
	pose.call(0.3, Vector3(-0.058, 0.062, 0.010), Vector3(13, 9, -30), E.OVER)
	pose.call(0.46, Vector3(-0.058, 0.060, 0.010), Vector3(11, 10, -33), E.SMOOTH)
	pose.call(0.59, Vector3(-0.054, 0.048, 0.012), Vector3(7, 9, -24), E.OUT)
	pose.call(0.97 + late * 0.5, Vector3(-0.058, 0.064, 0.010), Vector3(15, 7, -32), E.SMOOTH)
	pose.call(1.42 + late * 1.27, Vector3(-0.058, 0.060, 0.010), Vector3(12, 9, -29), E.SMOOTH)
	pose.call(1.55 + late * 1.36, Vector3(-0.056, 0.075, 0.006), Vector3(18, 8, -34), E.OUT)
	pose.call(1.72 + late * 1.27, Vector3(-0.058, 0.062, 0.010), Vector3(13, 8, -28), E.SMOOTH)

	a.sound(0.02, &"reload_foley")
	a.sound(0.44, &"reload_mag_out", &"reload_mag_out")
	a.sound(1.0 + late, &"reload_foley")
	a.sound(1.5 + late * 1.36, &"reload_mag_in", &"reload_mag_in")

	var end := 2.4
	if chambers:
		var start := 1.78
		Chamber.add(a, rest, start)
		var done := start + Chamber.length(model.chamber) + 0.2
		if Chamber.uses_right(model):
			# The loading hand goes back to its place while the right one works.
			rest.home(a, L, start + 0.3)
		else:
			rest.home(a, L, done, Vector3(-0.012, -0.01, -0.012))
		rest.home(a, L, done + 0.16, Vector3.ZERO, E.OUT)
		end = done + 0.24
		a.gun(done + 0.07, Vector3(0.006, -0.008, 0.0), Vector3(-2.5, -1.5, 5))
		a.sound(done - 0.16, &"reload_foley")
	else:
		a.hand(L, 1.76 + late, near.call(Vector3(-0.022, -0.055, 0.004)), shape, Vector3(10, 0, 12), E.OUT)
		a.hand(L, 1.85 + late, near.call(Vector3(-0.001, -0.004, 0.0)), shape, Vector3.ZERO, E.IN)
		a.hand(L, 1.93 + late, near.call(Vector3(-0.03, -0.03, 0.0)), shape, Vector3(6, 0, 10), E.OUT)
		rest.home(a, L, 2.17, Vector3(-0.012, -0.01, -0.012))
		rest.home(a, L, 2.32, Vector3.ZERO, E.OUT)
		pose.call(1.86 + late, Vector3(-0.057, 0.070, 0.008), Vector3(16, 7, -30), E.OUT)
		a.gun(2.18, Vector3(0.006, -0.008, 0.0), Vector3(-2.5, -1.5, 5))
		a.sound(2.02, &"reload_foley")
	a.length = end
	_still(a, end)
	a.stretch([data.reload_commit, seconds], [minf(seat + 0.04, end - 0.3), end])
	return a


# ---------------------------------------------------------------- up through the grip

## The old magazine drops free, a new one is slapped up into the grip.
static func _grip(rest: Rest, data: WeaponData, from_empty: bool, seconds: float) -> Action:
	var model := rest.model
	var a := Action.new()
	var way := model.load_way.normalized()
	var p := Hands.wrist(S.BELOW, model.load_point)

	rest.home(a, L, 0.0)
	a.hand(L, 0.2, p + Vector3(-0.06, -0.075, 0.035), S.BELOW, Vector3(10, 0, 24))
	a.hand(L, 0.44, p + Vector3(-0.12, -0.21, 0.08), S.BELOW, Vector3(30, 0, 40))
	a.hand(L, 0.6, p + Vector3(-0.1, -0.18, 0.05), S.BELOW, Vector3(20, 0, 26))
	a.hand(L, 0.87, p + way * 0.085 + Vector3(-0.012, 0.0, 0.0), S.BELOW, Vector3(-7, 0, 4), E.OUT)
	a.hand(L, 0.99, p + way * 0.045, S.BELOW, Vector3(-4, 0, 0))
	a.hand(L, 1.08, p, S.BELOW, Vector3.ZERO, E.IN)
	a.hand(L, 1.14, p + way * 0.004, S.BELOW)

	# Dropped by the right thumb, before the other hand arrives.
	a.part_move(&"magazine", 0.14, Vector3.ZERO)
	a.part_move(&"magazine", 0.22, way * 0.022, E.IN)
	a.part_move(&"magazine", 0.46, way * 0.32 + Vector3(0.0, -0.03, 0.02), E.IN)
	a.show_part(&"magazine", 0.0, true)
	a.show_part(&"magazine", 0.46, false)
	a.show_part(&"magazine", 0.54, true)
	a.part_move(&"magazine", 0.54, Vector3.ZERO)
	a.carry(&"magazine", 0.54, 1.12, L, Action.anchor_at(p))

	_still(a, 0.0)
	a.gun(0.2, Vector3(-0.062, 0.078, -0.015), Vector3(22, 12, -28), E.OVER)
	a.gun(0.55, Vector3(-0.062, 0.07, -0.015), Vector3(18, 13, -25))
	a.gun(0.98, Vector3(-0.062, 0.08, -0.015), Vector3(23, 12, -28))
	a.gun(1.09, Vector3(-0.062, 0.096, -0.02), Vector3(32, 11, -31), E.OUT)
	a.gun(1.22, Vector3(-0.058, 0.078, -0.015), Vector3(21, 11, -26))
	a.sound(0.02, &"reload_foley")
	a.sound(0.16, &"reload_mag_out", &"reload_mag_out")
	a.sound(0.66, &"reload_foley")
	a.sound(1.06, &"reload_mag_in", &"reload_mag_in")

	var end := 1.55
	if from_empty and model.chamber != GunModel.Chamber.NONE:
		# The slide or bolt stays back until the hand has dealt with it.
		var start := 1.14
		Chamber.add(a, rest, start)
		var done := start + Chamber.length(model.chamber) + 0.22
		rest.home(a, L, done, Vector3.ZERO, E.SMOOTH)
		a.gun(done - 0.05, Vector3(0.004, -0.006, 0.0), Vector3(-2.5, -1.0, 4))
		end = done + 0.1
	else:
		a.hand(L, 1.24, p + Vector3(-0.045, -0.035, 0.01), S.BELOW, Vector3(4, 0, 14), E.OUT)
		rest.home(a, L, 1.47, Vector3.ZERO, E.OUT)
		a.gun(1.42, Vector3(0.004, -0.007, 0.0), Vector3(-2.5, -1.0, 4))
	a.length = end
	_still(a, end)
	a.stretch([data.reload_commit, seconds], [1.11, end])
	return a


# ---------------------------------------------------------------- one shell at a time

const SHELL_MOVE := Vector3(-0.035, 0.055, 0.01)
const SHELL_TURN := Vector3(12.0, 10.0, -38.0)
const TOP_MOVE := Vector3(-0.055, 0.035, -0.02)
const TOP_TURN := Vector3(5.0, 9.0, 17.0)


## A port on top of the action (a bolt-action rifle): the gun rolls the other way and the bolt stays open.
static func _top_port(model: GunModel) -> bool:
	return model.load_way.normalized().y > 0.7


static func _shell_move(model: GunModel) -> Vector3:
	return TOP_MOVE if _top_port(model) else SHELL_MOVE


static func _shell_turn(model: GunModel) -> Vector3:
	return TOP_TURN if _top_port(model) else SHELL_TURN


## The right hand lifts and draws the bolt before the first round, or runs it home after the last.
static func _work_bolt(a: Action, rest: Rest, open: bool) -> void:
	var model := rest.model
	var pivot := rest.place(&"bolt", Vector3(0.0, model.muzzle.y, model.handle.z))
	var lifted := pivot + Basis(Vector3.BACK, deg_to_rad(model.bolt_lift)) * (model.handle - pivot)
	var down := Hands.wrist(S.PINCH, model.handle, true)
	var up := Hands.wrist(S.PINCH, lifted, true)
	var back := up + model.handle_pull
	var raised := Vector3(0.0, 0.0, model.bolt_lift)
	rest.home(a, R, 0.0)
	if open:
		a.hand(R, 0.1, down + Vector3(0.045, -0.02, 0.03), S.PINCH, Vector3(0, 6, -10))
		a.hand(R, 0.2, down, S.PINCH, Vector3.ZERO, E.OUT)
		a.hand(R, 0.31, up, S.PINCH, Vector3(0, 0, 8))
		a.hand(R, 0.47, back, S.PINCH, Vector3(-6, 0, 10), E.OUT)
		a.hand(R, 0.53, back, S.PINCH, Vector3(-6, 0, 10))
		rest.home(a, R, 0.8, Vector3.ZERO, E.OUT)
		a.part_turn(&"bolt", 0.2, Vector3.ZERO)
		a.part_turn(&"bolt", 0.31, raised)
		a.part_move(&"bolt", 0.33, Vector3.ZERO)
		a.part_move(&"bolt", 0.47, model.handle_pull, E.OUT)
		a.sound(0.25, &"bolt_back", &"reload_bolt")
	else:
		a.hand(R, 0.1, back + Vector3(0.045, -0.02, 0.03), S.PINCH, Vector3(-6, 6, 0))
		a.hand(R, 0.2, back, S.PINCH, Vector3(-6, 0, 10), E.OUT)
		a.hand(R, 0.36, up, S.PINCH, Vector3(0, 0, 8), E.IN)
		a.hand(R, 0.5, down, S.PINCH, Vector3.ZERO, E.IN)
		rest.home(a, R, 0.76, Vector3.ZERO, E.OUT)
		_hold_open(a, rest, 0.0)
		a.part_move(&"bolt", 0.22, model.handle_pull)
		a.part_move(&"bolt", 0.36, Vector3.ZERO, E.IN)
		a.part_turn(&"bolt", 0.37, raised)
		a.part_turn(&"bolt", 0.5, Vector3.ZERO, E.IN)
		a.sound(0.34, &"bolt_home", &"reload_mag_in")


static func _hold_open(a: Action, rest: Rest, time: float) -> void:
	a.part_turn(&"bolt", time, Vector3(0.0, 0.0, rest.model.bolt_lift))
	a.part_move(&"bolt", time, rest.model.handle_pull)


static func _shell_loop(rest: Rest) -> Vector3:
	var model := rest.model
	return Hands.wrist(S.PINCH, model.load_point + model.load_way.normalized() * 0.07 + Vector3(-0.025, 0.0, 0.035))


static func _shell_first(rest: Rest) -> Action:
	var a := Action.new()
	var loop := _shell_loop(rest)
	_still(a, 0.0)
	a.gun(0.36, _shell_move(rest.model), _shell_turn(rest.model), E.OVER)
	rest.home(a, L, 0.0)
	rest.home(a, L, 0.08, Vector3(-0.02, -0.02, 0.01), E.IN)
	a.hand(L, 0.42, loop, S.PINCH, Vector3(0, 0, 10))
	a.sound(0.03, &"reload_foley")
	var start := 0.5
	if _top_port(rest.model):
		_work_bolt(a, rest, true)
		start = 0.62
	_shell_next(rest, a, start)
	return a


## Fetch a shell, bring it under the port and thumb it in. Starts and ends on the same pose.
static func _shell_next(rest: Rest, a: Action, t: float) -> Action:
	var model := rest.model
	var way := model.load_way.normalized()
	var port := model.load_point
	var loop := _shell_loop(rest)
	var tilt := Vector3(0, 0, 10)
	var move := _shell_move(model)
	var turn := _shell_turn(model)
	if _top_port(model):
		_hold_open(a, rest, t)
		_hold_open(a, rest, t + 1.0)
	a.hand(L, t, loop, S.PINCH, tilt)
	if _top_port(model):
		_press_from_top(a, port, t)
	else:
		_thumb_from_below(a, port, way, t)
	a.hand(L, t + 1.0, loop, S.PINCH, tilt)
	a.show_part(&"round", t, false)
	a.show_part(&"round", t + 0.27, true)
	a.show_part(&"round", t + 0.86, false)
	a.carry(&"round", t + 0.27, t + 0.7, L, Transform3D(Basis.IDENTITY, -Hands.WRISTS[S.PINCH]))
	a.carry(&"round", t + 0.7, t + 0.87, L, Transform3D(Basis.IDENTITY, -Hands.WRISTS[S.PUSH]))
	a.gun(t, move, turn)
	a.gun(t + 0.7, move + Vector3(0.0, -0.004, 0.0), turn)
	a.gun(t + 0.84, move + Vector3(0.0, 0.01, -0.008), turn + Vector3(4, 0, -2), E.OUT)
	a.gun(t + 1.0, move, turn)
	a.sound(t + 0.8, &"shell_in", &"reload_mag_in")
	a.length = t + 1.0
	return a


static func _thumb_from_below(a: Action, port: Vector3, way: Vector3, t: float) -> void:
	a.hand(L, t + 0.25, Hands.wrist(S.PINCH, port + Vector3(-0.11, -0.18, 0.09)), S.PINCH, Vector3(24, 0, 30))
	a.hand(L, t + 0.57, Hands.wrist(S.PINCH, port + way * 0.045 + Vector3(0.0, 0.0, 0.026)), S.PINCH, Vector3(-6, 0, 0))
	a.hand(L, t + 0.7, Hands.wrist(S.PINCH, port + way * 0.014 + Vector3(0.0, 0.0, 0.008)), S.PINCH)
	a.hand(L, t + 0.83, Hands.wrist(S.PUSH, port + Vector3(0.0, 0.008, -0.022)), S.PUSH, Vector3(-8, 0, 0), E.IN)
	a.hand(L, t + 0.88, Hands.wrist(S.PUSH, port + Vector3(0.0, 0.006, -0.024)), S.PUSH, Vector3(-8, 0, 0))


## Lay a round over the open action and press it down into the magazine with the thumb.
static func _press_from_top(a: Action, port: Vector3, t: float) -> void:
	a.hand(L, t + 0.25, Hands.wrist(S.PINCH, port + Vector3(-0.13, -0.11, 0.08)), S.PINCH, Vector3(14, 0, 24))
	a.hand(L, t + 0.54, Hands.wrist(S.PINCH, port + Vector3(-0.012, 0.055, 0.012)), S.PINCH, Vector3(0, 0, -8))
	a.hand(L, t + 0.7, Hands.wrist(S.PINCH, port + Vector3(0.0, 0.01, 0.004)), S.PINCH, Vector3(0, 0, -4))
	a.hand(L, t + 0.82, Hands.wrist(S.PUSH, port + Vector3(-0.002, 0.012, -0.012)), S.PUSH, Vector3(-4, 0, -6))
	a.hand(L, t + 0.89, Hands.wrist(S.PUSH, port + Vector3(0.0, -0.012, -0.012)), S.PUSH, Vector3(-4, 0, -6), E.IN)


static func _shell_finish(rest: Rest, from_empty: bool) -> Action:
	var model := rest.model
	var a := Action.new()
	a.gun(0.0, _shell_move(model), _shell_turn(model))
	a.hand(L, 0.0, _shell_loop(rest), S.PINCH, Vector3(0, 0, 10))
	a.show_part(&"round", 0.0, false)
	if _top_port(model):
		_work_bolt(a, rest, false)
		rest.home(a, L, 0.55)
		a.gun(0.2, TOP_MOVE + Vector3(0.015, -0.01, 0.0), Vector3(3.0, 0.0, 12.0))
		a.gun(0.5, Vector3(-0.03, 0.012, -0.006), Vector3(1.0, -2.0, 10.0))
		a.length = 0.9
	elif from_empty and model.chamber != GunModel.Chamber.NONE:
		var start := 0.24
		if model.chamber == GunModel.Chamber.PUMP or Chamber.uses_right(model):
			rest.home(a, L, start)
		a.gun(start, Vector3(-0.01, 0.015, 0.005), Vector3(3, 3, -10))
		Chamber.add(a, rest, start)
		var done := start + Chamber.length(model.chamber) + 0.14
		rest.home(a, L, done)
		a.length = done + 0.1
	else:
		rest.home(a, L, 0.62, Vector3(-0.008, -0.01, -0.006))
		rest.home(a, L, 0.8, Vector3.ZERO, E.OUT)
		a.gun(0.6, Vector3(-0.004, 0.006, 0.0), Vector3(0, 0, -4))
		a.gun(0.82, Vector3(0.004, -0.006, 0.0), Vector3(-2, -1, 4))
		a.length = 1.0
		a.sound(0.5, &"reload_foley")
	_still(a, a.length)
	return a


# ---------------------------------------------------------------- break open

static func _break(rest: Rest, data: WeaponData, seconds: float) -> Action:
	var model := rest.model
	var a := Action.new()
	var breech := model.load_point
	var hinge := rest.place(&"barrels", breech + Vector3(0.0, -0.035, -0.03))
	var open := Vector3(-38.0, 0.0, 0.0)
	var turned := Action.basis_of(open)
	var swung := func(at: Vector3) -> Vector3:
		return hinge + turned * (at - hinge)
	var guard: Vector3 = rest.wrist[L]
	var dropped: Vector3 = swung.call(guard)
	var back := turned * Vector3.BACK
	var mouth: Vector3 = swung.call(breech)

	rest.home(a, L, 0.0)
	rest.home(a, L, 0.26)
	a.hand(L, 0.56, dropped, rest.shape[L], Vector3(open.x * 0.6, 0.0, 0.0), E.OVER)
	a.hand(L, 0.72, dropped, rest.shape[L], Vector3(open.x * 0.6, 0.0, 0.0))
	a.part_turn(&"barrels", 0.26, Vector3.ZERO)
	a.part_turn(&"barrels", 0.56, open, E.OVER)
	a.part_turn(&"barrels", 2.34, open)
	a.part_turn(&"barrels", 2.54, Vector3.ZERO, E.IN)
	a.part_turn(&"handle", 0.1, Vector3.ZERO)
	a.part_turn(&"handle", 0.22, Vector3(0.0, -28.0, 0.0), E.OUT)
	a.part_turn(&"handle", 2.56, Vector3(0.0, -28.0, 0.0))
	a.part_turn(&"handle", 2.68, Vector3.ZERO, E.IN)
	for side: float in [-1.0, 1.0]:
		a.casing(0.55, mouth + turned * model.barrel_gap * side * 0.5, back * 1.5 + Vector3(side * 0.35, 0.7, 0.0), model.brass)

	a.hand(L, 1.02, Hands.wrist(S.PINCH, breech + Vector3(-0.13, -0.2, 0.11)), S.PINCH, Vector3(20, 0, 30))
	a.hand(L, 1.5, Hands.wrist(S.PINCH, mouth + back * 0.11 + Vector3(-0.01, 0.0, 0.0)), S.PINCH, Vector3(open.x * 0.5, 0.0, 0.0), E.OUT)
	a.hand(L, 1.76, Hands.wrist(S.PINCH, mouth + back * 0.052), S.PINCH, Vector3(open.x * 0.5, 0.0, 0.0))
	a.hand(L, 1.94, Hands.wrist(S.PUSH, mouth + back * 0.012), S.PUSH, Vector3(open.x * 0.5, 0.0, 0.0), E.IN)
	a.hand(L, 2.02, Hands.wrist(S.PUSH, mouth + back * 0.012), S.PUSH, Vector3(open.x * 0.5, 0.0, 0.0))
	a.hand(L, 2.3, dropped, rest.shape[L], Vector3(open.x * 0.6, 0.0, 0.0))
	rest.home(a, L, 2.54, Vector3.ZERO, E.IN)
	rest.home(a, L, 2.66, Vector3(0.0, 0.01, 0.0))
	rest.home(a, L, 2.82)
	var shells: Array[StringName] = [&"round", &"round2"]
	for i in 2:
		var across := turned * model.barrel_gap * (i - 0.5)
		a.show_part(shells[i], 0.0, false)
		a.show_part(shells[i], 1.04, true)
		a.show_part(shells[i], 1.99, false)
		a.carry(shells[i], 1.04, 1.8, L, Transform3D(turned, across - Hands.WRISTS[S.PINCH]))
		a.carry(shells[i], 1.8, 2.0, L, Transform3D(turned, across - Hands.WRISTS[S.PUSH]))

	_still(a, 0.0)
	a.gun(0.3, Vector3(-0.03, 0.03, 0.01), Vector3(8, 8, -14))
	a.gun(0.58, Vector3(-0.045, 0.06, 0.02), Vector3(14, 12, -22), E.OVER)
	a.gun(1.7, Vector3(-0.045, 0.058, 0.02), Vector3(12, 13, -24))
	a.gun(2.0, Vector3(-0.045, 0.052, 0.012), Vector3(11, 13, -25), E.OUT)
	a.gun(2.36, Vector3(-0.04, 0.045, 0.02), Vector3(4, 10, -18))
	a.gun(2.58, Vector3(-0.025, 0.065, 0.0), Vector3(16, 6, -10), E.OUT)
	a.gun(2.9, Vector3(0.005, -0.008, 0.0), Vector3(-2.5, -1.5, 5))
	a.length = 3.2
	_still(a, 3.2)
	a.sound(0.14, &"reload_bolt", &"reload_bolt")
	a.sound(0.5, &"reload_mag_out", &"reload_mag_out")
	a.sound(1.96, &"shell_in", &"reload_mag_in")
	a.sound(2.52, &"break_shut", &"reload_bolt")
	a.stretch([data.reload_commit, seconds], [2.6, 3.2])
	return a


# ---------------------------------------------------------------- belt

## Handle back, cover up, old box away, new box on, belt laid in, cover slapped down.
static func _belt(rest: Rest, data: WeaponData, seconds: float) -> Action:
	var model := rest.model
	var a := Action.new()
	var hinge := rest.place(&"cover", Vector3(0.0, model.sight_height - 0.035, -0.11))
	var tray := rest.place(&"tray", Vector3(0.0, hinge.y - 0.02, hinge.z + 0.055))
	var latch := hinge + Vector3(0.0, 0.012, 0.11)
	var open := Vector3(-72.0, 0.0, 0.0)
	var raised := hinge + Action.basis_of(open) * (latch - hinge)
	var box := Hands.wrist(S.MAG, model.load_point)
	var way := model.load_way.normalized()
	var belt_end := tray + Vector3(-0.022, 0.0, 0.0)
	var trail := Vector3(-0.055, -0.06, 0.005)

	rest.home(a, L, 0.0)
	rest.home(a, L, 0.15)
	_still(a, 0.0)
	var handled := model.chamber != GunModel.Chamber.NONE
	if handled:
		Chamber.add(a, rest, 0.2)
	a.hand(L, 1.45, Hands.wrist(S.PUSH, latch) + Vector3(-0.02, -0.02, 0.01), S.PUSH, Vector3(0, 0, -20))
	a.hand(L, 1.8, Hands.wrist(S.PUSH, latch), S.PUSH, Vector3.ZERO, E.OUT)
	a.hand(L, 2.35, Hands.wrist(S.PUSH, raised), S.PUSH, Vector3(-30, 0, 0), E.OUT)
	a.part_turn(&"cover", 1.84, Vector3.ZERO)
	a.part_turn(&"cover", 2.4, open, E.OVER)
	a.part_turn(&"cover", 7.38, open)
	a.part_turn(&"cover", 7.62, Vector3.ZERO, E.IN)
	a.sound(1.86, &"cover_open", &"reload_bolt")

	a.hand(L, 2.95, box, S.MAG, Vector3.ZERO, E.OUT)
	a.hand(L, 3.15, box + Vector3(0.0, 0.006, 0.0), S.MAG)
	a.hand(L, 3.45, box + way * 0.07, S.MAG, Vector3(8, 0, 6), E.IN)
	a.hand(L, 3.95, box + Vector3(-0.15, -0.32, 0.08), S.MAG, Vector3(38, 0, 36))
	a.hand(L, 4.35, box + Vector3(-0.16, -0.3, 0.05), S.MAG, Vector3(30, 0, 24))
	a.hand(L, 5.05, box + way * 0.09 + Vector3(-0.02, 0.0, 0.0), S.MAG, Vector3(-8, 0, -6), E.OUT)
	a.hand(L, 5.4, box, S.MAG, Vector3.ZERO, E.IN)
	a.hand(L, 5.55, box + Vector3(0.0, -0.006, 0.0), S.MAG)
	a.carry(&"magazine", 3.1, 5.42, L, Action.anchor_at(box))
	a.show_part(&"magazine", 0.0, true)
	a.show_part(&"magazine", 3.95, false)
	a.show_part(&"magazine", 4.35, true)
	a.sound(3.2, &"reload_mag_out", &"reload_mag_out")
	a.sound(4.2, &"reload_foley")
	a.sound(5.36, &"reload_mag_in", &"reload_mag_in")

	a.hand(L, 5.95, Hands.wrist(S.PINCH, belt_end + trail), S.PINCH, Vector3(0, 0, 20))
	a.hand(L, 6.65, Hands.wrist(S.PINCH, belt_end + Vector3(0.0, 0.025, 0.0)), S.PINCH, Vector3(0, 0, -10))
	a.hand(L, 6.9, Hands.wrist(S.PINCH, belt_end), S.PINCH, Vector3.ZERO, E.IN)
	a.show_part(&"belt", 0.0, true)
	a.show_part(&"belt", 3.2, false)
	a.show_part(&"belt", 5.95, true)
	a.part_move(&"belt", 3.0, Vector3.ZERO)
	a.part_move(&"belt", 5.95, trail)
	a.part_move(&"belt", 6.65, Vector3(0.0, 0.025, 0.0))
	a.part_move(&"belt", 6.9, Vector3.ZERO, E.IN)
	a.sound(6.1, &"belt", &"reload_foley")

	a.hand(L, 7.25, Hands.wrist(S.OVERHAND, raised + Vector3(0.0, 0.01, 0.0)), S.OVERHAND, Vector3(-20, 0, 0))
	a.hand(L, 7.62, Hands.wrist(S.OVERHAND, latch), S.OVERHAND, Vector3.ZERO, E.IN)
	a.hand(L, 7.75, Hands.wrist(S.OVERHAND, latch + Vector3(0.0, 0.012, 0.0)), S.OVERHAND, Vector3.ZERO, E.OUT)
	a.hand(L, 7.95, Hands.wrist(S.OVERHAND, latch), S.OVERHAND, Vector3.ZERO, E.IN)
	a.hand(L, 8.35, Hands.wrist(S.OVERHAND, latch + Vector3(-0.08, 0.02, 0.03)), S.OVERHAND, Vector3(0, -10, 16))
	rest.home(a, L, 9.1, Vector3(-0.01, -0.01, -0.01))
	rest.home(a, L, 9.35, Vector3.ZERO, E.OUT)
	a.sound(7.58, &"cover_shut", &"reload_mag_in")
	a.sound(8.9, &"reload_foley")

	a.gun(1.7, Vector3(-0.045, 0.035, 0.015), Vector3(8, 10, -20))
	a.gun(2.45, Vector3(-0.045, 0.028, 0.02), Vector3(6, 11, -16), E.OUT)
	a.gun(3.15, Vector3(-0.05, 0.05, 0.015), Vector3(12, 9, -24))
	a.gun(3.5, Vector3(-0.048, 0.035, 0.018), Vector3(6, 9, -18), E.OUT)
	a.gun(4.6, Vector3(-0.045, 0.045, 0.015), Vector3(10, 9, -22))
	a.gun(5.42, Vector3(-0.045, 0.062, 0.01), Vector3(16, 8, -27), E.OUT)
	a.gun(5.65, Vector3(-0.045, 0.045, 0.015), Vector3(9, 9, -21))
	a.gun(6.9, Vector3(-0.042, 0.038, 0.0), Vector3(3, 12, -17))
	a.gun(7.55, Vector3(-0.045, 0.045, -0.045), Vector3(8, 11, -20))
	a.gun(7.68, Vector3(-0.042, 0.022, -0.04), Vector3(-1, 10, -17), E.OUT)
	a.gun(7.95, Vector3(-0.042, 0.038, -0.045), Vector3(6, 10, -19))
	a.gun(9.2, Vector3(0.006, -0.01, 0.0), Vector3(-2.5, -1.5, 6))
	a.length = 9.7
	_still(a, 9.7)
	a.stretch([data.reload_commit, seconds], [7.65, 9.7])
	return a


# ---------------------------------------------------------------- revolver

const TIP_MOVE := Vector3(-0.05, 0.05, 0.03)
const TIP_TURN := Vector3(-6.0, 18.0, -26.0)
const CRANE_OPEN := Vector3(0.0, 0.0, 82.0)


## The cylinder's middle shut and swung out.
static func _cylinder_at(rest: Rest) -> Array[Vector3]:
	var shut := rest.place(&"cylinder", rest.model.load_point)
	var crane := rest.place(&"crane", shut + Vector3(0.0, -0.026, 0.0))
	return [shut, crane + Action.basis_of(CRANE_OPEN) * (shut - crane)]


static func _cylinder_loop(rest: Rest) -> Vector3:
	return Hands.wrist(S.PINCH, _cylinder_at(rest)[1] + Vector3(-0.03, -0.035, 0.085))


static func _cylinder_first(rest: Rest) -> Action:
	var a := Action.new()
	var places := _cylinder_at(rest)
	var shut := places[0]
	var out := places[1]
	var rod := out + Vector3(0.0, 0.0, -0.075)
	_still(a, 0.0)
	a.gun(0.28, Vector3(-0.05, 0.05, 0.03), Vector3(6, 16, -24), E.OVER)
	a.gun(0.62, Vector3(-0.05, 0.07, 0.05), Vector3(46, 14, -18), E.OUT)
	a.gun(0.82, Vector3(-0.05, 0.068, 0.048), Vector3(42, 14, -20))
	a.gun(1.12, TIP_MOVE + Vector3(0.0, -0.006, 0.0), TIP_TURN + Vector3(-5, 0, 0))
	a.gun(1.32, TIP_MOVE, TIP_TURN)
	rest.home(a, L, 0.0)
	a.hand(L, 0.2, Hands.wrist(S.PUSH, shut + Vector3(-0.02, 0.0, 0.0)), S.PUSH, Vector3(0, 0, -12))
	a.hand(L, 0.38, Hands.wrist(S.PUSH, out + Vector3(0.0, 0.0, 0.0)), S.PUSH, Vector3(0, 0, 14), E.OUT)
	a.hand(L, 0.56, Hands.wrist(S.PUSH, rod + Vector3(0.0, 0.0, -0.02)), S.PUSH)
	a.hand(L, 0.66, Hands.wrist(S.PUSH, rod + Vector3(0.0, 0.0, 0.012)), S.PUSH, Vector3.ZERO, E.IN)
	a.hand(L, 0.76, Hands.wrist(S.PUSH, rod + Vector3(0.0, 0.0, -0.015)), S.PUSH, Vector3.ZERO, E.OUT)
	a.part_turn(&"cylinder", 0.2, Vector3.ZERO)
	a.part_turn(&"cylinder", 0.4, CRANE_OPEN, E.OVER)
	for i in 6:
		var across := Vector3(cos(i * 1.05), sin(i * 1.05), 0.0) * 0.011
		a.casing(0.66 + i * 0.012, out + across + Vector3(0.0, 0.0, 0.03), Vector3(across.x * 12.0, -0.7, 0.9), rest.model.brass)
	a.sound(0.2, &"reload_bolt", &"reload_bolt")
	a.sound(0.64, &"reload_mag_out", &"reload_mag_out")
	_cylinder_round(rest, a, 0.82, 0.78)
	return a


## A round from the pouch into the swung-out cylinder, over "span" seconds.
static func _cylinder_round(rest: Rest, a: Action, t: float, span: float) -> void:
	var out := _cylinder_at(rest)[1]
	a.hand(L, t + span * 0.28, Hands.wrist(S.PINCH, out + Vector3(-0.13, -0.19, 0.12)), S.PINCH, Vector3(22, 0, 30))
	a.hand(L, t + span * 0.66, Hands.wrist(S.PINCH, out + Vector3(-0.006, -0.008, 0.07)), S.PINCH, Vector3(0, 0, 4), E.OUT)
	a.hand(L, t + span * 0.82, Hands.wrist(S.PINCH, out + Vector3(0.0, 0.0, 0.032)), S.PINCH, Vector3.ZERO, E.IN)
	a.hand(L, t + span, _cylinder_loop(rest), S.PINCH, Vector3(0, 0, 8))
	a.show_part(&"round", t, false)
	a.show_part(&"round", t + span * 0.3, true)
	a.show_part(&"round", t + span * 0.84, false)
	a.carry(&"round", t + span * 0.3, t + span * 0.85, L, Transform3D(Basis.IDENTITY, -Hands.WRISTS[S.PINCH]))
	a.gun(t + span * 0.66, TIP_MOVE, TIP_TURN)
	a.gun(t + span * 0.83, TIP_MOVE + Vector3(0.0, 0.006, -0.006), TIP_TURN + Vector3(3, 0, -2), E.OUT)
	a.gun(t + span, TIP_MOVE, TIP_TURN)
	a.sound(t + span * 0.8, &"shell_in", &"reload_mag_in")
	a.length = t + span


static func _cylinder_next(rest: Rest) -> Action:
	var a := Action.new()
	a.gun(0.0, TIP_MOVE, TIP_TURN)
	a.hand(L, 0.0, _cylinder_loop(rest), S.PINCH, Vector3(0, 0, 8))
	a.part_turn(&"cylinder", 0.0, CRANE_OPEN)
	_cylinder_round(rest, a, 0.0, 1.0)
	return a


static func _cylinder_finish(rest: Rest) -> Action:
	var a := Action.new()
	var places := _cylinder_at(rest)
	a.gun(0.0, TIP_MOVE, TIP_TURN)
	a.hand(L, 0.0, _cylinder_loop(rest), S.PINCH, Vector3(0, 0, 8))
	a.show_part(&"round", 0.0, false)
	a.part_turn(&"cylinder", 0.0, CRANE_OPEN)
	a.part_turn(&"cylinder", 0.3, CRANE_OPEN)
	a.part_turn(&"cylinder", 0.46, Vector3.ZERO, E.IN)
	a.hand(L, 0.28, Hands.wrist(S.PUSH, places[1] + Vector3(-0.022, 0.0, 0.0)), S.PUSH, Vector3(0, 0, 10), E.OUT)
	a.hand(L, 0.46, Hands.wrist(S.PUSH, places[0] + Vector3(-0.018, 0.0, 0.0)), S.PUSH, Vector3(0, 0, -14), E.IN)
	a.hand(L, 0.56, Hands.wrist(S.PUSH, places[0] + Vector3(-0.045, -0.012, 0.01)), S.PUSH, Vector3(0, 0, -6), E.OUT)
	rest.home(a, L, 0.86, Vector3.ZERO, E.OUT)
	a.gun(0.34, Vector3(-0.035, 0.04, 0.02), Vector3(0, 12, -20))
	a.gun(0.5, Vector3(-0.02, 0.028, 0.012), Vector3(4, 6, 14), E.OUT)
	a.gun(0.72, Vector3(0.004, -0.006, 0.0), Vector3(-3, -1, -7))
	a.length = 1.0
	_still(a, 1.0)
	a.sound(0.44, &"reload_bolt", &"reload_bolt")
	return a


# ---------------------------------------------------------------- launchers and special

## Fetch a rocket and push it into the front of the tube.
static func _muzzle(rest: Rest, data: WeaponData, seconds: float) -> Action:
	var model := rest.model
	var a := Action.new()
	var held := Hands.wrist(S.BELOW, model.load_point)
	_still(a, 0.0)
	a.gun(0.4, Vector3(-0.045, -0.02, 0.07), Vector3(-6, 22, -10), E.OVER)
	a.gun(1.5, Vector3(-0.045, -0.025, 0.07), Vector3(-4, 23, -12))
	a.gun(2.2, Vector3(-0.045, -0.018, 0.085), Vector3(-3, 22, -12), E.OUT)
	a.gun(2.4, Vector3(-0.045, -0.02, 0.07), Vector3(-5, 22, -8))
	a.gun(3.05, Vector3(0.006, -0.012, 0.0), Vector3(-3, -2, 4))
	rest.home(a, L, 0.0)
	rest.home(a, L, 0.18, Vector3(-0.02, -0.04, 0.0), E.IN)
	a.hand(L, 0.72, held + Vector3(-0.12, -0.3, 0.12), S.BELOW, Vector3(20, 0, 30))
	a.hand(L, 1.45, held + Vector3(-0.05, -0.05, -0.22), S.BELOW, Vector3(0, 14, 8), E.OUT)
	a.hand(L, 1.82, held + Vector3(0.0, 0.0, -0.11), S.BELOW)
	a.hand(L, 2.16, held, S.BELOW, Vector3.ZERO, E.IN)
	a.hand(L, 2.34, held, S.BELOW, Vector3(0, 0, -22), E.OUT)
	a.hand(L, 2.5, held, S.BELOW)
	a.hand(L, 2.7, held + Vector3(-0.07, -0.08, 0.03), S.BELOW, Vector3(0, 0, 14))
	rest.home(a, L, 3.15, Vector3.ZERO, E.OUT)
	a.show_part(&"projectile", 0.0, false)
	a.show_part(&"projectile", 0.74, true)
	a.carry(&"projectile", 0.74, 2.45, L, Action.anchor_at(held))
	a.length = 3.3
	_still(a, 3.3)
	a.sound(0.05, &"reload_foley")
	a.sound(0.8, &"reload_foley")
	a.sound(2.14, &"reload_mag_in", &"reload_mag_in")
	a.sound(2.34, &"reload_bolt", &"reload_bolt")
	a.stretch([data.reload_commit, seconds], [2.3, 3.3])
	return a


## Throw the used tube down and shoulder a new one.
static func _swap(rest: Rest, data: WeaponData, seconds: float) -> Action:
	var a := Action.new()
	_still(a, 0.0)
	a.gun(0.3, Vector3(-0.02, 0.025, 0.0), Vector3(5, 5, 10))
	a.gun(0.95, Vector3(0.17, -0.42, 0.08), Vector3(-32, -12, 55), E.IN)
	a.gun(1.25, Vector3(0.04, -0.44, 0.1), Vector3(-48, 0, 25))
	a.gun(1.72, Vector3(-0.02, -0.14, 0.03), Vector3(-20, 12, -12), E.OUT)
	a.gun(2.25, Vector3(-0.01, 0.022, -0.012), Vector3(4, -1, -4), E.OUT)
	a.gun(2.45, Vector3(0.0, -0.012, 0.014), Vector3(-2, 0, 2))
	rest.home(a, L, 0.0)
	rest.home(a, L, 0.3, Vector3(0.0, -0.01, 0.0))
	rest.home(a, L, 0.85, Vector3(-0.12, -0.3, 0.1), E.IN)
	rest.home(a, L, 1.45, Vector3(-0.14, -0.34, 0.1))
	rest.home(a, L, 2.35, Vector3.ZERO, E.OUT)
	a.show_part(&"projectile", 0.0, false)
	a.show_part(&"projectile", 1.25, true)
	a.length = 3.0
	_still(a, 3.0)
	a.sound(0.05, &"reload_foley")
	a.sound(0.78, &"tube_drop", &"reload_mag_out")
	a.sound(1.7, &"reload_foley")
	a.sound(2.22, &"reload_bolt", &"reload_bolt")
	a.stretch([data.reload_commit, seconds], [1.8, 3.0])
	return a


## Both hands draw the string back to the catch, then a bolt is laid on the rail.
static func _string(rest: Rest, data: WeaponData, seconds: float) -> Action:
	var model := rest.model
	var a := Action.new()
	var drawn := rest.place(&"nock", Vector3(0.0, model.muzzle.y - 0.008, -0.1))
	var loose := rest.place(&"nock_rest", drawn + Vector3(0.0, 0.0, -0.14))
	var lay := Hands.wrist(S.PINCH, model.load_point)
	_still(a, 0.0)
	a.gun(0.4, Vector3(-0.07, 0.012, 0.075), Vector3(-10, 14, -6), E.OVER)
	a.gun(0.62, Vector3(-0.07, 0.008, 0.075), Vector3(-12, 14, -6))
	a.gun(0.98, Vector3(-0.07, 0.025, 0.095), Vector3(-3, 13, -5), E.OUT)
	a.gun(1.15, Vector3(-0.065, 0.014, 0.075), Vector3(-9, 13, -8))
	a.gun(2.15, Vector3(-0.05, 0.03, 0.04), Vector3(4, 14, -14))
	a.gun(2.35, Vector3(-0.04, 0.02, 0.035), Vector3(1, 10, -10))
	a.gun(2.62, Vector3(0.004, -0.008, 0.0), Vector3(-2, -1, 4))
	for side: int in [L, R]:
		var out := Vector3(-0.028 if side == L else 0.028, 0.0, 0.0)
		rest.home(a, side, 0.0)
		rest.home(a, side, 0.1)
		a.hand(side, 0.46, Hands.wrist(S.HOOK, loose + out, side == R), S.HOOK, Vector3.ZERO, E.OUT)
		a.hand(side, 0.56, Hands.wrist(S.HOOK, loose + out, side == R), S.HOOK)
		a.hand(side, 0.98, Hands.wrist(S.HOOK, drawn + out, side == R), S.HOOK, Vector3.ZERO, E.OUT)
		a.hand(side, 1.08, Hands.wrist(S.HOOK, drawn + out, side == R), S.HOOK)
	rest.home(a, R, 1.45, Vector3.ZERO, E.OUT)
	a.hand(L, 1.45, Hands.wrist(S.PINCH, model.load_point + Vector3(-0.13, -0.2, 0.12)), S.PINCH, Vector3(20, 0, 30))
	a.hand(L, 1.9, Hands.wrist(S.PINCH, model.load_point + Vector3(-0.01, 0.055, 0.01)), S.PINCH, Vector3.ZERO, E.OUT)
	a.hand(L, 2.14, lay, S.PINCH, Vector3.ZERO, E.IN)
	a.hand(L, 2.3, lay + Vector3(-0.04, 0.02, 0.02), S.PINCH, Vector3(0, 0, 10), E.OUT)
	rest.home(a, L, 2.66, Vector3.ZERO, E.OUT)
	# The x of the "string" track is how far it is drawn.
	a.part_move(&"string", 0.56, Vector3.ZERO)
	a.part_move(&"string", 0.98, Vector3.RIGHT, E.OUT)
	a.show_part(&"projectile", 0.0, false)
	a.show_part(&"projectile", 1.47, true)
	a.carry(&"projectile", 1.47, 2.2, L, Action.anchor_at(lay))
	a.length = 2.75
	_still(a, 2.75)
	a.sound(0.05, &"reload_foley")
	a.sound(0.58, &"string_draw", &"reload_foley")
	a.sound(0.98, &"string_catch", &"reload_bolt")
	a.sound(2.12, &"reload_mag_in", &"reload_mag_in")
	a.stretch([data.reload_commit, seconds], [2.18, 2.75])
	return a


## A new blade, pushed into the handle until it clicks.
static func _blade(rest: Rest, data: WeaponData, seconds: float) -> Action:
	var model := rest.model
	var a := Action.new()
	var home := Hands.wrist(S.PINCH, model.load_point)
	_still(a, 0.0)
	a.gun(0.3, Vector3(-0.075, 0.04, 0.02), Vector3(7, 34, -10), E.OVER)
	a.gun(0.9, Vector3(-0.075, 0.04, 0.02), Vector3(8, 36, -12))
	a.gun(1.04, Vector3(-0.065, 0.038, 0.048), Vector3(5, 34, -10), E.OUT)
	a.gun(1.18, Vector3(-0.075, 0.04, 0.025), Vector3(7, 34, -10))
	a.gun(1.4, Vector3(0.005, -0.008, 0.0), Vector3(-2, -2, 4))
	rest.home(a, L, 0.0)
	a.hand(L, 0.34, Hands.wrist(S.PINCH, model.load_point + Vector3(-0.14, -0.22, 0.1)), S.PINCH, Vector3(20, 0, 30))
	a.hand(L, 0.66, home + Vector3(-0.02, -0.02, -0.13), S.PINCH, Vector3(0, 12, 6), E.OUT)
	a.hand(L, 0.82, home + Vector3(0.0, 0.0, -0.075), S.PINCH)
	a.hand(L, 1.0, home, S.PINCH, Vector3.ZERO, E.IN)
	a.hand(L, 1.1, home + Vector3(0.0, 0.0, -0.01), S.PINCH)
	rest.home(a, L, 1.42, Vector3.ZERO, E.OUT)
	a.show_part(&"projectile", 0.0, false)
	a.show_part(&"projectile", 0.36, true)
	a.carry(&"projectile", 0.36, 1.05, L, Action.anchor_at(home))
	a.length = 1.5
	_still(a, 1.5)
	a.sound(0.05, &"reload_foley")
	a.sound(0.98, &"reload_mag_in", &"reload_mag_in")
	a.sound(1.02, &"reload_bolt", &"reload_bolt")
	a.stretch([data.reload_commit, seconds], [1.05, 1.5])
	return a
