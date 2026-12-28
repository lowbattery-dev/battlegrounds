class_name BotStreaks
extends RefCounted
## How bots use rewards: which three they carry, when they call one, and where they aim it. They only
## know where the other side was last seen or heard, and never put fire or shells near their own.

const SETS: Array = [
	[&"sweep", &"firewall", &"gunhawk"],
	[&"sweep", &"mortar", &"gunhawk"],
	[&"static", &"sentry", &"mortar"],
	[&"sweep", &"supply", &"high_sweep"],
	[&"scuttler", &"firewall", &"overwatch"],
]
## Seconds an enemy's last place is still worth shelling.
const FRESH := 9.0
## No friend this near a spot that is to be shelled or burned.
const CLEAR_OF_FRIENDS := 10.0

var keeper: Streaks
var _picks: Dictionary[Fighter, Array] = {}
var _due: Dictionary[Fighter, float] = {}
var _think := 0.0


func _init(of: Streaks) -> void:
	keeper = of


func picks(who: Fighter) -> Array[StringName]:
	if not _picks.has(who):
		var chosen: Array[StringName] = []
		chosen.assign(who.kit.streaks if not who.kit.streaks.is_empty() else SETS[randi() % SETS.size()])
		_picks[who] = chosen
	var out: Array[StringName] = []
	out.assign(_picks[who])
	return out


## Earned one: a good bot uses it quickly, a poor one takes a while.
func got(who: Fighter) -> void:
	var grade: float = (who as Bot).skill.grade if who is Bot else 1.0
	_due[who] = keeper.play_clock() + randf_range(1.0, 3.0) + maxf(2.0 - grade, 0.0) * 4.0


func tick(delta: float) -> void:
	_think -= delta
	if _think > 0.0:
		return
	_think = 0.5
	for who: Fighter in _due.keys():
		if who.down or keeper.play_clock() < _due[who]:
			continue
		var has: Array = keeper.held(who)
		if has.is_empty():
			_due.erase(who)
			continue
		var id: StringName = has[0]
		var spots := PackedVector3Array()
		var way := -who.view().basis.z
		if id == &"mortar" or id == &"firewall":
			spots = _targets(who, 3 if id == &"mortar" else 1)
			if spots.is_empty():
				continue
			way = spots[0] - who.global_position
		elif not keeper.room_for(id):
			continue
		way.y = 0.0
		keeper.launch(id, who, spots, way.normalized())
		if keeper.held(who).is_empty():
			_due.erase(who)
		else:
			_due[who] = keeper.play_clock() + randf_range(2.0, 6.0)


## Where the other side was lately, away from friends. Empty when there is nothing worth it.
func _targets(who: Fighter, wanted: int) -> PackedVector3Array:
	var known: Array[Vector3] = []
	for enemy in keeper.game.fighters:
		if enemy.team == who.team:
			continue
		var at := Vector3.INF
		var card := keeper.game.card(enemy)
		if who is Bot:
			var seen: BotContact = (who as Bot).senses.contacts.get(enemy)
			if seen and seen.age((who as Bot).world.time) < FRESH:
				at = seen.at
		if at == Vector3.INF and keeper.play_clock() - card.heard_at < FRESH:
			at = card.heard_from
		if at != Vector3.INF and _clear_of_friends(who.team, at):
			known.append(at)
	var out := PackedVector3Array()
	if known.is_empty():
		return out
	known.shuffle()
	for i in wanted:
		var at: Vector3 = known[i % known.size()]
		if i >= known.size():
			at += Vector3(randf_range(-6.0, 6.0), 0.0, randf_range(-6.0, 6.0))
		out.append(at)
	return out


func _clear_of_friends(team: int, at: Vector3) -> bool:
	for mate in keeper.game.fighters:
		if mate.team == team and not mate.down and Vector2(mate.global_position.x - at.x, mate.global_position.z - at.z).length() < CLEAR_OF_FRIENDS:
			return false
	return true
