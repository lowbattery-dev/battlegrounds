extends Object
## STAND-IN ground for level 1, built from plain boxes on the south-west quay of Drydock: the slip as a
## walled lane with a chain to dive under, a ledge for the ladder and a gate; the church tower and the green
## beacon to take bearings on; hanging nets; and the small things left in the harbour office.

## The lane walls stop only the player: the friends' paths do not know about them.
const PLAYER_ONLY := 6
const START := Vector3(-28.6, 0.05, 5.8)
## The player is past each part of the lesson when north of (less than) these.
const SPRINT_Z := 4.4
const CHAIN_Z := 1.2
const LEDGE_Z := -2.6
const TOP := Vector3(-28.6, 0.05, -4.6)
const GATE := Vector3(-28.6, 1.3, -6.2)
const TOWER := Vector3(-14.0, 17.0, -55.0)
const BEACON := Vector3(-44.0, 5.5, -2.0)
const DESK := Vector3(-3.0, 0.95, 12.0)

const STONE := Color("6e6f6a")
const IRON := Color("3a3530")
const WOOD := Color("7a6448")


## Returns the gate, so the level can open it.
static func build(stage: StoryStage, keep: Node3D) -> Node3D:
	# The lane: two walls, the chain (a low bar with a plate over it) and the ladder's ledge.
	for x: float in [-30.4, -26.8]:
		var side := stage.box(Vector3(x, 1.4, 0.3), Vector3(0.4, 2.8, 13.0), STONE, true, keep) as StaticBody3D
		side.collision_layer = 1 << (PLAYER_ONLY - 1)
		# Waist high to the eye, so the landmarks show; higher to the body, so nobody climbs out.
		_cut_down(side, 2.8, 1.1)
	stage.box(Vector3(-28.6, 1.9, CHAIN_Z), Vector3(3.2, 1.9, 0.5), IRON, true, keep)
	stage.box(Vector3(-28.6, 0.65, LEDGE_Z), Vector3(3.2, 1.3, 1.6), STONE, true, keep)
	for y: float in [0.3, 0.6, 0.9, 1.2]:
		stage.box(Vector3(-28.6, y, LEDGE_Z + 0.83), Vector3(0.7, 0.06, 0.05), WOOD, false, keep)
	# The tower and the beacon, far off.
	stage.box(Vector3(TOWER.x, 8.0, TOWER.z), Vector3(5.0, 16.0, 5.0), Color("55565a"), false, keep)
	stage.box(Vector3(TOWER.x, 19.0, TOWER.z), Vector3(1.6, 6.0, 1.6), Color("47484c"), false, keep)
	stage.box(Vector3(BEACON.x, 1.8, BEACON.z), Vector3(0.3, 3.6, 0.3), IRON, false, keep)
	_glow(stage.box(BEACON, Vector3(0.5, 0.5, 0.5), Color("30ff80"), false, keep), Color("30ff80"))
	# Nets hung out to dry, south of the quay.
	for x: float in [-19.0, -14.0, -9.5]:
		stage.box(Vector3(x, 1.5, 8.9), Vector3(1.8, 1.9, 0.06), Color(0.16, 0.2, 0.18), false, keep)
	# Fish boxes by the first check-in.
	for i in 3:
		stage.box(Vector3(-25.6 + i * 0.75, 0.25, -12.4), Vector3(0.7, 0.5, 0.45), WOOD, true, keep)
	# The office: a tipped chair, the kettle, the tide book, and tyre tracks north to the crane.
	stage.box(Vector3(-2.0, 0.25, 13.2), Vector3(0.5, 0.5, 0.95), WOOD, false, keep)
	stage.box(DESK + Vector3(0.45, 0.02, 0.0), Vector3(0.18, 0.22, 0.18), Color("b8bcc0"), false, keep)
	stage.box(DESK + Vector3(-0.2, -0.06, 0.0), Vector3(0.3, 0.05, 0.22), Color("27405a"), false, keep)
	for x: float in [2.6, 4.0]:
		stage.box(Vector3(x, 0.012, 2.0), Vector3(0.25, 0.004, 7.0), Color(0.07, 0.06, 0.05), false, keep)
	# The gate is bars, to see through.
	var gate := stage.box(GATE, Vector3(3.2, 2.6, 0.2), IRON, true, keep)
	_cut_down(gate, 2.6, 0.08)
	for x: float in [-1.5, -0.75, 0.0, 0.75, 1.5]:
		stage.box(Vector3(x, -0.6, 0.0), Vector3(0.08, 1.4, 0.08), IRON, false, gate)
	return gate


static func _glow(thing: Node3D, colour: Color) -> void:
	var paint := ((thing.get_child(0) as MeshInstance3D).mesh as BoxMesh).material as StandardMaterial3D
	paint.emission_enabled = true
	paint.emission = colour
	paint.emission_energy_multiplier = 3.0


## Show only the bottom of a solid box "tall" high; it stays as solid as before.
static func _cut_down(thing: Node3D, tall: float, shown: float) -> void:
	var mesh := thing.get_child(0) as MeshInstance3D
	(mesh.mesh as BoxMesh).size.y = shown
	mesh.position.y = (shown - tall) * 0.5
