extends SceneTree
## Tool: runs the gun build scripts in weapons/models/build and saves each as weapons/models/<id>.res.
## All of them, or only those named after "--":
## godot --headless --path game --script res://weapons/models/bake.gd -- harrier merlin

const Build := preload("res://weapons/viewmodel/build_hands.gd")
const Hands := preload("res://weapons/viewmodel/hands.gd")
const FOLDER := "res://weapons/models/"
## A gun with more than this is too heavy for the small graphics chip.
const MOST_TRIANGLES := 12000


func _init() -> void:
	var ids := OS.get_cmdline_user_args()
	if ids.is_empty():
		for file in DirAccess.get_files_at(FOLDER + "build"):
			if file.ends_with(".gd") and not file.begins_with("_"):
				ids.append(file.get_basename())
	var failed := 0
	for id in ids:
		failed += int(not _bake(id))
	quit(1 if failed > 0 else 0)


func _bake(id: String) -> bool:
	var path := FOLDER + "build/%s.gd" % id
	var script := load(path) as GDScript if ResourceLoader.exists(path) else null
	if script == null or not script.can_instantiate():
		push_error("%s: no build script, or it does not compile (%s)" % [id, path])
		return false
	var model := script.call(&"build") as GunModel
	if model == null:
		push_error("%s: build() did not return a GunModel" % id)
		return false
	if not model.parts.has(&"body"):
		push_error("%s: a model needs a \"body\" part" % id)
		return false
	_fit_hand(model)
	var total := 0
	var list := PackedStringArray()
	for part: StringName in model.parts:
		var count := _triangles(model.parts[part])
		list.append("%s %d" % [part, count])
		if part != &"left_hand":
			total += count
	var error := ResourceSaver.save(model, FOLDER + id + ".res", ResourceSaver.FLAG_COMPRESS)
	if error != OK:
		push_error("%s: could not save: %s" % [id, error_string(error)])
		return false
	print("%-12s %6d triangles  (%s)" % [id, total, ", ".join(list)])
	if total > MOST_TRIANGLES:
		push_warning("%s: over %d triangles" % [id, MOST_TRIANGLES])
	return true


## Wrap the left hand round this gun's own fore-end or front grip.
func _fit_hand(model: GunModel) -> void:
	if model.parts.has(&"left_hand"):
		return
	var usual := Vector3(0.026, 0.016, 0.071)
	if model.hold in [GunModel.Hold.GUARD, GunModel.Hold.PUMP, GunModel.Hold.TUBE]:
		if model.guard.is_equal_approx(usual) and is_zero_approx(model.hold_offset.x):
			return
		var half := model.guard.x
		var bottom := model.guard.y
		var across := model.hold_offset.x
		var along := model.hold_offset.z
		var wrist := Build.fitted_wrist(half, bottom, across, along)
		model.parts[&"left_hand"] = Build.left_grip(half, bottom, model.guard.z, across, along).mesh(wrist)
		model.left_wrist = wrist
	elif model.hold == GunModel.Hold.FOREGRIP and not is_equal_approx(model.grip_radius, 0.016):
		model.parts[&"left_hand"] = Build.foregrip(model.grip_radius).mesh(Hands.WRISTS[Hands.Shape.FOREGRIP])


func _triangles(mesh: Mesh) -> int:
	var total := 0
	for surface in mesh.get_surface_count():
		total += roundi((mesh.surface_get_arrays(surface)[Mesh.ARRAY_VERTEX] as PackedVector3Array).size() / 3.0)
	return total
