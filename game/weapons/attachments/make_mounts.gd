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
}


func _init() -> void:
	var out := {}
	for id in Arsenal.IDS:
		var gun := Arsenal.data(id)
		if Attachments.for_gun(gun).is_empty():
			continue
		out[id] = _work_out(gun, load("res://weapons/models/%s.res" % id) as GunModel, OWN.get(id, {}))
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
	if not gun.scoped:
		for part: StringName in [&"body", &"bolt", &"handle"]:
			if trimmed.parts.has(part):
				# A new sight also means clearing whatever is boxed off on this gun.
				gone[part] = Surgery.runs(trimmed.parts[part], func(box: AABB) -> bool: return is_iron_sight(box, model) or part == &"body" and in_boxes(box, own.get("cut", [])))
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
	if own.has("cut"):
		made["cut_gone"] = Surgery.runs(model.parts[&"body"], func(box: AABB) -> bool: return in_boxes(box, own.cut))
	for key: String in ["side", "cut"]:
		if own.has(key):
			made[key] = own[key]
	if pistol:
		made.erase("under")
		made.erase("grip")
	print("%-12s z %.3f deck %.3f clear %.3f old sight %.3f under %.3f %.3f grip %.3f %.3f" % [gun.id, z, deck, clear, model.sight_height, under_y, under_z, grip_y, grip_z])
	return made


## Whether a small piece sits inside one of these boxes: [y from, y to, z from, z to].
static func in_boxes(box: AABB, boxes: Array) -> bool:
	var middle := box.get_center()
	return box.size.z < 0.09 and boxes.any(func(b: Array) -> bool:
		return middle.y >= b[0] and middle.y <= b[1] and middle.z >= b[2] and middle.z <= b[3])


static func _round(value: float) -> float:
	return snappedf(value, 0.0005)
