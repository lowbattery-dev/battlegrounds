class_name Surface
## What something is made of. Set it with node.set_meta("surface", &"metal").

const DEFAULT := &"concrete"
const ALL: Array[StringName] = [&"concrete", &"metal", &"wood", &"dirt", &"flesh"]


## How easily a bullet goes through, compared with wood.
const SOFTNESS := {&"wood": 1.0, &"flesh": 1.0, &"concrete": 0.35, &"metal": 0.3, &"dirt": 0.25}


static func softness(surface: StringName) -> float:
	return SOFTNESS.get(surface, 0.35)


static func of(object: Object) -> StringName:
	if object == null:
		return DEFAULT
	if object is Hitbox:
		return (object as Hitbox).surface
	return object.get_meta(&"surface", DEFAULT)
