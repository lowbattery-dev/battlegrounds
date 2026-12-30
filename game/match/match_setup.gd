class_name MatchSetup
extends RefCounted
## What the player chose before a match: mode, map, difficulty, team size and length. Remembered on this PC.

enum Mode { DEATHMATCH, BOMB, ZONE }

const PATH := "user://match.cfg"
const MODES: Array[String] = ["Team Deathmatch", "Bomb", "Zone"]
const DIFFICULTIES: Array[String] = ["Recruit", "Regular", "Veteran", "Elite"]
const LENGTHS: Array[String] = ["Short", "Normal", "Long"]
## What it takes to win and minutes on the clock, for each length: kills, rounds, or points held.
const KILLS: Array[int] = [30, 50, 75]
const MINUTES: Array[int] = [5, 8, 10]
const ROUNDS: Array[int] = [2, 4, 6]
const ZONE_POINTS: Array[int] = [100, 150, 250]
const POINTS_PER_KILL := 100

var mode: int = Mode.DEATHMATCH
var map: int = 0
var difficulty: int = 1
var team_size: int = 5
var length: int = 1
## The player's team. Teams.NONE picks one by chance when the match starts.
var side: int = Teams.NONE


## The score that wins: kill points, rounds, or seconds held.
func score_limit() -> int:
	match mode:
		Mode.BOMB:
			return ROUNDS[length]
		Mode.ZONE:
			return ZONE_POINTS[length]
	return KILLS[length] * POINTS_PER_KILL


func seconds() -> float:
	return MINUTES[length] * 60.0


func length_words() -> String:
	return "%s  \u00b7  %s" % [LENGTHS[length], goal_words().to_lower().trim_suffix(".")]


## What this length asks for, in one line.
func goal_words() -> String:
	match mode:
		Mode.BOMB:
			return "First to %d rounds." % ROUNDS[length]
		Mode.ZONE:
			return "First to %d points, or %d minutes." % [ZONE_POINTS[length], MINUTES[length]]
	return "First to %d kills, or %d minutes." % [KILLS[length], MINUTES[length]]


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
		setup.map = wanted if MatchMaps.for_matches(wanted) else 0
		setup.mode = clampi(file.get_value("match", "mode", setup.mode), 0, MODES.size() - 1)
		setup.difficulty = clampi(file.get_value("match", "difficulty", setup.difficulty), 0, DIFFICULTIES.size() - 1)
		setup.team_size = clampi(file.get_value("match", "team_size", setup.team_size), 1, 6)
		setup.length = clampi(file.get_value("match", "length", setup.length), 0, LENGTHS.size() - 1)
	return setup


func save() -> void:
	if Settings.read_only:
		return
	var file := ConfigFile.new()
	for key: String in ["mode", "map", "difficulty", "team_size", "length"]:
		file.set_value("match", key, get(key))
	file.save(PATH)
