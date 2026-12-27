class_name BotWorld
extends Node
## What all the bots of a match share: the map's paths and cover, who is fighting, the noises they make,
## each side's director, and the clock that shares out thinking. It makes itself when the first bot enters.

## Rays for looking, a tick. Past this, the rest look next tick.
const SIGHT_RAYS := 48
const THINKS := 3
## A map that brings fewer covers than this has the rest looked for.
const ENOUGH_COVERS := 40

static var _current: BotWorld

var map: BattleMap
var time: float = 0.0
var fighters: Array[Fighter] = []
var rays: int = 0
var thinks: int = 0
## Totals, for measuring.
var rays_total: int = 0
var _nav_map: RID
var _directors := {}
var _claims := {}
var _shots := {}
var _heard := {}
var _projectiles := {}
var _grounds := {}
var _covers_built: bool = false
var _rng := RandomNumberGenerator.new()


## The one for the scene "from" is in.
static func of(from: Node) -> BotWorld:
	if not is_instance_valid(_current) or _current.is_queued_for_deletion():
		_current = BotWorld.new()
		_current.name = "BotWorld"
		from.get_tree().root.add_child.call_deferred(_current)
	return _current


func _init() -> void:
	# Before the bots, so that the ray and think counts are fresh each tick.
	process_physics_priority = -10
	_rng.randomize()


func _ready() -> void:
	Events.shot_fired.connect(_on_shot)
	Events.decoy_fired.connect(_on_shot)
	Events.fighter_died.connect(_on_died)


## Say which map to fight on. Found by itself when there is only one.
func use_map(new_map: BattleMap) -> void:
	map = new_map
	_covers_built = false
	_claims.clear()
	_grounds.clear()
	_nav_map = RID()


func director(team: int) -> TeamDirector:
	if not _directors.has(team):
		_directors[team] = TeamDirector.new(team, self)
	return _directors[team]


func _physics_process(delta: float) -> void:
	time += delta
	rays_total += rays
	rays = 0
	thinks = 0
	if map == null or not is_instance_valid(map):
		var found := _find_map(get_tree().root)
		if found:
			use_map(found)
	fighters.clear()
	for node in get_tree().get_nodes_in_group(&"fighters"):
		var who := node as Fighter
		fighters.append(who)
		if not _heard.has(who):
			_listen_to(who)
	for thing: Projectile in get_tree().get_nodes_in_group(&"projectiles"):
		if thing.data.blast_radius > 0.0 and not _projectiles.has(thing):
			_projectiles[thing] = true
			thing.tree_exiting.connect(_on_blast.bind(thing))
	for team: int in _directors:
		(_directors[team] as TeamDirector).tick()
	if not _covers_built and map and map.region and time > 0.1 and NavigationServer3D.map_get_iteration_id(map.region.get_navigation_map()) > 0:
		_covers_built = true
		if map.covers.size() < ENOUGH_COVERS:
			_find_covers()


func _footing(point: Vector3) -> Vector3:
	var near := snap(point)
	return Vector3(near.x, point.y, near.z) if near.distance_to(point) < 1.0 else point


## Add what the finder sees to what the map already marks.
func _find_covers() -> void:
	for own in map.covers:
		own.at = _footing(own.at)
		own.peek = _footing(own.peek)
	var marked := map.covers.duplicate()
	for found in CoverFinder.find(map.region, map.get_world_3d().direct_space_state):
		if not marked.any(func(own: BattleMap.Cover) -> bool: return own.at.distance_to(found.at) < CoverFinder.APART and own.faces.dot(found.faces) > 0.6):
			map.covers.append(found)


func _find_map(node: Node) -> BattleMap:
	if node is BattleMap:
		return node
	for child in node.get_children():
		var found := _find_map(child)
		if found:
			return found
	return null


# ---------------------------------------------------------------- noises

func _listen_to(who: Fighter) -> void:
	_heard[who] = true
	who.footstep.connect(func(_surface: StringName, loudness: float) -> void: _noise(who, who.global_position, 24.0 * loudness * loudness))
	who.landed.connect(func(speed: float) -> void: _noise(who, who.global_position, 6.0 + speed * 1.4))
	for gun in who.weapons:
		gun.reload_started.connect(func(_empty: bool, _seconds: float) -> void: _noise(who, who.global_position, 11.0))
	who.tree_exiting.connect(_forget.bind(who))


## They are leaving for good: nobody may hold on to them.
func _forget(who: Fighter) -> void:
	_heard.erase(who)
	_shots.erase(who)
	fighters.erase(who)
	_let_go_cover(who)
	for team: int in _directors:
		(_directors[team] as TeamDirector).forget(who)
	for listener in fighters:
		if listener is Bot:
			(listener as Bot).senses.forget(who)


func _noise(who: Fighter, at: Vector3, reach: float) -> void:
	for listener in fighters:
		if listener is Bot and is_instance_valid(listener):
			(listener as Bot).senses.hear(who, at, reach)


func _on_shot(shooter: Node, origin: Vector3, loudness: float) -> void:
	var who := shooter as Fighter
	if who == null:
		return
	_shots[who] = time
	var quiet := who.weapon.data.shot == WeaponData.Shot.BLADE or who.weapon.data.shot == WeaponData.Shot.BOLT
	_noise(who, origin - Vector3.UP * 1.5, (8.0 if quiet else 70.0) * loudness)


func _on_blast(thing: Projectile) -> void:
	_projectiles.erase(thing)
	if thing.is_inside_tree() and is_instance_valid(thing.shooter):
		# A bang gives a place to look, not who is there.
		_noise(thing.shooter as Fighter, thing.global_position, 45.0)


func last_shot(who: Fighter) -> float:
	return _shots.get(who, -100.0)


func _on_died(victim: Fighter, _hit: HitInfo) -> void:
	_let_go_cover(victim)
	for team: int in _directors:
		var head: TeamDirector = _directors[team]
		if victim.team == team:
			head.mate_fell(victim)
	for listener in fighters:
		if listener is Bot:
			(listener as Bot).senses.forget(victim)


# ---------------------------------------------------------------- the ground

## Nothing solid between two places.
func clear(from: Vector3, to: Vector3) -> bool:
	rays += 1
	if GearCloud.blocks(from, to):
		return false
	return get_viewport().world_3d.direct_space_state.intersect_ray(PhysicsRayQueryParameters3D.create(from, to, 1)).is_empty()


func _paths() -> RID:
	if not _nav_map.is_valid():
		_nav_map = map.region.get_navigation_map() if map and map.region else get_viewport().world_3d.navigation_map
	return _nav_map


## Has the mesh reached the server yet? It takes a tick or more after a map appears.
func _mapped() -> bool:
	return map != null and map.region != null and NavigationServer3D.map_get_iteration_id(_paths()) > 0


func path(from: Vector3, to: Vector3) -> PackedVector3Array:
	var found := NavigationServer3D.map_get_path(_paths(), from, to, true) if _mapped() else PackedVector3Array()
	# With no mesh to go by, walk straight.
	return found if not found.is_empty() else PackedVector3Array([from, to])


## The nearest place feet can go.
func snap(point: Vector3) -> Vector3:
	if not _mapped():
		return point
	return NavigationServer3D.map_get_closest_point(_paths(), point)


func walkable(point: Vector3) -> bool:
	if not _mapped():
		return true
	var near := snap(point)
	return Vector2(near.x - point.x, near.z - point.z).length() < 0.2 and absf(near.y - point.y) < 0.8


## A way point off to one side, for coming at someone from a different angle.
func around(from: Vector3, to: Vector3, rng: RandomNumberGenerator) -> Vector3:
	var line := to - from
	var across := line.cross(Vector3.UP).normalized() * (1.0 if rng.randf() < 0.5 else -1.0)
	return snap(to - line * 0.25 + across * minf(line.length() * 0.6, 12.0))


## Where a side starts from.
func ground_of(team: int) -> Vector3:
	if map == null or map.spawns.is_empty():
		return Vector3.INF
	if _grounds.has(team):
		return _grounds[team]
	var sum := Vector3.ZERO
	var count := 0
	for spawn in map.spawns:
		if spawn.side == team:
			sum += spawn.at.origin
			count += 1
	var found := snap(sum / count) if count > 0 else some_place(_rng)
	if _mapped():
		_grounds[team] = found
	return found


func some_place(rng: RandomNumberGenerator) -> Vector3:
	if map and not map.covers.is_empty():
		return map.covers[rng.randi() % map.covers.size()].at
	if map and not map.spawns.is_empty():
		return map.spawns[rng.randi() % map.spawns.size()].at.origin
	return Vector3.ZERO


# ---------------------------------------------------------------- cover

func claim(cover: BattleMap.Cover, bot: Bot) -> void:
	_claims[cover] = bot


func release(cover: BattleMap.Cover, bot: Bot) -> void:
	if _claims.get(cover) == bot:
		_claims.erase(cover)


func _free_for(cover: BattleMap.Cover, bot: Bot) -> bool:
	return _claims.get(cover, bot) == bot


func _let_go_cover(who: Fighter) -> void:
	for cover: BattleMap.Cover in _claims.keys():
		if _claims[cover] == who:
			_claims.erase(cover)


## The best cover against a threat within reach of the bot (or of "near"), checked with a ray.
func pick_cover(bot: Bot, threat: Vector3, reach: float, not_this: BattleMap.Cover = null, near: Vector3 = Vector3.INF) -> BattleMap.Cover:
	if map == null:
		return null
	var from := bot.global_position if near == Vector3.INF else near
	var found: Array = []
	for cover in map.covers:
		var far := cover.at.distance_to(from)
		if far > reach or cover == not_this or absf(cover.at.y - from.y) > 2.0 or not _free_for(cover, bot):
			continue
		var to := threat - cover.at
		var away := Vector2(to.x, to.z).length()
		var faces := cover.faces.dot(Vector3(to.x, 0.0, to.z).normalized())
		if faces < 0.72 or away < 6.0:
			continue
		var score := faces * 6.0 - far
		# Not cover that lies past the threat's side of the fight.
		score -= maxf(bot.global_position.distance_to(threat) - away, 0.0) * 0.4
		found.append([score, cover])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in mini(found.size(), 3):
		var cover: BattleMap.Cover = found[i][1]
		if not clear(cover.at + Vector3.UP * 0.95, threat + Vector3.UP * 1.55):
			return cover
	return null


## A place to keep watch over somewhere from: cover that faces it, far off for a sniper.
func lookout(bot: Bot, target: Vector3, far_off: bool) -> BattleMap.Cover:
	if map == null:
		return null
	var found: Array = []
	for cover in map.covers:
		var to := target - cover.at
		var away := Vector2(to.x, to.z).length()
		if away < (16.0 if far_off else 8.0) or away > (55.0 if far_off else 25.0) or not _free_for(cover, bot):
			continue
		if cover.faces.dot(Vector3(to.x, 0.0, to.z).normalized()) < 0.7:
			continue
		var score := -cover.at.distance_to(bot.global_position) * 0.5 + bot.rng.randf() * 10.0 + (away * 0.3 if far_off else 0.0)
		found.append([score, cover])
	found.sort_custom(func(a: Array, b: Array) -> bool: return a[0] > b[0])
	for i in mini(found.size(), 4):
		var cover: BattleMap.Cover = found[i][1]
		# It must see over or past its own cover.
		var eye := cover.at + Vector3.UP * 1.55 if cover.low else cover.peek + Vector3.UP * 1.55
		if clear(eye, eye + cover.faces * 10.0):
			return cover
	return null
