extends SceneTree
## Turns what art/moves/moves.py wrote into characters/moves/library.res.
## Run: godot --headless --path game -s res://characters/moves/pack.gd -- <work dir>


func _init() -> void:
	var work := OS.get_cmdline_user_args()[0]
	var library := MoveLibrary.new()
	for file in DirAccess.get_files_at(work):
		if file.ends_with(".json"):
			_add(library, work.path_join(file.get_basename()), StringName(file.get_basename()))
	var error := ResourceSaver.save(library, MoveLibrary.PATH, ResourceSaver.FLAG_COMPRESS)
	print("packed %d movements, error %d" % [library.clips.size(), error])
	quit(error)


func _add(library: MoveLibrary, path: String, name: StringName) -> void:
	var row: Dictionary = JSON.parse_string(FileAccess.get_file_as_string(path + ".json"))
	var blob := FileAccess.get_file_as_bytes(path + ".bin")
	var clip := MoveClip.new()
	clip.frames = int(row.frames)
	clip.rate = row.rate
	clip.loops = row.loops
	clip.speed = row.speed
	clip.planted = row.planted
	var wide := int(row.wide) * 2 * clip.frames
	clip.values = _numbers(blob.slice(0, wide))
	clip.fingers = blob.slice(wide, wide + int(row.fine) * clip.frames)
	clip.work_out_middle()
	library.ankle = row.ankle
	library.pelvis = row.pelvis
	library.leg = row.leg
	library.clips[name] = clip


## The 16 bit numbers as they are used: places in tenth millimetres, the toe in hundredths of a degree,
## everything else a part of a turn.
func _numbers(words: PackedByteArray) -> PackedFloat32Array:
	var out := PackedFloat32Array()
	out.resize(words.size() / 2)
	for i in out.size():
		var at := i % MoveClip.WIDE
		var worth := 1.0 / 32767.0
		if at in [0, 1, 2, 15, 16, 17, 42, 43, 44]:
			worth = 0.0001
		elif at in [25, 52]:
			worth = 0.01
		out[i] = words.decode_s16(i * 2) * worth
	return out
