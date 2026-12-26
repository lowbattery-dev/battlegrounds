class_name SoldierModel
extends Resource
## One side's soldier as made by art/soldier: the skeleton's joints and the skinned meshes.
## Meshes are named "group level": the body, three heads and two packs, each at levels 0, 1 and 2.

@export var bones: PackedStringArray
@export var parents: PackedInt32Array
## Where each joint is while standing with arms a little out, in the body's own space.
@export var joints: PackedVector3Array
## How each hand is turned at rest, as a wrist frame: fingers -z, back of the hand +y.
@export var right_hand := Basis.IDENTITY
@export var left_hand := Basis.IDENTITY
@export var meshes: Dictionary[String, ArrayMesh] = {}
