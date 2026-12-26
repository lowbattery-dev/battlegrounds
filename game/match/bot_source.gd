class_name BotSource
extends Object
## The one place a match gets its bots from: the real ones when game/bots is there, else the stand-in.
## Loaded by path, so the match works either way.

const REAL := "res://bots/bot.gd"
const WORLD := "res://bots/bot_world.gd"

## Test runs given --stand-in use the simple bots even when the real ones exist.
static var stand_in_only := "--stand-in" in OS.get_cmdline_user_args()


static func real() -> bool:
	return not stand_in_only and ResourceLoader.exists(REAL)


## "guns" is only for the stand-in: real bots bring what suits their temper.
static func create(team: int, called: String, skill: int, guns: Array[WeaponData], map: BattleMap) -> Fighter:
	if real():
		return (load(REAL) as GDScript).call(&"create", team, called, skill)
	return RunnerBot.make(team, called, guns, RunnerBrain.new(map, skill, randi()))


## Hand a team's director what the match wants of it. The goals may be changed in place afterwards.
static func give_goals(map: BattleMap, team: int, goals: Array[MatchGoal]) -> void:
	if not real():
		return
	var world: Node = (load(WORLD) as GDScript).call(&"of", map)
	world.call(&"use_map", map)
	world.call(&"director", team).call(&"set_goals", goals)


## The bots' shared world outlives the match unless it is told to go.
static func release(tree: SceneTree) -> void:
	for node: Node in tree.root.get_children():
		var script := node.get_script() as Script
		if script and script.resource_path == WORLD:
			node.queue_free()
