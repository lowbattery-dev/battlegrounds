class_name MatchSetup
extends RefCounted
## What the player chose before a match: mode, map, difficulty, team size and length. Remembered on this PC.

const PATH := "user://match.cfg"
const MODES: Array[String] = ["Team Deathmatch"]
const DIFFICULTIES: Array[String] = ["Recruit", "Regular", "Veteran", "Elite"]
const LENGTHS: Array[String] = ["Short", "Normal", "Long"]
## Kills to win and minutes on the clock, for each length.
const KILLS: Array[int] = [30, 50, 75]
const MINUTES: Array[int] = [5, 8, 10]
const POINTS_PER_KILL := 100

var mode: int = 0
var map: int = 0
var difficulty: int = 1
var team_size: int = 5
var length: int = 1
## The player's team. Teams.NONE picks one by chance when the match starts.
var side: int = Teams.NONE


func score_limit() -> int:
	return KILLS[length] * POINTS_PER_KILL


func seconds() -> float:
	return MINUTES[length] * 60.0


func length_words() -> String:
	return "%s  \u00b7  %d kills or %d minutes" % [LENGTHS[length], KILLS[length], MINUTES[length]]


func copy() -> MatchSetup:
	var other := MatchSetup.new()
	for key: String in ["mode", "map", "difficulty", "team_size", "length", "side"]:
		other.set(key, get(key))
	return other


static func saved() -> MatchSetup:
	var setup := MatchSetup.new()
	var file := ConfigFile.new()
	if not Settings.read_only and file.load(PATH) == OK:
		var wanted: int = file.get_value("match", "map", setup.map)
		setup.map = wanted if MatchMaps.is_there(wanted) else 0
		setup.difficulty = clampi(file.get_value("match", "difficulty", setup.difficulty), 0, DIFFICULTIES.size() - 1)
		setup.team_size = clampi(file.get_value("match", "team_size", setup.team_size), 1, 6)
		setup.length = clampi(file.get_value("match", "length", setup.length), 0, LENGTHS.size() - 1)
	return setup


func save() -> void:
	if Settings.read_only:
		return
	var file := ConfigFile.new()
	for key: String in ["map", "difficulty", "team_size", "length"]:
		file.set_value("match", key, get(key))
	file.save(PATH)
