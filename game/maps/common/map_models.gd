class_name MapModels
extends Object
## The photo-scanned props, reduced by art/world/build_props.py. Each stands on its own
## origin with its long side along x.

const DIR := "res://art/world/props/"

static var _meshes := {}
# Reading a mesh back from the graphics card is slow, so each is read once.
static var _points := {}


static func mesh(name: String) -> Mesh:
	if not _meshes.has(name):
		var scene := (load(DIR + name + ".glb") as PackedScene).instantiate()
		var found: MeshInstance3D = scene.find_children("*", "MeshInstance3D", true, false)[0]
		var made: Mesh = found.mesh
		# Scanned in soft light; taken down a little to sit in this one.
		for i in made.get_surface_count():
			var material := made.surface_get_material(i) as BaseMaterial3D
			if material:
				material.vertex_color_use_as_albedo = true
				material.albedo_color = Color(0.86, 0.84, 0.8)
				material.texture_filter = BaseMaterial3D.TEXTURE_FILTER_LINEAR_WITH_MIPMAPS
		_meshes[name] = made
		scene.free()
	return _meshes[name]


## A mesh made in the game, drawn in numbers like the scanned ones.
static func register(name: String, made: Mesh) -> void:
	_meshes[name] = made


static func size(name: String) -> Vector3:
	return mesh(name).get_aabb().size


## Its corners, for a collider that matches what is seen.
static func points(name: String, xf: Transform3D) -> PackedVector3Array:
	if not _points.has(name):
		var made := mesh(name)
		var all := PackedVector3Array()
		for i in made.get_surface_count():
			all.append_array(made.surface_get_arrays(i)[Mesh.ARRAY_VERTEX])
		_points[name] = all
	return xf * (_points[name] as PackedVector3Array)
