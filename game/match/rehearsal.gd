class_name MatchRehearsal
extends Node3D
## Behind the loading cover: everything a match only shows later is read, built and drawn once now - every
## gun anybody carries, in the hands and on a soldier, the replay's bodies, grenades and gadgets, smoke,
## the voices - so that nothing is loaded or made ready by the graphics driver in the middle of a fight.

const GEAR_MODELS := "res://gear/models"
const GEAR_SOUNDS := "res://gear/sounds"

var _game: Match
var _held: Array[Node3D] = []


func _init(game: Match) -> void:
	_game = game


## The camera must be the player's and the cover up. Takes half a dozen frames.
func run(camera: Camera3D) -> void:
	var guns := _carried()
	var player := _game.player
	_add_kits(guns)
	_game.replay.prepare(guns.values())
	_hands(guns.values())
	_hear()
	_props(camera)
	_smoke(camera)
	_game.streaks.rehearse(camera, self)
	# A soldier can only hold one gun at a time, so it takes a few rounds to show them all.
	var keys: Array[StringName] = []
	keys.assign(guns.keys())
	var ghosts := _game.replay.ghosts()
	for first in range(0, keys.size(), ghosts.size()):
		for i in ghosts.size():
			var seen := BodyState.new()
			seen.gun = keys[(first + i) % keys.size()]
			# Near, middle and far off: each distance has its own drawing of a soldier.
			seen.at = camera.global_position + _ahead(camera, [3.5, 14.0, 32.0][i % 3], (i - ghosts.size() * 0.5) * 0.5) + Vector3.DOWN * 1.5
			seen.yaw = player.yaw + 180.0
			ghosts[i].show_state(seen, 0.016)
			ghosts[i].visible = true
		await _drawn()
	await _drawn()
	_clear(ghosts)


## Every gun anybody has, by its key, the player's chosen ones among them.
func _carried() -> Dictionary:
	var found := {}
	for who in _game.fighters:
		for gun in who.weapons:
			if gun.data:
				found[gun.data.key] = gun.data
				Sfx.prepare(gun.sound_id())
	return found


## The guns of every set the player can change to during the match. Asked for by name, so that this
## runs with and without the lobby's sets.
func _add_kits(into: Dictionary) -> void:
	var loadouts: Script = load("res://weapons/loadout.gd")
	if not loadouts.get_script_method_list().any(func(method: Dictionary) -> bool: return method.name == "kits"):
		return
	for kit: Kit in loadouts.call(&"kits"):
		for data: WeaponData in [kit.first(), kit.second()]:
			into[data.key] = data
			Sfx.prepare(Weapon.sound_of(data))


func _hands(guns: Array) -> void:
	for data: WeaponData in guns:
		var view: Node3D = _game.player.viewmodel._view_for(data)
		if not view.visible:
			view.visible = true
			_held.append(view)


func _hear() -> void:
	for file in ResourceLoader.list_directory(GEAR_SOUNDS):
		if file.ends_with(".wav"):
			GearSound._stream(StringName(file.get_basename()))


## One of every grenade and gadget.
func _props(camera: Camera3D) -> void:
	var across := -4
	for file in ResourceLoader.list_directory(GEAR_MODELS):
		if not file.ends_with(".res"):
			continue
		var model := load(GEAR_MODELS.path_join(file)) as GunModel
		if model == null:
			continue
		var prop := MeshInstance3D.new()
		prop.mesh = Gear.whole(StringName(file.get_basename()))
		prop.material_override = model.world_skin()
		add_child(prop)
		prop.global_position = camera.global_position + _ahead(camera, 3.0, across * 0.25) + Vector3.DOWN * 0.3
		across += 1


func _smoke(camera: Camera3D) -> void:
	var at := camera.global_position + _ahead(camera, 7.0, 0.0) + Vector3.DOWN
	for kind: StringName in GearCloud.KINDS:
		GearCloud.make(self, at, kind, _game.player)


func _ahead(camera: Camera3D, far: float, side: float) -> Vector3:
	var basis := camera.global_basis
	return -basis.z * far + basis.x * side


func _drawn() -> void:
	for i in 2:
		await RenderingServer.frame_post_draw


func _clear(ghosts: Array[SoldierBody]) -> void:
	for ghost in ghosts:
		ghost.visible = false
	for view in _held:
		view.visible = false
	_held.clear()
	for child in get_children():
		child.queue_free()
