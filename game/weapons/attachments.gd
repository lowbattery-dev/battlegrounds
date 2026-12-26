class_name Attachments
extends Object
## What can be mounted on a gun and what each thing changes. A fitted gun is a copy of the gun's own data
## with other numbers, so nothing else in the game has to know: it reads the data as always.


## A copy of this gun with these parts on it.
static func fit(gun: WeaponData, parts: Array[StringName]) -> WeaponData:
	var fitted := gun.duplicate() as WeaponData
	fitted.fitted = parts.duplicate()
	return fitted
