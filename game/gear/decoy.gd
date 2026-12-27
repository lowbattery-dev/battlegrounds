class_name Decoy
extends Node3D
## A thrown noisemaker. It fires fake bursts that sound like its owner's gun and are heard like real ones,
## so bots come looking and a false dot appears on the other side's map.

const SECONDS := 10.0

var by: Fighter
var shots: int = 0
var _age: float = 0.0
var _wait: float = 0.4
var _burst: int = 0
var _gun: StringName = &"m4a1"


static func make(into: Node, at: Vector3, owner_fighter: Fighter) -> Decoy:
	var decoy := Decoy.new()
	decoy.by = owner_fighter
	decoy.position = at
	into.add_child(decoy)
	return decoy


func _ready() -> void:
	add_to_group(&"decoys")
	if is_instance_valid(by) and by.weapon.data:
		_gun = by.weapon.data.id
	var view := MeshInstance3D.new()
	view.mesh = Gear.whole(&"decoy")
	view.material_override = Gear.model(&"decoy").world_skin()
	add_child(view)


func _physics_process(delta: float) -> void:
	_age += delta
	if _age > SECONDS or not is_instance_valid(by):
		Fx.puff(global_position, Vector3.UP, 0.8, Color(0.5, 0.5, 0.5, 0.6))
		queue_free()
		return
	_wait -= delta
	if _wait > 0.0:
		return
	if _burst <= 0:
		_burst = randi_range(2, 6)
		_wait = randf_range(0.5, 1.5)
		return
	_burst -= 1
	_wait = 0.11
	shots += 1
	var from := global_position + Vector3.UP * 0.3
	Sfx.shot(_gun, from, false)
	Events.decoy_fired.emit(by, from, 1.0)
	Fx.puff(from, Vector3.UP, 0.25, Color(0.7, 0.68, 0.6, 0.35))
