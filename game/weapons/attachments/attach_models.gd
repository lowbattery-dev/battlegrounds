extends Object
## The look of a gun with things mounted on it: a copy of the gun's model with its iron sights taken off
## where a new sight needs the room, the new parts listed in "mounted", and the points the hands and eyes
## use moved to match. Where each thing sits on each gun is in mounts.json (see make_mounts.gd).
##
## For anything drawn in the world (soldiers, kill cams), model() and world_parts() are all that is needed.

const Surgery := preload("res://weapons/attachments/mesh_surgery.gd")
const Mounts := preload("res://weapons/attachments/make_mounts.gd")
const Leaf := preload("res://weapons/attachments/leaf_sight.gd")
const DATA := "res://weapons/attachments/mounts.json"
const PARTS := "res://weapons/attachments/models/%s.res"
const GUNS := "res://weapons/models/%s.res"
## From the eye to the back of each sight when aiming.
const RELIEF := {&"red_dot": 0.17, &"reflex": 0.2, &"scope4x": 0.09, &"heat": 0.09, &"vzoom": 0.09}
## Line of sight over whatever still stands ahead of the sight.
const CLEARANCE := 0.012
## A bigger magazine reaches this much of its own length further out.
const LONGER := 0.4
## Where the launcher's ladder sight stands: left of the gun, its bead this far above the gun's own sights.
const LEAF_LEFT := -0.05
const LEAF_OVER := 0.03
const GRIP_HIP := Vector3(-0.022, 0.034, 0.0)
## The second pistol of a pair, seen from the first.
const TWIN := Vector3(-0.24, 0.0, 0.0)

static var _made := {}
static var _table := {}


## The model for a gun as it is, with everything on it. A gun with nothing on it gets its own model.
static func model(gun: WeaponData) -> GunModel:
	var plain := _plain(gun)
	if gun.fitted.is_empty():
		return plain
	# The ladder's marks depend on the field of view the player has chosen.
	var made := "%s/%d" % [gun.key, Settings.num(&"fov")] if &"launcher" in gun.fitted else String(gun.key)
	if not _made.has(made):
		_made[made] = _build(gun, plain)
	return _made[made]


static func _plain(gun: WeaponData) -> GunModel:
	var path := GUNS % gun.id
	if ResourceLoader.exists(path):
		var found := load(path) as GunModel
		if found and found.parts.has(&"body"):
			return found
	return Viewmodel.StandIn.model(gun)


## A part that has no model yet is fitted and counted, but not drawn.
static func _made_yet(name: StringName) -> bool:
	return ResourceLoader.exists(PARTS % name)


static func part_model(name: StringName) -> GunModel:
	return load(PARTS % name) as GunModel


static func mounts(id: StringName) -> Dictionary:
	if _table.is_empty():
		_table = JSON.parse_string(FileAccess.get_file_as_string(DATA))
	return _table.get(String(id), {})


static func _build(gun: WeaponData, plain: GunModel) -> GunModel:
	var out := plain.duplicate() as GunModel
	out.parts = plain.parts.duplicate()
	out.fits = plain.fits.duplicate()
	out.hinges = plain.hinges.duplicate()
	out.mounted = []
	out.plain = plain
	var at := mounts(gun.id)
	if at.is_empty():
		return out
	_clear(out, gun, plain, at)
	for part: StringName in gun.fitted:
		if part in Attachments.SIGHTS and not _made_yet(part):
			continue
		match part:
			&"red_dot", &"reflex", &"holo", &"scope2x", &"scope3x", &"scope4x", &"heat", &"vzoom": _sight(out, gun, plain, at, part)
			&"silencer": _silencer(out, at)
			&"big_mag": _longer(out)
			&"tape_mag": _taped(out)
			&"grip": _grip(out, at)
			&"launcher", &"shotgun": _under(out, gun, plain, at, part)
			&"rapid": _rapid(out)
			&"speed_loader": _mount(out, &"loader", part_model(&"loader"), &"body", Transform3D.IDENTITY)
			&"akimbo": out.twin = true
	return out


## Put a part of an attachment's model on the gun, riding the gun's part called "on".
static func _mount(out: GunModel, on: StringName, from: GunModel, part: StringName, at: Transform3D) -> void:
	out.mounted.append({"part": on, "mesh": from.parts[part], "model": from, "at": at})


static func _place(at: Vector3) -> Transform3D:
	return Transform3D(Basis.IDENTITY, at)


## Take triangles off a part, by the runs stored for it, or found again if the gun has been remodelled.
static func _take_off(out: GunModel, part: StringName, stored: Variant, gone: Callable) -> void:
	if not out.parts.has(part):
		return
	var mesh := out.parts[part]
	var found: Array = stored if stored is Array and Surgery.fits(mesh, stored) else Surgery.runs(mesh, gone)
	var made := Surgery.without(mesh, found)
	if made:
		out.parts[part] = made
	else:
		out.parts.erase(part)


## Make room before anything goes on: a new sight takes the iron sights off, and both it and whatever
## hangs underneath clear what make_mounts.gd boxed off, such as a built-in front grip.
static func _clear(out: GunModel, gun: WeaponData, plain: GunModel, at: Dictionary) -> void:
	var boxes: Array = at.get("cut", [])
	var boxed := func(box: AABB) -> bool: return Mounts.in_boxes(box, boxes)
	if not Arsenal.data(gun.id).scoped and Attachments.SIGHTS.any(func(s: StringName) -> bool: return s in gun.fitted and _made_yet(s)):
		var stored: Dictionary = at.get("gone", {})
		_take_off(out, &"body", stored.get("body"), func(box: AABB) -> bool: return Mounts.is_iron_sight(box, plain) or Mounts.in_boxes(box, boxes))
		for part: StringName in [&"bolt", &"handle"]:
			_take_off(out, part, stored.get(String(part)), func(box: AABB) -> bool: return Mounts.is_iron_sight(box, plain))
	elif not boxes.is_empty() and [&"grip", &"launcher", &"shotgun"].any(func(p: StringName) -> bool: return p in gun.fitted):
		_take_off(out, &"body", at.get("cut_gone"), boxed)


static func _sight(out: GunModel, gun: WeaponData, plain: GunModel, at: Dictionary, kind: StringName) -> void:
	# A rifle with a telescopic sight of its own keeps it, and the new thing is added to it.
	if Arsenal.data(gun.id).scoped:
		if kind == &"heat":
			var clip := part_model(&"clipon")
			_mount(out, &"body", clip, &"body", _place(Vector3(0.0, plain.sight_height, plain.front_sight_z - 0.006)))
		else:
			_mount(out, &"body", part_model(&"collar"), &"body", _place(Vector3(0.0, plain.sight_height, plain.rear_sight_z - 0.07)))
		return
	var sight := part_model(kind)
	var height: float = sight.hinges.window.y
	var z: float = at.z
	var deck: float = at.deck
	var axis := maxf(deck + height, at.clear + CLEARANCE)
	var rise := axis - height - deck
	if rise > 0.004:
		var block := part_model(&"riser")
		_mount(out, &"body", block, &"body", Transform3D(Basis.from_scale(Vector3(1.0, rise / 0.01, 1.0)), Vector3(0.0, deck - 0.001, z)))
	if at.has("side"):
		_mount(out, &"body", part_model(&"sidemount"), &"body", _place(Vector3(at.side, deck - 0.02, z)))
	var base := Vector3(0.0, axis - height, z)
	_mount(out, &"body", sight, &"body", _place(base))
	out.sight_height = axis
	out.rear_sight_z = z + sight.hinges.rear.z
	out.front_sight_z = z + sight.hinges.window.z
	out.eye_relief = RELIEF[kind]
	if kind in [&"red_dot", &"reflex"]:
		var size: Vector3 = sight.hinges.window_size
		out.optic = {"kind": kind, "at": base + sight.hinges.window, "size": Vector2(size.x, -size.z), "round": size.y > 0.5}


static func _silencer(out: GunModel, at: Dictionary) -> void:
	var can := part_model(StringName("silencer_" + str(at.silencer)))
	var mouth := Vector3(0.0, at.muzzle[0], at.muzzle[1] + 0.004)
	_mount(out, &"body", can, &"body", _place(mouth))
	out.muzzle = mouth + can.hinges.tip
	out.flash = 0.0


static func _longer(out: GunModel) -> void:
	if not out.parts.has(&"magazine"):
		return
	var way := out.load_way.normalized()
	var before := out.parts[&"magazine"].get_aabb()
	out.parts[&"magazine"] = Surgery.longer(out.parts[&"magazine"], way, LONGER)
	var grew := out.parts[&"magazine"].get_aabb().size.y - before.size.y
	out.load_point += way * maxf(grew, 0.0) * 0.6


static func _taped(out: GunModel) -> void:
	if not out.parts.has(&"magazine"):
		return
	var single: Mesh = out.parts[&"magazine"]
	var whole := single.get_aabb()
	var made := Surgery.taped(single)
	out.parts[&"magazine"] = made[0]
	var shift: Vector3 = made[1]
	out.hinges[&"spare_shift"] = shift
	# Wrap the tape round both, below the gun where it is seen.
	var height := whole.position.y + whole.size.y * 0.3
	var across := _across(single, height, whole)
	var tape := part_model(&"tape")
	var size := Basis.from_scale(Vector3(whole.size.x + shift.x + 0.003, 0.034, (across.y - across.x) + 0.004))
	_mount(out, &"magazine", tape, &"body", Transform3D(size, Vector3(whole.get_center().x - shift.x * 0.5, height - shift.y * 0.5, (across.x + across.y) * 0.5)))


## How far a mesh reaches along the gun where it is cut at this height: x from, y to. A box has no corners
## half way down, so it is the edges that are followed.
static func _across(mesh: Mesh, height: float, whole: AABB) -> Vector2:
	var found := Vector2(INF, -INF)
	var faces := mesh.get_faces()
	for i in faces.size():
		var a := faces[i]
		var b := faces[i - i % 3 + (i + 1) % 3]
		if (a.y - height) * (b.y - height) < 0.0:
			var z := lerpf(a.z, b.z, (height - a.y) / (b.y - a.y))
			found = Vector2(minf(found.x, z), maxf(found.y, z))
	return found if found.x < found.y else Vector2(whole.position.z, whole.end.z)


static func _grip(out: GunModel, at: Dictionary) -> void:
	var grip := part_model(&"grip")
	var top := Vector3(0.0, at.grip[0], at.grip[1])
	var rides := out.parts.has(&"pump")
	_mount(out, &"pump" if rides else &"body", grip, &"body", _place(top))
	out.support = top + grip.hinges.palm
	out.guard_half = 0.016
	out.hold = GunModel.Hold.FOREGRIP
	out.ride_pump = rides
	out.fits.erase(&"hold")
	# Held a little higher and further in from the edge, or the fist and its grip are off the bottom.
	out.hip_offset += GRIP_HIP


static func _under(out: GunModel, gun: WeaponData, plain: GunModel, at: Dictionary, kind: StringName) -> void:
	var thing := part_model(kind)
	var top := Vector3(0.0, at.under[0], at.under[1])
	for part: StringName in thing.parts:
		# The tube, pump and trigger move on their own; the rest is part of the gun.
		_mount(out, &"body" if part == &"body" else part, thing, part, _place(top))
	var round_ := part_model(&"round40" if kind == &"launcher" else &"shell12")
	_mount(out, &"ub_round", round_, &"body", Transform3D.IDENTITY)
	out.hinges[&"ub_trigger"] = top + thing.hinges.trigger_pivot
	out.hinges[&"ub_palm"] = top + thing.hinges.palm
	out.hinges[&"ub_breech"] = top + thing.hinges.breech
	out.hinges[&"ub_mouth"] = top + thing.hinges.tube_mouth
	out.support = top + thing.hinges.palm
	out.hold = GunModel.Hold.GUARD
	out.fits.erase(&"hold")
	if kind == &"launcher":
		_leaf(out, gun, plain, top)


## The ladder sight, on a bracket from the launcher.
static func _leaf(out: GunModel, gun: WeaponData, plain: GunModel, top: Vector3) -> void:
	var data := Attachments.under_data(gun)
	var bead := Vector3(LEAF_LEFT, plain.sight_height + LEAF_OVER, top.z + 0.02)
	var drop := maxf(bead.y - top.y, Leaf.below(Leaf.MARKS[-1], data) + 0.012)
	var sight := Leaf.model(data, drop)
	_mount(out, &"leaf", sight, &"body", _place(bead))
	out.hinges[&"leaf"] = bead + Vector3(0.0, -drop, 0.0)
	out.hinges[&"leaf_bead"] = bead


static func _rapid(out: GunModel) -> void:
	out.parts.erase(&"trigger")
	_mount(out, &"trigger", part_model(&"rapid"), &"body", Transform3D.IDENTITY)


## The parts for a gun in the world, to hang beside its plain merged mesh in the same gun space:
## everything mounted, a changed magazine over the plain one, and the second pistol of a pair. "of" is
## what model() returned; for a gun's key, world_parts(model(Arsenal.data(key))).
static func world_parts(of: GunModel) -> Node3D:
	var out := Node3D.new()
	out.name = "Attachments"
	# A longer or taped magazine lies over the plain one and hides it.
	var changed: bool = of.plain != null and of.parts.has(&"magazine") and of.parts[&"magazine"] != of.plain.parts.get(&"magazine")
	if changed:
		out.add_child(_world(of.parts[&"magazine"], of.world_skin(), Transform3D.IDENTITY))
	for item: Dictionary in of.mounted:
		if item.part in [&"ub_round", &"loader", &"leaf"]:
			continue
		var node := _world(item.mesh, (item.model as GunModel).world_skin(), item.at)
		out.add_child(node)
		if item.part == &"magazine":
			node.set_meta(&"at", item.at)
	if changed:
		out.get_child(0).set_meta(&"at", Transform3D.IDENTITY)
	if of.twin:
		for part: StringName in of.parts:
			if part != &"round":
				out.add_child(_world(of.parts[part], of.world_skin(), _place(TWIN)))
	return out


## Keep what rides the magazine with it while a soldier changes it.
static func move_magazine(world: Node3D, by: Vector3, shown: bool) -> void:
	for node: MeshInstance3D in world.get_children():
		if node.has_meta(&"at"):
			node.transform = Transform3D(Basis.IDENTITY, by) * (node.get_meta(&"at") as Transform3D)
			node.visible = shown


static func _world(mesh: Mesh, skin: Material, at: Transform3D) -> MeshInstance3D:
	var node := MeshInstance3D.new()
	node.mesh = mesh
	node.material_override = skin
	node.transform = at
	node.visibility_range_end = 30.0
	node.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	return node
