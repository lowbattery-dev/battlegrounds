class_name BattleMap
extends Node3D
## A map that matches are fought on. Besides looking like somewhere, it knows the places that matter: where
## people may appear, what they can hide behind, the bomb sites and zones, and where feet can go.
## Each map extends this and fills everything in before its _ready ends.


## A place to appear, looking the way it faces. side is the team that starts there, or Teams.NONE for a
## place anyone may come back at.
class Spawn:
	var at := Transform3D.IDENTITY
	var side: int = Teams.NONE


## Something to hide behind. Feet go at "at"; the danger is towards "faces" (flat, one long).
class Cover:
	var at := Vector3.ZERO
	var faces := Vector3.FORWARD
	## Low cover hides a crouched body, and is fired over standing. Tall cover is leaned round.
	var low: bool = true
	## Where to stand to shoot past tall cover.
	var peek := Vector3.ZERO


## A named box of ground: a bomb site or a zone. "at" is the middle of its floor.
class Area:
	var title: String = ""
	var at := Vector3.ZERO
	var size := Vector3(6.0, 3.0, 6.0)

	func holds(point: Vector3) -> bool:
		var off := point - at
		return absf(off.x) <= size.x * 0.5 and absf(off.z) <= size.z * 0.5 and off.y > -0.5 and off.y < size.y


var title: String = ""
var spawns: Array[Spawn] = []
var covers: Array[Cover] = []
var sites: Array[Area] = []
var zones: Array[Area] = []
## Everything that can be walked on, for bots.
var region: NavigationRegion3D
## A picture from straight above, north (-Z) up, and the piece of ground it shows (x and z in metres).
var plan: Texture2D
var plan_rect := Rect2(-40.0, -30.0, 80.0, 60.0)
## Nobody should ever get below this. If they do, they die.
var floor_limit: float = -10.0
