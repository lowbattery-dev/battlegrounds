extends RefCounted
## The last thing the hands do after loading from empty, and the pump or bolt worked after a shot.
## Each step is added to an action starting at time "t", in the action's own seconds.

const Hands := preload("res://weapons/viewmodel/hands.gd")
const Action := preload("res://weapons/viewmodel/action.gd")
const Rest := preload("res://weapons/viewmodel/rest.gd")

const E := Action.Ease
const L := Action.LEFT
const R := Action.RIGHT


## How long each step takes, from its start until the hand is free to go home.
static func length(kind: GunModel.Chamber) -> float:
	match kind:
		GunModel.Chamber.CATCH: return 0.6
		GunModel.Chamber.SLIDE: return 0.72
		GunModel.Chamber.BOLT: return 0.8
		GunModel.Chamber.PUMP: return 0.55
		GunModel.Chamber.THUMB: return 0.36
		GunModel.Chamber.NONE: return 0.0
	return 0.78


## True when this step takes the right hand off the grip.
static func uses_right(model: GunModel) -> bool:
	return model.chamber == GunModel.Chamber.BOLT or (model.chamber == GunModel.Chamber.HANDLE_RIGHT and not model.handle_by_left)


## A right hand leaves the grip at "t" and is back on it soon after the step ends.
static func add(a: Action, rest: Rest, t: float) -> void:
	if uses_right(rest.model):
		rest.home(a, R, t)
		rest.home(a, R, t + length(rest.model.chamber) + 0.2, Vector3.ZERO, E.OUT)
	match rest.model.chamber:
		GunModel.Chamber.HANDLE_LEFT, GunModel.Chamber.HANDLE_RIGHT, GunModel.Chamber.HANDLE_TOP:
			_handle(a, rest, t)
		GunModel.Chamber.CATCH:
			_catch(a, rest, t)
		GunModel.Chamber.SLIDE:
			_slide(a, rest, t)
		GunModel.Chamber.BOLT:
			bolt(a, rest, t, false)
		GunModel.Chamber.PUMP:
			pump(a, rest, t, false)
		GunModel.Chamber.THUMB:
			_thumb(a, rest, t)


## The part the hand takes hold of, and how far back it sits before being pulled.
static func _locked(a: Action, rest: Rest) -> Array:
	var model := rest.model
	var part: StringName = &"handle" if model.parts.has(&"handle") else &"bolt"
	var back := Vector3(0.0, 0.0, model.bolt_travel) if model.locks_open else Vector3.ZERO
	var start := back if part == &"bolt" else Vector3.ZERO
	if model.locks_open:
		a.part_move(&"bolt", 0.0, back)
	return [part, start]


## Let the part, and the bolt behind it, slam home.
static func _release(a: Action, part: StringName, from: Vector3, time: float) -> void:
	a.part_move(part, time, from)
	a.part_move(part, time + 0.04, Vector3.ZERO, E.IN)
	if part != &"bolt" and a.moves.has(&"bolt"):
		a.part_move(&"bolt", time, Action.sample(a.moves[&"bolt"], time))
		a.part_move(&"bolt", time + 0.04, Vector3.ZERO, E.IN)


static func _handle(a: Action, rest: Rest, t: float) -> void:
	var model := rest.model
	var found := _locked(a, rest)
	var part: StringName = found[0]
	var start: Vector3 = found[1]
	var pull := model.handle_pull
	if pull.z < start.z + 0.015:
		pull = start + Vector3(0.0, 0.0, 0.02)

	var right_side := model.handle.x > 0.008
	var side := R if uses_right(model) else L
	var shape: int = Hands.Shape.HOOK
	if model.chamber == GunModel.Chamber.HANDLE_TOP or (side == L and right_side):
		shape = Hands.Shape.OVERHAND
	var out := Vector3(1.0 if right_side else -1.0, 0.0, 0.0)
	var over := _over(side) if shape == Hands.Shape.OVERHAND else Vector3.ZERO
	var on := _onto(shape, model.handle + start, side == R, over)
	var pulled := on + (pull - start)
	a.hand(side, t + 0.12, on + out * 0.035 + Vector3(0.0, -0.035, 0.02), shape, over + Vector3(4, 8, 10) * -out.x)
	a.hand(side, t + 0.34, on, shape, over, E.OUT)
	a.hand(side, t + 0.39, on, shape, over)
	a.hand(side, t + 0.52, pulled, shape, over + Vector3(0, 0, -6) * -out.x, E.OUT)
	a.hand(side, t + 0.58, pulled, shape, over + Vector3(0, 0, -6) * -out.x)
	a.hand(side, t + 0.7, pulled + out * 0.035 + Vector3(0.0, -0.008, 0.012), shape, over + Vector3(10, 12 * out.x, 14 * -out.x), E.OUT)

	# A dial turns under the hand instead of sliding with it.
	var carried := pull if model.handle_turn == Vector3.ZERO else start
	a.part_move(part, t + 0.39, start)
	a.part_move(part, t + 0.52, carried, E.OUT)
	_release(a, part, carried, t + 0.58)
	if model.handle_turn != Vector3.ZERO:
		a.part_turn(part, t + 0.36, Vector3.ZERO)
		a.part_turn(part, t + 0.56, model.handle_turn, E.OUT)
		a.part_turn(part, t + 0.7, Vector3.ZERO, E.IN)

	var lean := -out.x
	# A hand coming over the top needs the gun further off, or it fills the view.
	var off := Vector3(-0.02, -0.01, -0.06) if shape == Hands.Shape.OVERHAND else Vector3.ZERO
	a.gun(t + 0.34, off + Vector3(-0.012, 0.024, 0.008), Vector3(8, 11 * lean, -13 * lean), E.OVER)
	a.gun(t + 0.52, off + Vector3(-0.012, 0.02, 0.038), Vector3(6, 14 * lean, -10 * lean))
	a.gun(t + 0.58, off + Vector3(-0.012, 0.02, 0.04), Vector3(6, 14 * lean, -9 * lean))
	a.gun(t + 0.65, off + Vector3(-0.012, 0.028, -0.008), Vector3(12, 8 * lean, -19 * lean), E.OUT)
	a.gun(t + 0.8, off * 0.6 + Vector3(-0.01, 0.018, 0.006), Vector3(6, 7 * lean, -11 * lean))
	a.sound(t + 0.42, &"reload_bolt", &"reload_bolt")


## A hand over the top of the gun turns with its fingers forward, so that the forearm comes from behind
## and below and not across the picture from the side.
static func _over(side: int) -> Vector3:
	return Vector3(0.0, 52.0 if side == Action.LEFT else -52.0, 18.0 if side == Action.LEFT else -18.0)


## The wrist of a hand of this shape, turned like that, with the shape still on "point".
static func _onto(shape: Hands.Shape, point: Vector3, right: bool, turn: Vector3) -> Vector3:
	var offset := Hands.wrist(shape, Vector3.ZERO, right)
	return point + Action.basis_of(turn) * offset


## Slap the catch and the bolt runs forward.
static func _catch(a: Action, rest: Rest, t: float) -> void:
	var found := _locked(a, rest)
	var on := Hands.wrist(Hands.Shape.PUSH, rest.model.handle)
	a.hand(L, t + 0.2, on + Vector3(-0.05, -0.015, 0.012), Hands.Shape.PUSH, Vector3(0, 0, -16), E.OUT)
	a.hand(L, t + 0.31, on + Vector3(0.006, 0.0, 0.0), Hands.Shape.PUSH, Vector3(0, 0, 8), E.IN)
	a.hand(L, t + 0.37, on + Vector3(0.004, 0.0, 0.0), Hands.Shape.PUSH, Vector3(0, 0, 8))
	a.hand(L, t + 0.56, on + Vector3(-0.055, -0.025, 0.01), Hands.Shape.PUSH, Vector3(0, 0, -10), E.OUT)
	_release(a, found[0], found[1], t + 0.32)
	a.gun(t + 0.2, Vector3(-0.02, 0.02, 0.01), Vector3(7, 8, -16))
	a.gun(t + 0.33, Vector3(-0.006, 0.02, 0.006), Vector3(7, 6, -8), E.OUT)
	a.gun(t + 0.46, Vector3(-0.014, 0.022, 0.0), Vector3(10, 7, -14), E.OUT)
	a.sound(t + 0.31, &"reload_bolt", &"reload_bolt")


## Rack a pistol slide from over the top.
static func _slide(a: Action, rest: Rest, t: float) -> void:
	var model := rest.model
	var found := _locked(a, rest)
	var part: StringName = found[0]
	var start: Vector3 = found[1]
	var pull := model.handle_pull
	if pull.z < start.z + 0.008:
		pull = start + Vector3(0.0, 0.0, 0.012)
	var over := _over(L) * 0.7
	var on := _onto(Hands.Shape.OVERHAND, model.handle + start, false, over)
	var pulled := on + (pull - start)
	a.hand(L, t + 0.14, on + Vector3(-0.045, 0.025, 0.03), Hands.Shape.OVERHAND, over + Vector3(0, -14, 14))
	a.hand(L, t + 0.28, on, Hands.Shape.OVERHAND, over, E.OUT)
	a.hand(L, t + 0.34, on, Hands.Shape.OVERHAND, over)
	a.hand(L, t + 0.46, pulled, Hands.Shape.OVERHAND, over, E.OUT)
	a.hand(L, t + 0.5, pulled, Hands.Shape.OVERHAND, over)
	a.hand(L, t + 0.66, pulled + Vector3(-0.035, 0.012, 0.035), Hands.Shape.OVERHAND, over + Vector3(0, -16, 12), E.OUT)
	a.part_move(part, t + 0.34, start)
	a.part_move(part, t + 0.46, pull, E.OUT)
	_release(a, part, pull, t + 0.5)
	a.gun(t + 0.28, Vector3(-0.035, 0.035, -0.05), Vector3(8, 6, -14), E.OUT)
	a.gun(t + 0.46, Vector3(-0.035, 0.033, -0.032), Vector3(5, 7, -12), E.OUT)
	a.gun(t + 0.56, Vector3(-0.03, 0.04, -0.06), Vector3(12, 5, -16), E.OUT)
	a.sound(t + 0.36, &"reload_bolt", &"reload_bolt")


## The slide is held back by its catch. The right thumb flicks it and the slide snaps shut, its weight
## tipping the pistol, while the left hand is already on its way back to the grip.
static func _thumb(a: Action, rest: Rest, t: float) -> void:
	var found := _locked(a, rest)
	var shut := t + 0.24
	rest.home(a, L, t + 0.3, Vector3.ZERO, E.OUT)
	_release(a, found[0], found[1], shut)
	a.gun(t + 0.14, Vector3(-0.026, 0.034, -0.012), Vector3(10, 9, -15), E.OUT)
	a.gun(shut, Vector3(-0.026, 0.035, -0.01), Vector3(11, 9, -14))
	a.gun(shut + 0.05, Vector3(-0.022, 0.026, -0.034), Vector3(2, 7, -10), E.OUT)
	a.gun(shut + 0.17, Vector3(-0.014, 0.022, -0.014), Vector3(6, 4, -7), E.OUT)
	a.sound(shut, &"slide_home", &"reload_bolt")


## A turn bolt, worked by the right hand: lift, back, forward, down.
static func bolt(a: Action, rest: Rest, t: float, throws_case: bool) -> void:
	var model := rest.model
	var pivot := rest.place(&"bolt", Vector3(0.0, model.muzzle.y, model.handle.z))
	var lifted := pivot + Basis(Vector3.BACK, deg_to_rad(model.bolt_lift)) * (model.handle - pivot)
	var down := Hands.wrist(Hands.Shape.PINCH, model.handle, true)
	var up := Hands.wrist(Hands.Shape.PINCH, lifted, true)
	var back := up + model.handle_pull
	var P := Hands.Shape.PINCH
	a.hand(R, t + 0.08, down + Vector3(0.045, -0.02, 0.03), P, Vector3(0, 6, -10))
	a.hand(R, t + 0.18, down, P, Vector3.ZERO, E.OUT)
	a.hand(R, t + 0.3, up, P, Vector3(0, 0, 8))
	a.hand(R, t + 0.33, up, P, Vector3(0, 0, 8))
	a.hand(R, t + 0.46, back, P, Vector3(-6, 0, 10), E.OUT)
	a.hand(R, t + 0.52, back, P, Vector3(-6, 0, 10))
	a.hand(R, t + 0.65, up, P, Vector3(0, 0, 6), E.IN)
	a.hand(R, t + 0.77, down, P, Vector3.ZERO, E.IN)
	a.part_turn(&"bolt", t + 0.18, Vector3.ZERO)
	a.part_turn(&"bolt", t + 0.3, Vector3(0, 0, model.bolt_lift))
	a.part_turn(&"bolt", t + 0.65, Vector3(0, 0, model.bolt_lift))
	a.part_turn(&"bolt", t + 0.77, Vector3.ZERO, E.IN)
	a.part_move(&"bolt", t + 0.33, Vector3.ZERO)
	a.part_move(&"bolt", t + 0.46, model.handle_pull, E.OUT)
	a.part_move(&"bolt", t + 0.52, model.handle_pull)
	a.part_move(&"bolt", t + 0.65, Vector3.ZERO, E.IN)
	if throws_case and model.port.is_finite():
		a.casing(t + 0.43, model.port, Vector3(2.4, 1.5, 0.5), model.brass)
	a.gun(t + 0.18, Vector3(-0.038, 0.012, 0.006), Vector3(2.0, -3.0, 9.0))
	a.gun(t + 0.3, Vector3(-0.042, 0.018, 0.004), Vector3(2.5, -3.0, 13.0), E.OUT)
	a.gun(t + 0.47, Vector3(-0.042, 0.016, 0.01), Vector3(4.0, -4.0, 11.0), E.OUT)
	a.gun(t + 0.66, Vector3(-0.038, 0.014, -0.014), Vector3(0.5, -2.0, 12.0))
	a.gun(t + 0.8, Vector3(-0.006, 0.006, 0.0), Vector3(1.0, -1.0, 5.0))
	a.sound(t + 0.24, &"bolt_back", &"reload_bolt")
	a.sound(t + 0.62, &"bolt_home", &"reload_mag_in")


## Stroke the pump. The left hand rides on it.
static func pump(a: Action, rest: Rest, t: float, throws_case: bool) -> void:
	var model := rest.model
	var shape: int = rest.shape[L] if model.hold == GunModel.Hold.PUMP else Hands.Shape.GRIP
	var on: Vector3 = rest.wrist[L] if model.hold == GunModel.Hold.PUMP else Hands.wrist(Hands.Shape.GRIP, Hands.GUARD_POINT)
	var back := Vector3(0.0, 0.0, model.pump_travel)
	a.hand(L, t + 0.04, on, shape)
	a.hand(L, t + 0.2, on + back, shape, Vector3(0, 0, -5), E.OUT)
	a.hand(L, t + 0.25, on + back, shape, Vector3(0, 0, -5))
	a.hand(L, t + 0.4, on, shape, Vector3.ZERO, E.IN)
	a.hand(L, t + 0.46, on + Vector3(0.0, 0.0, -0.006), shape)
	a.part_move(&"pump", t + 0.04, Vector3.ZERO)
	a.part_move(&"pump", t + 0.2, back, E.OUT)
	a.part_move(&"pump", t + 0.25, back)
	a.part_move(&"pump", t + 0.4, Vector3.ZERO, E.IN)
	a.part_move(&"bolt", t + 0.05, Vector3.ZERO)
	a.part_move(&"bolt", t + 0.2, Vector3(0.0, 0.0, model.bolt_travel), E.OUT)
	a.part_move(&"bolt", t + 0.25, Vector3(0.0, 0.0, model.bolt_travel))
	a.part_move(&"bolt", t + 0.4, Vector3.ZERO, E.IN)
	if throws_case and model.port.is_finite():
		a.casing(t + 0.17, model.port, Vector3(2.6, 1.6, 0.4), model.brass)
	a.gun(t + 0.2, Vector3(0.0, 0.006, 0.03), Vector3(-2.5, 2.0, 7.0), E.OUT)
	a.gun(t + 0.27, Vector3(0.0, 0.004, 0.028), Vector3(-2.0, 2.0, 6.0))
	a.gun(t + 0.42, Vector3(0.0, 0.002, -0.014), Vector3(3.0, -1.0, -3.0), E.OUT)
	a.sound(t + 0.14, &"pump_back", &"reload_bolt")
	a.sound(t + 0.38, &"pump_home", &"reload_mag_in")


## The action worked after a shot, stretched to "seconds".
static func work(rest: Rest, data: WeaponData, seconds: float) -> Action:
	var a := Action.new()
	a.gun(0.0, Vector3.ZERO, Vector3.ZERO)
	if data.action == WeaponData.Action.BOLT:
		a.length = 1.05
		rest.home(a, R, 0.08)
		bolt(a, rest, 0.08, true)
		rest.home(a, R, 1.03, Vector3.ZERO, E.OUT)
		a.gun(1.03, Vector3.ZERO, Vector3.ZERO)
	else:
		a.length = 0.75
		rest.home(a, L, 0.1)
		pump(a, rest, 0.1, true)
		rest.home(a, L, 0.73)
		a.gun(0.73, Vector3.ZERO, Vector3.ZERO)
	a.stretch([seconds], [a.length])
	return a
