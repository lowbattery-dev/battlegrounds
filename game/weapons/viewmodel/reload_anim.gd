extends RefCounted
## The two reloads as hand-set key poses: with a round still in, and from empty.
## Sample it with seconds into the reload; it answers where the gun, left hand and parts are.

const L := preload("res://weapons/viewmodel/layout.gd")

enum Ease { SMOOTH, IN, OUT, OVER }
enum Hand { GRIP, MAG, HOOK }

const PART_LENGTH := 2.4
const EMPTY_LENGTH := 3.0

## Each track is a list of [time, value, ease into this key].
var gun_move: Array
var gun_turn: Array
## The left wrist in gun space, and how the hand is turned about it, in degrees.
var hand_move: Array
var hand_turn: Array
var bolt: Array
## [time, shape]: the hand changes shape at these moments, while it is travelling.
var shapes: Array
## [from, to]: while inside, the magazine goes where the hand goes.
var carry: Vector2
## [time, sound name]
var sounds: Array
var length: float


static func part() -> RefCounted:
	var a := new()
	var g := L.LEFT_WRIST_GRIP
	var m := L.LEFT_WRIST_MAG
	a.length = PART_LENGTH
	a.gun_move = [[0.0, Vector3.ZERO], [0.3, Vector3(-0.058, 0.062, 0.010), Ease.OVER], [0.46, Vector3(-0.058, 0.060, 0.010)],
		[0.58, Vector3(-0.054, 0.048, 0.012), Ease.OUT], [0.95, Vector3(-0.058, 0.064, 0.010)], [1.42, Vector3(-0.058, 0.060, 0.010)],
		[1.55, Vector3(-0.056, 0.075, 0.006), Ease.OUT], [1.72, Vector3(-0.058, 0.062, 0.010)], [1.86, Vector3(-0.057, 0.070, 0.008), Ease.OUT],
		[2.18, Vector3(0.006, -0.008, 0.0)], [2.4, Vector3.ZERO]]
	a.gun_turn = [[0.0, Vector3.ZERO], [0.3, Vector3(13, 9, -30), Ease.OVER], [0.46, Vector3(11, 10, -33)],
		[0.6, Vector3(7, 9, -24), Ease.OUT], [0.95, Vector3(15, 7, -32)], [1.42, Vector3(12, 9, -29)],
		[1.55, Vector3(18, 8, -34), Ease.OUT], [1.72, Vector3(13, 8, -28)], [1.86, Vector3(16, 7, -30), Ease.OUT],
		[2.18, Vector3(-2.5, -1.5, 5)], [2.4, Vector3.ZERO]]
	a.hand_move = [[0.0, g], [0.1, g + Vector3(-0.035, -0.025, 0.015), Ease.IN], [0.28, m + Vector3(-0.04, -0.012, 0.012)],
		[0.38, m, Ease.OUT], [0.45, m + Vector3(0.0, 0.006, 0.0)],
		[0.53, m + Vector3(-0.002, -0.038, -0.006), Ease.IN], [0.66, m + Vector3(-0.035, -0.13, 0.015)],
		[0.85, m + Vector3(-0.13, -0.26, 0.05)], [1.05, m + Vector3(-0.11, -0.22, 0.02)],
		[1.3, m + Vector3(-0.018, -0.08, -0.016), Ease.OUT], [1.41, m + Vector3(-0.002, -0.034, -0.006)],
		[1.53, m + Vector3(0.0, 0.005, 0.001), Ease.IN], [1.64, m + Vector3(0.0, -0.002, 0.0)],
		[1.76, m + Vector3(-0.022, -0.055, 0.004), Ease.OUT], [1.85, m + Vector3(-0.001, -0.004, 0.0), Ease.IN],
		[1.93, m + Vector3(-0.03, -0.03, 0.0), Ease.OUT], [2.17, g + Vector3(-0.012, -0.01, -0.012)], [2.32, g, Ease.OUT]]
	a.hand_turn = [[0.0, Vector3.ZERO], [0.1, Vector3(8, 0, -14)], [0.28, Vector3(-8, 0, 10)], [0.38, Vector3.ZERO, Ease.OUT],
		[0.45, Vector3(-4, 0, -3)], [0.53, Vector3(8, 0, 4)], [0.66, Vector3(22, 0, 18)], [0.85, Vector3(38, 0, 34)],
		[1.05, Vector3(28, 0, 24)], [1.3, Vector3(-9, 0, -7), Ease.OUT], [1.41, Vector3(-6, 0, -2)], [1.53, Vector3.ZERO, Ease.IN],
		[1.76, Vector3(10, 0, 12)], [1.85, Vector3.ZERO, Ease.IN], [1.93, Vector3(6, 0, 10)], [2.17, Vector3(-6, 0, -5)], [2.32, Vector3.ZERO]]
	a.bolt = []
	a.shapes = [[0.0, Hand.GRIP], [0.18, Hand.MAG], [2.02, Hand.GRIP]]
	a.carry = Vector2(0.42, 1.66)
	a.sounds = [[0.02, &"reload_foley"], [0.44, &"reload_mag_out"], [1.0, &"reload_foley"], [1.5, &"reload_mag_in"], [2.02, &"reload_foley"]]
	return a


static func empty() -> RefCounted:
	var a := new()
	var g := L.LEFT_WRIST_GRIP
	var m := L.LEFT_WRIST_MAG
	var back := Vector3(0.0, 0.0, L.BOLT_TRAVEL)
	var h := L.LEFT_WRIST_HOOK + back
	var pull := Vector3(-0.004, 0.0, 0.023)
	a.length = EMPTY_LENGTH
	a.gun_move = [[0.0, Vector3.ZERO], [0.3, Vector3(-0.058, 0.062, 0.010), Ease.OVER], [0.46, Vector3(-0.058, 0.060, 0.010)],
		[0.58, Vector3(-0.054, 0.048, 0.012), Ease.OUT], [1.0, Vector3(-0.058, 0.064, 0.010)], [1.56, Vector3(-0.058, 0.060, 0.010)],
		[1.7, Vector3(-0.056, 0.076, 0.006), Ease.OUT], [1.86, Vector3(-0.056, 0.060, 0.010)],
		[2.12, Vector3(-0.012, 0.024, 0.008), Ease.OVER], [2.3, Vector3(-0.012, 0.02, 0.038)], [2.36, Vector3(-0.012, 0.02, 0.04)],
		[2.43, Vector3(-0.012, 0.028, -0.008), Ease.OUT], [2.58, Vector3(-0.01, 0.018, 0.006)], [2.83, Vector3(0.006, -0.008, 0.0)], [3.0, Vector3.ZERO]]
	a.gun_turn = [[0.0, Vector3.ZERO], [0.3, Vector3(13, 9, -30), Ease.OVER], [0.46, Vector3(11, 10, -33)],
		[0.6, Vector3(7, 9, -24), Ease.OUT], [1.0, Vector3(15, 7, -32)], [1.56, Vector3(12, 9, -29)],
		[1.7, Vector3(19, 8, -35), Ease.OUT], [1.86, Vector3(13, 8, -28)],
		[2.12, Vector3(8, 11, -13), Ease.OVER], [2.3, Vector3(6, 14, -10)], [2.36, Vector3(6, 14, -9)],
		[2.43, Vector3(12, 8, -19), Ease.OUT], [2.58, Vector3(6, 7, -11)], [2.83, Vector3(-2.5, -1.5, 5)], [3.0, Vector3.ZERO]]
	a.hand_move = [[0.0, g], [0.1, g + Vector3(-0.035, -0.025, 0.015), Ease.IN], [0.28, m + Vector3(-0.04, -0.012, 0.012)],
		[0.38, m, Ease.OUT], [0.45, m + Vector3(0.0, 0.006, 0.0)],
		[0.53, m + Vector3(-0.002, -0.038, -0.006), Ease.IN], [0.68, m + Vector3(-0.035, -0.13, 0.015)],
		[0.9, m + Vector3(-0.13, -0.26, 0.05)], [1.15, m + Vector3(-0.11, -0.22, 0.02)],
		[1.44, m + Vector3(-0.018, -0.08, -0.016), Ease.OUT], [1.56, m + Vector3(-0.002, -0.034, -0.006)],
		[1.68, m + Vector3(0.0, 0.005, 0.001), Ease.IN], [1.78, m + Vector3(0.0, -0.002, 0.0)],
		[1.9, m + Vector3(-0.06, -0.02, 0.01)], [2.12, h, Ease.OUT], [2.17, h],
		[2.3, h + pull, Ease.OUT], [2.36, h + pull], [2.47, h + Vector3(-0.035, -0.008, 0.035), Ease.OUT],
		[2.76, g + Vector3(-0.012, -0.01, -0.012)], [2.92, g, Ease.OUT]]
	a.hand_turn = [[0.0, Vector3.ZERO], [0.1, Vector3(8, 0, -14)], [0.28, Vector3(-8, 0, 10)], [0.38, Vector3.ZERO, Ease.OUT],
		[0.45, Vector3(-4, 0, -3)], [0.53, Vector3(8, 0, 4)], [0.68, Vector3(22, 0, 18)], [0.9, Vector3(38, 0, 34)],
		[1.15, Vector3(28, 0, 24)], [1.44, Vector3(-9, 0, -7), Ease.OUT], [1.56, Vector3(-6, 0, -2)], [1.68, Vector3.ZERO, Ease.IN],
		[1.9, Vector3(4, 8, 10)], [2.12, Vector3.ZERO], [2.3, Vector3(0, 0, -6)], [2.36, Vector3(0, 0, -6)],
		[2.47, Vector3(10, -12, 14), Ease.OUT], [2.76, Vector3(-6, 0, -5)], [2.92, Vector3.ZERO]]
	a.bolt = [[0.0, L.BOLT_TRAVEL], [2.17, L.BOLT_TRAVEL], [2.3, L.BOLT_TRAVEL + pull.z, Ease.OUT],
		[2.36, L.BOLT_TRAVEL + pull.z], [2.4, 0.0, Ease.IN]]
	a.shapes = [[0.0, Hand.GRIP], [0.18, Hand.MAG], [1.92, Hand.HOOK], [2.54, Hand.GRIP]]
	a.carry = Vector2(0.42, 1.8)
	a.sounds = [[0.02, &"reload_foley"], [0.44, &"reload_mag_out"], [1.1, &"reload_foley"], [1.65, &"reload_mag_in"],
		[2.2, &"reload_bolt"], [2.6, &"reload_foley"]]
	return a


func shape_at(time: float) -> int:
	var shape: int = Hand.GRIP
	for key: Array in shapes:
		if time >= key[0]:
			shape = key[1]
	return shape


## The value of a track at a time. Works for numbers and vectors.
static func sample(track: Array, time: float) -> Variant:
	if time <= track[0][0]:
		return track[0][1]
	for i in range(1, track.size()):
		var next: Array = track[i]
		if time < next[0]:
			var last: Array = track[i - 1]
			var share := (time - float(last[0])) / (float(next[0]) - float(last[0]))
			return lerp(last[1], next[1], _curve(share, next[2] if next.size() > 2 else Ease.SMOOTH))
	return track[-1][1]


static func _curve(x: float, kind: int) -> float:
	match kind:
		Ease.IN:
			return x * x * (0.4 + 0.6 * x)
		Ease.OUT:
			return 1.0 - (1.0 - x) * (1.0 - x) * (1.0 - x)
		Ease.OVER:
			# Arrive, go a little past, and come back.
			var back := x - 1.0
			return 1.0 + back * back * (2.4 * back + 1.4)
	return x * x * (3.0 - 2.0 * x)
