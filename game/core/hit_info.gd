class_name HitInfo
extends RefCounted
## Everything about one bullet or blast that reached something.

var damage: float = 0.0
var zone: StringName = &"chest"
var position: Vector3 = Vector3.ZERO
var normal: Vector3 = Vector3.UP
var direction: Vector3 = Vector3.FORWARD
var distance: float = 0.0
var surface: StringName = &"concrete"
var shooter: Node = null
var weapon: WeaponData = null
## &"knife" for a cut; direction is then the way the blade was going.
var kind: StringName = &"bullet"
