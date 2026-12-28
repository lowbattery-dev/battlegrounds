extends SceneTree
## Tool: works out from every gun's model where things sit on it, and writes mounts.json next to this file.
## Where the sums are wrong for a gun, OWN below says better; run again after changing it:
## godot --headless --path game --script res://weapons/attachments/make_mounts.gd

const Surgery := preload("res://weapons/attachments/mesh_surgery.gd")
const OUT := "res://weapons/attachments/mounts.json"
## Half the footprint of a sight along the gun.
const HALF := 0.05
## Corrections by eye. Keys as in the file: z (middle of the sight), deck, under, grip_z, muzzle,
## side (the x of the receiver's left face, for a side mount), silencer, no_trim, cut (boxes of things to
## take off: [y from, y to, z from, z to]).
const OWN := {
	# AKs carry their sights on a rail bolted to the left of the receiver.
	&"ak47": {"side": -0.0165},
	&"ak74u": {"side": -0.0165},
	&"rpk": {"side": -0.0165},
	&"galil": {"side": -0.0165},
	# The AUG's own front grip comes off to make room for what hangs there.
	&"aug": {"under": [0.043, -0.2], "cut": [[-0.2, 0.03, -0.23, -0.11]]},
	# The lowest thing on these is a sling loop or the bipod's foot, not the metal to clamp to.
	&"mac11": {"grip": [0.016, -0.108]},
	&"famas": {"under": [0.042, -0.19]},
	# Barrels too short to be found: the stub at the very end is what is drawn out or cut.
	&"spectre": {"barrel": [-0.255, -0.229]},
	&"kiparis": {"barrel": [-0.216, -0.19]},
}


func _init() -> void:
	var out := {}
	for id in Arsenal.IDS:
		var gun := Arsenal.data(id)
		if gun.group in [WeaponData.Group.LAUNCHER, WeaponData.Group.SPECIAL]:
			continue
		var own: Dictionary = OWN.get(id, {})
		out[id] = _work_out(gun, load("res://weapons/models/%s.res" % id) as GunModel, own)
		if own.has("barrel"):
			out[id]["barrel"] = own.barrel
	var file := FileAccess.open(OUT, FileAccess.WRITE)
	var lines := PackedStringArray()
	for id: StringName in out:
		lines.append("\t\"%s\": %s" % [id, JSON.stringify(out[id])])
	file.store_string("{\n%s\n}\n" % ",\n".join(lines))
	file.close()
	quit()


static func is_iron_sight(box: AABB, model: GunModel) -> bool:
	# Something short that reaches the old line of sight, where one of the old sights stood.
	if box.end.y < model.sight_height - 0.012 or box.size.z > 0.085 or box.size.x > 0.07:
		return false
	var middle := box.get_center()
	if middle.y < model.sight_height - 0.05:
		return false
	return absf(middle.z - model.rear_sight_z) < 0.045 or absf(middle.z - model.front_sight_z) < 0.04


func _work_out(gun: WeaponData, model: GunModel, own: Dictionary) -> Dictionary:
	var pistol := gun.group == WeaponData.Group.PISTOL
	var z: float = own.get("z", -0.055)
	var trimmed: GunModel = model.duplicate()
	trimmed.parts = model.parts.duplicate()
	var gone := {}
	for part: StringName in [&"body", &"bolt", &"handle"]:
			if trimmed.parts.has(part):
				# A new sight also means clearing whatever is boxed off on this gun.
				gone[part] = Surgery.runs(trimmed.parts[part], func(box: AABB) -> bool: return is_iron_sight(box, model) or part == &"body" and (in_boxes(box, own.get("cut", [])) or gun.scoped and is_telescope(box, model)))
				var made := Surgery.without(trimmed.parts[part], gone[part])
				if made:
					trimmed.parts[part] = made
	var soup := Surgery.middle_slice(Surgery.soup(trimmed, [&"body", &"bolt", &"handle", &"cover", &"magazine"]))
	var deck := -INF
	var s := z - HALF
	while s <= z + HALF + 0.001:
		for x: float in [-0.007, 0.0, 0.007]:
			deck = maxf(deck, Surgery.top_at(soup, x, s, -INF))
		s += 0.006
	# Whatever still stands ahead of the sight must stay under the line through it.
	var clear := -INF
	s = z - HALF - 0.006
	while s > model.muzzle.z + 0.004:
		clear = maxf(clear, Surgery.top_at(soup, 0.0, s, -INF))
		s -= 0.008
	deck = own.get("deck", deck)

	# Under the barrel: clear of the magazine, and against the lowest thing above it.
	var body := Surgery.flipped(Surgery.middle_slice(Surgery.soup(model, [&"body", &"barrels", &"pump"])))
	var mag_front := -0.04
	if model.parts.has(&"magazine"):
		mag_front = minf(model.parts[&"magazine"].get_aabb().position.z, -0.04)
	var under_z: float = minf(mag_front - 0.106, -0.17)
	var under_y := INF
	s = under_z - 0.075
	while s <= minf(under_z + 0.085, mag_front - 0.008):
		for x: float in [-0.008, 0.0, 0.008]:
			under_y = minf(under_y, -Surgery.top_at(body, x, s, -INF))
		s += 0.008
	var grip_z: float = own.get("grip_z", minf(model.support.z, mag_front - 0.06))
	var grip_y := INF
	for offset: float in [-0.02, 0.0, 0.02]:
		grip_y = minf(grip_y, -Surgery.top_at(body, 0.0, grip_z + offset, -INF))
	if grip_y == INF:
		grip_y = model.muzzle.y - 0.015
	if under_y == INF:
		under_y = grip_y
	var silencer := "medium"
	if gun.group in [WeaponData.Group.PISTOL, WeaponData.Group.SMG] and gun.id != &"ak74u":
		silencer = "small"
	elif gun.group in [WeaponData.Group.SNIPER, WeaponData.Group.SHOTGUN]:
		silencer = "large"
	var made := {
		"z": _round(z), "deck": _round(deck), "clear": _round(maxf(clear, 0.0)),
		"under": own.get("under", [_round(under_y), _round(under_z)]),
		"grip": own.get("grip", [_round(grip_y), _round(grip_z)]),
		"muzzle": own.get("muzzle", [_round(model.muzzle.y), _round(model.muzzle.z)]),
		"silencer": own.get("silencer", silencer),
		"gone": gone,
	}
	made.merge(_beyond(gun, model, trimmed, z, made))
	if own.has("cut"):
		made["cut_gone"] = Surgery.runs(model.parts[&"body"], func(box: AABB) -> bool: return in_boxes(box, own.cut))
	for key: String in ["side", "cut"]:
		if own.has(key):
			made[key] = own[key]
	if pistol:
		made.erase("under")
		made.erase("grip")
		# A small sight just ahead of the old notch.
		made["z"] = _round(model.rear_sight_z - 0.028)
		var top := -INF
		for step in 7:
			top = maxf(top, Surgery.top_at(soup, 0.0, model.rear_sight_z - 0.028 + (step - 3) * 0.006, -INF))
		made["deck"] = _round(top)
	print("%-12s barrel %s stock %s cheek %s deck %.3f sight %.3f" % [gun.id, made.get("barrel", "-"), "yes" if made.has("stock") else "-", made.get("cheek", "-"), made.deck, model.sight_height])
	return made


## A piece of the telescope that is part of a sniper rifle's body: its tube, glass, dials and the feet
## it stands on, all well above the receiver and within its own length.
static func is_telescope(box: AABB, model: GunModel) -> bool:
	var middle := box.get_center()
	return middle.y > model.sight_height - 0.048 and box.size.z < 0.45 \
		and middle.z > model.front_sight_z - 0.06 and middle.z < model.rear_sight_z + 0.04


## Where the things of 28 December go: laser and lamp on the left of the fore-end (under a pistol's
## nose), the bipod under the barrel, the pad and the open stock at the back, and the bare stretch of
## barrel that can be made longer or shorter.
func _beyond(gun: WeaponData, model: GunModel, trimmed: GunModel, _z: float, made: Dictionary) -> Dictionary:
	var out := {}
	var whole := Surgery.soup(model, [&"body", &"barrels", &"pump"])
	var bore := model.muzzle.y
	if gun.group == WeaponData.Group.PISTOL:
		var at_z := model.muzzle.z + 0.04
		var low := -Surgery.top_at(Surgery.flipped(Surgery.middle_slice(whole)), 0.0, at_z, -(bore - 0.02))
		out["rail"] = [_round(low), _round(at_z)]
	else:
		var at_z := clampf(model.support.z - 0.085, model.muzzle.z + 0.06, -0.1)
		var at_y := bore - 0.004
		var turned := PackedVector3Array()
		for p in whole:
			turned.append(Vector3(p.y, -p.x, p.z))
		var flank := -Surgery.top_at(turned, at_y, at_z, 0.012)
		for step: float in [-0.02, 0.02]:
			flank = minf(flank, -Surgery.top_at(turned, at_y, at_z + step, 0.0))
		out["flank"] = [_round(flank), _round(at_y), _round(at_z)]
		var front := maxf(model.support.z - 0.09, model.muzzle.z + 0.04)
		var under := -Surgery.top_at(Surgery.flipped(Surgery.middle_slice(whole)), 0.0, front, -(bore - 0.012))
		out["bipod"] = [_round(under), _round(front)]
		_back(model, trimmed, out)
		_bare(model, out)
	return out


func _back(model: GunModel, trimmed: GunModel, out: Dictionary) -> void:
	var body := trimmed.parts[&"body"]
	var whole := body.get_aabb()
	if whole.end.z < 0.2:
		return
	var soup := Surgery.middle_slice(Surgery.soup(trimmed, [&"body"]))
	var z := whole.end.z - 0.14
	var top := -INF
	for step in 5:
		top = maxf(top, Surgery.top_at(soup, 0.0, z + (step - 2) * 0.02, -INF))
	if top > -INF and top < model.sight_height - 0.008:
		out["cheek"] = [_round(top), _round(z)]
	# A stock that is made of its own pieces can come off for the open one.
	var arrays := body.surface_get_arrays(0)
	var boxes := Surgery.bounds_of(arrays, Surgery.pieces(arrays))
	var behind := AABB()
	for piece: int in boxes:
		var box: AABB = boxes[piece]
		if box.position.z > 0.09:
			behind = box if behind.size == Vector3.ZERO else behind.merge(box)
	if behind.size.z > 0.14 and whole.end.z - behind.position.z > 0.16:
		var gone := Surgery.runs(model.parts[&"body"], func(box: AABB) -> bool: return box.position.z > 0.09)
		out["stock"] = {"gone": gone, "from": _round(behind.position.z), "to": _round(whole.end.z), "top": _round(behind.end.y)}


## The longest stretch ahead of the hands where nothing but the barrel is: [from, to], muzzle end first.
func _bare(model: GunModel, out: Dictionary) -> void:
	var soup := Surgery.soup(model, [&"body", &"barrels", &"pump", &"bolt", &"handle"])
	var reach := PackedFloat32Array()
	var places := PackedFloat32Array()
	var z := model.muzzle.z + 0.012
	while z < minf(model.support.z + 0.03, -0.1):
		var r := 0.0
		for t in range(0, soup.size(), 3):
			for k in 3:
				var a := soup[t + k]
				var b := soup[t + (k + 1) % 3]
				if (a.z - z) * (b.z - z) < 0.0:
					var p := a.lerp(b, (z - a.z) / (b.z - a.z))
					r = maxf(r, Vector2(p.x, p.y - model.muzzle.y).length())
		reach.append(r)
		places.append(z)
		z += 0.006
	var thin := INF
	for r in reach:
		if r > 0.004:
			thin = minf(thin, r)
	var best := Vector2(0.0, 0.0)
	var from := 0
	for i in reach.size() + 1:
		if i < reach.size() and reach[i] > 0.004 and reach[i] <= thin + 0.0045:
			continue
		if i - from > 1 and places[i - 1] - places[from] > best.y - best.x:
			best = Vector2(places[from], places[i - 1])
		from = i + 1
	if best.y - best.x >= 0.01:
		out["barrel"] = [_round(best.x), _round(best.y)]


## Whether a small piece sits inside one of these boxes: [y from, y to, z from, z to].
static func in_boxes(box: AABB, boxes: Array) -> bool:
	var middle := box.get_center()
	return box.size.z < 0.09 and boxes.any(func(b: Array) -> bool:
		return middle.y >= b[0] and middle.y <= b[1] and middle.z >= b[2] and middle.z <= b[3])


static func _round(value: float) -> float:
	return snappedf(value, 0.0005)
