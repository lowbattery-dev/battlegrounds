class_name ObjectiveMatch
extends Match
## What the modes with a place to fight over share: markers for the screen, news for the announcer, points
## and medals for the work done there, and a team's director told who plans for its bots.

## Something the announcer should tell the player's team (the event's name in the lines).
signal news(event: StringName, urgent: bool)
## A short medal for the player, shown under the crosshair.
signal medal(words: String)


## A place shown on the screen and the map: a letter, what to do there, and how far somebody is at it.
class Mark:
	var at := Vector3.ZERO
	var letter := ""
	var verb := ""
	var tint := Color.WHITE
	## 0 to 1 while somebody is at work there; below zero shows no ring.
	var progress: float = -1.0
	## Beating red: somebody is taking it from you.
	var alarm: bool = false


## The places to show the player now.
func marks() -> Array[Mark]:
	return []


## The player's job in one line, for the countdown.
func job_words() -> String:
	return ""


## The fighter the screen is seen from: the player, or the team mate being watched.
func viewed() -> Fighter:
	return player


func say(event: StringName, urgent: bool = false) -> void:
	news.emit(event, urgent)


## "planted" becomes planted_ours or planted_theirs, seen from the player.
func say_sides(event: String, team: int, urgent: bool = true) -> void:
	say(StringName("%s_%s" % [event, "ours" if team == player.team else "theirs"]), urgent)


## Points for work done at the place, and the word for it on screen.
func award(who: Fighter, points: int, reason: String) -> void:
	who.score += points
	if who == player:
		Events.score_popup.emit(points, reason)


func alive(team: int) -> Array[Fighter]:
	var found: Array[Fighter] = []
	for who in fighters:
		if who.team == team and not who.down:
			found.append(who)
	return found


## The director of a team's bots, or nothing when the simple bots stand in.
func director_of(team: int) -> TeamDirector:
	if not BotSource.real():
		return null
	var world := BotWorld.of(map)
	if world.map != map:
		world.use_map(map)
	return world.director(team)


## Give every bot the head that keeps its mind on the place (bots/goal_brain.gd).
func fit_heads() -> void:
	for who in fighters:
		if who is Bot:
			var head := preload("res://bots/goal_brain.gd").new(who)
			(who as Bot).brain = head


## The floor under a point, or the point itself.
func floor_under(at: Vector3, from: float = 1.2) -> Vector3:
	var space := map.get_world_3d().direct_space_state
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(at + Vector3.UP * from, at + Vector3.DOWN * 4.0, 1))
	return at if hit.is_empty() else hit.position
