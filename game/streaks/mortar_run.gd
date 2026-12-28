class_name MortarRun
extends StreakThing
## Twelve shells, four on each of three spots. Far off the tubes thump; each shell whistles down, falling
## in pitch, and is seen for its last half second. Craters keep smoking for a while after.

## From the call to the first hit.
const FLIGHT := 3.2
const EACH := 4
const SPREAD := 8.0
const BETWEEN := Vector2(0.17, 0.4)
const NEXT_SPOT := 0.7
## A shell is seen this long, from this high.
const SEEN := 0.55
const FROM := 62.0
const WHISTLE := 1.5
const SMOKES := 9.0

var spots: PackedVector3Array
## Per shell: when it lands, where, and the slant it comes in on.
var _lands := PackedFloat32Array()
var _at := PackedVector3Array()
var _from := PackedVector3Array()
var _whistled := 0
var _landed := 0
var _thumps := 0
var _age := 0.0
var _smoke_in := 0.0
var _shells: Array[Node3D] = []


func _init(of: Streaks, caller: Fighter, on: PackedVector3Array) -> void:
	super(of, caller)
	spots = on


func _build() -> void:
	var due := FLIGHT
	for spot in spots:
		for i in EACH:
			var angle := randf() * TAU
			var far := sqrt(randf()) * SPREAD * (0.35 if i == 0 else 1.0)
			var ground := keeper.ground(spot + Vector3(cos(angle) * far, 0.0, sin(angle) * far))
			_lands.append(due)
			_at.append(ground)
			_from.append(ground + Vector3(-7.0, FROM, -4.0))
			due += randf_range(BETWEEN.x, BETWEEN.y)
		due += NEXT_SPOT
	for i in 4:
		var shell := StreakModels.make(&"shell")
		shell.scale = Vector3.ONE * 1.4
		shell.visible = false
		body.add_child(shell)
		_shells.append(shell)
	at.origin = spots[0]


func threatens() -> bool:
	return _landed < _lands.size()


func flying() -> bool:
	return gone == INF and _landed < _lands.size()


func _step(delta: float) -> void:
	_age += delta
	# The far thumps of the tubes, quick, from beyond the yard.
	while _thumps < _lands.size() and _age >= 0.15 + _thumps * 0.19:
		var far := keeper.centre() + Vector3(-90.0, 8.0, 70.0)
		StreakSound.at(&"mortar_thump", far, 2.0, 60.0, randf_range(0.93, 1.07))
		_thumps += 1
	while _whistled < _lands.size() and _age >= _lands[_whistled] - WHISTLE:
		StreakSound.at(&"whistle", _at[_whistled] + Vector3.UP * 3.0, -2.0, 16.0, randf_range(0.92, 1.1))
		_whistled += 1
	while _landed < _lands.size() and _age >= _lands[_landed]:
		_hit(_at[_landed])
		_landed += 1
		at.origin = _at[mini(_landed, _at.size() - 1)]
	_smoulder(delta)
	if _landed == _lands.size() and _age > _lands[_landed - 1] + SMOKES:
		retire()


func _hit(where: Vector3) -> void:
	var up := where + Vector3.UP * 0.25
	Blast.go_off(up, StreakList.weapon(&"mortar"), by, get_world_3d())
	keeper.game.recorder.note_boom(up, StreakList.weapon(&"mortar").blast_radius)


## The craters smoke on.
func _smoulder(delta: float) -> void:
	_smoke_in -= delta
	if _smoke_in > 0.0:
		return
	_smoke_in = 0.16
	var alive: Array[int] = []
	for i in _landed:
		if _age - _lands[i] < SMOKES and _age - _lands[i] > 0.8:
			alive.append(i)
	if alive.is_empty():
		return
	var pick: int = alive[randi() % alive.size()]
	var fade := 1.0 - (_age - _lands[pick]) / SMOKES
	Fx.puff(_at[pick] + Vector3(randf_range(-0.5, 0.5), 0.15, randf_range(-0.5, 0.5)), Vector3(0.35, 1.0, 0.1),
			randf_range(1.0, 2.0), Color(0.17, 0.16, 0.15, 0.4 * fade + 0.08))


func _dress(age: float, _delta: float, _value: float) -> void:
	var used := 0
	for i in _lands.size():
		var left := _lands[i] - age
		if left <= 0.0 or left > SEEN or used >= _shells.size():
			continue
		var shell := _shells[used]
		used += 1
		var here := _at[i].lerp(_from[i], left / SEEN)
		shell.visible = true
		shell.global_transform = Transform3D(Basis.looking_at((_at[i] - _from[i]).normalized(), Vector3.RIGHT).scaled(Vector3.ONE * 1.4), here)
	for k in range(used, _shells.size()):
		_shells[k].visible = false
