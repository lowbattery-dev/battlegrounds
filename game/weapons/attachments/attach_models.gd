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
const RELIEF := {&"red_dot": 0.17, &"reflex": 0.15, &"holo": 0.135, &"scope2x": 0.08, &"scope3x": 0.08, &"scope4x": 0.09, &"heat": 0.09,
	&"vzoom": 0.09}
## The sights with glass to look through, and the mark each one shows (see glass.gdshader).
const MARKS := {&"red_dot": 0, &"holo": 1, &"reflex": 2, &"scope2x": 3, &"scope3x": 4}
## A pistol takes its sights in a smaller size.
const PISTOL_SIGHT := 0.68
## Muzzle devices and silencers come in three sizes.
const MUZZLE_SIZE := {"small": 0.85, "medium": 1.0, "large": 1.2}
## The longer and shorter barrels add or take off at most this much.
const BARREL := 0.11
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
	# The barrel first: what goes on the muzzle has to find its new end.
	for part: StringName in gun.fitted:
		if part in Attachments.BARRELS:
			_barrel(out, at, part)
	for part: StringName in gun.fitted:
		if part in Attachments.SIGHTS and not _made_yet(part):
			continue
		match part:
			&"red_dot", &"reflex", &"holo", &"scope2x", &"scope3x", &"scope4x", &"heat", &"vzoom": _sight(out, gun, plain, at, part)
			&"silencer": _silencer(out, at)
			&"brake", &"compensator", &"flash_hider", &"choke": _muzzle(out, at, part)
			&"laser", &"lamp": _side(out, at, part)
			&"slant_grip": _slant(out, at)
			&"bipod": _bipod(out, at)
			&"light_stock": _stock(out, at)
			&"cheek_pad": _pad(out, at)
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
	var telescoped := Arsenal.data(gun.id).scoped
	# A heat sight or the zoom ring goes onto a rifle's own telescope; every other sight takes its place.
	if Attachments.SIGHTS.any(func(s: StringName) -> bool: return s in gun.fitted and _made_yet(s) and not (telescoped and s in [&"heat", &"vzoom"])):
		var stored: Dictionary = at.get("gone", {})
		_take_off(out, &"body", stored.get("body"), func(box: AABB) -> bool: return Mounts.is_iron_sight(box, plain) or Mounts.in_boxes(box, boxes) or telescoped and Mounts.is_telescope(box, plain))
		for part: StringName in [&"bolt", &"handle"]:
			_take_off(out, part, stored.get(String(part)), func(box: AABB) -> bool: return Mounts.is_iron_sight(box, plain))
	elif not boxes.is_empty() and [&"grip", &"launcher", &"shotgun"].any(func(p: StringName) -> bool: return p in gun.fitted):
		_take_off(out, &"body", at.get("cut_gone"), boxed)


static func _sight(out: GunModel, gun: WeaponData, plain: GunModel, at: Dictionary, kind: StringName) -> void:
	# A rifle with a telescopic sight of its own keeps it for these two, and the new thing is added to it.
	if Arsenal.data(gun.id).scoped and kind in [&"heat", &"vzoom"]:
		if kind == &"heat":
			var clip := part_model(&"clipon")
			_mount(out, &"body", clip, &"body", _place(Vector3(0.0, plain.sight_height, plain.front_sight_z - 0.006)))
		else:
			_mount(out, &"body", part_model(&"collar"), &"body", _place(Vector3(0.0, plain.sight_height, plain.rear_sight_z - 0.07)))
		return
	var sight := part_model(kind)
	var pistol := gun.group == WeaponData.Group.PISTOL
	var size := PISTOL_SIGHT if pistol else 1.0
	var height: float = sight.hinges.window.y * size
	var z: float = at.z
	var deck: float = at.deck
	var axis := maxf(deck + height, at.clear + CLEARANCE)
	var rise := axis - height - deck
	if rise > 0.004 and not pistol:
		var block := part_model(&"riser")
		_mount(out, &"body", block, &"body", Transform3D(Basis.from_scale(Vector3(1.0, rise / 0.01, 1.0)), Vector3(0.0, deck - 0.001, z)))
	if at.has("side"):
		_mount(out, &"body", part_model(&"sidemount"), &"body", _place(Vector3(at.side, deck - 0.02, z)))
	var base := Vector3(0.0, axis - height, z)
	_mount(out, &"body", sight, &"body", Transform3D(Basis.from_scale(Vector3.ONE * size), base))
	out.sight_height = axis
	out.rear_sight_z = z + sight.hinges.rear.z * size
	out.front_sight_z = z + sight.hinges.window.z * size
	# A pistol is aimed at arm's length whatever is on it.
	out.eye_relief = plain.eye_relief if pistol else RELIEF[kind]
	if kind in MARKS:
		var window: Vector3 = sight.hinges.window_size
		out.optic = {"kind": kind, "mark": MARKS[kind], "at": base + sight.hinges.window * size, "size": Vector2(window.x, -window.z) * size,
			"round": window.y > 0.5}


## The end of the barrel, wherever a longer or shorter one has put it.
static func _mouth(out: GunModel, at: Dictionary) -> Vector3:
	var moved := out.muzzle.z - out.plain.muzzle.z
	return Vector3(0.0, at.muzzle[0], at.muzzle[1] + 0.004 + moved)


static func _silencer(out: GunModel, at: Dictionary) -> void:
	var can := part_model(StringName("silencer_" + str(at.silencer)))
	var mouth := _mouth(out, at)
	_mount(out, &"body", can, &"body", _place(mouth))
	out.muzzle = mouth + can.hinges.tip
	out.flash = 0.0


static func _muzzle(out: GunModel, at: Dictionary, kind: StringName) -> void:
	var device := part_model(kind)
	# A choke is made for one bore; the others for three.
	var size: float = 1.0 if kind == &"choke" else MUZZLE_SIZE[str(at.silencer)]
	var mouth := _mouth(out, at)
	_mount(out, &"body", device, &"body", Transform3D(Basis.from_scale(Vector3.ONE * size), mouth))
	out.muzzle = mouth + device.hinges.tip * size
	out.flash *= Attachments.FLASH.get(kind, 1.0)


## The bare stretch of barrel is drawn out, or a piece of it is taken out, and the end moves with it.
static func _barrel(out: GunModel, at: Dictionary, kind: StringName) -> void:
	if not at.has("barrel"):
		return
	var from: float = at.barrel[0]
	var to: float = at.barrel[1]
	var cut := minf(to - from, BARREL) if kind == &"short_barrel" else 0.0
	var by := cut if kind == &"short_barrel" else -BARREL
	var where := from if kind == &"short_barrel" else lerpf(from, to, 0.5)
	for part: StringName in [&"body", &"barrels", &"bolt"]:
		if out.parts.has(part):
			out.parts[part] = Surgery.moved_end(out.parts[part], where, by, out.plain.muzzle.y)
	out.muzzle.z += by
	if out.front_sight_z < where:
		out.front_sight_z += by


## Laser and lamp clamp to the left of the fore-end, where they are seen; under the nose of a pistol.
static func _side(out: GunModel, at: Dictionary, kind: StringName) -> void:
	var thing := part_model(kind)
	var placed: Transform3D
	if at.has("rail"):
		# Upside down, and small enough for a pistol.
		placed = Transform3D(Basis(Vector3.BACK, PI) * Basis.from_scale(Vector3.ONE * 0.72), Vector3(0.0, at.rail[0], at.rail[1]))
	else:
		placed = Transform3D(Basis(Vector3.BACK, PI * 0.5), Vector3(at.flank[0], at.flank[1], at.flank[2]))
	_mount(out, &"body", thing, &"body", placed)
	out.hinges[&"emit"] = placed * (thing.hinges.emit as Vector3)


static func _slant(out: GunModel, at: Dictionary) -> void:
	var grip := part_model(&"slant_grip")
	var top := Vector3(0.0, at.grip[0], at.grip[1])
	var rides := out.parts.has(&"pump")
	_mount(out, &"pump" if rides else &"body", grip, &"body", _place(top))
	out.support = top + grip.hinges.palm
	out.guard_half = 0.015
	out.hold = GunModel.Hold.GUARD
	out.ride_pump = rides
	out.fits.erase(&"hold")


## A clamp with two legs folded along the barrel; gadgets.gd swings them down.
static func _bipod(out: GunModel, at: Dictionary) -> void:
	if not at.has("bipod"):
		return
	var legs := part_model(&"bipod")
	var top := Vector3(0.0, at.bipod[0], at.bipod[1])
	_mount(out, &"body", legs, &"body", _place(top))
	_mount(out, &"bipod_l", legs, &"leg_l", _place(top))
	_mount(out, &"bipod_r", legs, &"leg_r", _place(top))
	out.hinges[&"bipod_pivot"] = top + legs.hinges.pivot


## The gun's own stock comes off and the open one goes on, as long as the old one was.
static func _stock(out: GunModel, at: Dictionary) -> void:
	if not at.has("stock"):
		return
	var spec: Dictionary = at.stock
	_take_off(out, &"body", spec.gone, func(box: AABB) -> bool: return box.position.z > 0.09)
	var stock := part_model(&"light_stock")
	var long: float = spec.to - spec.from
	var placed := Transform3D(Basis.from_scale(Vector3(1.0, 1.0, long / 0.25)), Vector3(0.0, minf(spec.top - 0.014, out.sight_height - 0.04), spec.from))
	_mount(out, &"body", stock, &"body", placed)


static func _pad(out: GunModel, at: Dictionary) -> void:
	if at.has("cheek"):
		_mount(out, &"body", part_model(&"cheek_pad"), &"body", _place(Vector3(0.0, at.cheek[0], at.cheek[1])))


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
