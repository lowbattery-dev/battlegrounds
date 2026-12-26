class_name Spawner
extends RefCounted
## Chooses where people come back. Every spawn on the map is scored: near living team mates is good, near
## enemies is bad, a spot an enemy can see is used only when nothing else is left, and recent deaths near
## it count against it. Sides swap by themselves when a team pushes in.

## Closer than this to anyone and the spot is taken.
const TAKEN := 1.3
## A spot just given out stays taken for this long, so two people never land on it together.
const CLAIM_SECONDS := 1.5
const ENEMY_NEAR := 24.0
const FRIEND_NEAR := 30.0
const DEATH_NEAR := 10.0
const DEATH_MEMORY := 12.0
## Past this nobody is counted as able to see a spot.
const SIGHT := 90.0
## Spots within this much of the best count as equally good.
const CLOSE := 0.6
## Less open ground than this ahead and they are turned round.
const NOSE_ROOM := 4.0
## When turning them, open ground counts up to this far, and facing the middle counts this many metres.
const LOOK_ENOUGH := 14.0
const LOOK_INWARD := 8.0
## The best few are picked among by chance, so a spot cannot be learned and waited at.
const CHOICES := 3

var map: BattleMap
var clock: float = 0.0
## The middle of the map, as the spawns have it.
var _middle := Vector3.ZERO
## Where and when people died: [position, time, their team].
var _deaths: Array = []
var _claimed: Dictionary[int, float] = {}
var _rng := RandomNumberGenerator.new()


func _init(on_map: BattleMap, random_seed: int = 0) -> void:
	map = on_map
	for spawn in map.spawns:
		_middle += spawn.at.origin / map.spawns.size()
	if random_seed != 0:
		_rng.seed = random_seed
	else:
		_rng.randomize()


func note_death(at: Vector3, team: int) -> void:
	_deaths.append([at, clock, team])
	while not _deaths.is_empty() and clock - _deaths[0][1] > DEATH_MEMORY:
		_deaths.pop_front()


## A place for "who" to come back at. "everyone" is all fighters, living or not. The cheap part of the score
## sorts the spots; sight, which costs rays, is then asked only until enough unseen ones are found.
func pick(who: Fighter, everyone: Array[Fighter]) -> Transform3D:
	var space := map.get_world_3d().direct_space_state
	var ranked: Array = []
	for i in map.spawns.size():
		if not _taken(i, map.spawns[i].at.origin, who, everyone):
			ranked.append([score(i, who, everyone), i])
	if ranked.is_empty():
		return _beside(map.spawns[_rng.randi() % map.spawns.size()].at)
	ranked.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	var best: Array = []
	for entry: Array in ranked:
		if not seen(space, map.spawns[entry[1]].at.origin, who, everyone):
			if best.size() > 0 and best[0][0] - entry[0] >= CLOSE:
				break
			best.append(entry)
			if best.size() == CHOICES:
				break
	# Nothing is out of sight: the best of the rest.
	var chosen: int = ranked[0][1] if best.is_empty() else best[_rng.randi() % best.size()][1]
	_claimed[chosen] = clock + CLAIM_SECONDS
	return _facing_open(space, map.spawns[chosen].at)


## Can any living enemy see someone standing at "spot"?
func seen(space: PhysicsDirectSpaceState3D, spot: Vector3, who: Fighter, everyone: Array[Fighter]) -> bool:
	for other in everyone:
		if other != who and not other.down and not Teams.friends(who, other) and spot.distance_to(other.global_position) < SIGHT \
				and can_see(space, other.eyes(), spot):
			return true
	return false


## Opening places: each team on its own side, one person to a spot.
func opening(team: int) -> Transform3D:
	var free: Array[int] = []
	for i in map.spawns.size():
		if map.spawns[i].side == team and not _claimed.get(i, -1.0) > clock:
			free.append(i)
	if free.is_empty():
		for i in map.spawns.size():
			if map.spawns[i].side == team:
				return _beside(map.spawns[i].at)
		return map.spawns[_rng.randi() % map.spawns.size()].at
	var chosen := free[_rng.randi() % free.size()]
	_claimed[chosen] = clock + CLAIM_SECONDS
	return _facing_open(map.get_world_3d().direct_space_state, map.spawns[chosen].at)


func forget_claims() -> void:
	_claimed.clear()


## How good a spot is, leaving aside who can see it.
func score(index: int, who: Fighter, everyone: Array[Fighter]) -> float:
	var spawn := map.spawns[index]
	var spot := spawn.at.origin
	var friend := INF
	var enemy := INF
	for other in everyone:
		if other == who or other.down:
			continue
		var distance := spot.distance_to(other.global_position)
		if Teams.friends(who, other):
			friend = minf(friend, distance)
		else:
			enemy = minf(enemy, distance)
	var total := 0.0
	if friend < INF:
		total += 1.5 * clampf(1.0 - (friend - 4.0) / FRIEND_NEAR, 0.0, 1.0)
	if enemy < INF:
		total -= 4.0 * clampf(1.0 - enemy / ENEMY_NEAR, 0.0, 1.0)
		# Further is a little better even when nobody is close.
		total += 0.5 * clampf(enemy / 50.0, 0.0, 1.0)
	if spawn.side == who.team:
		total += 0.4
	elif spawn.side != Teams.NONE:
		total -= 0.3
	for death: Array in _deaths:
		var near := 1.0 - spot.distance_to(death[0]) / DEATH_NEAR
		var age: float = 1.0 - (clock - death[1]) / DEATH_MEMORY
		if near > 0.0 and age > 0.0:
			total -= near * age * (1.5 if death[2] == who.team else 0.5)
	return total


## Could someone with their eyes at "from" see a body standing at "spot"?
static func can_see(space: PhysicsDirectSpaceState3D, from: Vector3, spot: Vector3) -> bool:
	for height: float in [1.6, 1.0, 0.45]:
		var query := PhysicsRayQueryParameters3D.create(from, spot + Vector3.UP * height, 1)
		if space.intersect_ray(query).is_empty():
			return true
	return false


func _taken(index: int, spot: Vector3, who: Fighter, everyone: Array[Fighter]) -> bool:
	if _claimed.get(index, -1.0) > clock:
		return true
	for other in everyone:
		if other != who and not other.down and other.global_position.distance_to(spot) < TAKEN:
			return true
	return false


## Every spot is taken: step off to one side of one.
func _beside(at: Transform3D) -> Transform3D:
	var angle := _rng.randf() * TAU
	at.origin += Vector3(cos(angle), 0.0, sin(angle)) * TAKEN
	return at


## Nobody comes back with their nose to a wall or gazing off the edge of the map: if the way they would face
## is blocked close by or leads away from everything, turn them to an open way towards the middle.
func _facing_open(space: PhysicsDirectSpaceState3D, at: Transform3D) -> Transform3D:
	var from := at.origin + Vector3.UP * 1.5
	var inward := (_middle - at.origin) * Vector3(1.0, 0.0, 1.0)
	inward = inward.normalized()
	if (-at.basis.z).dot(inward) > 0.0 and _open_length(space, from, at.basis) >= NOSE_ROOM:
		return at
	var best := -INF
	for turn in 16:
		var basis := Basis(Vector3.UP, TAU * turn / 16.0)
		var worth := minf(_open_length(space, from, basis), LOOK_ENOUGH) + (-basis.z).dot(inward) * LOOK_INWARD
		if worth > best:
			best = worth
			at.basis = basis
	return at


func _open_length(space: PhysicsDirectSpaceState3D, from: Vector3, facing: Basis) -> float:
	# Fences stop people and not bullets, and are no view either.
	var hit := space.intersect_ray(PhysicsRayQueryParameters3D.create(from, from - facing.z * SIGHT, 1 | MapKit.BOUNDS))
	return SIGHT if hit.is_empty() else from.distance_to(hit.position)
