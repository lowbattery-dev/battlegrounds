extends Object
## What mission 1's own models wear, and the ways to put one in the world: merged into the yard's look,
## loose so that it can move, or glowing. The models are made by art/story/level1/build.py.

const DIR := "res://art/story/level1/"
## Material name in the model: colour and the photographed surface it wears.
const PAINTS := {
	"iron": [Color("34302b"), MapSurf.RUST], "rust": [Color("6e4a33"), MapSurf.RUST], "steel": [Color("6e716c"), MapSurf.STEEL],
	"net": [Color("564c34"), MapSurf.SACK], "rope": [Color("8d7c59"), MapSurf.SACK], "cork": [Color("8a6438"), MapSurf.WOOD],
	"pole": [Color("66523c"), MapSurf.WOOD], "weed": [Color("56551f"), MapSurf.SMOOTH], "weed_bladder": [Color("7d6a24"), MapSurf.SMOOTH],
	"door": [Color("8a6b48"), MapSurf.PLANKS], "brass": [Color("b8924e"), MapSurf.STEEL], "black": [Color("141413"), MapSurf.SMOOTH],
	"horn": [Color("8b9187"), MapSurf.PAINT_CHIPPED], "pole_steel": [Color("6d716c"), MapSurf.STEEL],
	"yellow": [Color("e0b01c"), MapSurf.PAINT], "red": [Color("a8301f"), MapSurf.PAINT], "skip": [Color("55604c"), MapSurf.PAINT_CHIPPED],
	"stone": [Color("8f897c"), MapSurf.CINDER], "sill": [Color("a9a08c"), MapSurf.CONCRETE], "copper": [Color("5f9078"), MapSurf.PAINT_CHIPPED],
	"dial": [Color("e8e4d4"), MapSurf.SMOOTH], "wood": [Color("6e4c31"), MapSurf.WOOD], "louvre": [Color("4a4138"), MapSurf.PLANKS],
	"clock": [Color("d9d3bd"), MapSurf.SMOOTH], "slate": [Color("46505a"), MapSurf.CONCRETE_CRACKED],
	"beacon_green": [Color("2f7a55"), MapSurf.PAINT_CHIPPED], "white": [Color("cbc8bc"), MapSurf.PAINT_CHIPPED],
}


static func put(kit: MapKit, model: String, xf: Transform3D, mud: float = 0.0) -> void:
	kit.solid_model(DIR + model + ".glb", xf, PAINTS, mud)


## A kit of its own, ready to be filled and then moved about.
static func blank(parent: Node) -> DrydockKit:
	var made := DrydockKit.new()
	parent.add_child(made)
	return made


## Draw what a kit holds; its things cast shadows like the yard's.
static func done(made: MapKit) -> void:
	made.finish()
	# Only the models: the kit's stand-in shadow blocks and painted shade stay as they are.
	for view: Node in made.get_children():
		if view is MeshInstance3D and view.get_meta(&"group", -1) == MapKit.Group.PLAIN:
			(view as MeshInstance3D).cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_ON


## One model on its own.
static func loose(parent: Node, model: String, at: Vector3 = Vector3.ZERO, yaw: float = 0.0) -> Node3D:
	var made := blank(parent)
	put(made, model, Transform3D.IDENTITY)
	done(made)
	made.position = at
	made.rotation_degrees.y = yaw
	return made


## A scanned prop with its own photographed skin.
static func scan(parent: Node, model: String, at: Vector3, yaw: float = 0.0, tilt: Vector3 = Vector3.ZERO) -> Node3D:
	var made := (load(DIR + model + ".glb") as PackedScene).instantiate() as Node3D
	parent.add_child(made)
	made.position = at
	made.rotation_degrees = tilt + Vector3(0.0, yaw, 0.0)
	return made


## A model that shines or lets light through, in a material of its own.
static func special(parent: Node, model: String, material: Material, at: Vector3) -> MeshInstance3D:
	var scene := (load(DIR + model + ".glb") as PackedScene).instantiate()
	var view := MeshInstance3D.new()
	view.mesh = (scene.find_children("*", "MeshInstance3D", true, false)[0] as MeshInstance3D).mesh
	view.material_override = material
	view.cast_shadow = GeometryInstance3D.SHADOW_CASTING_SETTING_OFF
	scene.free()
	parent.add_child(view)
	view.position = at
	return view


static func glow(colour: Color, energy: float) -> StandardMaterial3D:
	var material := StandardMaterial3D.new()
	material.albedo_color = colour.darkened(0.5)
	material.emission_enabled = true
	material.emission = colour
	material.emission_energy_multiplier = energy
	material.roughness = 0.15
	return material


## Something that only wants to know it has been shot.
class Mark extends StaticBody3D:
	signal struck

	func _init(radius: float) -> void:
		var shape := CollisionShape3D.new()
		var ball := SphereShape3D.new()
		ball.radius = radius
		shape.shape = ball
		add_child(shape)
		set_meta(&"surface", &"metal")

	func take_hit(_hit: HitInfo) -> Health.Result:
		struck.emit()
		# Not a person: no hit mark and no points.
		return Health.Result.NONE
