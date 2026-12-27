extends Object
## Where each place for an attachment is on a gun's model, in gun space: the lobby turns its camera
## there and puts its dot there.

const AttachModels := preload("res://weapons/attachments/attach_models.gd")
## The point of a stock, this far in from the end of the butt.
const IN_FROM_BUTT := 0.08


static func point(gun: WeaponData, place: StringName) -> Vector3:
	var model := AttachModels.model(Arsenal.data(gun.id))
	var at := AttachModels.mounts(gun.id)
	var muzzle := model.muzzle
	match place:
		&"sight":
			if at.is_empty() or gun.scoped:
				return Vector3(0.0, model.sight_height, model.rear_sight_z - 0.06)
			return Vector3(0.0, at.deck + 0.025, at.z)
		&"muzzle":
			return muzzle
		&"barrel":
			return muzzle + Vector3(0.0, 0.0, 0.09)
		&"under":
			return Vector3(0.0, at.under[0] - 0.02, at.under[1]) if at.has("under") else model.support
		&"side":
			if at.has("under"):
				return Vector3(-0.025, lerpf(at.under[0], muzzle.y, 0.6), at.under[1])
			return Vector3(0.0, muzzle.y - 0.045, muzzle.z + 0.06)
		&"magazine":
			if model.parts.has(&"magazine"):
				return model.parts[&"magazine"].get_aabb().get_center()
			return model.load_point
		&"stock":
			var whole := model.parts[&"body"].get_aabb()
			return Vector3(0.0, model.sight_height - 0.08, whole.end.z - IN_FROM_BUTT)
		&"trigger":
			return model.hinges.get(&"trigger_pivot", Vector3(0.0, 0.0, -0.01))
	return model.support
