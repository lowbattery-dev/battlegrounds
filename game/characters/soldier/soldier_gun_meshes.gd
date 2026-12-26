class_name SoldierGunMeshes
extends Resource
## One gun cut down for other soldiers to carry, as written by build_guns.gd.

## How many points the gun had when this was made, to notice a remodelled one.
@export var points: int = 0
@export var whole: Array[ArrayMesh] = []
@export var rest: ArrayMesh
@export var parts: Dictionary[StringName, ArrayMesh] = {}
