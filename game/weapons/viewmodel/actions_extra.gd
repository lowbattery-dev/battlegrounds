extends RefCounted
## The hands' work that attachments add: loading and pumping what hangs under the barrel, turning a pair
## of taped magazines over, and a revolver's speed loader. Times are written for the usual length of each
## and stretched to the gun's own.

const Hands := preload("res://weapons/viewmodel/hands.gd")
const Action := preload("res://weapons/viewmodel/action.gd")
const Rest := preload("res://weapons/viewmodel/rest.gd")
const Reloads := preload("res://weapons/viewmodel/actions_reload.gd")

const E := Action.Ease
const L := Action.LEFT
const S := Hands.Shape
## How far the launcher's tube slides forward to open.
const OPEN := Vector3(0.0, 0.0, -0.092)


static func _still(a: Action, time: float) -> void:
	a.gun(time, Vector3.ZERO, Vector3.ZERO)


## Where the left hand holds the thing under the barrel.
static func palm(rest: Rest) -> Vector3:
	return Hands.wrist(S.GRIP, rest.model.hinges[&"ub_palm"])


static func _home(a: Action, rest: Rest, time: float, off: Vector3 = Vector3.ZERO, ease_in: int = E.SMOOTH) -> void:
	a.hand(L, time, palm(rest) + off, S.GRIP, Vector3.ZERO, ease_in)


## A round in the hand: the loose part, modelled at the origin, shown at "at" when the wrist is at "wrist".
static func _held(a: Action, part: StringName, from: float, to: float, wrist: Vector3, at: Vector3) -> void:
	a.carry(part, from, to, L, Action.anchor_at(wrist - at))


## Slide the tube forward, drop the case, push a new grenade in, shut it.
static func launcher_reload(rest: Rest, seconds: float, commit: float) -> Action:
	var a := Action.new()
	var breech: Vector3 = rest.model.hinges[&"ub_breech"]
	var seated := breech + Vector3(0.0, 0.0, 0.004)
	# Cupped from underneath near its middle, offered from behind and pushed home.
	var cup := Vector3(0.0, -0.022, -0.03)
	var at_seat := Hands.wrist(S.BELOW, seated + cup)
	var below := seated + cup + Vector3(-0.012, -0.012, 0.075)
	_still(a, 0.0)
	a.gun(0.3, Vector3(-0.05, 0.075, 0.0), Vector3(14, 10, -28), E.OVER)
	a.gun(1.7, Vector3(-0.05, 0.072, 0.0), Vector3(12, 10, -30))
	a.gun(1.82, Vector3(-0.05, 0.066, 0.012), Vector3(9, 9, -26), E.OUT)
	a.gun(2.2, Vector3(0.006, -0.008, 0.0), Vector3(-2.5, -1.0, 4))
	_home(a, rest, 0.0)
	_home(a, rest, 0.22)
	_home(a, rest, 0.45, OPEN, E.OUT)
	a.part_move(&"ub_tube", 0.22, Vector3.ZERO)
	a.part_move(&"ub_tube", 0.45, OPEN, E.OUT)
	a.casing(0.5, breech + Vector3(0.0, -0.01, -0.02), Vector3(0.1, -0.9, 0.8), 2)
	a.hand(L, 0.85, at_seat + Vector3(-0.12, -0.24, 0.14), S.BELOW, Vector3(20, 0, 30))
	a.hand(L, 1.15, Hands.wrist(S.BELOW, below + Vector3(-0.05, -0.04, 0.03)), S.BELOW, Vector3(0, 0, 14), E.OUT)
	a.hand(L, 1.4, Hands.wrist(S.BELOW, below), S.BELOW)
	a.hand(L, 1.58, at_seat, S.BELOW, Vector3.ZERO, E.IN)
	a.show_part(&"ub_round", 0.0, false)
	a.show_part(&"ub_round", 0.85, true)
	_held(a, &"ub_round", 0.85, 1.6, at_seat, seated)
	a.part_move(&"ub_round", 1.6, Vector3(0.0, 0.0, 0.0))
	a.part_move(&"ub_round", 1.62, seated)
	a.show_part(&"ub_round", 2.02, false)
	_home(a, rest, 1.82, OPEN, E.OUT)
	_home(a, rest, 2.02, Vector3.ZERO, E.IN)
	a.part_move(&"ub_tube", 1.86, OPEN)
	a.part_move(&"ub_tube", 2.02, Vector3.ZERO, E.IN)
	_home(a, rest, 2.5)
	a.length = 2.5
	_still(a, 2.5)
	a.sound(0.22, &"pump_back", &"reload_mag_out")
	a.sound(0.9, &"reload_foley")
	a.sound(1.56, &"shell_in", &"reload_mag_in")
	a.sound(1.99, &"pump_home", &"reload_bolt")
	a.stretch([commit, seconds], [1.62, 2.5])
	return a


# ---------------------------------------------------------------- the small shotgun, a shell at a time

static func _port(rest: Rest) -> Vector3:
	return (rest.model.hinges[&"ub_breech"] as Vector3) + Vector3(0.0, -0.006, 0.0)


static func _shell_tip() -> Array:
	return [Vector3(-0.04, 0.07, 0.0), Vector3(12, 8, -34)]


static func shell(rest: Rest, step: Weapon.Phase, seconds: float) -> Action:
	var a := Action.new()
	var port := _port(rest)
	var seat := Hands.wrist(S.PINCH, port)
	var pouch := seat + Vector3(-0.12, -0.2, 0.1)
	var loop := seat + Vector3(-0.04, -0.07, 0.035)
	var tip := _shell_tip()
	var length := seconds
	match step:
		Weapon.Phase.FIRST:
			_still(a, 0.0)
			a.gun(0.4, tip[0], tip[1], E.OVER)
			_home(a, rest, 0.0)
			a.hand(L, 0.38, pouch, S.PINCH, Vector3(20, 0, 30))
			a.hand(L, 0.68, loop, S.PINCH, Vector3(0, 0, 10), E.OUT)
			_insert(a, port, seat, 0.68, 0.95)
			a.gun(0.95, tip[0], tip[1])
			length = 0.95
		Weapon.Phase.NEXT:
			a.gun(0.0, tip[0], tip[1])
			a.hand(L, 0.0, seat, S.PINCH)
			a.hand(L, 0.2, pouch + Vector3(0.04, 0.08, 0.0), S.PINCH, Vector3(14, 0, 22), E.OUT)
			_insert(a, port, seat, 0.24, 0.55)
			a.gun(0.55, tip[0], tip[1])
			length = 0.55
		_:
			a.gun(0.0, tip[0], tip[1])
			a.hand(L, 0.0, seat, S.PINCH)
			a.show_part(&"ub_round", 0.0, false)
			_home(a, rest, 0.3, Vector3.ZERO, E.OUT)
			a.gun(0.45, Vector3.ZERO, Vector3.ZERO)
			length = 0.45
	a.length = length
	a.stretch([seconds], [length])
	return a


static func _insert(a: Action, port: Vector3, seat: Vector3, from: float, to: float) -> void:
	# The shell starts behind the port and goes in nose first.
	a.hand(L, lerpf(from, to, 0.6), seat + Vector3(0.0, -0.012, 0.03), S.PINCH, Vector3.ZERO, E.OUT)
	a.hand(L, to, seat, S.PINCH, Vector3.ZERO, E.IN)
	a.show_part(&"ub_round", from, true)
	_held(a, &"ub_round", from, to, seat, port + Vector3(0.0, 0.004, 0.0))
	a.show_part(&"ub_round", to - 0.02, false)
	a.sound(to - 0.06, &"shell_in", &"reload_mag_in")


## Work the small pump after a shot.
static func pump(rest: Rest, seconds: float) -> Action:
	var a := Action.new()
	var back := Vector3(0.0, 0.0, 0.055)
	_still(a, 0.0)
	_home(a, rest, 0.0)
	_home(a, rest, 0.16)
	_home(a, rest, 0.34, back, E.OUT)
	_home(a, rest, 0.56, Vector3.ZERO, E.IN)
	a.part_move(&"ub_pump", 0.16, Vector3.ZERO)
	a.part_move(&"ub_pump", 0.34, back, E.OUT)
	a.part_move(&"ub_pump", 0.42, back)
	a.part_move(&"ub_pump", 0.56, Vector3.ZERO, E.IN)
	a.gun(0.34, Vector3(-0.008, 0.012, 0.01), Vector3(3, 2, -8))
	a.gun(0.56, Vector3(0.002, -0.006, -0.006), Vector3(-2, 0, 2))
	a.casing(0.32, (rest.model.hinges[&"ub_breech"] as Vector3) + Vector3(0.015, 0.03, -0.01), Vector3(1.8, 0.8, 0.4), 2)
	a.sound(0.2, &"pump_back", &"reload_bolt")
	a.sound(0.52, &"pump_home", &"reload_bolt")
	a.length = 0.8
	_still(a, 0.8)
	a.stretch([seconds * 0.9], [0.8])
	return a


# ---------------------------------------------------------------- taped magazines

## Out, across, and the spare goes straight in: no trip to the pouch.
static func flip(rest: Rest, seconds: float, commit: float) -> Action:
	var model := rest.model
	var a := Action.new()
	var way := model.load_way.normalized()
	var grab := Hands.wrist(S.MAG, model.load_point)
	var shift: Vector3 = model.hinges.get(&"spare_shift", Vector3.ZERO)
	var out := way * 0.085
	var over := way * 0.085 + Vector3(shift.x, 0.0, 0.0)
	_still(a, 0.0)
	a.gun(0.22, Vector3(-0.06, 0.095, -0.02), Vector3(16, 10, -34), E.OVER)
	a.gun(1.0, Vector3(-0.06, 0.092, -0.02), Vector3(15, 11, -33))
	a.gun(1.12, Vector3(-0.058, 0.108, -0.022), Vector3(21, 10, -38), E.OUT)
	a.gun(1.36, Vector3(0.004, -0.007, 0.0), Vector3(-2.5, -1.0, 4))
	rest.home(a, L, 0.0)
	a.hand(L, 0.24, grab, S.MAG, Vector3.ZERO, E.OUT)
	a.hand(L, 0.46, grab + out, S.MAG, Vector3(6, 0, 4), E.IN)
	a.hand(L, 0.68, grab + over * 1.08, S.MAG, Vector3(5, 0, -8))
	a.hand(L, 0.84, grab + over, S.MAG, Vector3(3, 0, 0))
	a.hand(L, 1.06, grab + shift, S.MAG, Vector3.ZERO, E.IN)
	a.hand(L, 1.14, grab + shift + way * 0.006, S.MAG)
	rest.home(a, L, 1.44, Vector3.ZERO, E.OUT)
	a.part_move(&"magazine", 0.24, Vector3.ZERO)
	a.part_move(&"magazine", 0.46, out, E.IN)
	a.part_move(&"magazine", 0.68, over * 1.08)
	a.part_move(&"magazine", 0.84, over)
	a.part_move(&"magazine", 1.06, shift, E.IN)
	a.length = 1.5
	_still(a, 1.5)
	a.sound(0.05, &"reload_foley")
	a.sound(0.3, &"reload_mag_out")
	a.sound(0.62, &"reload_foley")
	a.sound(1.03, &"reload_mag_in")
	a.stretch([commit, seconds], [1.08, 1.5])
	return a


# ---------------------------------------------------------------- the speed loader

static func speed_loader(rest: Rest, seconds: float, commit: float) -> Action:
	var a := Action.new()
	var places := Reloads._cylinder_at(rest)
	var shut: Vector3 = places[0]
	var out: Vector3 = places[1]
	var back := Vector3(0.0, 0.0, 0.055)
	var seat := out + Vector3(0.0, 0.0, 0.028)
	# The loading hand comes in rolled over, wrist up and out to the left, so it clears the hand on the grip.
	var roll := Vector3(0.0, 0.0, -55.0)
	var at_seat: Vector3 = seat + Vector3(0.0, 0.0, 0.012) + Action.basis_of(roll) * Hands.WRISTS[S.PINCH]
	# Held well out, so the loading hand stays clear of the eye.
	var tip := Vector3(-0.045, 0.07, -0.13)
	var turn := Vector3(12, -44, -34)
	_still(a, 0.0)
	a.gun(0.22, Vector3(-0.04, 0.045, -0.06), Vector3(38, -10, -18), E.OUT)
	a.gun(0.52, tip, turn)
	a.gun(1.35, tip, turn)
	a.gun(1.68, Vector3(0.004, -0.006, 0.0), Vector3(-3, -1, -7))
	rest.home(a, L, 0.0)
	a.hand(L, 0.16, Hands.wrist(S.PUSH, out), S.PUSH, Vector3(0, 0, 12), E.OUT)
	a.part_turn(&"cylinder", 0.08, Vector3.ZERO)
	a.part_turn(&"cylinder", 0.22, Reloads.CRANE_OPEN, E.OVER)
	for i in 6:
		var across := Vector3(cos(i * 1.05), sin(i * 1.05), 0.0) * 0.011
		a.casing(0.3 + i * 0.01, out + across + Vector3(0.0, 0.0, 0.03), Vector3(across.x * 12.0, -0.7, 0.9), rest.model.brass)
	a.hand(L, 0.55, at_seat + Vector3(-0.16, -0.14, 0.04), S.PINCH, roll + Vector3(20, 0, 20))
	a.hand(L, 0.88, at_seat + back + Vector3(-0.02, 0.01, 0.0), S.PINCH, roll, E.OUT)
	a.hand(L, 1.05, at_seat, S.PINCH, roll, E.IN)
	a.hand(L, 1.16, at_seat, S.PINCH, roll + Vector3(0, 0, -30))
	a.hand(L, 1.3, at_seat + Vector3(-0.1, -0.05, 0.03), S.PINCH, roll + Vector3(0, 0, -10))
	a.show_part(&"loader", 0.0, false)
	a.show_part(&"loader", 0.55, true)
	_held(a, &"loader", 0.55, 1.32, at_seat, seat)
	a.show_part(&"loader", 1.32, false)
	a.part_turn(&"cylinder", 1.3, Reloads.CRANE_OPEN)
	a.part_turn(&"cylinder", 1.46, Vector3.ZERO, E.IN)
	a.hand(L, 1.46, Hands.wrist(S.PUSH, shut + Vector3(-0.02, 0.0, 0.0)), S.PUSH, Vector3(0, 0, -14), E.IN)
	rest.home(a, L, 1.75, Vector3.ZERO, E.OUT)
	a.length = 1.8
	_still(a, 1.8)
	a.sound(0.1, &"reload_bolt")
	a.sound(0.3, &"reload_mag_out")
	a.sound(1.05, &"shell_in", &"reload_mag_in")
	a.sound(1.44, &"reload_bolt")
	a.stretch([commit, seconds], [1.12, 1.8])
	return a
