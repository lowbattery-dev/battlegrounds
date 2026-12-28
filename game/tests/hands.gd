extends TestDriver
## The measuring stick for the arms. Puts every gun in the hands and, at the hip, aimed, sprinting, crawling
## and all through reload, bolt or pump work, knife, grenade and mantle, measures for both arms how far the
## wrist is bent (in space and as seen on the screen) and whether the open end of a sleeve can be seen. At the
## hip it also measures how deep each glove sinks into the gun and how far the palm floats off it.
## Fails when a limit is broken. Run (it needs no window):
## godot --headless --fixed-fps 60 --path game -- --test=hands [--guns=m4a1,ak47] [--out=<folder>]

## Degrees: at rest, in any action, and for a short moment of an action.
const REST := 25.0
const BUSY := 40.0
const MOMENT := 45.0
## Ticks a bend may stay above BUSY.
const MOMENT_TICKS := 9
## Millimetres the glove may sink into the gun, and the palm may stand off it.
const SINK := 3.0
const FLOAT := 4.0
const ASPECTS: Array[float] = [16.0 / 9.0, 16.0 / 10.0, 21.0 / 9.0]
const RESTING: Array[String] = ["hip", "aim", "sprint", "crawl"]
## Degrees the forearm may turn in one tick before it counts as a pop. The quickest real move, a stab, stays under it.
const POP := 30.0
## Metres: how far from the glove the gun is searched, and the size of the boxes it is sorted into.
const NEAR := 0.012
const CELL := 0.012

var _viewmodel: Viewmodel
## What this gun measured: state -> {bend, side, screen, over (ticks in a row), sleeve}.
var _found := {}
var _over: Array[int] = [0, 0]
## Where each forearm pointed a tick ago, or zero when it was not in the picture.
var _pointed: Array[Vector3] = [Vector3.ZERO, Vector3.ZERO]
## What broke, and its worst number, so each fault is said once.
var _bad := {}
var _lines: PackedStringArray = []


func _run() -> void:
	var ids: Array[StringName] = Arsenal.IDS.duplicate()
	for argument in OS.get_cmdline_user_args():
		if argument.begins_with("--guns="):
			ids.assign(Array(argument.trim_prefix("--guns=").split(",")))
	_viewmodel = player.viewmodel as Viewmodel
	await ticks(20)
	var failed := 0
	for id in ids:
		var data := Arsenal.data(id)
		if data == null or not ResourceLoader.exists("res://weapons/models/%s.res" % String(id).get_slice("+", 0)):
			continue
		_found = {}
		_bad = {}
		await _gun(data)
		_say(id)
		failed += int(not _bad.is_empty())
	print("hands: %d of %d guns break a limit" % [failed, ids.size()])
	if out != "":
		var file := FileAccess.open(out.path_join("hands.txt"), FileAccess.WRITE)
		file.store_string("\n".join(_lines) + "\n")
	finish(1 if failed > 0 else 0)


func _say(id: StringName) -> void:
	var parts: PackedStringArray = []
	for state: String in _found:
		var f: Dictionary = _found[state]
		if state == "touch":
			parts.append("sinks %.0f/%.0f floats %.0f/%.0f mm" % [f.sink[0], f.sink[1], f.gap[0], f.gap[1]])
		else:
			parts.append("%s %.0f/%.0f (screen %.0f/%.0f, step %.0f/%.0f)" % [state, f.bend[0], f.bend[1], f.screen[0], f.screen[1],
					f.step[0], f.step[1]])
	var line := "%-14s %s" % [id, "; ".join(parts)]
	_lines.append(line)
	print(line)
	for bad: String in _bad:
		var said := "  FAIL %s %s %.0f" % [id, bad, _bad[bad]]
		_lines.append(said)
		print(said)


func _fail(what: String, worst: float = 0.0) -> void:
	_bad[what] = maxf(_bad.get(what, 0.0), worst)


func _gun(data: WeaponData) -> void:
	var slot := 1 if Arsenal.is_secondary(data) else 0
	player.give(slot, data)
	player.switch_to(slot)
	for gun in player.weapons:
		gun.infinite_reserve = true
	player.infinite_grenades = true
	player.teleport((main.map.get_node("PlayerSpawn") as Node3D).global_transform)
	hold([])
	await ticks(90)

	await _watch("hip", 30)
	_touching()
	hold([&"aim"])
	await ticks(50)
	await _watch("aim", 10)
	hold([&"sprint"], Vector2(0, 1))
	await ticks(30)
	await _watch("sprint", 40)
	hold([])
	await ticks(30)
	for from: int in [0, maxi(data.magazine - 1, 0)]:
		await _reload(from)
	if data.action != WeaponData.Action.SELF:
		player.weapon.refill()
		player.weapon.pull_trigger()
		await _watch("work", int(data.seconds_per_shot() * 60.0) + 10)
		await ticks(30)
	hold([&"melee"])
	await _watch("knife", 3)
	hold([])
	await _watch("knife", 50)
	await ticks(30)
	hold([&"grenade"])
	await _watch("grenade", 45)
	hold([])
	await _watch("grenade", 45)
	await ticks(60)
	for i in 60:
		_viewmodel._mantle = clampf(minf(i / 8.0, (59 - i) / 16.0), 0.0, 1.0)
		await get_tree().physics_frame
		_sample("mantle")
	player.teleport((main.map.get_node("PlayerSpawn") as Node3D).global_transform)
	await ticks(20)
	hold([&"crouch"])
	await ticks(20)
	hold([&"prone"])
	await ticks(1)
	hold([], Vector2(0, 1))
	await ticks(40)
	await _watch("crawl", 40)
	hold([])
	await ticks(20)
	hold([&"crouch"])
	await ticks(20)
	hold([&"jump"])
	await ticks(2)
	hold([])
	await ticks(60)


func _reload(from: int) -> void:
	var weapon := player.weapon
	weapon.cancel_reload()
	weapon.ammo = from
	await ticks(5)
	if not weapon.start_reload():
		return
	while weapon.state == Weapon.State.RELOADING:
		await get_tree().physics_frame
		_sample("reload")
	await _watch("reload", 10)


func _watch(state: String, count: int) -> void:
	_over = [0, 0]
	_pointed = [Vector3.ZERO, Vector3.ZERO]
	for i in count:
		await get_tree().physics_frame
		_sample(state)


func _sample(state: String) -> void:
	if not _found.has(state):
		_found[state] = {"bend": [0.0, 0.0], "screen": [0.0, 0.0], "step": [0.0, 0.0]}
	var found: Dictionary = _found[state]
	var arms: Array = _viewmodel._arms._arms
	for side in 2:
		var arm: ViewArm = arms[side]
		if not arm.is_visible_in_tree():
			_pointed[side] = Vector3.ZERO
			continue
		var wrist := arm.transform.origin
		var straight := arm.transform.basis.z.normalized()
		var along := arm.forearm_direction()
		# A hand wholly out of the picture cannot look broken.
		if not _on_screen(wrist, 21.0 / 9.0, 0.25) and not _on_screen(wrist - straight * 0.09, 21.0 / 9.0, 0.25):
			continue
		var step := rad_to_deg(along.angle_to(_pointed[side])) if _pointed[side] != Vector3.ZERO else 0.0
		_pointed[side] = along
		found.step[side] = maxf(found.step[side], step)
		if step > POP:
			_fail("%s forearm pops %s, degrees in a tick" % ["left" if side == 0 else "right", state], step)
		var bend := rad_to_deg(straight.angle_to(along))
		found.bend[side] = maxf(found.bend[side], bend)
		var seen := _seen_bend(wrist, straight, along)
		found.screen[side] = maxf(found.screen[side], seen)
		var who := "%s %s" % ["left" if side == 0 else "right", state]
		if state in RESTING:
			if bend > REST:
				_fail("%s wrist, degrees" % who, bend)
		else:
			_over[side] = _over[side] + 1 if bend > BUSY else 0
			if bend > MOMENT or _over[side] > MOMENT_TICKS:
				_fail("%s wrist past %.0f, degrees" % [who, BUSY], bend)
		for aspect in ASPECTS:
			if _on_screen(arm.sleeve_end(), aspect, 0.0):
				_fail("%s sleeve end in view at %.2f" % [who, aspect])


## Where a point of the view lands on the screen: -1 to 1 both ways.
func _project(at: Vector3, aspect: float) -> Vector2:
	var tall := tan(deg_to_rad(Viewmodel.VIEW_FOV) * 0.5) * -at.z
	return Vector2(at.x / (tall * aspect), at.y / tall)


func _on_screen(at: Vector3, aspect: float, margin: float) -> bool:
	if at.z > -0.03:
		return false
	var p := _project(at, aspect)
	return absf(p.x) < 1.0 + margin and absf(p.y) < 1.0 + margin


## The kink between sleeve and hand as the eye sees it, when both are long enough on the screen to tell.
func _seen_bend(wrist: Vector3, straight: Vector3, along: Vector3) -> float:
	var knuckle := wrist - straight * 0.09
	var back := wrist + along * 0.08
	if knuckle.z > -0.05 or back.z > -0.05:
		return 0.0
	var scale := Vector2(16.0, 9.0)
	var hand := (_project(knuckle, 16.0 / 9.0) - _project(wrist, 16.0 / 9.0)) * scale
	var arm := (_project(wrist, 16.0 / 9.0) - _project(back, 16.0 / 9.0)) * scale
	if hand.length() < 0.7 or arm.length() < 0.7:
		return 0.0
	return rad_to_deg(absf(hand.angle_to(arm)))


## How deep each glove is in the gun, and how far the nearest of the palm is from it.
func _touching() -> void:
	var sink := [0.0, 0.0]
	var gap := [0.0, 0.0]
	var arms: Array = _viewmodel._arms._arms
	var guns: Array[Node3D] = [_viewmodel._view]
	if _viewmodel._twin:
		guns.append(_viewmodel._twin)
	for side in 2:
		var arm: ViewArm = arms[side]
		if not arm.is_visible_in_tree():
			continue
		var glove := _glove(arm)
		var box := AABB(glove[0][0], Vector3.ZERO)
		for p: Vector3 in glove[0]:
			box = box.expand(p)
		var near := _triangles(guns, box.grow(0.02))
		var metal := near.size()
		if side == 0 and _viewmodel._view.model.hold == GunModel.Hold.PISTOL:
			near.append_array(_hand_faces(arms[1]))
		var grid := _grid(near)
		var deepest := 0.0
		var closest := 1.0
		var points: PackedVector3Array = glove[0]
		var palm: PackedByteArray = glove[1]
		for i in points.size():
			var hit := _nearest(points[i], near, grid.get(Vector3i((points[i] / CELL).floor()), PackedInt32Array()))
			if hit.x < NEAR and (metal == near.size() or _nearest(points[i], near.slice(0, metal), PackedInt32Array(range(0, metal, 3))).y < 0.0):
				deepest = maxf(deepest, -hit.y)
			if palm[i]:
				closest = minf(closest, hit.x)
		sink[side] = deepest * 1000.0
		gap[side] = closest * 1000.0
		var who := "left" if side == 0 else "right"
		if sink[side] > SINK:
			_fail("%s glove sinks, mm" % who, sink[side])
		if gap[side] > FLOAT:
			_fail("%s palm floats, mm" % who, gap[side])
	_found["touch"] = {"sink": sink, "gap": gap}


## Every fourth point of the posed glove in the view, and which of them are on the palm.
func _glove(arm: ViewArm) -> Array:
	var points := PackedVector3Array()
	var palm := PackedByteArray()
	var local := arm.transform.affine_inverse()
	for node in _gloves(arm):
		for surface in node.mesh.get_surface_count():
			var skinned := _skinned(arm, node, surface)
			var placed: PackedVector3Array = skinned[0]
			var on_hand: PackedFloat32Array = skinned[1]
			for v in range(0, placed.size(), 4):
				var at := local * placed[v]
				points.append(placed[v])
				palm.append(1 if on_hand[v] > 0.55 and at.y < -0.004 and at.z < -0.02 else 0)
	return [points, palm]


## The posed glove as triangles in the view, for the other hand to rest on.
func _hand_faces(arm: ViewArm) -> PackedVector3Array:
	var faces := PackedVector3Array()
	if not arm.is_visible_in_tree():
		return faces
	for node in _gloves(arm):
		for surface in node.mesh.get_surface_count():
			var placed: PackedVector3Array = _skinned(arm, node, surface)[0]
			for i: int in node.mesh.surface_get_arrays(surface)[Mesh.ARRAY_INDEX]:
				faces.append(placed[i])
	return faces


func _gloves(arm: ViewArm) -> Array[MeshInstance3D]:
	var found: Array[MeshInstance3D] = []
	for node: MeshInstance3D in arm.find_children("*", "MeshInstance3D", true, false):
		if not node.name.begins_with("Sleeve"):
			found.append(node)
	return found


## Where each point of one surface of the glove is in the view, and how much of it moves with the hand itself.
func _skinned(arm: ViewArm, node: MeshInstance3D, surface: int) -> Array:
	var skeleton: Skeleton3D = arm._skeleton
	skeleton.force_update_all_bone_transforms()
	var skin := node.skin
	var poses: Array[Transform3D] = []
	var hand_bind := -1
	for i in skin.get_bind_count():
		var bone := skin.get_bind_bone(i)
		if bone < 0:
			bone = skeleton.find_bone(skin.get_bind_name(i))
		if skeleton.get_bone_name(bone) == "hand":
			hand_bind = i
		poses.append(skeleton.get_bone_global_pose(bone) * skin.get_bind_pose(i))
	var to_view := arm.transform * (arm.global_transform.affine_inverse() * skeleton.global_transform)
	var arrays := node.mesh.surface_get_arrays(surface)
	var verts: PackedVector3Array = arrays[Mesh.ARRAY_VERTEX]
	var bones: PackedInt32Array = arrays[Mesh.ARRAY_BONES]
	var weights: PackedFloat32Array = arrays[Mesh.ARRAY_WEIGHTS]
	var per := bones.size() / verts.size()
	var placed := PackedVector3Array()
	var on_hand := PackedFloat32Array()
	placed.resize(verts.size())
	on_hand.resize(verts.size())
	for v in verts.size():
		var at := Vector3.ZERO
		var share := 0.0
		for k in per:
			var w := weights[v * per + k]
			if w > 0.0:
				at += (poses[bones[v * per + k]] * verts[v]) * w
				if bones[v * per + k] == hand_bind:
					share += w
		placed[v] = to_view * at
		on_hand[v] = share
	return [placed, on_hand]


## The gun's triangles that reach into a box, three corners after each other, in the view. The trigger is left
## out, which the first finger is meant to close round, and the loose round that is not in the gun at rest.
func _triangles(guns: Array[Node3D], box: AABB) -> PackedVector3Array:
	var out_ := PackedVector3Array()
	for gun in guns:
		var skip: Array = []
		for part: StringName in [&"trigger", &"round", &"round2", &"projectile"]:
			skip.append((gun as Viewmodel.GunView).parts.get(part))
		for node: MeshInstance3D in gun.find_children("*", "MeshInstance3D", true, false):
			if not node.is_visible_in_tree() or node in skip:
				continue
			var at := _viewmodel.global_transform.affine_inverse() * node.global_transform
			var faces := node.mesh.get_faces()
			for i in range(0, faces.size(), 3):
				var a := at * faces[i]
				var b := at * faces[i + 1]
				var c := at * faces[i + 2]
				if box.intersects(AABB(a, Vector3.ZERO).expand(b).expand(c).grow(0.001)):
					out_.append(a)
					out_.append(b)
					out_.append(c)
	return out_


## For each small box of space, the triangles that pass within reach of it.
func _grid(faces: PackedVector3Array) -> Dictionary:
	var grid := {}
	for i in range(0, faces.size(), 3):
		var box := AABB(faces[i], Vector3.ZERO).expand(faces[i + 1]).expand(faces[i + 2]).grow(NEAR)
		var low := Vector3i((box.position / CELL).floor())
		var high := Vector3i((box.end / CELL).floor())
		for x in range(low.x, high.x + 1):
			for y in range(low.y, high.y + 1):
				for z in range(low.z, high.z + 1):
					var cell := Vector3i(x, y, z)
					if not grid.has(cell):
						grid[cell] = PackedInt32Array()
					grid[cell].append(i)
	return grid


## x: distance to the nearest of these triangles. y: the same, negative when behind it (inside the metal).
## Where several triangles share the nearest edge, the one that faces the point most squarely decides.
func _nearest(p: Vector3, faces: PackedVector3Array, which: PackedInt32Array) -> Vector2:
	var best := 1.0
	var side := 1.0
	var facing := 0.0
	for i in which:
		var a := faces[i]
		var b := faces[i + 1]
		var c := faces[i + 2]
		var q := _closest_on(p, a, b, c)
		var d := p.distance_squared_to(q)
		if d > best + 1e-9:
			continue
		var turn := (p - q).normalized().dot((c - a).cross(b - a).normalized())
		if d < best - 1e-9 or absf(turn) > facing:
			side = signf(turn)
			facing = absf(turn)
		best = minf(best, d)
	best = sqrt(best)
	return Vector2(best, best * side)


static func _closest_on(p: Vector3, a: Vector3, b: Vector3, c: Vector3) -> Vector3:
	var n := (b - a).cross(c - a)
	if n.length_squared() > 1e-14:
		var q := p - n * ((p - a).dot(n) / n.length_squared())
		if (b - a).cross(q - a).dot(n) >= 0.0 and (c - b).cross(q - b).dot(n) >= 0.0 and (a - c).cross(q - c).dot(n) >= 0.0:
			return q
	var best := Geometry3D.get_closest_point_to_segment(p, a, b)
	for q: Vector3 in [Geometry3D.get_closest_point_to_segment(p, b, c), Geometry3D.get_closest_point_to_segment(p, c, a)]:
		if p.distance_squared_to(q) < p.distance_squared_to(best):
			best = q
	return best
