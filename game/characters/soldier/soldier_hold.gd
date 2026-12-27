class_name SoldierHold
extends RefCounted
## How one gun is held: its grip and fore-end as wrist frames in gun space (x right, y up, -z to the
## muzzle), taken from the hands fitted for the player's view, or worked out from the gun's own points.

enum Stance { RIFLE, SMG, MACHINE_GUN, PISTOL, SHOULDER, BLADE }

const GRIP_TURN := Basis(Vector3(0.0, -0.996, 0.08), Vector3(1.0, 0.0, 0.0), Vector3(0.0, 0.08, 0.996))
const GUARD_TURN := Basis(Vector3(0.469, 0.0, -0.883), Vector3(0.0, -1.0, 0.0), Vector3(-0.883, 0.0, -0.469))
const WRAP_TURN := Basis(Vector3(0.0, 0.99, -0.139), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.139, 0.99))
const POST_TURN := Basis(Vector3(0.0, 1.0, 0.0), Vector3(-1.0, 0.0, 0.0), Vector3(0.0, 0.0, 1.0))

var stance: Stance = Stance.RIFLE
var model: GunModel
var data: WeaponData
var right := Transform3D.IDENTITY
var left := Transform3D.IDENTITY
var one_handed := false
## Where along the gun it meets the shoulder. A gun with no stock is held out as if it had one.
var butt := 0.3


static func of(id: StringName) -> SoldierHold:
	var out := SoldierHold.new()
	out.data = Arsenal.data(id)
	out.model = preload("res://weapons/attachments/attach_models.gd").model(out.data)
	out._work_out()
	return out


func _work_out() -> void:
	var group := data.group if data else WeaponData.Group.RIFLE
	match group:
		WeaponData.Group.SMG:
			stance = Stance.SMG
		WeaponData.Group.LMG:
			stance = Stance.MACHINE_GUN
		WeaponData.Group.PISTOL:
			stance = Stance.PISTOL
		WeaponData.Group.LAUNCHER:
			stance = Stance.SHOULDER if model.hold == GunModel.Hold.TUBE else Stance.RIFLE
	if model.hold == GunModel.Hold.NONE:
		stance = Stance.BLADE
		one_handed = true
	var grip := model.grip
	var end := 0.0
	for part: ArrayMesh in model.parts.values():
		end = maxf(end, part.get_aabb().end.z)
	butt = maxf(end, grip.z + 0.28)
	right = Transform3D(GRIP_TURN, grip + Vector3(0.042, -0.012, 0.066))
	match model.hold:
		GunModel.Hold.PISTOL:
			left = Transform3D(WRAP_TURN, grip + Vector3(-0.052, -0.004, 0.059))
		GunModel.Hold.FOREGRIP, GunModel.Hold.MAGAZINE:
			left = Transform3D(POST_TURN, model.support + Vector3(-0.038, -0.01, 0.068))
		_:
			left = Transform3D(GUARD_TURN, model.support + Vector3(-0.066, -0.021, -0.028))
	if model.fits.has("trigger"):
		right = model.fits["trigger"].wrist
	if model.fits.has("hold"):
		left = model.fits["hold"].wrist
