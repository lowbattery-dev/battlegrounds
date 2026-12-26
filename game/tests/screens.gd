extends TestDriver
## Opens every screen and state of the display in turn and takes a picture of each.
## Run with --test=screens --out=<folder>; add --resolution WxH before the -- for other shapes.
## --only=hud, combat, scopes or menus takes just that part.

const Menu := preload("res://ui/menu.gd")
const GROUP_PICKS: Array[StringName] = [&"m4a1", &"mp5k", &"m60", &"l96a1", &"spas12", &"cz75", &"strela3", &"crossbow"]

var _hud: Node
var _home := Vector3.ZERO
var _facing: float = 0.0


func _run() -> void:
	Settings.put(&"render_scale", 1.0)
	for child in main.get_children():
		if child.get(&"menu") != null:
			_hud = child
	_home = player.global_position
	_facing = player.yaw
	await ticks(20)
	var only := ""
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--only="):
			only = argument.trim_prefix("--only=")
	if only in ["", "hud"]:
		await _hud_states()
	if only in ["", "combat"]:
		await _combat()
	if only in ["", "scopes"]:
		await _scopes()
		await _lock_on()
	if only in ["", "menus"]:
		await _title()
		await _menus()
		await _armoury()


func _hud_states() -> void:
	await _ready_with(&"m4a1", 0.0)
	await snap("hud_start")
	await _ready_with(&"m4a1", 35.0)
	player.weapon.ammo = 6
	await ticks(5)
	await snap("hud_low_bright")
	await _ready_with(&"m60", -50.0)
	player.weapon.ammo = 22
	player.weapon.infinite_reserve = false
	await ticks(5)
	await snap("hud_100_dark")
	player.weapon.infinite_reserve = true
	await _ready_with(&"g11", 0.0)
	player.weapon.ammo = 11
	await ticks(5)
	await snap("hud_48")
	for entry: Array in [[&"olympia", 1], [&"l96a1", 2], [&"m1911", 7], [&"chinalake", 1]]:
		await _ready_with(entry[0], 0.0)
		player.weapon.ammo = entry[1]
		await ticks(5)
		await snap("hud_%s" % entry[0])
	await _ready_with(&"rpg7", 0.0)
	player.weapon.ammo = 0
	player.weapon.infinite_reserve = false
	player.weapon.reserve = 0
	await ticks(5)
	await snap("hud_no_ammo")
	player.weapon.infinite_reserve = true
	await _loading()
	await _hands()


## Hits, points, being hurt and from where.
func _combat() -> void:
	await _ready_with(&"ak47", 0.0)
	await snap("hud_name_shown")
	await ticks(150)
	await snap("hud_quiet")
	var hit := HitInfo.new()
	hit.zone = &"chest"
	Events.player_hit.emit(Health.Result.HIT, hit)
	await ticks(2)
	await snap("hit_body")
	await ticks(30)
	Events.player_hit.emit(Health.Result.KILL, hit)
	Events.score_popup.emit(100, "Headshot")
	await ticks(3)
	await snap("hit_kill")
	await ticks(90)
	var side := player.global_position + player.camera.global_basis.x * 6.0
	Events.player_hurt.emit(10.0, side)
	Events.player_hurt.emit(10.0, player.global_position + player.camera.global_basis.z * 6.0)
	var full := player.health.current
	player.health.current = player.health.maximum * 0.55
	await ticks(8)
	await snap("hurt_some")
	player.health.current = player.health.maximum * 0.12
	await ticks(20)
	await snap("hurt_badly")
	player.health.current = full
	await ticks(90)


## The title screen that covers the start.
func _title() -> void:
	var cover := LoadingCover.new()
	main.add_child(cover)
	cover.set(&"_progress", 0.62)
	await ticks(5)
	await snap("title")
	cover.lift()
	await ticks(40)


func _loading() -> void:
	await _ready_with(&"spas12", 0.0)
	player.weapon.ammo = 2
	player.weapon.start_reload()
	await ticks(150)
	await snap("hud_loading_shells")
	player.weapon.cancel_reload()
	await _ready_with(&"m4a1", 0.0)
	player.weapon.ammo = 12
	player.weapon.start_reload()
	await ticks(70)
	await snap("hud_reloading")


func _hands() -> void:
	await _ready_with(&"m4a1", 0.0)
	hold([&"grenade"])
	await ticks(75)
	await snap("hud_cooking")
	await ticks(85)
	await snap("hud_cooking_late")
	hold([])
	await ticks(150)
	await _ready_with(&"m4a1", 0.0)
	hold([&"crouch"])
	await ticks(30)
	await snap("hud_crouched")
	hold([&"prone"])
	await ticks(45)
	hold([])
	await ticks(10)
	await snap("hud_prone")
	hold([&"prone"])
	await ticks(45)
	hold([])
	await ticks(30)
	await _ready_with(&"m1911", 0.0)
	player.switch_to(0)
	await ticks(int(player.weapon.data.lower_time * 60.0) + 8)
	await snap("hud_switching")


func _lock_on() -> void:
	await _ready_with(&"strela3", 4.0)
	hold([&"aim"])
	await ticks(60)
	await snap("lock_no_target")
	var craft := MeshInstance3D.new()
	var box := BoxMesh.new()
	box.size = Vector3(3.0, 0.8, 1.2)
	craft.mesh = box
	craft.add_to_group(&"aircraft")
	main.add_child(craft)
	craft.global_position = player.camera.global_position - player.camera.global_basis.z * 30.0
	await ticks(35)
	await snap("lock_seeking")
	await ticks(60)
	await snap("lock_locked")
	craft.queue_free()
	hold([])
	await ticks(20)


func _scopes() -> void:
	for id: StringName in [&"dragunov", &"wa2000", &"l96a1", &"psg1"]:
		await _ready_with(id, 0.0)
		hold([&"aim"])
		await ticks(50)
		await snap("scope_%s" % id)
	player.pitch = -55.0
	hold([&"aim", &"sprint"])
	await ticks(100)
	await snap("scope_holding_dark")
	player.pitch = 40.0
	await ticks(230)
	await snap("scope_winded_bright")
	hold([])
	await ticks(30)


func _menus() -> void:
	await _ready_with(&"m4a1", 0.0)
	_hud.menu.pause()
	await ticks(20)
	await snap("menu_pause")
	for entry: Array in [["menu_controls", Menu.View.PAUSE_CONTROLS], ["menu_settings", Menu.View.PAUSE_SETTINGS]]:
		_hud.menu._show(entry[1])
		await ticks(5)
		await snap(entry[0])
		_hud.menu.press_escape()
	_hud.menu.close()
	_hud.menu.press_tuning()
	await ticks(5)
	await snap("menu_tuning")
	_hud.menu.close()


func _armoury() -> void:
	player.give(0, Arsenal.data(&"m4a1"))
	player.give(1, Arsenal.data(&"m1911"))
	await ticks(40)
	_hud.menu.press_armoury()
	var screen: Control = _hud.menu._armoury
	# Let the small pictures be made before the first look.
	for i in 3000:
		await ticks(1)
		if i > 3 and screen._thumbs.is_idle():
			break
	for i in GROUP_PICKS.size():
		screen._look_up(Arsenal.data(GROUP_PICKS[i]))
		await _model_shown(screen)
		await snap("armoury_%d_%s" % [i, GROUP_PICKS[i]])
	screen.take()
	await ticks(5)
	await snap("armoury_taken")
	_hud.menu.close()
	await ticks(60)
	await snap("hud_after_armoury")
	_hud.menu.pause()
	_hud.menu.press_armoury()
	await _model_shown(screen)
	await snap("armoury_from_pause")
	_hud.menu.close()


func _model_shown(screen: Control) -> void:
	for i in 120:
		await ticks(1)
		if i > 3 and screen._view.is_settled():
			break
	await ticks(3)


## Stand at the start holding this gun, up and ready, looking this high.
func _ready_with(id: StringName, pitch: float) -> void:
	var gun := Arsenal.data(id)
	await place_at(_home, _facing, pitch)
	player.give(1 if Arsenal.is_secondary(gun) else 0, gun)
	player.switch_to(1 if Arsenal.is_secondary(gun) else 0)
	await ticks(75)
