extends "res://fx/hazard.gd"
## A closed steel thing full of something that burns: its scanned model, painted and later burnt, its
## solid body, and the blast it ends in.

const Body := preload("res://fx/hazard_body.gd")
const MODELS := "res://fx/models/"

var tall: float = 0.9
var wide: float = 0.28
var view := MeshInstance3D.new()
## Turns and flies about the middle of the thing.
var pivot := Node3D.new()
var body := Body.new()
var _solid := CollisionShape3D.new()
var _paint: Material
var _burnt: Material
## Who set it off, so that the kill is theirs.
var by: Node
var blown_at: float = -1.0
var path: Array[Transform3D] = []

static var _looks := {}


func build(model: String) -> void:
	if not _looks.has(model):
		var scene := (load(MODELS + model + ".glb") as PackedScene).instantiate()
		var found: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
		var made: Mesh = found.mesh
		scene.free()
		var paint := made.surface_get_material(0) as BaseMaterial3D
		var burnt := paint.duplicate() as BaseMaterial3D
		burnt.albedo_texture = load(MODELS + model + "_burnt.jpg")
		burnt.roughness = 1.0
		burnt.metallic = 0.0
		burnt.roughness_texture = null
		burnt.metallic_texture = null
		_looks[model] = [made, paint, burnt]
	view.mesh = _looks[model][0]
	_paint = _looks[model][1]
	_burnt = _looks[model][2]
	var box := view.mesh.get_aabb()
	tall = box.size.y
	wide = maxf(box.size.x, box.size.z) * 0.5
	view.position.y = -tall * 0.5
	view.visibility_range_end = 120.0
	pivot.position.y = tall * 0.5
	pivot.add_child(view)
	add_child(pivot)
	var round_ := CylinderShape3D.new()
	round_.radius = wide * 0.96
	round_.height = tall
	_solid.shape = round_
	body.add_child(_solid)
	body.thing = self
	body.set_meta(&"surface", &"metal")
	body.position = pivot.position
	add_child(body)


## Where its middle is now.
func middle() -> Vector3:
	return pivot.global_position


func whole_again() -> void:
	by = null
	blown_at = -1.0
	path.clear()
	view.material_override = null
	view.visible = true
	pivot.transform = Transform3D(Basis.IDENTITY, Vector3.UP * tall * 0.5)
	body.transform = pivot.transform
	body.visible = true
	_solid.set_deferred(&"disabled", false)
	hush()


## Its solid part out of the way while it flies.
func let_go() -> void:
	_solid.disabled = true
	body.visible = false


## Its solid part to where it has come to rest.
func settle() -> void:
	body.global_transform = pivot.global_transform
	body.visible = true
	_solid.disabled = false


func burnt_look(on: bool) -> void:
	view.material_override = _burnt if on else null


## The blast itself: the look, the sound, the damage, and whatever it sets off.
func go_off(data: WeaponData) -> void:
	var shooter: Node = by if is_instance_valid(by) else null
	Blast.go_off(middle(), data, shooter, get_world_3d())


## The weapon a blast of this kind counts as, in the kill feed and against padding.
static func weapon(id: StringName, words: String, radius: float, near: float, far: float) -> WeaponData:
	var data := WeaponData.new()
	data.id = id
	data.key = id
	data.display_name = words
	data.blast_radius = radius
	data.blast_near = near
	data.blast_far = far
	return data


## How much of a blast reaches this thing: 0 behind a wall or out of reach, up to 1.
func felt(at: Vector3, radius: float) -> float:
	var here := middle()
	var far := at.distance_to(here)
	if far > radius + wide or far < 0.05:
		return 0.0
	let_go()
	var wall := solid(at + Vector3.UP * 0.1, here)
	settle()
	return 0.0 if not wall.is_empty() and wall.collider != body else clampf(1.15 - far / radius, 0.15, 1.0)
