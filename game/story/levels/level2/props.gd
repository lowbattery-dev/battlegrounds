extends Node3D
## The things of mission 2 that move or appear while it is played: the grenade through the cabin window,
## Bas's loaf, the charges, the van's paper rolls and the monitor sheet, the tank cars going up with the
## rolls of paper burning across the sky, and what is left of them after. reset() takes it all away.

const ART := "res://art/story/level2/"
const Paper := preload("res://story/levels/level2/burning_paper.gd")
const CRATE := preload("res://art/yard/props/army_crate.glb")
## Height of the crate's lid.
const CRATE_TOP := 0.34

var map: BattleMap
var mission: Mission

var _made: Array[Node] = []
var _charred := {}
var _sheet: Node3D


func _init(for_mission: Mission, on: BattleMap) -> void:
	mission = for_mission
	map = on


func reset() -> void:
	for thing in _made:
		if is_instance_valid(thing):
			thing.queue_free()
	_made.clear()
	for view: MeshInstance3D in _charred:
		if is_instance_valid(view):
			view.material_override = _charred[view]
	_charred.clear()


func _keep(thing: Node) -> Node:
	add_child(thing)
	_made.append(thing)
	return thing


func model(part: String, at: Vector3, yaw: float = 0.0) -> Node3D:
	var made := (load(ART + part + ".glb") as PackedScene).instantiate() as Node3D
	_keep(made)
	made.position = at
	made.rotation.y = yaw
	return made


# ---------------------------------------------------------------- the shotgun

## The Stakeout on its two pegs.
func shotgun(at: Vector3) -> Node3D:
	var gun := SoldierGun.new()
	_keep(gun)
	gun.take(load("res://weapons/models/stakeout.res") as GunModel)
	gun.position = at
	gun.rotation.y = PI * 0.5
	return gun


# ---------------------------------------------------------------- the grenade

## A German-thrown frag: it comes in through "through", bounces once and rolls to rest at "rest".
func grenade(from: Vector3, through: Vector3, rest: Vector3) -> MeshInstance3D:
	var frag := load("res://weapons/models/m67.res") as GunModel
	var view := MeshInstance3D.new()
	view.mesh = frag.parts.get(&"body")
	view.material_override = frag.world_skin()
	_keep(view)
	view.position = from
	var path: Array[Vector3] = [from, through, rest + Vector3(-0.35, 0.0, -0.2), rest]
	var lifts := [0.45, 0.25, 0.0]
	var times := [0.45, 0.3, 0.35]
	var tween := view.create_tween()
	for i in 3:
		var a := path[i]
		var b := path[i + 1]
		var lift: float = lifts[i]
		tween.tween_method(func(t: float) -> void:
			view.position = a.lerp(b, t) + Vector3.UP * lift * 4.0 * t * (1.0 - t)
			view.rotation = Vector3(t * 9.0 + i, t * 5.0, i * 1.3), 0.0, 1.0, times[i])
		tween.tween_callback(Sfx.play_at.bind(&"grenade_bounce", b, 3.0))
	return view


# ---------------------------------------------------------------- the loaf

## The loaf in two hands, waist high, facing "facing"; it parts when asked.
func loaf(at: Vector3, yaw: float) -> Array[Node3D]:
	var halves: Array[Node3D] = [model("loaf_a", at, yaw), model("loaf_b", at, yaw)]
	return halves


func tear(halves: Array[Node3D]) -> void:
	Sfx.play_at(&"reload_foley", halves[0].global_position, -4.0)
	for i in 2:
		var half := halves[i]
		var side := -1.0 if i == 0 else 1.0
		var to := half.position + half.basis.x * side * 0.11
		var tween := half.create_tween()
		tween.set_parallel()
		tween.tween_property(half, "position", to, 0.7).set_trans(Tween.TRANS_SINE)
		tween.tween_property(half, "rotation", half.rotation + Vector3(0.0, side * 0.35, -side * 0.2), 0.7)


# ---------------------------------------------------------------- the charges

## Slapped onto the tank's side, its lamp blinking.
func charge(at: Vector3) -> void:
	var pack := model("charge", at + Vector3(0.0, 0.0, 0.05), 0.0)
	# Flat against the underside of the barrel.
	pack.rotation.x = 0.6
	pack.create_tween().tween_property(pack, "position", at, 0.12).set_trans(Tween.TRANS_BACK)
	Sfx.play_at(&"impact_metal", at, -2.0)
	Sfx.play_at(&"beep", at, -4.0)
	var lamp := OmniLight3D.new()
	lamp.light_color = Color("ff2a10")
	lamp.omni_range = 0.9
	lamp.light_energy = 1.6
	lamp.position = Vector3(0.03, 0.032, 0.14)
	pack.add_child(lamp)
	var blink := lamp.create_tween().set_loops()
	blink.tween_property(lamp, "visible", false, 0.0).set_delay(0.12)
	blink.tween_property(lamp, "visible", true, 0.0).set_delay(0.88)


# ---------------------------------------------------------------- the paper

## The van's rolls on their pallet, with one length of chart paper hanging off the top.
func rolls(at: Vector3, yaw: float) -> Node3D:
	var pile := model("rolls", at, yaw)
	var body := StaticBody3D.new()
	body.set_meta(&"surface", &"wood")
	var shape := CollisionShape3D.new()
	var box := BoxShape3D.new()
	box.size = Vector3(1.45, 0.95, 1.25)
	shape.shape = box
	shape.position.y = 0.47
	body.add_child(shape)
	pile.add_child(body)
	return pile


func sheet(at: Vector3, yaw: float) -> void:
	var view := MeshInstance3D.new()
	_sheet = view
	var tool := SurfaceTool.new()
	tool.begin(Mesh.PRIMITIVE_TRIANGLES)
	# Over the edge of the roll and hanging, a little curled at the bottom.
	var path: Array[Vector3] = [Vector3(0.0, 0.0, -0.16), Vector3(0.0, 0.015, -0.06), Vector3(0.0, 0.0, 0.02),
			Vector3(0.0, -0.08, 0.055), Vector3(0.0, -0.2, 0.05), Vector3(0.0, -0.31, 0.065), Vector3(0.0, -0.36, 0.1)]
	for i in path.size() - 1:
		for corner: Array in [[i, -1], [i, 1], [i + 1, -1], [i, 1], [i + 1, 1], [i + 1, -1]]:
			var p: Vector3 = path[corner[0]] + Vector3(0.17 * corner[1], 0.0, 0.0)
			tool.set_uv(Vector2(0.5 + 0.5 * corner[1], float(corner[0]) / (path.size() - 1)))
			tool.add_vertex(p)
	tool.generate_normals()
	view.mesh = tool.commit()
	var paint := StandardMaterial3D.new()
	paint.albedo_texture = _chart()
	paint.cull_mode = BaseMaterial3D.CULL_DISABLED
	paint.roughness = 0.85
	view.material_override = paint
	_keep(view)
	view.position = at
	view.rotation.y = yaw


func take_sheet() -> void:
	Sfx.play_at(&"reload_foley", _sheet.global_position, -2.0)
	_sheet.queue_free()


## The crate Bas breaks the loaf over.
func crate(at: Vector3) -> void:
	var box := CRATE.instantiate() as Node3D
	_keep(box)
	box.position = at


## Monitor paper: faint ruling, a column of times and two traces, one of which drifts away from the other.
func _chart() -> ImageTexture:
	var image := Image.create(256, 384, true, Image.FORMAT_RGB8)
	var noise := FastNoiseLite.new()
	noise.seed = 3
	noise.frequency = 0.08
	for y in 384:
		for x in 256:
			var tone := 0.84 + noise.get_noise_2d(x, y * 0.5) * 0.04
			var ink := Color(tone, tone * 0.98, tone * 0.9)
			if y % 24 == 0 or x % 32 == 16:
				ink = ink.lerp(Color(0.45, 0.62, 0.5), 0.45)
			if x < 24 and y % 24 > 5 and y % 24 < 12 and (x / 4) % 2 == 0:
				ink = Color(0.2, 0.2, 0.22)
			image.set_pixel(x, y, ink)
	for y in 384:
		var first := 96.0 + noise.get_noise_2d(y * 1.7, 40.0) * 22.0
		var drift := maxf(y - 150.0, 0.0) * 0.36
		var second := first + 6.0 + drift + noise.get_noise_2d(y * 2.3, 90.0) * 9.0
		for w in 3:
			image.set_pixel(clampi(int(first) + w, 0, 255), y, Color(0.08, 0.09, 0.2))
			image.set_pixel(clampi(int(second) + w, 0, 255), y, Color(0.45, 0.06, 0.04))
	image.generate_mipmaps()
	return ImageTexture.create_from_image(image)


# ---------------------------------------------------------------- the end of the fuel

## Both tank cars go up: the largest the game has, then fire along the siding, and the paper in the sky.
func tanks_go(tank_6: Vector3, tank_7: Vector3) -> void:
	_char([tank_6, tank_7])
	# On its own node, so that a restart stops what has not gone off yet.
	var fuse := _keep(Node.new())
	for spot: Array in [[0.01, tank_6 + Vector3(0.0, 2.4, 0.0), 12.0, &"strike"], [0.35, tank_7 + Vector3(0.0, 2.4, 0.0), 12.0, &"crash"],
			[0.7, tank_6 + Vector3(3.5, 1.0, 1.0), 8.0, &"bottle"], [1.15, tank_7 + Vector3(-4.0, 1.2, 1.2), 9.0, &"strike"],
			[1.7, tank_6 + Vector3(-2.0, 3.0, 0.5), 7.0, &"bottle"], [2.4, tank_7 + Vector3(5.0, 1.0, 2.0), 7.0, &"bottle"]]:
		var timer := fuse.create_tween()
		timer.tween_interval(spot[0])
		timer.tween_callback(_bang.bind(spot[1], spot[2], spot[3]))
	for x: float in [tank_6.x - 2.5, tank_6.x + 3.5, tank_7.x - 1.0, tank_7.x + 2.5]:
		var fire := Flames.make(self, Vector3(x, 0.1, tank_6.z + randf_range(0.6, 2.4)), randf_range(1.4, 2.4))
		_made.append(fire)
	var strip := Flames.strip(self, tank_6 + Vector3(-5.0, 0.0, 2.6), tank_7 + Vector3(5.0, 0.0, 2.6), 3.0, 0.0)
	_made.append(strip)
	var papers := Paper.new()
	papers.from = (tank_6 + tank_7) * 0.5 + Vector3(3.0, 3.0, 2.0)
	_keep(papers)


func _bang(at: Vector3, radius: float, kind: StringName) -> void:
	Fx.explosion(at, radius, kind)
	Sfx.play_at(&"explosion", at, 6.0)
	var far := mission.player.global_position.distance_to(at)
	mission.stage.shake(clampf(1.0 - far / 60.0, 0.15, 1.0) * 0.09, 0.9)


## The two tanks come out of it black and blistered.
func _char(tanks: Array) -> void:
	for view: MeshInstance3D in map.find_children("*", "MeshInstance3D", true, false):
		var paint := view.material_override as ShaderMaterial
		if paint == null:
			continue
		for at: Vector3 in tanks:
			if view.global_position.distance_to(at) < 0.1:
				var burnt := paint.duplicate() as ShaderMaterial
				burnt.set_shader_parameter(&"tint", Color(0.035, 0.028, 0.024))
				_charred[view] = paint
				view.material_override = burnt
