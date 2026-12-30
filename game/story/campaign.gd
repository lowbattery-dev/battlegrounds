class_name Campaign
extends RefCounted
## The five levels: which are open and won, the last checkpoint of each, and the difficulty, kept on this PC.
## The file is written beside itself first and then moved, so a power cut cannot leave half a save.

const LEVELS: Array[Dictionary] = [
	{"title": "Low Tide", "script": "res://story/levels/level1/level1.gd"},
	{"title": "Cut the Line", "script": "res://story/levels/level2/level2.gd"},
	{"title": "Long Night", "script": "res://story/levels/level3/level3.gd"},
	{"title": "Glasshouse", "script": "res://story/levels/level4/level4.gd"},
	{"title": "Breakwater", "script": "res://story/levels/level5/level5.gd"},
]

var path: String = "user://story.cfg"
var unlocked: int = 1
var difficulty: int = BotSkill.Level.REGULAR
## The owner's switch: every built level is open, won or not.
var open_all: bool = false
## Level number to its checkpoint state.
var checkpoints := {}
## Level number to how it went the last time it was won: {seconds, shots, pages, of}.
var done := {}


func _init(file_path: String = "user://story.cfg") -> void:
	path = file_path
	var file := ConfigFile.new()
	if file.load(path) != OK and file.load(path + ".new") != OK:
		return
	unlocked = clampi(int(file.get_value("story", "unlocked", 1)), 1, LEVELS.size())
	difficulty = clampi(int(file.get_value("story", "difficulty", BotSkill.Level.REGULAR)), 0, BotSkill.Level.ELITE)
	open_all = bool(file.get_value("story", "open_all", false))
	var kept: Variant = file.get_value("story", "checkpoints", {})
	if kept is Dictionary:
		checkpoints = kept
	var won: Variant = file.get_value("story", "done", {})
	if won is Dictionary:
		done = won


func save() -> Error:
	var file := ConfigFile.new()
	file.set_value("story", "unlocked", unlocked)
	file.set_value("story", "difficulty", difficulty)
	file.set_value("story", "open_all", open_all)
	file.set_value("story", "checkpoints", checkpoints)
	file.set_value("story", "done", done)
	var result := file.save(path + ".new")
	if result != OK:
		return result
	return DirAccess.rename_absolute(path + ".new", path)


## Is there such a level yet?
func built(number: int) -> bool:
	return ResourceLoader.exists(LEVELS[number - 1].script)


## Is this level (from 1) open and built?
func ready_to_play(number: int) -> bool:
	return (number <= unlocked or open_all) and built(number)


## A mission ready to be added to the tree. "resume" starts at its last checkpoint.
func start(number: int, resume: bool = false) -> Mission:
	var mission: Mission = (load(LEVELS[number - 1].script) as GDScript).new()
	mission.difficulty = difficulty
	if resume and checkpoints.has(number):
		mission.checkpoint_state = checkpoints[number].duplicate(true)
	mission.saved.connect(func(state: Dictionary) -> void:
		checkpoints[number] = state
		save())
	mission.finished.connect(func() -> void:
		unlocked = clampi(maxi(unlocked, number + 1), 1, LEVELS.size())
		done[number] = mission.result()
		checkpoints.erase(number)
		save())
	return mission
