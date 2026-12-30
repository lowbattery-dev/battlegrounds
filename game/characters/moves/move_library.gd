class_name MoveLibrary
extends Resource
## All recorded movements by name, and the measures of the body they were recorded on.

const PATH := "res://characters/moves/library.res"

@export var clips: Dictionary[StringName, MoveClip] = {}
## Height of the ankle and of the hips while standing, and a leg's length from hip to ankle.
@export var ankle := 0.1
@export var pelvis := 0.9
@export var leg := 0.8

static var _shared: MoveLibrary


static func shared() -> MoveLibrary:
	if _shared == null:
		_shared = load(PATH)
	return _shared


static func clip(name: StringName) -> MoveClip:
	return shared().clips.get(name)
