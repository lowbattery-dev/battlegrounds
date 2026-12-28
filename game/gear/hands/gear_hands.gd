extends RefCounted
## The player's hands with equipment: what is in them and how they throw it, put a gadget down and press
## the detonator. The viewmodel asks here (four lines in weapons/viewmodel/viewmodel.gd).

const Action := preload("res://weapons/viewmodel/action.gd")
const Other := preload("res://weapons/viewmodel/actions_other.gd")
const Hands := preload("res://weapons/viewmodel/hands.gd")

const E := Action.Ease
const S := Hands.Shape
## How the axe handle lies in the fist, and where the fist is on it.
const AXE_GRIP := Transform3D(Basis(Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.0, -1.0), Vector3(0.0, 1.0, 0.0)), Vector3.ZERO)
## The moment in the throw when it has left the hand.
const GONE := 0.165


static func cook(player: Player) -> Action:
	if player.gear.held != &"axe":
		return Other.cook()
	var a := Action.new()
	a.view_hands = true
	a.length = 0.4
	_touch(a, 0.0, Vector3(-0.22, -0.3, -0.3), S.FIST, Vector3(30, -20, -20))
	_touch(a, 0.3, Vector3(-0.19, -0.13, -0.37), S.FIST, Vector3(56, -16, -8), E.OUT)
	_touch(a, 0.4, Vector3(-0.19, -0.125, -0.36), S.FIST, Vector3(62, -14, -6))
	_lower(a)
	a.sound(0.02, &"reload_foley")
	return a


static func throw(player: Player) -> Action:
	if player.gear.held != &"axe":
		return Other.throw()
	var a := Action.new()
	a.view_hands = true
	a.length = Other.THROW_SECONDS
	_touch(a, 0.0, Vector3(-0.19, -0.125, -0.36), S.FIST, Vector3(62, -14, -6))
	_touch(a, 0.09, Vector3(-0.19, -0.03, -0.27), S.FIST, Vector3(104, -10, 4), E.OUT)
	_touch(a, GONE, Vector3(-0.07, -0.03, -0.5), S.FIST, Vector3(6, -14, -20), E.IN)
	_touch(a, 0.3, Vector3(-0.17, -0.19, -0.46), S.FLAT, Vector3(24, -20, -14), E.OUT)
	_touch(a, a.length, Vector3(-0.3, -0.42, -0.32), S.FLAT, Vector3(0, -20, 0))
	a.gun(0.0, Vector3(0.07, -0.09, 0.03), Vector3(-18, -16, -24))
	a.gun(0.2, Vector3(0.085, -0.1, 0.03), Vector3(-22, -20, -28))
	a.gun(0.48, Vector3.ZERO, Vector3.ZERO, E.OVER)
	return a


## Down to the ground with it and back.
static func put_down() -> Action:
	var a := Action.new()
	a.view_hands = true
	a.length = FighterGear.PLACE_SECONDS
	_touch(a, 0.0, Vector3(-0.09, -0.09, -0.36), S.BELOW, Vector3(0, -8, 0))
	_touch(a, 0.14, Vector3(-0.06, -0.055, -0.38), S.BELOW, Vector3(-6, -4, 0), E.OUT)
	_touch(a, FighterGear.PLACE_LANDS, Vector3(-0.04, -0.2, -0.46), S.BELOW, Vector3(-28, 0, 0), E.IN)
	_touch(a, a.length, Vector3(-0.22, -0.32, -0.3), S.FLAT, Vector3(-20, 0, 0))
	a.gun(0.0, Vector3(0.065, -0.08, 0.03), Vector3(-16, -14, -22))
	a.gun(FighterGear.PLACE_LANDS, Vector3(0.09, -0.13, 0.03), Vector3(-30, -18, -28))
	a.gun(a.length, Vector3.ZERO, Vector3.ZERO)
	return a


## Held up, ready to be put down.
static func ready_to_place() -> Action:
	var a := Action.new()
	a.view_hands = true
	a.length = 0.25
	_touch(a, 0.0, Vector3(-0.2, -0.3, -0.3), S.BELOW, Vector3(0, -8, 20))
	_touch(a, 0.25, Vector3(-0.09, -0.09, -0.36), S.BELOW, Vector3(0, -8, 0), E.OUT)
	_lower(a)
	return a


## Up with the detonator, a squeeze, and away.
static func press() -> Action:
	var a := Action.new()
	a.view_hands = true
	a.length = FighterGear.PRESS_SECONDS
	_touch(a, 0.0, Vector3(-0.2, -0.3, -0.3), S.BELOW, Vector3(0, -8, 16))
	_touch(a, 0.13, Vector3(-0.08, -0.075, -0.34), S.BELOW, Vector3(8, -6, 0), E.OUT)
	_touch(a, FighterGear.PRESS_LANDS, Vector3(-0.08, -0.088, -0.34), S.BELOW, Vector3(4, -6, -6), E.IN)
	_touch(a, 0.3, Vector3(-0.08, -0.08, -0.34), S.BELOW, Vector3(8, -6, 0))
	_touch(a, a.length, Vector3(-0.22, -0.32, -0.3), S.BELOW, Vector3(0, 0, 16))
	a.gun(0.0, Vector3.ZERO, Vector3.ZERO)
	a.gun(0.14, Vector3(0.06, -0.07, 0.02), Vector3(-14, -12, -18))
	a.gun(a.length, Vector3.ZERO, Vector3.ZERO)
	return a


static func _lower(a: Action) -> void:
	a.gun(0.0, Vector3.ZERO, Vector3.ZERO)
	a.gun(a.length * 0.6, Vector3(0.07, -0.085, 0.03), Vector3(-18, -15, -24), E.OUT)
	a.gun(a.length, Vector3(0.065, -0.08, 0.03), Vector3(-16, -14, -22))


static func _touch(a: Action, time: float, point: Vector3, shape: int, turn: Vector3, ease_in: int = E.SMOOTH) -> void:
	a.hand(Action.LEFT, time, point + Action.basis_of(turn) * Hands.WRISTS[shape], shape, turn, ease_in)


## Each frame: the gadget's own animations.
static func tick(view: Viewmodel, into: float) -> void:
	var gear := view.player.gear
	var wanted := &""
	var time := 0.0
	if gear.pressing >= 0.0:
		wanted = &"press"
		time = gear.pressing + into
	elif gear.placing >= 0.0:
		wanted = &"put"
		time = gear.placing + into
	elif gear.readying >= FighterGear.TAP:
		wanted = &"ready"
		time = gear.readying - FighterGear.TAP + into
	for tag: StringName in [&"press", &"put", &"ready"]:
		if tag != wanted:
			view._drop(tag)
	if wanted == &"":
		return
	var layer := view._playing(wanted)
	if layer == null:
		view._drop(&"work")
		var action: Action = press() if wanted == &"press" else (put_down() if wanted == &"put" else ready_to_place())
		layer = view._add(wanted, action, 0.0 if wanted == &"put" else 0.08)
	view._advance(layer, minf(time, layer.action.length))


## Put the right thing in the left hand, in place of the frag the viewmodel knows.
static func dress(view: Viewmodel, pose: Viewmodel.Pose) -> void:
	if view.has_meta(&"call_prop"):
		# A killstreak's handset or tablet rides in the left hand (streaks/streak_hands.gd).
		var held: Node3D = view.get_meta(&"call_prop")
		var up := view._playing(&"call")
		held.visible = up != null and pose.shape[0] == S.BELOW and up.time > 0.04
		if up:
			held.transform = view._gun.transform * Transform3D(Basis(pose.turn[0]), pose.wrist[0]) * Transform3D(Basis.IDENTITY, -Hands.WRISTS[S.BELOW])
			if held.get_meta(&"lies_flat"):
				# The tablet is held by its left edge, its screen leaned back towards the eyes.
				held.transform *= Transform3D(Basis(Vector3.RIGHT, deg_to_rad(52.0)), Vector3(0.125, 0.018, -0.012))
	var gear := view.player.gear
	var kind := &""
	var layer := view._playing(&"throw")
	var thrown := layer != null
	if layer == null:
		layer = view._playing(&"cook")
	if layer:
		kind = gear.held
	for tag: StringName in [&"press", &"put", &"ready"]:
		var found := view._playing(tag)
		if found:
			layer = found
			kind = &"clacker" if tag == &"press" else view.player.kit.gadget
			thrown = tag == &"put"
	var node: MeshInstance3D = view._grenade
	if kind == &"" or kind == &"frag":
		if node.has_meta(&"gear"):
			# Hand the frag back.
			var frag := load("res://weapons/models/m67.res") as GunModel
			node.mesh = frag.parts[&"body"]
			node.material_override = frag.skin
			view._pin.mesh = frag.parts[&"pin"]
			node.remove_meta(&"gear")
		return
	var model := Gear.model(kind)
	if node.get_meta(&"gear", &"") != kind:
		node.set_meta(&"gear", kind)
		node.mesh = model.parts[&"body"]
		node.material_override = model.skin
		view._pin.material_override = model.skin
		view._pin.mesh = model.parts.get(&"pin")
	var gone := Thrown.LEAVES if thrown and kind == gear.held else (FighterGear.PLACE_LANDS if thrown else INF)
	var shape := S.FIST if kind == &"axe" else S.BELOW
	node.visible = pose.shape[0] == shape and layer.time < gone
	view._pin.visible = node.visible and view._pin.mesh != null and kind != gear.held
	if not node.visible:
		return
	var hand := view._gun.transform * Transform3D(Basis(pose.turn[0]), pose.wrist[0])
	if kind == &"axe":
		node.transform = hand * Transform3D(Basis.IDENTITY, -Hands.WRISTS[shape]) * AXE_GRIP
		return
	if Gear.GADGETS.has(kind):
		# Stands on the palm, drawn smaller than life or it would hide the world.
		node.transform = hand * Transform3D(Basis.from_scale(Vector3.ONE * 0.6), -Hands.WRISTS[shape])
		return
	var lift := -model.grip.y if kind == &"clacker" else model.grip.y
	node.transform = hand * Transform3D(Basis.IDENTITY, -Hands.WRISTS[shape] + Vector3(0.0, lift, 0.0))
	if view._pin.mesh and layer == view._playing(&"cook"):
		var pulled := clampf((layer.time - 0.25) / 0.14, 0.0, 1.0)
		view._pin.visible = pulled < 1.0
		view._pin.transform = node.transform.translated(Vector3(0.14, 0.03, 0.02) * pulled * pulled)
