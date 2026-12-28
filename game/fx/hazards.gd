class_name Hazards
extends Object
## Things on a map that break or blow up. A map places each with one line:
##   Hazards.drum(map, at, turn)            a fuel drum standing on the floor at "at" (turn in radians)
##   Hazards.bottle(map, at, turn)          two gas bottles chained together, their backs (-z) to a wall
##   Hazards.pane(map, transform, size)     a pane of dirty glass: transform is its middle (x across,
##                                          y up, z out of it), size is width and height in metres
## A drum that is shot leaks burning petrol and goes up after a few seconds (at once when hit hard):
## it hurts like a sticky grenade, sets off its neighbours, and the kill belongs to who shot it. A
## bottle hit at the valve races off like a rocket and bangs. A pane takes one hole, then shatters.
## Hazards.reset(map) makes everything whole again for a new round. Kill replays show what they did
## (match/replay.gd). Nothing here costs anything while nothing happens.

const GROUP := &"hazards"
const Drum := preload("res://fx/hazard_drum.gd")
const Bottle := preload("res://fx/hazard_bottle.gd")
const Pane := preload("res://fx/hazard_pane.gd")


static func drum(map: Node3D, at: Vector3, turn: float = 0.0) -> Node3D:
	var thing := Drum.new()
	thing.position = at
	thing.rotation.y = turn
	map.add_child(thing)
	return thing


static func bottle(map: Node3D, at: Vector3, turn: float = 0.0) -> Node3D:
	var rack := Bottle.rack()
	rack.position = at
	rack.rotation.y = turn
	map.add_child(rack)
	return rack


static func pane(map: Node3D, transform: Transform3D, size: Vector2) -> Node3D:
	var thing := Pane.new()
	thing.transform = transform
	thing.size = size
	map.add_child(thing)
	return thing


## One of each, whole and broken, so that nothing is made ready in the middle of a fight. No sound.
static func trials(into: Node, at: Vector3) -> Array[Node]:
	var made: Array[Node] = []
	for i in 2:
		var thing := Drum.new()
		thing.position = at + Vector3(i - 0.5, -0.5, 0.0)
		into.add_child(thing)
		thing.burnt_look(i == 1)
		made.append(thing)
	var glass := Pane.new()
	glass.position = at
	glass.size = Vector2(0.5, 0.5)
	into.add_child(glass)
	glass.ghost()
	made.append(glass)
	var rack := Bottle.rack()
	rack.position = at + Vector3.DOWN * 0.3
	into.add_child(rack)
	made.append(rack)
	for node in made:
		node.remove_from_group(GROUP)
		for child in node.get_children():
			child.remove_from_group(GROUP)
	return made


## Everything on this map whole again.
static func reset(map: Node) -> void:
	for thing: Node in map.get_tree().get_nodes_in_group(GROUP):
		if map.is_ancestor_of(thing):
			thing.call(&"reset")


## Something went off: whatever stands near feels it, and what it sets off belongs to "by".
static func blasted(tree: SceneTree, at: Vector3, radius: float, by: Node) -> void:
	for thing: Node in tree.get_nodes_in_group(GROUP):
		thing.call(&"blast", at, radius, by)


## A blade swung by someone: a pane within reach in front breaks.
static func slashed(tree: SceneTree, eye: Vector3, ahead: Vector3) -> void:
	for thing: Node in tree.get_nodes_in_group(GROUP):
		thing.call(&"slash", eye, ahead)


## For a kill replay: show everything as it was "ago" seconds ago; "step" is how far the replay moved.
static func show_past(tree: SceneTree, ago: float, step: float) -> void:
	for thing: Node in tree.get_nodes_in_group(GROUP):
		thing.call(&"show_at", Fx.now - ago, step)


## The replay is over: everything as it is now.
static func show_now(tree: SceneTree) -> void:
	for thing: Node in tree.get_nodes_in_group(GROUP):
		thing.call(&"show_live")


## Something about to blow up within "within" metres of a point: where it is, or INF. For bots.
static func danger(tree: SceneTree, at: Vector3, within: float) -> Vector3:
	for thing: Node in tree.get_nodes_in_group(GROUP):
		var spot: Vector3 = thing.call(&"threat")
		if spot != Vector3.INF and spot.distance_to(at) < within:
			return spot
	return Vector3.INF


## A whole drum or bottle close to a point, for a bot that would set it off under somebody.
static func target_near(tree: SceneTree, at: Vector3, within: float) -> Vector3:
	for thing: Node in tree.get_nodes_in_group(GROUP):
		var spot: Vector3 = thing.call(&"tempting")
		if spot != Vector3.INF and spot.distance_to(at) < within:
			return spot
	return Vector3.INF
