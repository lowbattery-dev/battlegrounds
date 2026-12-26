class_name Teams
extends Object
## The two sides of a match. 0 is nobody's side: on the test range everyone is on their own.

const NONE := 0
const LANTERN := 1
const CORVANE := 2

const NAMES: Array[String] = ["", "Lantern", "Corvane"]
## For names, icons and markers on the screen, seen from the player: own side, other side.
const OWN_COLOR := Color("7fb4e6")
const ENEMY_COLOR := Color("e2603f")


static func other(team: int) -> int:
	return CORVANE if team == LANTERN else LANTERN


static func friends(a: Fighter, b: Fighter) -> bool:
	return a != null and b != null and (a == b or (a.team != NONE and a.team == b.team))
