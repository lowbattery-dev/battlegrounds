class_name StreakCall
extends Node
## The player calling a reward: keys 4 to 6, the gun goes down, the left hand lifts a handset or a tablet
## for a moment, and the gun comes back. It can be broken off. Also the map for picking spots, and the
## handing over of the eyes to the little car or the helicopter's gun.

const SECONDS := 1.2
const KEYS: Array[StringName] = [&"streak_1", &"streak_2", &"streak_3"]
## These need a place picked on the map first.
const ON_MAP: Array[StringName] = [&"mortar", &"firewall"]

var keeper: Streaks
## What is being called, and how far along; "" when nothing is.
var id: StringName = &""
var time := 0.0
## The thing the player is looking out of, or null.
var away: StreakThing

var picker: MapPicker
var _hands := StreakHands.new()
var _was_scripted := false
var _stick_taken := false


func _init(of: Streaks) -> void:
	keeper = of
	picker = MapPicker.new(of)
	picker.picked.connect(_on_picked)
	picker.dropped.connect(break_off)
	add_child(picker)


func busy() -> bool:
	return id != &"" or away != null


## Start calling one. False if it is not to hand just now.
func ask(what: StringName) -> bool:
	var player := keeper.game.player
	if busy() or not keeper.fighting() or player.down or player.frozen or player.hands_busy() \
			or not keeper.held(player).has(what):
		Sfx.play(&"ui_move")
		return false
	id = what
	time = 0.0
	player.weapon.cancel_reload()
	_hands.raise(player, &"tablet" if what in ON_MAP else &"handset")
	StreakSound.play(&"radio_on")
	return true


## Put it away unused.
func break_off() -> void:
	if away:
		end_away()
	if id == &"":
		return
	id = &""
	_end_hands()


func _end_hands() -> void:
	var player := keeper.game.player
	picker.shut()
	_take_stick(false)
	_hands.lower(player)
	if not player.down:
		player.weapon.state = Weapon.State.STOWED
		player.weapon.raise()


func _physics_process(delta: float) -> void:
	var player := keeper.game.player
	if not player.scripted or _stick_taken:
		for i in KEYS.size():
			if Input.is_action_just_pressed(KEYS[i]) and i < player.kit.streaks.size():
				if id == player.kit.streaks[i]:
					break_off()
				else:
					ask(player.kit.streaks[i])
	if id == &"":
		return
	if player.down or not keeper.fighting() or _wants_out(player):
		break_off()
		return
	# Both hands are spoken for.
	player.weapon.state = Weapon.State.STOWED
	player.throw_left = 0.05
	_hands.keep(player, time)
	if picker.visible:
		return
	time += delta
	if time >= SECONDS:
		_done()


## A shot, a cut or a change of weapon means they thought better of it.
func _wants_out(player: Player) -> bool:
	if picker.visible:
		return false
	for action: StringName in [&"melee", &"weapon_1", &"weapon_2", &"weapon_3", &"grenade"]:
		if player.just_pressed(action):
			return true
	return false


func _done() -> void:
	var player := keeper.game.player
	if id in ON_MAP:
		_take_stick(true)
		picker.open(id)
		return
	var called := id
	var spots := PackedVector3Array()
	var way := -player.view().basis.z
	if called == &"sentry":
		# It goes where a gadget would.
		var found := Gadget.spot(player, &"sensor")
		if not found.ok:
			GearSound.play(&"no_fit", -6.0)
			break_off()
			return
		spots.append((found.at as Transform3D).origin)
		way = -(found.at as Transform3D).basis.z
	id = &""
	_end_hands()
	StreakSound.play(&"radio_off")
	keeper.launch(called, player, spots, way)


func _on_picked(spots: PackedVector3Array, way: Vector3) -> void:
	var called := id
	id = &""
	_end_hands()
	StreakSound.play(&"radio_off")
	keeper.launch(called, keeper.game.player, spots, way)


## The player's body stands still while something else has the keys and the mouse.
func _take_stick(taken: bool) -> void:
	if taken == _stick_taken:
		return
	var player := keeper.game.player
	_stick_taken = taken
	if taken:
		_was_scripted = player.scripted
		player.scripted = true
		player.script_buttons.clear()
		player.script_move = Vector2.ZERO
	else:
		player.scripted = _was_scripted
		player.script_buttons.clear()
		player.script_move = Vector2.ZERO


## Look through "camera", which belongs to "thing", until it is over.
func begin_away(thing: StreakThing, camera: Camera3D) -> void:
	away = thing
	_take_stick(true)
	keeper.game.player.rig.visible = false
	camera.current = true


func end_away() -> void:
	if away == null:
		return
	away = null
	var player := keeper.game.player
	_take_stick(false)
	player.rig.visible = true
	player.camera.current = true
