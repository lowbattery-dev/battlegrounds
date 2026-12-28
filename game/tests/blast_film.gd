extends TestDriver
## Films of explosions, fire and steam on Drydock, as sheets at 30 pictures a second with a few
## full-size pictures. Run:
##   godot --fixed-fps 60 --position 4000,4000 --resolution 1280x720 --path game -- --test=blast_film
##     --out=folder [--shots=frag:quay:10;rocket:dock:25] [--seconds=1.2] [--later=2,4,6]
##     [--full=1,4,8,16] [--cost]
## A shot is kind:place:distance. Kinds: frag sticky rocket m40 charge tripwire gas smoke flash
## stun bottle strike fire steam.

const CELL := Vector2i(426, 240)
const COLUMNS := 6
## Name: eye place and facing (degrees, 0 looks along -z).
const SPOTS := {
	"open": [Vector3(9.0, 0.05, -16.5), 95.0],
	"road": [Vector3(25.0, 0.05, -15.8), 80.0],
	"office": [Vector3(-4.0, 0.05, 6.6), -158.0],
	"dock": [Vector3(14.0, 0.05, 9.0), 68.0],
	"floor": [Vector3(-14.0, -1.55, -5.6), -90.0],
	"inside": [Vector3(-4.8, 0.05, 11.2), -138.0],
	"store": [Vector3(11.4, 0.05, 11.4), -128.0],
}
## Radius of each kind, as the game's weapons have it.
const RADII := {"frag": 6.5, "sticky": 6.0, "rocket": 5.7, "m40": 7.62, "charge": 5.0,
		"tripwire": 4.5, "bottle": 4.0, "strike": 14.0, "flash": 1.1, "stun": 1.1, "drum": 5.0, "gas_bottle": 3.5, "pane": 1.0, "shell": 6.0, "crash": 8.0, "mortar": 6.0, "strip": 6.0}
const IDS := {"rocket": &"rpg7", "m40": &"thumper"}

var _shots := "frag:open:10"
var _seconds := 1.2
var _later: Array[float] = [2.0, 4.0, 6.0]
var _full: Array[int] = [1, 3, 6, 12, 20]
var _label := Label.new()
var _cost := false
## Drums, bottles and panes set down for the shot being filmed, and a pane to be hit again.
var _set_down: Array[Node] = []
var _later_shot: Node


func _run() -> void:
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--shots="):
			_shots = argument.trim_prefix("--shots=")
		elif argument.begins_with("--seconds="):
			_seconds = float(argument.trim_prefix("--seconds="))
		elif argument.begins_with("--later="):
			_later.assign(Array(argument.trim_prefix("--later=").split(",", false)).map(func(s: String) -> float: return float(s)))
		elif argument.begins_with("--full="):
			_full.assign(Array(argument.trim_prefix("--full=").split(",", false)).map(func(s: String) -> int: return int(s)))
		elif argument == "--cost":
			_cost = true
	await _enter()
	for child in main.get_children():
		if child is CanvasLayer and child.layer > 1:
			(child as CanvasLayer).visible = false
	var layer := CanvasLayer.new()
	layer.layer = 90
	add_child(layer)
	_label.position = Vector2(20, 12)
	_label.add_theme_font_size_override(&"font_size", 40)
	_label.add_theme_color_override(&"font_outline_color", Color.BLACK)
	_label.add_theme_constant_override(&"outline_size", 10)
	layer.add_child(_label)
	for shot in _shots.split(";", false):
		var part := shot.split(":")
		if _cost:
			await _measure(part[0], part[1], float(part[2]))
		else:
			await _film(part[0], part[1], float(part[2]))


func _enter() -> void:
	main.map.queue_free()
	await get_tree().process_frame
	var yard := (load("res://maps/drydock/drydock.tscn") as PackedScene).instantiate()
	main.add_child(yard)
	main.map = yard
	player.set_collision_mask_value(5, true)
	Events.player_spawned.emit(player)
	Settings.put(&"render_scale", 1.0)
	await ticks(30)


## Stand at the place, look at the ground where it will go off, and give that point back.
func _stand(place: String, distance: float) -> Vector3:
	var spot: Array = SPOTS[place]
	var feet: Vector3 = spot[0]
	var facing: float = spot[1]
	var ahead := Basis(Vector3.UP, deg_to_rad(facing)) * Vector3.FORWARD
	await place_at(feet, facing, 0.0)
	var space := player.get_world_3d().direct_space_state
	var eye := feet + Vector3.UP * 1.6
	var flat := feet + ahead * distance
	# Short of the first wall on the way.
	var wall := space.intersect_ray(PhysicsRayQueryParameters3D.create(eye, flat + Vector3.UP * 0.5, 1))
	if not wall.is_empty():
		flat = (wall.position as Vector3) - ahead * 0.35
		flat.y = feet.y
	var ground := space.intersect_ray(PhysicsRayQueryParameters3D.create(flat + Vector3.UP * 1.2, flat + Vector3.DOWN * 8.0, 1))
	var at: Vector3 = ground.get("position", Vector3(flat.x, feet.y, flat.z))
	at.y += 0.08
	var look := at + Vector3.UP * minf(1.2 + distance * 0.04, 3.0) - eye
	player.pitch = rad_to_deg(atan2(look.y, Vector2(look.x, look.z).length()))
	await ticks(60)
	print("shot at %s, %.1f m away" % [at, eye.distance_to(at)])
	return at


## A drum, two bottles or a pane set down at the spot and hit, as a bullet would.
func _hazard(kind: String, at: Vector3) -> Node:
	for old: Node in _set_down:
		if is_instance_valid(old):
			old.queue_free()
	_set_down.clear()
	var floor_ := at + Vector3.DOWN * 0.08
	var made: Node3D
	if kind == "drum":
		made = Hazards.drum(main.map, floor_, 0.4)
	elif kind == "bottle":
		made = Hazards.bottle(main.map, floor_, atan2(player.eyes().x - at.x, player.eyes().z - at.z))
	else:
		made = Hazards.pane(main.map, Transform3D(Basis(Vector3.UP, atan2(player.eyes().x - at.x, player.eyes().z - at.z)), floor_ + Vector3.UP * 1.3), Vector2(1.2, 1.0))
	_set_down.append(made)
	return made


func _shoot_at(thing: Node, high: float) -> void:
	var hit := HitInfo.new()
	hit.damage = 30.0
	var to := (thing as Node3D).global_position + Vector3.UP * high
	hit.direction = (to - player.eyes()).normalized()
	hit.position = to - hit.direction * 0.27
	hit.normal = -hit.direction
	hit.shooter = player
	thing.call(&"shot", hit)


func _go(kind: String, at: Vector3) -> Node:
	match kind:
		"drum":
			_shoot_at(_set_down[0], 0.5)
		"bottle":
			_shoot_at(_set_down[0].get_child(0), 0.6)
		"pane":
			_shoot_at(_set_down[0], -0.1)
			_later_shot = _set_down[0]
		"strip":
			var side := player.global_basis.x * 12.5
			return Flames.strip(main.map, at - side, at + side, 6.0, 10.0)
		"smoke", "gas":
			return GearCloud.make(main.map, at, StringName(kind), null)
		"fire", "steam":
			var script := load("res://fx/%s.gd" % ("flames" if kind == "fire" else "steam")) as GDScript
			var thing := script.new() as Node3D
			main.map.add_child(thing)
			thing.global_position = at
			return thing
		_:
			Fx.explosion(at, RADII[kind], IDS.get(kind, StringName(kind)))
	return null


func _film(kind: String, place: String, distance: float) -> void:
	Fx.clear()
	var at := await _stand(place, distance)
	var name_ := "%s_%s_%d" % [kind, place, int(distance)]
	var cells: Array[Image] = []
	_label.text = "%s before" % name_
	if kind in ["drum", "bottle", "pane"]:
		_hazard(kind, at)
		await ticks(8)
	cells.append(await _grab(name_ + "_f00"))
	var made := _go(kind, at)
	var frames := int(_seconds * 30.0)
	for i in frames:
		if i == 12 and is_instance_valid(_later_shot):
			_shoot_at(_later_shot, 0.1)
			_later_shot = null
		await ticks(2)
		_label.text = "%.2f" % ((i + 1) / 30.0)
		cells.append(await _grab(name_ + "_f%02d" % (i + 1) if _full.has(i + 1) else ""))
	var passed := _seconds
	for when in _later:
		if when <= passed:
			continue
		await ticks(int((when - passed) * 60.0))
		passed = when
		_label.text = "%.1f s" % when
		cells.append(await _grab(name_ + "_at%d" % int(when * 10.0)))
	_sheet(name_, cells)
	if made != null:
		made.queue_free()
		await ticks(2)


func _grab(full_name: String) -> Image:
	await RenderingServer.frame_post_draw
	var image := get_viewport().get_texture().get_image()
	if full_name != "":
		image.save_png(out.path_join(full_name + ".png"))
	image.resize(CELL.x, CELL.y, Image.INTERPOLATE_LANCZOS)
	return image


func _sheet(name_: String, cells: Array[Image]) -> void:
	var rows := ceili(cells.size() / float(COLUMNS))
	var sheet := Image.create_empty(CELL.x * COLUMNS, CELL.y * rows, false, cells[0].get_format())
	for i in cells.size():
		sheet.blit_rect(cells[i], Rect2i(Vector2i.ZERO, CELL), Vector2i(i % COLUMNS, i / COLUMNS) * CELL)
	sheet.save_png(out.path_join(name_ + "_sheet.png"))
	print("saved ", name_)


## Graphics time of one and of three at once, against the same view with nothing going on.
## Run without --fixed-fps and with vsync off.
func _measure(kind: String, place: String, distance: float) -> void:
	DisplayServer.window_set_vsync_mode(DisplayServer.VSYNC_DISABLED)
	var rid := get_viewport().get_viewport_rid()
	RenderingServer.viewport_set_measure_render_time(rid, true)
	Fx.clear()
	var at := await _stand(place, distance)
	for count: int in [0, 1, 3, 0, 1, 3]:
		Fx.clear()
		await get_tree().create_timer(0.5).timeout
		var side := player.global_basis.x
		for i in count:
			_go(kind, at + side * (i - (count - 1) * 0.5) * 4.0)
		var began := Time.get_ticks_usec()
		var gpu := 0.0
		var worst := 0.0
		var longest := 0.0
		var frames := 0
		var before := began
		while Time.get_ticks_usec() - began < 1500000:
			await RenderingServer.frame_post_draw
			var now_ := Time.get_ticks_usec()
			longest = maxf(longest, (now_ - before) / 1000.0)
			before = now_
			var one := RenderingServer.viewport_get_measured_render_time_gpu(rid)
			gpu += one
			worst = maxf(worst, one)
			frames += 1
		print("COST %s x%d at %.0f m: gpu mean %.2f worst %.2f ms, %.1f frames a second, longest frame %.1f ms"
				% [kind, count, distance, gpu / frames, worst, frames / 1.5, longest])
