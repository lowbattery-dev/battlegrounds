class_name Surface
## What something is made of. Set it with node.set_meta("surface", &"metal").

const DEFAULT := &"concrete"
const ALL: Array[StringName] = [&"concrete", &"metal", &"wood", &"dirt", &"flesh"]


static func of(object: Object) -> StringName:
	if object == null:
		return DEFAULT
	if object is Hitbox:
		return (object as Hitbox).surface
	return object.get_meta(&"surface", DEFAULT)
